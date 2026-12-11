import SwiftUI

// QuickCommand and Routine live in Shared/SharedModels.swift (also used by the widget).

// MARK: - Command library

struct CommandCategory: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    let color: Color
    let commands: [String]
    /// Long, conversational requests that need Gemini for Home.
    var needsGemini = false
}

struct CustomCommand: Identifiable, Codable, Hashable {
    var id = UUID()
    var text: String
}

struct CommandTemplate: Identifiable, Hashable {
    let id: String
    let title: String
    let pattern: String   // e.g. "Set a timer for {minutes} minutes"
    let symbol: String

    /// Placeholder names in the order they appear, e.g. ["minutes"].
    var placeholders: [String] {
        var result: [String] = []
        var current: String?
        for ch in pattern {
            if ch == "{" {
                current = ""
            } else if ch == "}" {
                if let name = current, !name.isEmpty, !result.contains(name) { result.append(name) }
                current = nil
            } else if current != nil {
                current?.append(ch)
            }
        }
        return result
    }

    func filled(with values: [String: String]) -> String {
        var text = pattern
        for name in placeholders {
            let value = (values[name] ?? "").trimmingCharacters(in: .whitespaces)
            text = text.replacingOccurrences(of: "{\(name)}", with: value.isEmpty ? name : value)
        }
        return text
    }
}

// MARK: - Settings

enum AssistantKind: String, Codable, CaseIterable, Identifiable {
    case googleAssistant, gemini, alexa, other
    var id: String { rawValue }

    var title: String {
        switch self {
        case .googleAssistant: return "Google Assistant"
        case .gemini: return "Gemini for Home"
        case .alexa: return "Alexa"
        case .other: return "Other speaker"
        }
    }

    var hint: String {
        switch self {
        case .googleAssistant: return "Short, clear commands. One request at a time."
        case .gemini: return "Speak naturally. Several requests can go in one sentence."
        case .alexa: return "Amazon Echo speakers."
        case .other: return "Set your own wake word below."
        }
    }

    var defaultWakeWord: String {
        switch self {
        case .googleAssistant, .gemini: return "Hey Google"
        case .alexa: return "Alexa"
        case .other: return ""
        }
    }

    var understandsOneSentence: Bool { self == .gemini }
}

struct AppSettings: Codable, Equatable {
    var assistant: AssistantKind = .googleAssistant
    /// Spoken before each command so a nearby smart speaker starts listening.
    var wakeWord: String = "Hey Google"
    var voiceLanguage: String = "en-US"
    /// Specific iOS voice (Voice Lab). nil = system default for the language.
    var voiceIdentifier: String?
    /// AVSpeechUtterance rate (0...1, default 0.5).
    var rate: Double = 0.5
    var pitch: Double = 1.0
    var volume: Double = 1.0
    /// Pause after the wake word, in seconds.
    var wakePause: Double = 0.8
    /// Listen with the microphone for the speaker's answer before the next routine step.
    var smartWait: Bool = false
    /// Larger text everywhere.
    var largeText: Bool = false
    var onboardingDone: Bool = false

    // Family mode: a locked screen of big buttons with Vietnamese labels.
    var familyMode: Bool = false
    var familyPIN: String = ""
    /// IDs ("r:<uuid>" or "q:<uuid>") shown in Family mode, in order.
    var familyButtons: [String] = []

    init() {}

    // Decode field by field so adding settings later never wipes saved ones.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppSettings()
        assistant = try c.decodeIfPresent(AssistantKind.self, forKey: .assistant) ?? d.assistant
        wakeWord = try c.decodeIfPresent(String.self, forKey: .wakeWord) ?? d.wakeWord
        voiceLanguage = try c.decodeIfPresent(String.self, forKey: .voiceLanguage) ?? d.voiceLanguage
        voiceIdentifier = try c.decodeIfPresent(String.self, forKey: .voiceIdentifier)
        rate = try c.decodeIfPresent(Double.self, forKey: .rate) ?? d.rate
        pitch = try c.decodeIfPresent(Double.self, forKey: .pitch) ?? d.pitch
        volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? d.volume
        wakePause = try c.decodeIfPresent(Double.self, forKey: .wakePause) ?? d.wakePause
        smartWait = try c.decodeIfPresent(Bool.self, forKey: .smartWait) ?? d.smartWait
        largeText = try c.decodeIfPresent(Bool.self, forKey: .largeText) ?? d.largeText
        onboardingDone = try c.decodeIfPresent(Bool.self, forKey: .onboardingDone) ?? d.onboardingDone
        familyMode = try c.decodeIfPresent(Bool.self, forKey: .familyMode) ?? d.familyMode
        familyPIN = try c.decodeIfPresent(String.self, forKey: .familyPIN) ?? d.familyPIN
        familyButtons = try c.decodeIfPresent([String].self, forKey: .familyButtons) ?? d.familyButtons
    }
}

// MARK: - Rooms & history

struct Room: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var devices: [String]

    /// Ready-made, natural commands for this room.
    var commands: [String] {
        let r = name.lowercased()
        var list: [String] = []
        for device in devices {
            let d = device.lowercased()
            list.append("Turn on the \(r) \(d)")
            list.append("Turn off the \(r) \(d)")
            if d.contains("light") || d.contains("lamp") {
                list.append("Dim the \(r) \(d) to 30 percent")
                list.append("Make the \(r) \(d) warm white")
            }
            if d.contains("tv") || d.contains("speaker") {
                list.append("Play some music on the \(r) \(d)")
                list.append("Turn up the volume on the \(r) \(d)")
            }
            if d.contains("fan") || d.contains("air") || d.contains("ac") {
                list.append("Set the \(r) \(d) to low")
            }
            if d.contains("blind") || d.contains("curtain") {
                list.append("Open the \(r) \(d) halfway")
            }
        }
        list.append("Turn off everything in the \(r)")
        return list
    }
}

struct HistoryEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var text: String
    var date: Date
    /// Set when the entry is a routine run rather than a single command.
    var routineID: UUID?
}

/// A button in Family mode, resolved from settings.familyButtons.
struct FamilyButton: Identifiable {
    let id: String
    let label: String
    let symbol: String
    let routine: Routine?
    let phrase: String?
}
