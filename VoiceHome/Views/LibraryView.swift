import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        Screen(title: "Favorites", large: false) {
            if model.favorites.isEmpty {
                EmptyStateView(symbol: "heart", title: "No favorites yet",
                               message: "Tap the heart next to any command to keep it here.")
            } else {
                CommandListCard(commands: model.favorites)
            }
        }
    }
}

struct CustomCommandsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var newText = ""

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("Type a new command", text: $newText)
                        .submitLabel(.done)
                        .onSubmit(add)
                    Button("Add", action: add).disabled(newText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Section(model.customCommands.isEmpty ? "No commands yet" : "Your commands") {
                ForEach(model.customCommands) { command in
                    CommandRow(text: command.text)
                        .listRowInsets(EdgeInsets())
                }
                .onDelete { model.customCommands.remove(atOffsets: $0) }
            }
        }
        .navigationTitle("My commands")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func add() {
        model.addCustom(newText)
        newText = ""
    }
}

struct CommandBuilderView: View {
    var body: some View {
        Screen(title: "Command builder", large: false) {
            VStack(spacing: 0) {
                ForEach(Array(CommandCatalog.templates.enumerated()), id: \.element.id) { index, template in
                    NavigationLink { TemplateEditorView(template: template) } label: {
                        InfoRow(symbol: template.symbol, title: template.title,
                                subtitle: template.pattern.replacingOccurrences(of: "{", with: "‹")
                                    .replacingOccurrences(of: "}", with: "›"))
                    }
                    .buttonStyle(.plain)
                    if index < CommandCatalog.templates.count - 1 { Divider().padding(.leading, 66) }
                }
            }
            .card()
        }
    }
}

struct TemplateEditorView: View {
    let template: CommandTemplate
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService
    @State private var values: [String: String] = [:]
    @State private var saved = false

    private var preview: String { template.filled(with: values) }

    var body: some View {
        Screen(title: template.title, large: false) {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(template.placeholders, id: \.self) { name in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(name.capitalized).font(.caption.bold()).foregroundStyle(.secondary)
                        TextField(name, text: Binding(
                            get: { values[name] ?? "" },
                            set: { values[name] = $0 }))
                            .padding(12)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        let picks = suggestions(for: name)
                        if !picks.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack {
                                    ForEach(picks, id: \.self) { p in
                                        Button(p) { values[name] = p }
                                            .buttonStyle(.bordered)
                                            .font(.footnote)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
            .card()

            VStack(alignment: .leading, spacing: 8) {
                Text("Preview").font(.caption.bold()).foregroundStyle(.secondary)
                Text("“\(preview)”").font(.title3.weight(.semibold))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .card()

            Button { speech.speak(preview, settings: model.settings) } label: {
                Label("Speak", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            Button {
                model.addCustom(preview)
                saved = true
            } label: {
                Label(saved ? "Saved to My commands" : "Save to My commands",
                      systemImage: saved ? "checkmark" : "plus")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .onChange(of: values) { saved = false }
    }

    /// Chips under a field: your rooms for {room}, your devices for {speaker}.
    private func suggestions(for placeholder: String) -> [String] {
        let p = placeholder.lowercased()
        if p.contains("room") { return model.rooms.map { $0.name.lowercased() } }
        if p.contains("speaker") || p.contains("device") {
            var seen = Set<String>()
            return model.rooms.flatMap { room in room.devices.map { "\(room.name.lowercased()) \($0)" } }
                .filter { seen.insert($0).inserted }
        }
        if p.contains("on or off") { return ["on", "off"] }
        return []
    }
}

// MARK: - History

struct HistoryView: View {
    @EnvironmentObject private var model: AppModel
    @State private var confirmClear = false

    var body: some View {
        Screen(title: "History", large: false) {
            if model.history.isEmpty {
                EmptyStateView(symbol: "clock.arrow.circlepath", title: "Nothing yet",
                               message: "What you say appears here, newest first.")
            } else {
                let items = Array(model.history.prefix(50))
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, entry in
                        HistoryRow(entry: entry)
                        if index < items.count - 1 { Divider().padding(.leading, 50) }
                    }
                }
                .card()
                Button("Clear history", role: .destructive) { confirmClear = true }
                    .buttonStyle(SecondaryButtonStyle())
            }
        }
        .confirmationDialog("Clear all history?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear", role: .destructive) { model.history = [] }
        }
    }
}

struct HistoryRow: View {
    let entry: HistoryEntry
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService

    var body: some View {
        Button {
            if let id = entry.routineID, let r = model.routine(id) {
                speech.run(r, settings: model.settings)
            } else {
                speech.speak(entry.text, settings: model.settings)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: entry.routineID == nil ? "text.bubble" : "play.square.stack")
                    .foregroundStyle(entry.routineID == nil ? Color.brand : Color.accentWarm)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.text).foregroundStyle(.primary).multilineTextAlignment(.leading)
                    Text(entry.date, format: .relative(presentation: .named))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "arrow.clockwise").foregroundStyle(Color.brand)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.routineID == nil ? "Say \(entry.text) again" : "Run routine \(entry.text) again")
    }
}
