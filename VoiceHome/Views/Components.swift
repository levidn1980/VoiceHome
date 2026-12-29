import SwiftUI

// MARK: - Theme (colours sampled from the rainbow house app icon)

extension Color {
    /// The icon's sky blue (right side of the house).
    static let brand = Color(red: 0.00, green: 0.50, blue: 1.00)        // #0080FF
    static let brandViolet = Color(red: 0.50, green: 0.30, blue: 0.98)  // #7F4DFA
    static let accentWarm = Color(red: 1.00, green: 0.55, blue: 0.00)   // roof orange
    static let brandGradient = LinearGradient(colors: [.brand, .brandViolet],
                                              startPoint: .leading, endPoint: .trailing)
    /// The icon's roof, left to right: yellow → orange → red → pink → violet → blue.
    static let rainbowGradient = LinearGradient(
        colors: [Palette.yellow, Palette.orange, Palette.red, Palette.pink, Palette.purple, Palette.blue],
        startPoint: .leading, endPoint: .trailing)
    static let screenBackground = Color(.systemGroupedBackground)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
}

/// The icon's colours, used to give buttons, routines and rooms their own colour.
/// Slightly deeper than the icon itself so white text and symbols stay readable.
enum Palette {
    static let red = Color(red: 0.96, green: 0.15, blue: 0.16)     // roof top / chimney
    static let orange = Color(red: 1.00, green: 0.55, blue: 0.00)  // roof
    static let yellow = Color(red: 0.96, green: 0.72, blue: 0.00)  // roof left
    static let green = Color(red: 0.10, green: 0.75, blue: 0.25)   // wall left
    static let blue = Color.brand                                  // wall right
    static let purple = Color(red: 0.50, green: 0.30, blue: 0.98)  // roof right
    static let pink = Color(red: 0.93, green: 0.15, blue: 0.56)    // roof right

    /// Spread so neighbours never share a colour.
    static let all: [Color] = [orange, purple, green, blue, pink, yellow, red]

    static func color(at index: Int) -> Color { all[((index % all.count) + all.count) % all.count] }

    /// Same text → same colour, on every launch.
    static func color(for key: String) -> Color {
        color(at: key.unicodeScalars.reduce(7) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF })
    }

    /// A fitting colour for a routine, picked from its symbol.
    static func color(forSymbol symbol: String) -> Color {
        if symbol.contains("moon") { return purple }
        if symbol.contains("sun") { return yellow }
        if symbol.contains("tv") || symbol.contains("film") || symbol.contains("popcorn") { return pink }
        if symbol.contains("house") || symbol.contains("door") || symbol.contains("car") || symbol.contains("figure") { return blue }
        if symbol.contains("fork") || symbol.contains("cup") { return orange }
        return color(for: symbol)
    }
}

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }
}

/// Standard screen: large title, grouped background, scrolling cards.
struct Screen<Content: View>: View {
    let title: String
    var large = true
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                content()
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .background(Color.screenBackground)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(large ? .large : .inline)
    }
}

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = .brand
    var gradient: LinearGradient? = nil
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background {
                if let gradient {
                    gradient.opacity(configuration.isPressed ? 0.8 : 1)
                } else {
                    color.opacity(configuration.isPressed ? 0.8 : 1)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.brand)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.brand.opacity(configuration.isPressed ? 0.18 : 0.1))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Building blocks

struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Spacer()
            trailing()
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(title: String) {
        self.title = title
        self.trailing = { EmptyView() }
    }
}

struct IconBadge: View {
    let symbol: String
    var color: Color = .brand
    var size: CGFloat = 44
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A row with icon, title, subtitle, optional badge and chevron.
struct InfoRow: View {
    let symbol: String
    let title: String
    var subtitle: String? = nil
    var color: Color = .brand
    var badge: String? = nil
    var showsChevron = true

    var body: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: symbol, color: color, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(.primary)
                if let subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 8)
            if let badge {
                Text(badge).font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color(.tertiarySystemFill)).clipShape(Capsule())
                    .foregroundStyle(.secondary)
            }
            if showsChevron {
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Grid tile for quick commands and categories.
struct Tile: View {
    let symbol: String
    let title: String
    var color: Color = .brand

    var body: some View {
        VStack(spacing: 10) {
            IconBadge(symbol: symbol, color: color, size: 50)
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 108)
        .card()
        .accessibilityElement(children: .combine)
    }
}

let threeColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
let twoColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 2)

/// One voice command: tap to speak, heart to favorite.
struct CommandRow: View {
    let text: String
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService

    var body: some View {
        HStack(spacing: 12) {
            Text(text)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)

            Button {
                model.toggleFavorite(text)
            } label: {
                Image(systemName: model.isFavorite(text) ? "heart.fill" : "heart")
                    .font(.title3)
                    .foregroundStyle(.pink)
                    .frame(width: 40, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.isFavorite(text) ? "Remove from favorites" : "Add to favorites")

            Button {
                speech.speak(text, settings: model.settings)
            } label: {
                Image(systemName: "play.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Color.brand)
                    .frame(width: 40, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Speak \(text)")
        }
        .padding(.vertical, 6)
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .contentShape(Rectangle())
        .onTapGesture { speech.speak(text, settings: model.settings) }
    }
}

/// Card containing a list of commands separated by dividers.
struct CommandListCard: View {
    let commands: [String]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(commands.enumerated()), id: \.offset) { index, text in
                CommandRow(text: text)
                if index < commands.count - 1 { Divider().padding(.leading, 14) }
            }
        }
        .card()
    }
}

struct CommandListScreen: View {
    let title: String
    let commands: [String]
    var note: String? = nil
    var body: some View {
        Screen(title: title, large: false) {
            if let note {
                Label(note, systemImage: "sparkles")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            CommandListCard(commands: commands)
        }
    }
}

struct EmptyStateView: View {
    let symbol: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 40)).foregroundStyle(Color.brand)
                .accessibilityHidden(true)
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
        .card()
    }
}

/// Large "play" card for a routine.
struct RoutineCard: View {
    let routine: Routine
    var fullWidth = false
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService

    private var oneSentence: Bool {
        routine.oneSentence && model.settings.assistant.understandsOneSentence
    }

    var body: some View {
        Button {
            speech.run(routine, settings: model.settings)
        } label: {
            HStack(spacing: 12) {
                IconBadge(symbol: routine.symbol, color: Palette.color(forSymbol: routine.symbol), size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(routine.name).font(.headline).foregroundStyle(.primary).lineLimit(1)
                    Text(oneSentence ? "One sentence · \(routine.steps.count) requests" : "\(routine.steps.count) steps")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Image(systemName: "play.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Palette.color(forSymbol: routine.symbol), in: Circle())
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(maxWidth: fullWidth ? .infinity : 250, alignment: .leading)
            .card()
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { speech.run(routine, settings: model.settings, stepByStep: true) } label: {
                Label("Run step by step", systemImage: "list.number")
            }
        }
        .accessibilityLabel("Run routine \(routine.name)")
        .accessibilityAction(named: "Run step by step") {
            speech.run(routine, settings: model.settings, stepByStep: true)
        }
    }
}

/// Bar at the top while the phone is speaking, with Stop and a fallback for one-sentence routines.
struct SpeakingBar: View {
    @EnvironmentObject private var speech: SpeechService
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: speech.isListening ? "ear" : "waveform")
                .symbolEffect(.variableColor.iterative, options: .repeating)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                if let name = speech.routineName {
                    Text(speech.total > 1 ? "\(name) · step \(speech.step) of \(speech.total)" : name)
                        .font(.caption.bold())
                }
                Text(speech.isListening ? "Listening for the answer…" : (speech.currentText ?? "Speaking…"))
                    .font(.subheadline)
                    .lineLimit(1)
            }
            Spacer()
            Button("Stop") { speech.stop() }
                .font(.subheadline.bold())
                .buttonStyle(.bordered)
                .tint(.white)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.rainbowGradient)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// Shown after a one-sentence routine finishes: "Didn't work? Run step by step".
struct CombinedFallbackBar: View {
    let routine: Routine
    @EnvironmentObject private var speech: SpeechService
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            Text("Speaker didn't do everything?").font(.subheadline)
            Spacer()
            Button("Step by step") {
                speech.run(routine, settings: model.settings, stepByStep: true)
            }
            .font(.subheadline.bold())
            Button {
                speech.lastCombinedRoutine = nil
            } label: {
                Image(systemName: "xmark").font(.footnote.bold())
            }
            .accessibilityLabel("Dismiss")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.thinMaterial)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
