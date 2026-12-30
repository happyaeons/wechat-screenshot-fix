import Foundation

@main
struct StarPromptTests {
    static func main() {
        let suite = "WindowRepair-test-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var prompt = StarPrompt(defaults: defaults)
        precondition(!prompt.answer(recovered: true))
        for code: Int32 in [1, 2, 3, 130] {
            prompt.finished(restore: false, exitCode: code)
            precondition(!prompt.awaitingConfirmation)
            precondition(!prompt.answer(recovered: true))
        }
        prompt.finished(restore: true, exitCode: 0)
        precondition(!prompt.answer(recovered: true))
        prompt.finished(restore: false, exitCode: 0)
        precondition(prompt.awaitingConfirmation)
        precondition(!prompt.answer(recovered: false))
        precondition(!prompt.answer(recovered: true))
        prompt.finished(restore: false, exitCode: 0)
        precondition(prompt.answer(recovered: true))
        precondition(!prompt.answer(recovered: true))
        var reopened = StarPrompt(defaults: UserDefaults(suiteName: suite)!)
        reopened.finished(restore: false, exitCode: 0)
        precondition(!reopened.answer(recovered: true))
        precondition(StarPrompt.project.absoluteString == "https://github.com/happyaeons/wechat-screenshot-fix")
        print("Star prompt checks passed")
    }
}
