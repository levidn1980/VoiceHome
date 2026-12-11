import Foundation

// Code in this folder is compiled into BOTH the app and the widget extension.

/// App Group shared by the app and the widget. Must match the entitlements files.
/// Must be registered on developer.apple.com and enabled for both App IDs (see CODEMAGIC.md).
enum AppGroup {
    static let id = "group.com.levidn1980.voicehome"
    static var defaults: UserDefaults { UserDefaults(suiteName: id) ?? .standard }
}

struct QuickCommand: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var phrase: String
    var symbol: String
    /// Optional label for Family mode, e.g. "Bật đèn". The phrase is still spoken in English.
    var familyLabel: String?
}

/// Several commands spoken one after another with one tap.
struct Routine: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var steps: [String]
    /// Seconds to wait after each command (used when Smart wait is off).
    var gap: Double = 3
    /// Gemini for Home understands several requests in one sentence.
    var oneSentence: Bool = false
    var familyLabel: String?

    init(id: UUID = UUID(), name: String, symbol: String, steps: [String], gap: Double = 3,
         oneSentence: Bool = false, familyLabel: String? = nil) {
        self.id = id; self.name = name; self.symbol = symbol; self.steps = steps
        self.gap = gap; self.oneSentence = oneSentence; self.familyLabel = familyLabel
    }

    // Field-by-field decoding so older saved routines keep working.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Routine"
        symbol = try c.decodeIfPresent(String.self, forKey: .symbol) ?? "sparkles"
        steps = try c.decodeIfPresent([String].self, forKey: .steps) ?? []
        gap = try c.decodeIfPresent(Double.self, forKey: .gap) ?? 3
        oneSentence = try c.decodeIfPresent(Bool.self, forKey: .oneSentence) ?? false
        familyLabel = try c.decodeIfPresent(String.self, forKey: .familyLabel)
    }

    /// "Turn off the lights, set an alarm for 6 AM and play relaxing music"
    var combinedSentence: String {
        let parts = steps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".?!")) }
        guard let first = parts.first else { return "" }
        let rest = parts.dropFirst().map { part -> String in
            // Lower-case the first letter unless it looks like a name ("I", "TV").
            guard let f = part.first, part.count > 1,
                  !(part.dropFirst().first?.isUppercase ?? false), f != "I" else { return part }
            return f.lowercased() + part.dropFirst()
        }
        switch rest.count {
        case 0: return first
        case 1: return "\(first) and \(rest[0])"
        default: return ([first] + rest.dropLast()).joined(separator: ", ") + " and " + rest.last!
        }
    }
}

/// Snapshot the app writes for the widget and Siri (they can't read the app's own storage).
struct SharedSnapshot: Codable {
    var routines: [Routine]
    var quick: [QuickCommand]

    private static let key = "sharedSnapshot"

    static func load() -> SharedSnapshot? {
        guard let data = AppGroup.defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(SharedSnapshot.self, from: data)
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            AppGroup.defaults.set(data, forKey: Self.key)
        }
    }
}

/// Links the widget and Live Activity use to talk to the app.
enum AppURL {
    static func speak(_ text: String) -> URL { make("speak", ["text": text]) }
    static func routine(_ id: UUID) -> URL { make("routine", ["id": id.uuidString]) }
    static let home = URL(string: "voicehome://home")!

    private static func make(_ host: String, _ query: [String: String]) -> URL {
        var c = URLComponents()
        c.scheme = "voicehome"
        c.host = host
        c.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        return c.url ?? home
    }
}
