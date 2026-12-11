import AppIntents
import Foundation

// Things Siri, Shortcuts and the widget can pick: routines and quick commands.

struct RoutineEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Routine"
    static var defaultQuery = RoutineQuery()

    var id: String
    var name: String
    var symbol: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: symbol))
    }

    init(_ routine: Routine) {
        id = routine.id.uuidString
        name = routine.name
        symbol = routine.symbol
    }
}

struct RoutineQuery: EntityQuery, EntityStringQuery {
    private var all: [RoutineEntity] {
        (SharedSnapshot.load()?.routines ?? []).map(RoutineEntity.init)
    }

    func entities(for identifiers: [String]) async throws -> [RoutineEntity] {
        all.filter { identifiers.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [RoutineEntity] {
        all.filter { $0.name.localizedCaseInsensitiveContains(string) }
    }

    func suggestedEntities() async throws -> [RoutineEntity] { all }
}

/// One widget button: either a routine or a quick command.
struct ButtonEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Button"
    static var defaultQuery = ButtonQuery()

    /// "r:<uuid>" for a routine, "q:<uuid>" for a quick command.
    var id: String
    var title: String
    var symbol: String
    var url: URL
    var isRoutine: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)",
                              subtitle: "\(isRoutine ? "Routine" : "Quick command")",
                              image: .init(systemName: symbol))
    }

    static func all() -> [ButtonEntity] {
        let snap = SharedSnapshot.load()
        let routines = (snap?.routines ?? []).map {
            ButtonEntity(id: "r:\($0.id.uuidString)", title: $0.name, symbol: $0.symbol,
                         url: AppURL.routine($0.id), isRoutine: true)
        }
        let quick = (snap?.quick ?? []).map {
            ButtonEntity(id: "q:\($0.id.uuidString)", title: $0.title, symbol: $0.symbol,
                         url: AppURL.speak($0.phrase), isRoutine: false)
        }
        return routines + quick
    }
}

struct ButtonQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ButtonEntity] {
        ButtonEntity.all().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [ButtonEntity] { ButtonEntity.all() }

    func defaultResult() async -> ButtonEntity? { ButtonEntity.all().first }
}
