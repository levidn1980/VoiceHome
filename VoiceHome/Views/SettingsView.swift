import SwiftUI
import UIKit
import AVFoundation

/// Tab 4: settings.
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService
    @EnvironmentObject private var store: Store
    @State private var confirmReset = false
    @State private var micDenied = false
    @State private var showPaywall = false

    var body: some View {
        List {
            Section {
                Button { showPaywall = true } label: {
                    HStack(spacing: 14) {
                        Image(systemName: store.isPremium ? "checkmark.seal.fill" : "sparkles")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.rainbowGradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.isPremium ? "Ads removed" : "Remove Ads")
                                .font(.headline).foregroundStyle(.primary)
                            Text(store.isPremium ? "Thank you for your support" : "From \(store.products.first?.displayPrice ?? "$1.99") a month")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                    }
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }

            Section {
                ForEach(AssistantKind.allCases) { kind in
                    Button {
                        let oldDefault = model.settings.assistant.defaultWakeWord
                        model.settings.assistant = kind
                        // Follow the new assistant's wake word unless the user typed their own.
                        if model.settings.wakeWord == oldDefault { model.settings.wakeWord = kind.defaultWakeWord }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.title).foregroundStyle(.primary)
                                Text(kind.hint).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if model.settings.assistant == kind {
                                Image(systemName: "checkmark").foregroundStyle(Color.brand).bold()
                            }
                        }
                    }
                    .accessibilityAddTraits(model.settings.assistant == kind ? .isSelected : [])
                }
                HStack {
                    Text("Wake word")
                    TextField("e.g. Hey Google", text: $model.settings.wakeWord)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Your speaker")
            } footer: {
                Text("The wake word is said before every command. Leave it empty to say only the command.")
            }

            Section {
                Toggle(isOn: Binding(
                    get: { model.settings.smartWait },
                    set: { on in
                        if on {
                            Task {
                                let granted = await SpeechService.requestMicPermission()
                                model.settings.smartWait = granted
                                micDenied = !granted
                            }
                        } else {
                            model.settings.smartWait = false
                        }
                    })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Smart wait")
                        Text("In routines, listen for the speaker's answer before the next step.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                NavigationLink { VoiceLabView() } label: {
                    Label("Voice Lab", systemImage: "waveform.badge.mic")
                }
            } header: {
                Text("Speaking")
            } footer: {
                Text("Smart wait only measures how loud the room is, on your iPhone. Nothing is recorded or sent.")
            }

            Section("Display") {
                Toggle("Large text and buttons", isOn: $model.settings.largeText)
                NavigationLink { FamilyModeSettingsView() } label: {
                    Label("Family mode", systemImage: "figure.and.child.holdinghands")
                }
            }

            Section("Help") {
                NavigationLink { HelpView() } label: {
                    Label("Help & tips", systemImage: "questionmark.circle")
                }
                NavigationLink { HistoryView() } label: {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }
                Button {
                    model.settings.onboardingDone = false
                } label: {
                    Label("Show the welcome guide", systemImage: "sparkles")
                }
            }

            Section {
                Link(destination: AppLinks.privacy) { Label("Privacy Policy", systemImage: "hand.raised") }
                if AdsManager.shared.privacyOptionsRequired {
                    Button {
                        Task { await AdsManager.shared.showPrivacyOptions() }
                    } label: {
                        Label("Ad privacy choices", systemImage: "checkmark.shield")
                    }
                }
                Link(destination: AppLinks.support) { Label("Support", systemImage: "envelope") }
                Button(role: .destructive) { confirmReset = true } label: {
                    Label("Reset app data", systemImage: "arrow.counterclockwise")
                }
            } header: {
                Text("About")
            } footer: {
                Text("Version \(appVersion)\n\nVoice Home is an independent app and is not affiliated with, endorsed or sponsored by Google LLC or Amazon.com, Inc. Google, Google Home, Nest and Gemini are trademarks of Google LLC. Alexa is a trademark of Amazon.com, Inc.")
            }
        }
        .navigationTitle("Settings")
        .alert("Microphone is off", isPresented: $micDenied) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Smart wait needs the microphone to hear when your speaker has finished. You can allow it in iPhone Settings.")
        }
        .confirmationDialog("Reset all app data?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) { speech.stop(); model.resetAll() }
        } message: {
            Text("This removes favorites, routines, rooms, history and settings.")
        }
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }
}

// MARK: - Voice Lab

struct VoiceLabView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService

    private struct Language: Identifiable {
        let name: String
        let code: String
        var id: String { code }
    }

    private let languages: [Language] = [
        Language(name: "English (US)", code: "en-US"), Language(name: "English (UK)", code: "en-GB"),
        Language(name: "English (Australia)", code: "en-AU"), Language(name: "English (India)", code: "en-IN"),
        Language(name: "Tiếng Việt", code: "vi-VN"), Language(name: "Français", code: "fr-FR"),
        Language(name: "Deutsch", code: "de-DE"), Language(name: "Español", code: "es-ES"),
        Language(name: "日本語", code: "ja-JP"),
    ]

    private var voices: [AVSpeechSynthesisVoice] { SpeechService.voices(for: model.settings.voiceLanguage) }

    var body: some View {
        List {
            Section {
                Picker(selection: Binding(
                    get: { model.settings.voiceLanguage },
                    set: { model.settings.voiceLanguage = $0; model.settings.voiceIdentifier = nil })) {
                    ForEach(languages) { Text($0.name).tag($0.code) }
                } label: {
                    Label {
                        Text("Language")
                    } icon: {
                        Image(systemName: "globe").foregroundStyle(Palette.green)
                    }
                }
            } footer: {
                Text("Use the language your speaker is set to.")
            }

            Section("Sound") {
                slider("Speed", symbol: "hare.fill", color: Palette.orange, value: $model.settings.rate, range: 0.35...0.6, format: { String(format: "%.0f%%", $0 / 0.5 * 100) })
                slider("Pitch", symbol: "music.note", color: Palette.purple, value: $model.settings.pitch, range: 0.7...1.4, format: { String(format: "%.1f×", $0) })
                slider("Volume", symbol: "speaker.wave.2.fill", color: Palette.blue, value: $model.settings.volume, range: 0.3...1.0, format: { String(format: "%.0f%%", $0 * 100) })
                slider("Pause after wake word", symbol: "pause.circle.fill", color: Palette.pink, value: $model.settings.wakePause, range: 0.2...2.0, format: { String(format: "%.1f s", $0) })
            }

            Section {
                Button {
                    model.settings.voiceIdentifier = nil
                } label: {
                    voiceRow(name: "System default", detail: "Chosen by iOS", selected: model.settings.voiceIdentifier == nil)
                }
                ForEach(voices, id: \.identifier) { voice in
                    Button {
                        model.settings.voiceIdentifier = voice.identifier
                        speech.preview("Hi, this is \(voice.name).", settings: model.settings)
                    } label: {
                        voiceRow(name: voice.name, detail: quality(voice), selected: model.settings.voiceIdentifier == voice.identifier)
                    }
                }
            } header: {
                Text("Voice")
            } footer: {
                Text("For clearer voices, download an Enhanced or Premium voice in iPhone Settings → Accessibility → Spoken Content → Voices.")
            }

            Section {
                Button {
                    speech.preview("This is how your commands will sound.", settings: model.settings)
                } label: {
                    Label("Preview voice", systemImage: "play.circle")
                }
                Button {
                    speech.speak("What time is it?", settings: model.settings)
                } label: {
                    Label("Test with your speaker", systemImage: "hifispeaker")
                }
            } footer: {
                Text("If the speaker doesn't react, move closer, slow the speed down or make the pause longer.")
            }
        }
        .navigationTitle("Voice Lab")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func voiceRow(name: String, detail: String, selected: Bool) -> some View {
        HStack(spacing: 12) {
            Text(String(name.prefix(1)))
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Palette.color(for: name), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).foregroundStyle(.primary)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if selected { Image(systemName: "checkmark").foregroundStyle(Color.brand).bold() }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func quality(_ voice: AVSpeechSynthesisVoice) -> String {
        switch voice.quality {
        case .premium: return "Premium · \(voice.language)"
        case .enhanced: return "Enhanced · \(voice.language)"
        default: return "Standard · \(voice.language)"
        }
    }

    private func slider(_ title: String, symbol: String, color: Color, value: Binding<Double>,
                        range: ClosedRange<Double>, format: @escaping (Double) -> String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Image(systemName: symbol).foregroundStyle(color).frame(width: 22).accessibilityHidden(true)
                Text(title)
                Spacer()
                Text(format(value.wrappedValue)).foregroundStyle(.secondary).monospacedDigit()
            }
            Slider(value: value, in: range)
                .tint(color)
                .accessibilityLabel(title)
                .accessibilityValue(format(value.wrappedValue))
        }
    }
}
