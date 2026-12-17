import Foundation

public enum StudyLevel: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case foundation
    case intermediate
    case advanced
    case mastery
    case world

    public var id: String { rawValue }

    public var labelPt: String {
        switch self {
        case .foundation: return "Base"
        case .intermediate: return "Intermediário"
        case .advanced: return "Avançado"
        case .mastery: return "Mestre"
        case .world: return "Mundo & Estúdio"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .foundation: return "leaf.fill"
        case .intermediate: return "waveform.path"
        case .advanced: return "sparkles"
        case .mastery: return "crown.fill"
        case .world: return "globe.americas.fill"
        }
    }
}

public struct RepertoireRef: Identifiable, Hashable, Codable, Sendable {
    public let piece: String
    public let artist: String
    public let listenFor: String

    public var id: String { "\(piece)|\(artist)" }

    public init(piece: String, artist: String, listenFor: String) {
        self.piece = piece
        self.artist = artist
        self.listenFor = listenFor
    }
}

public struct StudyDossier: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let number: Int
    public let moduleId: String
    public let moduleTitle: String
    public let level: StudyLevel
    public let duration: String
    public let title: String
    public let subtitle: String
    public let task: String
    public let earTip: String
    public let audioAction: String
    public let suggestDrone: Bool
    public let suggestIqa: Bool
    public let suggestLivePitch: Bool
    public let tags: [String]
    public let structure: String
    public let temperament: String
    public let pitfall: String
    public let repertoire: [RepertoireRef]
    public let entityMode: String
    public let entityId: String
    public let maqamId: String
    public let rootQ: Int
    public let iqaId: String
    public let bpm: Int
    public let oudTuningId: String
    public let portal: String

    public var chapter: String { moduleTitle }

    public var entityModeLabel: String {
        switch entityMode.lowercased() {
        case "jins": return "Jins"
        case "scale": return "Escala"
        case "chord": return "Acorde"
        case "cadence": return "Cadência"
        default: return "Maqam"
        }
    }
}

public struct StudyModule: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let order: Int
    public let level: StudyLevel
    public let title: String
    public let lessons: [StudyDossier]
}

public enum StudyDossierLibrary {
    public static let modules: [StudyModule] = {
        guard let data = StudyCurriculumData.curriculumJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([StudyModule].self, from: data),
              !decoded.isEmpty else {
            return []
        }
        return decoded
    }()

    public static let all: [StudyDossier] = modules.flatMap(\.lessons)

    public static var chapters: [String] {
        ["Todos"] + StudyLevel.allCases.map(\.labelPt)
    }

    public static func lesson(id: String) -> StudyDossier? {
        all.first { $0.id == id }
    }

    public static func nextLesson(after id: String) -> StudyDossier? {
        guard let idx = all.firstIndex(where: { $0.id == id }), idx + 1 < all.count else {
            return nil
        }
        return all[idx + 1]
    }
}
