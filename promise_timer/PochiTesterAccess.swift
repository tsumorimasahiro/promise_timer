import Foundation

/// When enabled, TestFlight opens every breed and room. App Store copies are
/// never opened. App Review also runs in the sandbox, so this must be off in
/// any build sent to review: the reviewer has to see the real purchase.
enum PochiTesterAccess {
    static let enabled = false
    static let key = "testerUnlock"

    /// The signed environment decides; the receipt name is only used without it.
    static func opens(environment: String?, receiptName: String?, enabled: Bool = enabled) -> Bool {
        guard enabled else { return false }
        if let environment { return environment == "Sandbox" }
        return receiptName == "sandboxReceipt"
    }
}
