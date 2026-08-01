import AppIntents
import Foundation

/// Starts Live AI → Hermes on demand.
/// “Hey Siri, talk to June” / “Hey June with June”.
struct StartLiveAIIntent: AppIntent {
    static let title: LocalizedStringResource = "Talk to June"
    static let description = IntentDescription(
        "Open June and start Live AI so you can talk to your Hermes agent."
    )
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        NotificationCenter.default.post(name: .startLiveAI, object: nil)
        return .result(dialog: "Starting June.")
    }
}

struct JuneShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartLiveAIIntent(),
            phrases: [
                "Talk to \(.applicationName)",
                "Talk to June with \(.applicationName)",
                "Hey June with \(.applicationName)",
                "Hey June start \(.applicationName)",
                "Start June with \(.applicationName)",
                "Start Live AI in \(.applicationName)"
            ],
            shortTitle: "Talk to June",
            systemImageName: "mic"
        )
    }
}
