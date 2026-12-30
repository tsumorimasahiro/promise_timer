import SwiftUI

/// A wooden board hung in the room. It keeps its own colors, so it stays
/// readable in front of every room, by day, by night and in dark appearance.
struct PochiWorkoutSign: View {
    let session: PochiTogetherSession
    private static let edge = Color(red: 0.26, green: 0.19, blue: 0.16)
    private static let wood = Color(red: 0.79, green: 0.60, blue: 0.38)
    private static let grain = Color(red: 0.69, green: 0.50, blue: 0.30)
    private static let paper = Color(red: 0.98, green: 0.96, blue: 0.86)
    private static let ending = Color(red: 0.72, green: 0.25, blue: 0.10)

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let timed = session.preset.workoutPlan.mode == .timed
            let remaining = session.remaining(at: context.date)
            Text(timed ? PochiElapsedTime.string(Double(remaining))
                       : localizedFormat("%lld回", session.preset.workoutPlan.target))
                .font(pochiPixelFont(26).monospacedDigit())
                .dynamicTypeSize(.large) // The board has one size; VoiceOver reads the value.
                .lineLimit(1).minimumScaleFactor(0.5)
                .foregroundStyle(timed && remaining <= 3 ? Self.ending : Self.edge)
                .padding(.horizontal, 6)
                .frame(width: 88, height: 34)
                .background(Self.paper)
                .padding(4)
                .background(alignment: .bottom) { Self.grain.frame(height: 2) }
                .background(Self.wood)
                .padding(2)
                .background(Self.edge)
                .padding(.top, 10)
                .background(alignment: .top) {
                    HStack { Self.edge.frame(width: 2); Spacer(); Self.edge.frame(width: 2) }
                        .frame(width: 68, height: 12)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(timed ? localizedText("残り時間") : localizedText("回数"))
                .accessibilityValue(timed ? PochiElapsedTime.string(Double(remaining))
                                          : localizedFormat("%lld回", session.preset.workoutPlan.target))
        }
    }
}

/// Ten paw prints that go one by one as the set runs down.
struct PochiPawGauge: View {
    let remaining: Int
    let target: Int
    private static let paw = [
        "..##.##..",
        "..##.##..",
        "#.......#",
        "##.###.##",
        "..#####..",
        ".#######.",
        ".#######.",
        "..##.##.."
    ]

    var body: some View {
        let left = PochiWorkoutEffort.paws(remaining: remaining, target: target)
        Canvas(opaque: false, rendersAsynchronously: false) { context, size in
            let cell = max(1, floor(size.width / 117))
            let start = floor((size.width - cell * 117) / 2)
            for index in 0..<10 {
                let color = index < left ? Color.grassDark : Color.grassEmpty
                for (y, row) in Self.paw.enumerated() { for (x, key) in row.enumerated() where key == "#" {
                    let rect = CGRect(x: start + CGFloat(index * 12 + x) * cell, y: CGFloat(y) * cell, width: cell, height: cell)
                    context.fill(Path(rect), with: .color(color), style: FillStyle(antialiased: false))
                } }
            }
        }
        .frame(maxWidth: 360).frame(height: 24)
        .accessibilityHidden(true)
    }
}
