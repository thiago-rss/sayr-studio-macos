import Foundation

// MARK: - Frente 3: Portable .sayrpack Bundle Codec (Web <-> macOS Sync)

public struct SayrPackBundle: Codable, Sendable {
    public var schemaVersion: String = "sayrpack/1.0"
    public var originPlatform: String = "macos-native"
    public var exportedAt: TimeInterval = Date().timeIntervalSince1970
    public var title: String
    public var project: SayrProjectDocument
    public var scalaScl: String?
    public var setlist: SetlistStore?
    public var customTunings: [CustomTuningRecord]
    public var assignments: [ClassroomAssignment]
    public var colorblindModeRaw: String?
    public var languageRaw: String?
    public var checksumHex: String?

    public init(
        title: String,
        project: SayrProjectDocument,
        scalaScl: String? = nil,
        setlist: SetlistStore? = nil,
        customTunings: [CustomTuningRecord] = [],
        assignments: [ClassroomAssignment] = [],
        colorblindModeRaw: String? = nil,
        languageRaw: String? = nil,
        originPlatform: String = "macos-native"
    ) {
        self.title = title
        self.project = project
        self.scalaScl = scalaScl
        self.setlist = setlist
        self.customTunings = customTunings
        self.assignments = assignments
        self.colorblindModeRaw = colorblindModeRaw
        self.languageRaw = languageRaw
        self.originPlatform = originPlatform
    }
}

public enum SayrPackError: Error, LocalizedError {
    case oversizeBundle
    case invalidSchema(String)
    case checksumMismatch

    public var errorDescription: String? {
        switch self {
        case .oversizeBundle:
            return "Pacote .sayrpack excede o limite seguro de 10 MB."
        case .invalidSchema(let v):
            return "Versão de schema .sayrpack não suportada: \(v)"
        case .checksumMismatch:
            return "Falha de integridade no pacote .sayrpack (checksum divergente)."
        }
    }
}

public enum SayrPackCodec {
    public static let maxBundleBytes = 10 * 1024 * 1024

    /// Deterministic 64-bit FNV-1a integrity fingerprint over canonical payload fields.
    public static func computeChecksum(for bundle: SayrPackBundle) -> String {
        var copy = bundle
        copy.checksumHex = nil
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(copy) else { return "0000000000000000" }
        var hash: UInt64 = 0xcbf29ce484222325
        for b in data {
            hash ^= UInt64(b)
            hash = hash &* 0x100000001b3
        }
        return String(format: "%016llx", hash)
    }

    public static func encode(_ bundle: SayrPackBundle) throws -> Data {
        var stamped = bundle
        stamped.schemaVersion = "sayrpack/1.0"
        stamped.checksumHex = computeChecksum(for: stamped)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(stamped)
    }

    public static func decode(_ data: Data) throws -> SayrPackBundle {
        guard data.count <= maxBundleBytes else {
            throw SayrPackError.oversizeBundle
        }
        let decoded = try JSONDecoder().decode(SayrPackBundle.self, from: data)
        guard decoded.schemaVersion.hasPrefix("sayrpack/") else {
            throw SayrPackError.invalidSchema(decoded.schemaVersion)
        }
        if let expected = decoded.checksumHex, !expected.isEmpty {
            let actual = computeChecksum(for: decoded)
            guard actual == expected else {
                throw SayrPackError.checksumMismatch
            }
        }
        return decoded
    }
}
