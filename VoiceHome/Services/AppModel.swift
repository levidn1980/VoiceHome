import SwiftUI
import WidgetKit
import AppIntents

/// App state, saved to UserDefaults as JSON.
/// Routines and quick commands are also copied to the App Group for the widget and Siri.
@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var favorites: [String] { didSet { Self.save(favorites, key: Keys.favorites) } }
    @Published var customCommands: [CustomCommand] { didSet { Self.save(customCommands, key: Keys.custom) } }
    @Published var quickCommands: [QuickCommand] { didSet { Self.save(quickCommands, key: Keys.quick); syncShared() } }
    @Published var routines: [Routine] { didSet { Self.save(routines, key: Keys.routines); syncShared() } }
    @Published var rooms: [Room] { didSet { Self.save(rooms, key: Keys.rooms) } }
    @Published var history: [HistoryEntry] { didSet { Self.save(history, key: Keys.history) } }
    @Published var settings: AppSettings { didSet { Self.save(settings, key: Keys.settings) } }

    private enum Keys {
        static let favorites = "favorites"
        static let custom = "customCommands"
        static let quick = "quickCommands.v3"
        static let routines = "routines"
        static let rooms = "rooms"
        static let history = "history"
        static let settings = "settings"
    }

    private init() {
        favorites = Self.load(Keys.favorites) ?? []
        customCommands = Self.load(Keys.custom) ?? []
        quickCommands = Self.load(Keys.quick) ?? CommandCatalog.defaultQuickCommands
        routines = Self.load(Keys.routines) ?? CommandCatalog.defaultRoutines
        rooms = Self.load(Keys.rooms) ?? CommandCatalog.defaultRooms
        history = Self.load(Keys.history) ?? []
        settings = Self.load(Keys.settings) ?? AppSettings()

        // Launch argument "-skipOnboarding YES" (used for automatic screenshots).
        if UserDefaults.standard.bool(forKey: "skipOnboarding") {
            settings.onboardingDone = true
        }
        // Default routines and buttons get new IDs each time they are created, so save them once.
        // Otherwise Family mode, the widget and Siri lose track of them after the next launch.
        Self.save(quickCommands, key: Keys.quick)
        Self.save(routines, key: Keys.routines)

        // Drop Family mode buttons whose routine or command no longer exists.
        let validIDs = Set(allFamilyCandidates.map(\.id))
        let kept = settings.familyButtons.filter { validIDs.contains($0) }
        if kept.isEmpty {
            settings.familyButtons = Array((routines.prefix(2).map { "r:\($0.id.uuidString)" }
                + quickCommands.prefix(4).map { "q:\($0.id.uuidString)" }))
        } else if kept.count != settings.familyButtons.count {
            settings.familyButtons = kept
        }
        Self.save(settings, key: Keys.settings)
        syncShared()
    }

    // MARK: Favorites & custom commands

    func isFavorite(_ text: String) -> Bool { favorites.contains(text) }

    func toggleFavorite(_ text: String) {
        if let i = favorites.firstIndex(of: text) { favorites.remove(at: i) } else { favorites.append(text) }
    }

    func addCustom(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !customCommands.contains(where: { $0.text == t }) else { return }
        customCommands.insert(CustomCommand(text: t), at: 0)
    }

    // MARK: History & suggestions

    func record(_ text: String, routineID: UUID? = nil) {
        history.insert(HistoryEntry(text: text, date: Date(), routineID: routineID), at: 0)
        if history.count > 100 { history.removeLast(history.count - 100) }
    }

    /// Latest distinct entries, newest first.
    var recent: [HistoryEntry] {
        var seen = Set<String>()
        return Array(history.filter { seen.insert($0.text).inserted }.prefix(5))
    }

    /// Single commands used at least twice, most used first.
    var mostUsed: [String] {
        let counts = Dictionary(grouping: history.filter { $0.routineID == nil }, by: \.text).mapValues(\.count)
        return counts.filter { $0.value >= 2 }
            .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .prefix(3).map(\.key)
    }

    func routine(_ id: UUID) -> Routine? { routines.first { $0.id == id } }

    // MARK: Family mode

    /// Everything that can be a Family mode button.
    var allFamilyCandidates: [FamilyButton] {
        routines.map { FamilyButton(id: "r:\($0.id.uuidString)", label: $0.familyLabel ?? $0.name,
                                    symbol: $0.symbol, routine: $0, phrase: nil) }
        + quickCommands.map { FamilyButton(id: "q:\($0.id.uuidString)", label: $0.familyLabel ?? $0.title,
                                           symbol: $0.symbol, routine: nil, phrase: $0.phrase) }
    }

    var familyButtons: [FamilyButton] {
        let all = Dictionary(uniqueKeysWithValues: allFamilyCandidates.map { ($0.id, $0) })
        return settings.familyButtons.compactMap { all[$0] }
    }

    // MARK: Reset

    func resetAll() {
        favorites = []
        customCommands = []
        quickCommands = CommandCatalog.defaultQuickCommands
        routines = CommandCatalog.defaultRoutines
        rooms = CommandCatalog.defaultRooms
        history = []
        var fresh = AppSettings()
        fresh.onboardingDone = true
        fresh.familyButtons = Array(routines.prefix(2).map { "r:\($0.id.uuidString)" }
            + quickCommands.prefix(4).map { "q:\($0.id.uuidString)" })
        settings = fresh
    }

    // MARK: Sharing with the widget and Siri

    private func syncShared() {
        SharedSnapshot(routines: routines, quick: quickCommands).save()
        WidgetCenter.shared.reloadAllTimelines()
        VoiceHomeShortcuts.updateAppShortcutParameters()
    }

    // MARK: Persistence

    private static func load<T: Decodable>(_ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private static func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
