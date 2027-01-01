import SwiftUI

/// Help & tips. Short and about THIS app; device setup itself happens in the speaker maker's app.
struct HelpView: View {
    @Environment(\.openURL) private var openURL

    private struct Topic: Identifiable {
        let id: String
        let symbol: String
        let title: String
        let tips: [String]
    }

    private let topics: [Topic] = [
        Topic(id: "hear", symbol: "speaker.slash", title: "The speaker doesn't react", tips: [
            "Turn off Silent mode and turn your iPhone volume up.",
            "Hold the iPhone within 1–2 metres of the speaker, with nothing in between.",
            "In Voice Lab, slow the speed down and make the pause after the wake word longer.",
            "Check the wake word in Settings matches your speaker.",
            "If the speaker only answers voices it knows, allow guest or unknown voices in the speaker's own app.",
        ]),
        Topic(id: "routine", symbol: "play.square.stack", title: "A routine skips or overlaps steps", tips: [
            "Turn on Smart wait in Settings so each step waits for the speaker's answer.",
            "Or raise “Wait between steps” in the routine.",
            "With Gemini and “Say as one sentence”, use “Run step by step” if something was missed.",
        ]),
        Topic(id: "gemini", symbol: "sparkles", title: "Google Assistant or Gemini?", tips: [
            "Many Google speakers now offer Gemini for Home. It understands everyday sentences and several requests at once.",
            "If your speaker has been upgraded, choose Gemini for Home in Settings to unlock “Speak naturally” ideas and one-sentence routines.",
            "If you're not sure, keep Google Assistant: short, clear commands work on both.",
        ]),
        Topic(id: "siri", symbol: "mic.circle", title: "Use Siri", tips: [
            "Say “Hey Siri, run Good Night in Home Helper” to start a routine.",
            "Say “Hey Siri, speak a command with Home Helper” and tell Siri what to say.",
            "Find more in the Shortcuts app under Home Helper.",
        ]),
        Topic(id: "widget", symbol: "square.grid.2x2", title: "Add the widget", tips: [
            "Touch and hold the Home Screen, tap Edit, then Add Widget.",
            "Search for Home Helper and choose a size.",
            "Touch and hold the widget, tap Edit Widget and pick which routines and buttons it shows.",
        ]),
        Topic(id: "lock", symbol: "lock.iphone", title: "Lock Screen controls", tips: [
            "While a routine runs, its progress shows on the Lock Screen and in the Dynamic Island.",
            "Tap Stop there to end it without opening the app.",
        ]),
        Topic(id: "connect", symbol: "wifi", title: "Setting up a new speaker", tips: [
            "New speakers are set up in the maker's own app (for example Google Home or Amazon Alexa).",
            "Keep your iPhone on the same Wi‑Fi and turn on Bluetooth during setup.",
            "Once the speaker answers “What time is it?”, Home Helper is ready to use.",
        ]),
    ]

    var body: some View {
        List {
            ForEach(topics) { topic in
                Section {
                    DisclosureGroup {
                        ForEach(Array(topic.tips.enumerated()), id: \.offset) { i, tip in
                            HStack(alignment: .top, spacing: 8) {
                                Text("\(i + 1).").foregroundStyle(Color.brand).bold()
                                Text(tip)
                            }
                            .font(.subheadline)
                        }
                    } label: {
                        Label(topic.title, systemImage: topic.symbol).font(.headline)
                    }
                }
            }

            Section {
                Button("Google Home app on the App Store") { openURL(ExternalApps.googleHomeStore) }
                Button("Amazon Alexa app on the App Store") { openURL(ExternalApps.alexaStore) }
                Link("Contact support", destination: AppLinks.support)
            } header: {
                Text("More help")
            }
        }
        .navigationTitle("Help & tips")
        .navigationBarTitleDisplayMode(.inline)
    }
}
