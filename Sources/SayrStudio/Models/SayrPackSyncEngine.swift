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

    /// Frente 6: Universal cross-platform decoder accepting both native `SayrPackBundle` (sayrpack/1.0..2.0)
    /// and Web/Tauri flat `sayrpack/v3` JSON payloads, normalizing them into a unified `SayrPackBundle`.
    public static func decodeUniversal(_ data: Data) throws -> SayrPackBundle {
        guard data.count <= maxBundleBytes else {
            throw SayrPackError.oversizeBundle
        }
        if let native = try? decode(data) {
            return native
        }
        struct WebSayrPackPayload: Decodable {
            let schema: String
            let source: String?
            let entityId: String?
            let rootQ: Int?
            let bpm: Int?
            let a4Hz: Double?
            let iqaId: String?
            let temperamentId: String?
            let customCentsTable: [Double]?
            let title: String?
        }
        let web = try JSONDecoder().decode(WebSayrPackPayload.self, from: data)
        guard web.schema.hasPrefix("sayrpack/") else {
            throw SayrPackError.invalidSchema(web.schema)
        }
        let maqamId = web.entityId ?? "rast"
        let rootQ = max(0, min(22, web.rootQ ?? 0))
        let bpm = max(40, min(220, web.bpm ?? 108))
        let a4 = max(415.0, min(446.0, web.a4Hz ?? 440.0))
        let iqaId = web.iqaId ?? "maqsum"
        let tempRaw = web.temperamentId ?? TemperamentProfile.tet24.rawValue
        let title = web.title ?? "Web Session · \(maqamId.capitalized)"
        let proj = SayrProjectDocument(
            title: title,
            maqamId: maqamId,
            rootQuarterTone: rootQ,
            a4Hz: a4,
            temperament: tempRaw,
            timbre: "oud",
            customEDO: 24,
            iqaId: iqaId,
            bpm: bpm,
            swingAmount: 0.0,
            fxRack: SayrFXRackSettings(),
            atmosphere: SoundBodyAtmosphere.obsidianGold.rawValue,
            arranger: IqaSectionArranger(),
            customCentsTable: web.customCentsTable ?? []
        )
        return SayrPackBundle(
            title: title,
            project: proj,
            originPlatform: web.source ?? "web"
        )
    }
}

// MARK: - Frente 6: Distribution & Cross-Platform Parity Diagnostics

public struct SayrDistributionDiagnostics: Codable, Sendable, Equatable {
    public let appVersion: String
    public let architecture: String
    public let schemaParityVersion: String
    public let hasEmbeddedInstrumentAUv3: Bool
    public let hasEmbeddedRetunerAUv3: Bool
    public let hasCompiledMetalLib: Bool
    public let documentTypesSupported: [String]
    public let timestamp: TimeInterval

    public static func collect(bundleURL: URL? = Bundle.main.bundleURL, versionOverride: String? = nil) -> SayrDistributionDiagnostics {
        let fm = FileManager.default
        let ver = versionOverride
            ?? (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
            ?? "35.0.0"
        #if arch(arm64)
        let arch = "arm64"
        #elseif arch(x86_64)
        let arch = "x86_64"
        #else
        let arch = "unknown"
        #endif

        let pluginsDir = bundleURL?.appendingPathComponent("Contents/PlugIns")
        let instExists = pluginsDir.map { fm.fileExists(atPath: $0.appendingPathComponent("SayrAUv3.appex").path) } ?? false
        let retunerExists = pluginsDir.map { fm.fileExists(atPath: $0.appendingPathComponent("SayrRetunerAUv3.appex").path) } ?? false
        let metalExists = bundleURL.map { fm.fileExists(atPath: $0.appendingPathComponent("Contents/Resources/default.metallib").path) } ?? false

        return SayrDistributionDiagnostics(
            appVersion: ver,
            architecture: arch,
            schemaParityVersion: "sayrpack/v3+sayrproj/2.0",
            hasEmbeddedInstrumentAUv3: instExists,
            hasEmbeddedRetunerAUv3: retunerExists,
            hasCompiledMetalLib: metalExists,
            documentTypesSupported: ["sayrpack", "sayrproj", "scl", "musicxml"],
            timestamp: Date().timeIntervalSince1970
        )
    }

    public func exportJSON() -> String? {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? enc.encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
