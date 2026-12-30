import Foundation

/// When a set gets hard, and how much of the countdown is left. No UI state.
enum PochiWorkoutEffort {
    /// Repetition sets have no clock, so one repetition is taken as two seconds.
    static func isHard(_ session: PochiTogetherSession, at now: Date) -> Bool {
        guard !session.isPaused, !session.awaitingNextSet else { return false }
        let plan = session.preset.workoutPlan
        let length = Double(plan.target) * (plan.mode == .timed ? 1 : 2)
        return length > 0 && session.setElapsed(at: now) >= length * 0.6
    }

    /// Paw prints still lit. The last one stays until the time is really up.
    static func paws(remaining: Int, target: Int, of total: Int = 10) -> Int {
        guard target > 0, remaining > 0 else { return 0 }
        return min(total, Int((Double(remaining) / Double(target) * Double(total)).rounded(.up)))
    }
}
