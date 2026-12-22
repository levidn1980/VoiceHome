import SwiftUI

/// Tab 3: your rooms. Each room's devices become ready-made commands.
struct RoomsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showEditor = false

    var body: some View {
        Screen(title: "Rooms") {
            Text("Add your rooms and devices once. Commands then use the names your speaker knows.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            if model.rooms.isEmpty {
                EmptyStateView(symbol: "square.split.bottomrightquarter", title: "No rooms yet",
                               message: "Tap Edit rooms to add your first room.")
            }

            ForEach(model.rooms) { room in
                RoomCard(room: room)
            }

            Button { showEditor = true } label: {
                Label("Edit rooms", systemImage: "pencil")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showEditor = true }
            }
        }
        .sheet(isPresented: $showEditor) { RoomsEditorView() }
    }
}

private struct RoomCard: View {
    let room: Room
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack(spacing: 14) {
                    IconBadge(symbol: "door.left.hand.closed", color: Palette.color(for: room.name), size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(room.name).font(.headline).foregroundStyle(.primary)
                        Text(room.devices.isEmpty ? "No devices" : room.devices.joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(room.name), \(room.commands.count) commands")
            .accessibilityHint(expanded ? "Hides commands" : "Shows commands")

            if expanded {
                Divider()
                ForEach(Array(room.commands.enumerated()), id: \.offset) { index, text in
                    CommandRow(text: text)
                    if index < room.commands.count - 1 { Divider().padding(.leading, 14) }
                }
            }
        }
        .card()
    }
}

struct RoomsEditorView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var newRoom = ""
    @State private var newDevice: [UUID: String] = [:]

    var body: some View {
        NavigationStack {
            List {
                Section("Add a room") {
                    HStack {
                        TextField("e.g. Bedroom", text: $newRoom)
                            .submitLabel(.done)
                            .onSubmit(addRoom)
                        Button("Add", action: addRoom)
                            .disabled(newRoom.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                ForEach($model.rooms) { $room in
                    Section {
                        TextField("Room name", text: $room.name)
                            .font(.headline)
                        ForEach($room.wrappedValue.devices, id: \.self) { device in
                            Label(device, systemImage: "powerplug")
                        }
                        .onDelete { $room.wrappedValue.devices.remove(atOffsets: $0) }

                        HStack {
                            TextField("Add a device", text: Binding(
                                get: { newDevice[$room.wrappedValue.id] ?? "" },
                                set: { newDevice[$room.wrappedValue.id] = $0 }))
                            Button("Add") { addDevice(to: $room) }
                                .disabled((newDevice[$room.wrappedValue.id] ?? "").trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(CommandCatalog.deviceSuggestions.filter { !$room.wrappedValue.devices.contains($0) }, id: \.self) { s in
                                    Button(s) { $room.wrappedValue.devices.append(s) }
                                        .buttonStyle(.bordered)
                                        .font(.footnote)
                                }
                            }
                        }
                        Button(role: .destructive) {
                            let id = $room.wrappedValue.id
                            model.rooms.removeAll { $0.id == id }
                        } label: {
                            Label("Delete room", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("Edit rooms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() } }
        }
        .tint(Color.brand)
    }

    private func addRoom() {
        let name = newRoom.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        model.rooms.append(Room(name: name, devices: ["lights"]))
        newRoom = ""
    }

    private func addDevice(to room: Binding<Room>) {
        let id = room.wrappedValue.id
        let d = (newDevice[id] ?? "").trimmingCharacters(in: .whitespaces)
        guard !d.isEmpty, !room.wrappedValue.devices.contains(d) else { return }
        room.wrappedValue.devices.append(d)
        newDevice[id] = ""
    }
}
