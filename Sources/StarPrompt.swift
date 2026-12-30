import Foundation

/// Only a local affirmative answer can consume the invitation.
struct StarPrompt {
    static let project = URL(string: "https://github.com/happyaeons/wechat-screenshot-fix")!
    private static let key = "didOfferProjectStar"
    private let defaults: UserDefaults
    private(set) var awaitingConfirmation = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    mutating func finished(restore: Bool, exitCode: Int32) {
        awaitingConfirmation = !restore && exitCode == 0
    }

    mutating func answer(recovered: Bool) -> Bool {
        guard awaitingConfirmation else { return false }
        awaitingConfirmation = false
        guard recovered, !defaults.bool(forKey: Self.key) else { return false }
        defaults.set(true, forKey: Self.key)
        return true
    }
}
