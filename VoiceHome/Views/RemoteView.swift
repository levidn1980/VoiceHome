import SwiftUI

/// Tab 1: the remote. Type anything, run routines, tap quick buttons, find ideas.
struct RemoteView: View {
    @Binding var selectedTab: Int
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService

    @State private var typed = ""
    @State private var showEditQuick = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        Screen(title: "Remote") {
            sayCard

            NavigationLink { SetupGuidesView() } label: {
                HStack(spacing: 14) {
                    IconBadge(symbol: "shippingbox.fill", color: Palette.orange, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("New device?").font(.headline).foregroundStyle(.primary)
                        Text("Pick your device and follow simple picture steps")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                }
                .padding(14)
                .card()
            }
            .buttonStyle(.plain)

            if !model.routines.isEmpty {
                SectionHeader(title: "Routines") {
                    Button("All") { selectedTab = 1 }.font(.subheadline.bold())
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(model.routines) { RoutineCard(routine: $0) }
                    }
                    .padding(.vertical, 2)
                }
            }

            SectionHeader(title: "Quick buttons") {
                Button { showEditQuick = true } label: {
                    Image(systemName: "slider.horizontal.3").font(.title3)
                }
                .accessibilityLabel("Edit quick buttons")
            }
            LazyVGrid(columns: model.settings.largeText ? twoColumns : threeColumns, spacing: 10) {
                ForEach(Array(model.quickCommands.enumerated()), id: \.element.id) { index, quick in
                    Button {
                        speech.speak(quick.phrase, settings: model.settings)
                    } label: {
                        Tile(symbol: quick.symbol, title: quick.title, color: Palette.color(at: index))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Says: \(quick.phrase)")
                }
            }

            if !model.recent.isEmpty {
                SectionHeader(title: "Recent") {
                    NavigationLink { HistoryView() } label: { Text("History").font(.subheadline.bold()) }
                }
                VStack(spacing: 0) {
                    let items = Array(model.recent.prefix(3))
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, entry in
                        HistoryRow(entry: entry)
                        if index < items.count - 1 { Divider().padding(.leading, 50) }
                    }
                }
                .card()
            }

            if !model.mostUsed.isEmpty {
                SectionHeader(title: "You use these often")
                CommandListCard(commands: model.mostUsed)
            }

            SectionHeader(title: "Ideas")
            VStack(spacing: 0) {
                NavigationLink { FavoritesView() } label: {
                    InfoRow(symbol: "heart.fill", title: "Favorites", color: .pink,
                            badge: model.favorites.isEmpty ? nil : "\(model.favorites.count)")
                }
                Divider().padding(.leading, 66)
                NavigationLink { CustomCommandsView() } label: {
                    InfoRow(symbol: "text.bubble.fill", title: "My commands",
                            badge: model.customCommands.isEmpty ? nil : "\(model.customCommands.count)")
                }
                Divider().padding(.leading, 66)
                NavigationLink { CommandBuilderView() } label: {
                    InfoRow(symbol: "wand.and.stars", title: "Command builder", subtitle: "Fill in the blanks")
                }
            }
            .buttonStyle(.plain)
            .card()

            LazyVGrid(columns: threeColumns, spacing: 10) {
                ForEach(CommandCatalog.categories) { category in
                    NavigationLink {
                        CommandListScreen(
                            title: category.title,
                            commands: category.commands,
                            note: category.needsGemini
                                ? (model.settings.assistant == .gemini
                                   ? "Your speaker uses Gemini, so these work."
                                   : "These need Gemini for Home. Change your assistant in Settings if you have it.")
                                : nil)
                    } label: {
                        Tile(symbol: category.symbol, title: category.title, color: category.color)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .sheet(isPresented: $showEditQuick) { EditQuickCommandsView() }
    }

    private var sayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(model.settings.assistant == .gemini ? "Say it your way" : "Say anything")
                .font(.title3.bold())
            HStack(spacing: 10) {
                TextField(placeholder, text: $typed)
                    .focused($fieldFocused)
                    .submitLabel(.send)
                    .onSubmit(sayTyped)
                    .padding(12)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Button(action: sayTyped) {
                    Image(systemName: "play.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .background(Color.rainbowGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .accessibilityLabel("Speak")
                .disabled(typed.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Text("Your iPhone says “\(model.settings.wakeWord.isEmpty ? "" : model.settings.wakeWord + ", ")…” out loud for the speaker nearby.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .padding(.top, 4)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.rainbowGradient).frame(height: 5)   // the icon's rainbow roof
        }
        .card()
    }

    private var placeholder: String {
        model.settings.assistant == .gemini
            ? "Dim the lights and play some jazz"
            : "Turn on the living room lights"
    }

    private func sayTyped() {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        fieldFocused = false
        speech.speak(text, settings: model.settings)
    }
}

struct EditQuickCommandsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var newTitle = ""
    @State private var newPhrase = ""
    @State private var newFamily = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Button name (e.g. Movie)", text: $newTitle)
                    TextField("What to say (e.g. Dim the lights)", text: $newPhrase)
                    TextField("Family mode label, optional (e.g. Xem phim)", text: $newFamily)
                    Button("Add button") {
                        let title = newTitle.trimmingCharacters(in: .whitespaces)
                        let phrase = newPhrase.trimmingCharacters(in: .whitespaces)
                        guard !title.isEmpty, !phrase.isEmpty else { return }
                        let family = newFamily.trimmingCharacters(in: .whitespaces)
                        model.quickCommands.append(QuickCommand(title: title, phrase: phrase, symbol: "text.bubble",
                                                                familyLabel: family.isEmpty ? nil : family))
                        newTitle = ""; newPhrase = ""; newFamily = ""
                    }
                    .disabled(newTitle.isEmpty || newPhrase.isEmpty)
                } header: {
                    Text("New quick button")
                }

                Section {
                    ForEach($model.quickCommands) { $q in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: q.symbol).foregroundStyle(Color.brand).frame(width: 24)
                                TextField("Name", text: $q.title).font(.headline)
                            }
                            TextField("What to say", text: $q.phrase)
                                .font(.subheadline)
                            TextField("Family mode label", text: Binding(
                                get: { $q.wrappedValue.familyLabel ?? "" },
                                set: { $q.wrappedValue.familyLabel = $0.isEmpty ? nil : $0 }))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { model.quickCommands.remove(atOffsets: $0) }
                    .onMove { model.quickCommands.move(fromOffsets: $0, toOffset: $1) }
                } header: {
                    Text("Your quick buttons")
                } footer: {
                    Text("Tap Edit to reorder or delete.")
                }

                Section {
                    Button("Restore default buttons", role: .destructive) {
                        model.quickCommands = CommandCatalog.defaultQuickCommands
                    }
                }
            }
            .navigationTitle("Quick buttons")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() }
            }
        }
        .tint(Color.brand)
    }
}
