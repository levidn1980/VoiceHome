import WidgetKit
import SwiftUI
import AppIntents
import ActivityKit

// Home Screen widget with buttons the user picks (routines or quick buttons),
// plus the Live Activity shown while a routine runs.
// Shared/ (models, entities, activity attributes) is compiled into this extension too.

private let brand = Color(red: 0.00, green: 0.50, blue: 1.00)
private let amber = Color(red: 1.00, green: 0.55, blue: 0.00)

// MARK: - Configurable buttons widget

struct ButtonsConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Choose Buttons"
    static var description = IntentDescription("Pick the routines and quick buttons this widget shows.")

    @Parameter(title: "Button 1") var button1: ButtonEntity?
    @Parameter(title: "Button 2") var button2: ButtonEntity?
    @Parameter(title: "Button 3") var button3: ButtonEntity?
    @Parameter(title: "Button 4") var button4: ButtonEntity?

    init() {}

    var chosenIDs: [String] { [button1, button2, button3, button4].compactMap { $0?.id } }
}

struct ButtonsEntry: TimelineEntry {
    let date: Date
    let buttons: [ButtonEntity]
}

struct ButtonsProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ButtonsEntry {
        ButtonsEntry(date: Date(), buttons: Array(ButtonEntity.all().prefix(8)))
    }

    func snapshot(for configuration: ButtonsConfigIntent, in context: Context) async -> ButtonsEntry {
        entry(configuration, family: context.family)
    }

    func timeline(for configuration: ButtonsConfigIntent, in context: Context) async -> Timeline<ButtonsEntry> {
        // The app reloads widgets whenever routines or buttons change.
        Timeline(entries: [entry(configuration, family: context.family)], policy: .never)
    }

    private func entry(_ config: ButtonsConfigIntent, family: WidgetFamily) -> ButtonsEntry {
        let all = ButtonEntity.all()
        // Look the chosen buttons up again so renamed routines show their new names.
        var buttons = config.chosenIDs.compactMap { id in all.first { $0.id == id } }
        let wanted = family == .systemLarge ? 8 : 4
        for b in all where buttons.count < wanted && !buttons.contains(where: { $0.id == b.id }) {
            buttons.append(b)
        }
        return ButtonsEntry(date: Date(), buttons: buttons)
    }
}

struct ButtonsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ButtonsEntry

    var body: some View {
        if entry.buttons.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "dot.radiowaves.left.and.right").font(.title2)
                Text("Open Home Helper to add buttons").font(.caption).multilineTextAlignment(.center)
            }
            .foregroundStyle(.white)
            .widgetURL(AppURL.home)
        } else if family == .systemSmall, let first = entry.buttons.first {
            VStack(alignment: .leading, spacing: 6) {
                header
                Spacer()
                Image(systemName: first.symbol).font(.title).foregroundStyle(first.isRoutine ? amber : .white)
                Text(first.title).font(.headline).foregroundStyle(.white).lineLimit(2)
                Text(first.isRoutine ? "Run routine" : "Tap to say").font(.caption2).foregroundStyle(.white.opacity(0.8))
            }
            .widgetURL(first.url)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                header
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(entry.buttons.prefix(family == .systemLarge ? 8 : 4), id: \.id) { button in
                        Link(destination: button.url) {
                            HStack(spacing: 6) {
                                Image(systemName: button.symbol).font(.subheadline)
                                    .foregroundStyle(button.isRoutine ? amber : brand)
                                Text(button.title).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                                    .foregroundStyle(.primary)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, minHeight: family == .systemLarge ? 54 : 42)
                            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .accessibilityLabel(button.isRoutine ? "Run routine \(button.title)" : "Say \(button.title)")
                    }
                }
                if family == .systemLarge { Spacer(minLength: 0) }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "dot.radiowaves.left.and.right")
            Text("Home Helper").font(.caption.bold())
            Spacer()
        }
        .foregroundStyle(.white)
    }
}

struct ButtonsWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "VoiceHomeButtons", intent: ButtonsConfigIntent.self, provider: ButtonsProvider()) { entry in
            ButtonsWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [brand, Color(red: 0.50, green: 0.30, blue: 0.98)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        }
        .configurationDisplayName("Home Helper Buttons")
        .description("Run routines and say commands to your smart speaker. Touch and hold to choose buttons.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Live Activity

struct RoutineLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RoutineActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: context.attributes.symbol)
                    .font(.title2)
                    .foregroundStyle(amber)
                    .frame(width: 44, height: 44)
                    .background(amber.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(context.attributes.routineName) · \(context.state.step) of \(context.state.total)")
                        .font(.headline)
                    Text(context.state.listening ? "Listening for the answer…" : context.state.text)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    ProgressView(value: Double(context.state.step), total: Double(max(context.state.total, 1)))
                        .tint(brand)
                }
                Button(intent: StopSpeakingIntent()) {
                    Image(systemName: "stop.fill")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .accessibilityLabel("Stop routine")
            }
            .padding(14)
            .activityBackgroundTint(Color(.systemBackground).opacity(0.85))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.attributes.symbol).font(.title2).foregroundStyle(amber)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.step)/\(context.state.total)").font(.headline).monospacedDigit()
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.routineName).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(context.state.listening ? "Listening…" : context.state.text)
                            .font(.subheadline).lineLimit(1)
                        Spacer()
                        Button(intent: StopSpeakingIntent()) {
                            Label("Stop", systemImage: "stop.fill")
                        }
                        .tint(.red)
                    }
                }
            } compactLeading: {
                Image(systemName: context.attributes.symbol).foregroundStyle(amber)
            } compactTrailing: {
                Text("\(context.state.step)/\(context.state.total)").monospacedDigit()
            } minimal: {
                Image(systemName: "waveform").foregroundStyle(amber)
            }
        }
    }
}

@main
struct VoiceHomeWidgetBundle: WidgetBundle {
    var body: some Widget {
        ButtonsWidget()
        RoutineLiveActivity()
    }
}
