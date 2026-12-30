import Combine
import SwiftUI
import UserNotifications

struct WorkoutReminder: Codable, Equatable {
    /// The reminder for training in general rather than for one exercise.
    static let anyWorkout = "any"
    var enabled = false
    var minutes = 1200
    var days = Set(1...7)

    func dates(after now: Date, calendar: Calendar, done: Bool) -> [Date] {
        guard enabled, !days.isEmpty else { return [] }
        return (0...425).lazy.compactMap { offset -> Date? in
            guard !(done && offset == 0),
                  let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)),
                  days.contains(calendar.component(.weekday, from: day)),
                  let date = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  calendar.isDate(day, inSameDayAs: date), date > now else { return nil }
            return date
        }.prefix(60).map { $0 }
    }

    /// Carries over the single weekly reminder of 1.08 and earlier.
    static func weekly(_ parts: DateComponents) -> Self {
        Self(enabled: true, minutes: (parts.hour ?? 20) * 60 + (parts.minute ?? 0), days: [parts.weekday ?? 4])
    }
}

@MainActor final class WorkoutAlerts: ObservableObject {
    private static let key = "workoutReminders.v1"
    private static let weeklyID = "pochi.workout.weekly.v1"
    private static let prefix = "pochi.workout.reminder."
    @Published var rules: [String: WorkoutReminder] = {
        guard let data = UserDefaults.standard.data(forKey: WorkoutAlerts.key) else { return [:] }
        return (try? JSONDecoder().decode([String: WorkoutReminder].self, from: data)) ?? [:]
    }() {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(rules), forKey: Self.key) }
    }
    @Published var denied = false
    @Published var failed = false
    private let center = UNUserNotificationCenter.current()
    private var work: Task<Void, Never>?

    func adoptWeeklyReminder() async {
        let old = await center.pendingNotificationRequests().first { $0.identifier == Self.weeklyID }
        guard let trigger = old?.trigger as? UNCalendarNotificationTrigger else { return }
        if rules[WorkoutReminder.anyWorkout] == nil {
            rules[WorkoutReminder.anyWorkout] = .weekly(trigger.dateComponents)
        }
        center.removePendingNotificationRequests(withIdentifiers: [Self.weeklyID])
    }

    func enable(_ id: String) async {
        do {
            let allowed = try await center.requestAuthorization(options: [.alert, .sound])
            denied = !allowed
            if allowed { rules[id, default: WorkoutReminder()].enabled = true }
        } catch { failed = true }
    }

    func refresh(_ presets: [HabitPreset], done: Set<String>, name: String) {
        work?.cancel()
        let previous = work
        work = Task {
            await previous?.value
            guard !Task.isCancelled else { return }
            let pending = await center.pendingNotificationRequests().filter { $0.identifier.hasPrefix(Self.prefix) }
            let status = await center.notificationSettings().authorizationStatus
            guard !Task.isCancelled else { return }
            denied = status == .denied
            failed = false
            let calendar = Calendar(identifier: .gregorian)
            let now = Date()
            var plan: [(date: Date, key: String, title: String, body: String)] = []
            @MainActor func add(_ id: String, done: Bool, title: String, body: String) {
                guard !denied, let rule = rules[id] else { return }
                for date in rule.dates(after: now, calendar: calendar, done: done) {
                    plan.append((date, Self.prefix + id + "." + String(Int(date.timeIntervalSince1970)), title, body))
                }
            }
            add(WorkoutReminder.anyWorkout, done: !done.isEmpty, title: localizedText("ぽちと、ひとつだけ筋トレしよう"),
                body: localizedText("今日は軽めでも大丈夫。あなたのペースで。"))
            for preset in presets {
                add(preset.id, done: done.contains(preset.id), title: name, body: Self.message(for: preset))
            }
            // One-shot dates allow skipping today without suppressing future weeks.
            let next = plan.sorted { $0.date == $1.date ? $0.key < $1.key : $0.date < $1.date }.prefix(60)
            let keep = Set(next.map(\.key))
            center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { !keep.contains($0) })
            for item in next {
                guard !Task.isCancelled else { return }
                if pending.contains(where: { $0.identifier == item.key && $0.content.body == item.body && $0.content.title == item.title }) { continue }
                let message = UNMutableNotificationContent()
                message.title = item.title
                message.body = item.body
                message.sound = .default
                let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                do { try await center.add(.init(identifier: item.key, content: message, trigger: trigger)) }
                catch { failed = true }
            }
        }
    }

    static func message(for preset: HabitPreset) -> String {
        localizedFormat("「%@」の時間だよ。一緒にやろう！", localizedPresetTitle(id: preset.id, storedTitle: preset.title))
    }
}

struct WorkoutReminderSheet: View {
    @EnvironmentObject private var alerts: WorkoutAlerts
    @Environment(\.dismiss) private var dismiss
    let presets: [HabitPreset]
    @State private var selection = WorkoutReminder.anyWorkout
    private var preset: HabitPreset? { presets.first { $0.id == selection } }
    private var id: String { preset?.id ?? WorkoutReminder.anyWorkout }
    private var rule: WorkoutReminder { alerts.rules[id] ?? WorkoutReminder() }

    var body: some View {
        NavigationStack {
            Form {
                Picker("種目", selection: Binding(get: { id }, set: { selection = $0 })) {
                    // The list opens as a page, because a menu would use the system typeface.
                    Text("筋トレ全体").font(pochiPixelFont(15)).tag(WorkoutReminder.anyWorkout)
                    ForEach(presets) {
                        Text(localizedPresetTitle(id: $0.id, storedTitle: $0.title)).font(pochiPixelFont(15)).tag($0.id)
                    }
                }
                .pickerStyle(.navigationLink)
                Toggle("通知する", isOn: Binding(get: { rule.enabled }, set: { value in
                    let key = id
                    if value { Task { await alerts.enable(key) } }
                    else { alerts.rules[key, default: WorkoutReminder()].enabled = false }
                }))
                if rule.enabled {
                    Section {
                        DatePicker("時刻", selection: time, displayedComponents: .hourAndMinute)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 0) {
                            ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self, content: dayButton)
                        }
                    } footer: {
                        Text(localizedText(rule.days.isEmpty ? "曜日を選んでください" : "記録済みの日は通知しません。"))
                            .font(pochiPixelFont(.caption))
                    }
                    Section {
                        Text(preset.map(WorkoutAlerts.message) ?? localizedText("ぽちと、ひとつだけ筋トレしよう"))
                    } header: { Text("通知プレビュー").font(pochiPixelFont(.caption)) }
                }
                if alerts.denied {
                    Button("iPhoneの設定で通知を許可") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
                if alerts.failed { Text("お知らせを保存できませんでした。もう一度お試しください。") }
            }
            .font(pochiPixelFont(15))
            .scrollContentBackground(.hidden).background(Color.cream)
            .foregroundStyle(Color.cocoa).tint(Color.grassDark)
            .pochiNavigationTitle("筋トレのお知らせ")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
        }
    }

    private var time: Binding<Date> {
        Binding(get: {
            Calendar.current.date(bySettingHour: rule.minutes / 60, minute: rule.minutes % 60, second: 0, of: Date()) ?? Date()
        }, set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            alerts.rules[id, default: WorkoutReminder()].minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        })
    }

    private func dayButton(_ day: Int) -> some View {
        let selected = rule.days.contains(day)
        return Button {
            var updated = rule
            if selected { updated.days.remove(day) } else { updated.days.insert(day) }
            alerts.rules[id] = updated
        } label: {
            Text(localeAwareGregorianCalendar.veryShortStandaloneWeekdaySymbols[day - 1])
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selected ? Color.cream : Color.cocoa)
                .background(selected ? Color.grassDark : Color.cream, in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(localeAwareGregorianCalendar.weekdaySymbols[day - 1])
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
