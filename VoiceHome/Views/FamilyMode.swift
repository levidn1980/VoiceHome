import SwiftUI

/// Family mode: a simple, locked screen of big buttons for parents, grandparents or kids.
/// Labels can be Vietnamese (or any language); the command is still spoken in the speaker's language.
struct FamilyRemoteView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService
    @State private var askPIN = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if model.familyButtons.isEmpty {
                        EmptyStateView(symbol: "square.grid.2x2", title: "Chưa có nút nào",
                                       message: "Mở khoá và chọn nút trong Cài đặt → Family mode.")
                    }
                    LazyVGrid(columns: twoColumns, spacing: 14) {
                        ForEach(Array(model.familyButtons.enumerated()), id: \.element.id) { index, button in
                            Button {
                                if let r = button.routine {
                                    speech.run(r, settings: model.settings)
                                } else if let p = button.phrase {
                                    speech.speak(p, settings: model.settings)
                                }
                            } label: {
                                VStack(spacing: 14) {
                                    Image(systemName: button.symbol)
                                        .font(.system(size: 44, weight: .semibold))
                                        .foregroundStyle(Palette.color(at: index))
                                        .accessibilityHidden(true)
                                    Text(button.label)
                                        .font(.title2.bold())
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.center)
                                        .minimumScaleFactor(0.7)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, minHeight: 170)
                                .background(Palette.color(at: index).opacity(0.10))
                                .card()
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if speech.isSpeaking {
                        Button { speech.stop() } label: {
                            Label("Dừng", systemImage: "stop.fill").font(.title2.bold())
                        }
                        .buttonStyle(PrimaryButtonStyle(color: .red))
                    }
                }
                .padding(16)
            }
            .background(Color.screenBackground)
            .navigationTitle("Nhà mình")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { askPIN = true } label: {
                        Image(systemName: "lock.fill")
                    }
                    .accessibilityLabel("Exit Family mode")
                }
            }
            .sheet(isPresented: $askPIN) { UnlockView() }
        }
        .tint(Color.brand)
    }
}

/// Asks for the PIN before leaving Family mode.
private struct UnlockView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var pin = ""
    @State private var wrong = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "lock.fill").font(.system(size: 44)).foregroundStyle(Color.brand)
                    .accessibilityHidden(true)
                Text(model.settings.familyPIN.isEmpty ? "Exit Family mode?" : "Enter PIN to exit")
                    .font(.title2.bold())
                if !model.settings.familyPIN.isEmpty {
                    SecureField("PIN", text: $pin)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .multilineTextAlignment(.center)
                        .font(.title)
                        .padding(12)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12))
                        .frame(maxWidth: 220)
                    if wrong {
                        Text("Wrong PIN").foregroundStyle(.red)
                    }
                }
                Button("Exit Family mode") {
                    if model.settings.familyPIN.isEmpty || pin == model.settings.familyPIN {
                        model.settings.familyMode = false
                        dismiss()
                    } else {
                        wrong = true
                        pin = ""
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .frame(maxWidth: 280)
                Spacer()
            }
            .padding(24)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium])
        .tint(Color.brand)
    }
}

/// Settings → Family mode: choose buttons, set a PIN, turn it on.
struct FamilyModeSettingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var newPIN = ""

    var body: some View {
        List {
            Section {
                Text("A locked screen with a few big buttons. Great for parents, grandparents and kids. Button labels can be in Vietnamese while the speaker still hears English.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach(model.familyButtons) { button in
                    HStack {
                        Image(systemName: button.symbol).foregroundStyle(Color.brand).frame(width: 26)
                        Text(button.label)
                        Spacer()
                        Text(button.routine == nil ? "Button" : "Routine").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .onDelete { model.settings.familyButtons.remove(atOffsets: $0) }
                .onMove { model.settings.familyButtons.move(fromOffsets: $0, toOffset: $1) }
            } header: {
                Text("Buttons shown (\(model.familyButtons.count) of 8)")
            } footer: {
                Text("Swipe to remove. Change labels in Routines or Quick buttons.")
            }

            let unused = model.allFamilyCandidates.filter { !model.settings.familyButtons.contains($0.id) }
            if !unused.isEmpty && model.settings.familyButtons.count < 8 {
                Section("Add a button") {
                    ForEach(unused) { c in
                        Button {
                            model.settings.familyButtons.append(c.id)
                        } label: {
                            Label(c.label, systemImage: c.symbol)
                        }
                    }
                }
            }

            Section {
                SecureField(model.settings.familyPIN.isEmpty ? "Choose a 4-digit PIN" : "New PIN (PIN is set)", text: $newPIN)
                    .keyboardType(.numberPad)
                Button("Save PIN") {
                    model.settings.familyPIN = String(newPIN.filter(\.isNumber).prefix(6))
                    newPIN = ""
                }
                .disabled(newPIN.filter(\.isNumber).count < 4)
                if !model.settings.familyPIN.isEmpty {
                    Button("Remove PIN", role: .destructive) { model.settings.familyPIN = "" }
                }
            } header: {
                Text("PIN to exit")
            } footer: {
                Text("Optional. Stops others from leaving Family mode by accident. Tip: also try iPhone Guided Access (Settings → Accessibility).")
            }

            Section {
                Button {
                    model.settings.familyMode = true
                } label: {
                    Label("Start Family mode", systemImage: "play.fill").bold()
                }
                .disabled(model.familyButtons.isEmpty)
            }
        }
        .navigationTitle("Family mode")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
    }
}
