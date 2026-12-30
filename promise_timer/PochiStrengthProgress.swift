import Foundation

/// Earned days remain earned after a break, deleting a habit, or deleting history.
/// Remember each source log's first local date so a timezone change cannot credit
/// the same achievement on another day. Several exercises on one day count once.
struct PochiStrengthProgress: Codable, Equatable {
    private(set) var daysByLogID: [String: String] = [:]
    var dayCount: Int { Set(daysByLogID.values).count }

    mutating func include(logs: [HabitLog], now: Date, calendar: Calendar) {
        for log in logs where log.completedAt <= now && daysByLogID[log.id] == nil {
            let snapshot = HabitPreset(id: log.presetID, title: log.title, iconName: "sparkles", tintName: .peach)
            guard PochiPromiseReaction.activity(for: snapshot) == .strength else { continue }
            let date = calendar.dateComponents([.era, .year, .month, .day], from: log.completedAt)
            daysByLogID[log.id] = "\(date.era ?? 1)-\(date.year ?? 0)-\(date.month ?? 0)-\(date.day ?? 0)"
        }
    }
}
