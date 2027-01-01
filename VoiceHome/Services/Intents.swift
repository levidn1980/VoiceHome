import AppIntents
import Foundation

// Siri and Shortcuts. These run inside the app (openAppWhenRun) so the iPhone
// speaker can play the command out loud.

struct RunRoutineIntent: AppIntent {
    static var title: LocalizedStringResource = "Run Routine"
    static var description = IntentDescription("Says every step of a Home Helper routine out loud for your smart speaker.")
    static var openAppWhenRun = true

    @Parameter(title: "Routine")
    var routine: RoutineEntity

    init() {}

    static var parameterSummary: some ParameterSummary {
        Summary("Run \(\.$routine)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppModel.shared
        guard let id = UUID(uuidString: routine.id), let found = model.routine(id) else {
            return .result(dialog: "I couldn't find that routine in Home Helper.")
        }
        SpeechService.shared.run(found, settings: model.settings)
        return .result(dialog: "Running \(found.name).")
    }
}

struct SpeakCommandIntent: AppIntent {
    static var title: LocalizedStringResource = "Speak a Command"
    static var description = IntentDescription("Says a command out loud, wake word first, for your smart speaker.")
    static var openAppWhenRun = true

    @Parameter(title: "Command", requestValueDialog: "What should I say to your speaker?")
    var text: String

    init() {}

    static var parameterSummary: some ParameterSummary {
        Summary("Say \(\.$text)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        SpeechService.shared.speak(text, settings: AppModel.shared.settings)
        return .result()
    }
}

/// Phrases Siri understands without any setup. \(.applicationName) is required by Apple.
struct VoiceHomeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RunRoutineIntent(),
            phrases: [
                "Run \(\.$routine) in \(.applicationName)",
                "Start \(\.$routine) with \(.applicationName)",
                "\(.applicationName) \(\.$routine)",
            ],
            shortTitle: "Run Routine",
            systemImageName: "play.square.stack"
        )
        AppShortcut(
            intent: SpeakCommandIntent(),
            phrases: [
                "Speak a command with \(.applicationName)",
                "Tell my speaker with \(.applicationName)",
            ],
            shortTitle: "Speak a Command",
            systemImageName: "waveform"
        )
    }
}
