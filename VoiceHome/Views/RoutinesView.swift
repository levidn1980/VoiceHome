import SwiftUI

/// Tab 2: routines — several commands with one tap.
struct RoutinesView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService
    @State private var editing: Routine?

    var body: some View {
        Screen(title: "Routines") {
            Text(model.settings.smartWait
                 ? "Each step waits until your speaker has finished answering."
                 : "Each step waits a few seconds so your speaker can answer. Turn on Smart wait in Settings to wait exactly as long as needed.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            if model.routines.isEmpty {
                EmptyStateView(symbol: "play.square.stack", title: "No routines yet",
                               message: "Create one to say several commands with one tap.")
            }

            ForEach(model.routines) { routine in
                VStack(alignment: .leading, spacing: 0) {
                    RoutineCard(routine: routine, fullWidth: true)
                    VStack(alignment: .leading, spacing: 6) {
                        if routine.oneSentence && model.settings.assistant.understandsOneSentence {
                            Label("“\(routine.combinedSentence)”", systemImage: "sparkles")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(Array(routine.steps.enumerated()), id: \.offset) { i, step in
                                Text("\(i + 1). \(step)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        HStack {
                            Button("Edit") { editing = routine }
                            Spacer()
                            if routine.steps.count > 1 {
                                Button("Run step by step") {
                                    speech.run(routine, settings: model.settings, stepByStep: true)
                                }
                            }
                        }
                        .font(.subheadline.bold())
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                }
                .card()
            }

            Button {
                editing = Routine(name: "", symbol: "sparkles", steps: [],
                                  oneSentence: model.settings.assistant.understandsOneSentence)
            } label: {
                Label("New routine", systemImage: "plus")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .sheet(item: $editing) { routine in
            RoutineEditorView(original: routine)
        }
    }
}

// MARK: - Editor

struct RoutineEditorView: View {
    let original: Routine
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService
    @Environment(\.dismiss) private var dismiss

    @State private var draft: Routine
    @State private var newStep = ""
    @State private var showPicker = false
    @State private var confirmDelete = false

    init(original: Routine) {
        self.original = original
        _draft = State(initialValue: original)
    }

    private var isNew: Bool { !model.routines.contains { $0.id == original.id } }
    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespaces).isEmpty && !draft.steps.isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Name") {
                    TextField("e.g. Good Night", text: $draft.name)
                    TextField("Family mode label, optional (e.g. Đi ngủ)", text: Binding(
                        get: { draft.familyLabel ?? "" },
                        set: { draft.familyLabel = $0.isEmpty ? nil : $0 }))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Array(CommandCatalog.routineSymbols.enumerated()), id: \.element) { index, symbol in
                                let tint = Palette.color(at: index)
                                Button { draft.symbol = symbol } label: {
                                    Image(systemName: symbol)
                                        .font(.title3)
                                        .frame(width: 44, height: 44)
                                        .background(draft.symbol == symbol ? tint : tint.opacity(0.14))
                                        .foregroundStyle(draft.symbol == symbol ? Color.white : tint)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(symbol.replacingOccurrences(of: ".", with: " "))
                                .accessibilityAddTraits(draft.symbol == symbol ? .isSelected : [])
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section {
                    ForEach(Array(draft.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .center, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Palette.color(at: index), in: Circle())
                            Text(step)
                        }
                    }
                    .onDelete { draft.steps.remove(atOffsets: $0) }
                    .onMove { draft.steps.move(fromOffsets: $0, toOffset: $1) }

                    HStack {
                        TextField("Add a step", text: $newStep)
                            .submitLabel(.done)
                            .onSubmit(addStep)
                        Button("Add", action: addStep)
                            .disabled(newStep.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    Button { showPicker = true } label: {
                        Label {
                            Text("Choose from ideas")
                        } icon: {
                            Image(systemName: "sparkles").foregroundStyle(Palette.purple)
                        }
                    }
                } header: {
                    Text("Steps, in order")
                } footer: {
                    Text("Swipe left to delete. Tap Edit to reorder.")
                }

                Section {
                    Toggle("Say as one sentence", isOn: $draft.oneSentence)
                        .tint(Palette.purple)
                    if draft.oneSentence && draft.steps.count > 1 {
                        Text("“\(draft.combinedSentence)”")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Gemini for Home")
                } footer: {
                    Text(model.settings.assistant.understandsOneSentence
                         ? "Gemini can do several things from one sentence. If it misses something, use “Run step by step”."
                         : "Used only when your assistant is set to Gemini for Home in Settings. Otherwise steps are said one by one.")
                }

                if !model.settings.smartWait {
                    Section("Wait between steps") {
                        Stepper(value: $draft.gap, in: 1...10, step: 0.5) {
                            Text("\(draft.gap, specifier: "%.1f") seconds")
                        }
                    }
                }

                Section {
                    Button {
                        speech.run(draft, settings: model.settings)
                    } label: {
                        Label {
                            Text("Test this routine")
                        } icon: {
                            Image(systemName: "play.circle.fill").foregroundStyle(Palette.orange)
                        }
                    }
                    .disabled(draft.steps.isEmpty)

                    if !isNew {
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Label("Delete routine", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "New routine" : "Edit routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(!canSave).bold()
                }
                ToolbarItem(placement: .bottomBar) { EditButton() }
            }
            .sheet(isPresented: $showPicker) {
                CommandPickerView { picked in draft.steps.append(picked) }
            }
            .confirmationDialog("Delete \(draft.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    model.routines.removeAll { $0.id == original.id }
                    model.settings.familyButtons.removeAll { $0 == "r:\(original.id.uuidString)" }
                    dismiss()
                }
            }
        }
        .tint(Color.brand)
    }

    private func addStep() {
        let t = newStep.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        draft.steps.append(t)
        newStep = ""
    }

    private func save() {
        draft.name = draft.name.trimmingCharacters(in: .whitespaces)
        if let i = model.routines.firstIndex(where: { $0.id == draft.id }) {
            model.routines[i] = draft
        } else {
            model.routines.append(draft)
        }
        dismiss()
    }
}

/// Pick any idea, room or custom command.
struct CommandPickerView: View {
    let onPick: (String) -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private struct PickerSection: Identifiable {
        let id: String
        let commands: [String]
    }

    private var sections: [PickerSection] {
        var all: [PickerSection] = []
        if !model.customCommands.isEmpty {
            all.append(PickerSection(id: "My commands", commands: model.customCommands.map(\.text)))
        }
        for room in model.rooms { all.append(PickerSection(id: room.name, commands: room.commands)) }
        for c in CommandCatalog.categories { all.append(PickerSection(id: c.title, commands: c.commands)) }
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return all }
        return all.compactMap { section in
            let hits = section.commands.filter { $0.lowercased().contains(q) }
            return hits.isEmpty ? nil : PickerSection(id: section.id, commands: hits)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(sections) { section in
                    Section(section.id) {
                        ForEach(section.commands, id: \.self) { cmd in
                            Button(cmd) { onPick(cmd); dismiss() }
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle("Choose a step")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .tint(Color.brand)
    }
}
