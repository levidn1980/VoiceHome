import ActivityKit
import AppIntents
import Foundation

/// Live Activity shown on the Lock Screen and Dynamic Island while a routine runs.
struct RoutineActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var step: Int
        var total: Int
        var text: String
        var listening: Bool
    }

    var routineName: String
    var symbol: String
}

/// "Stop" button on the Live Activity. Runs inside the app, even from the Lock Screen.
struct StopSpeakingIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Stop Speaking"
    static var description = IntentDescription("Stops the routine that Home Helper is speaking.")

    init() {}

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        await MainActor.run { SpeechService.shared.stop() }
        #endif
        return .result()
    }
}
