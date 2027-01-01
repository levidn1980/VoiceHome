import SwiftUI

/// First-run guide: what the app does, which speaker you have, a sound check and options.
struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService
    @State private var page = 0
    @State private var answered: Bool?

    private let pageCount = 4

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                welcome.tag(0)
                speaker.tag(1)
                soundCheck.tag(2)
                options.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            VStack(spacing: 6) {
                Button(page < pageCount - 1 ? "Continue" : "Start using Home Helper") {
                    if page < pageCount - 1 {
                        withAnimation { page += 1 }
                    } else {
                        model.settings.onboardingDone = true
                    }
                }
                .buttonStyle(PrimaryButtonStyle(gradient: Color.rainbowGradient))

                Button("Skip") { model.settings.onboardingDone = true }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
                    .opacity(page < pageCount - 1 ? 1 : 0)
                    .disabled(page == pageCount - 1)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background(Color.screenBackground)
        .tint(Color.brand)
    }

    // MARK: Pages

    private var welcome: some View {
        pageView(symbols: ["hand.tap.fill", "waveform", "hifispeaker.fill"], title: "One tap. Your speaker does the rest.") {
            point("play.circle.fill", "Tap a button, routine or widget.")
            point("speaker.wave.3.fill", "Your iPhone says the request out loud, wake word first.")
            point("hifispeaker.fill", "The smart speaker nearby hears it and answers.")
            point("lock.fill", "No account needed. Your routines and settings stay on your iPhone.")
        }
    }

    private var speaker: some View {
        pageView(symbols: ["hifispeaker.2.fill"], title: "Which assistant does your speaker use?") {
            VStack(spacing: 0) {
                ForEach(AssistantKind.allCases) { kind in
                    Button {
                        model.settings.assistant = kind
                        model.settings.wakeWord = kind.defaultWakeWord
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.title).font(.headline).foregroundStyle(.primary)
                                Text(kind.hint).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: model.settings.assistant == kind ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(model.settings.assistant == kind ? Color.brand : Color.secondary)
                                .font(.title3)
                        }
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(model.settings.assistant == kind ? .isSelected : [])
                    if kind != AssistantKind.allCases.last { Divider().padding(.leading, 14) }
                }
            }
            .card()
            Text("Not sure? Choose Google Assistant. You can change this any time in Settings.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }

    private var soundCheck: some View {
        pageView(symbols: ["speaker.wave.2.circle.fill"], title: "Sound check") {
            point("1.circle.fill", "Turn off Silent mode and turn the volume up.")
            point("2.circle.fill", "Hold your iPhone within 1–2 metres of the speaker.")
            point("3.circle.fill", "Tap Play test and listen for the answer.")

            Button {
                answered = nil
                speech.speak("What time is it?", settings: model.settings)
            } label: {
                Label("Play test", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle(color: .accentWarm))

            Text("Did your speaker answer?").font(.headline)
            HStack(spacing: 10) {
                Button("Yes") { answered = true }.buttonStyle(SecondaryButtonStyle())
                Button("No") { answered = false }.buttonStyle(SecondaryButtonStyle())
            }

            if answered == true {
                Label("Great, you're all set.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green).font(.headline)
            } else if answered == false {
                VStack(alignment: .leading, spacing: 10) {
                    point("arrow.down.right.and.arrow.up.left", "Move closer to the speaker.")
                    point("tortoise.fill", "Slow the speed down in Settings → Voice Lab.")
                    point("timer", "Make the pause after the wake word longer.")
                    point("person.wave.2.fill", "If the speaker only answers voices it knows, allow guest voices in its own app.")
                }
                .padding(16)
                .card()
            }
        }
    }

    private var options: some View {
        pageView(symbols: ["slider.horizontal.3"], title: "A few options") {
            Toggle(isOn: Binding(
                get: { model.settings.smartWait },
                set: { on in
                    if on {
                        Task { model.settings.smartWait = await SpeechService.requestMicPermission() }
                    } else {
                        model.settings.smartWait = false
                    }
                })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Smart wait").font(.headline)
                    Text("Routines listen for the speaker's answer before the next step. Uses the microphone on your iPhone only; nothing is recorded.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .card()

            Toggle(isOn: $model.settings.largeText) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Large text and buttons").font(.headline)
                    Text("Easier to read and tap.").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .card()

            Text("Setting this up for a parent or child? Try Family mode in Settings: a locked screen of big buttons with Vietnamese labels.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }

    // MARK: Helpers

    private func pageView<Content: View>(symbols: [String], title: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    ForEach(Array(symbols.enumerated()), id: \.element) { index, s in
                        IconBadge(symbol: s, color: [Palette.orange, Palette.purple, Palette.blue][index % 3], size: 78)
                    }
                }
                .padding(.top, 40)
                .accessibilityHidden(true)

                Text(title)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 14) {
                    content()
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
        }
    }

    private func point(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).foregroundStyle(Palette.color(for: symbol)).frame(width: 26).accessibilityHidden(true)
            Text(text)
            Spacer(minLength: 0)
        }
    }
}
