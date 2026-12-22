import Foundation

// MARK: - Frente 3: Portable .sayrpack Bundle Codec (Web <-> macOS Sync)

public struct SayrPackTrailStep: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(studio)-\(title)-\(lessonId ?? "")" }
    public let studio: String
    public let title: String
    public let lessonId: String?
    public let entityId: String?
    public let rootQ: Int?
    public let bpm: Int?
    public let temperamentId: String?
    public let rhythmId: String?
    public let toleranceCents: Int?
    public let goal: String?

    public init(
        studio: String,
        title: String,
        lessonId: String? = nil,
        entityId: String? = nil,
        rootQ: Int? = nil,
        bpm: Int? = nil,
        temperamentId: String? = nil,
        rhythmId: String? = nil,
        toleranceCents: Int? = nil,
        goal: String? = nil
    ) {
        self.studio = studio
        self.title = title
        self.lessonId = lessonId
        self.entityId = entityId
        self.rootQ = rootQ
        self.bpm = bpm
        self.temperamentId = temperamentId
        self.rhythmId = rhythmId
        self.toleranceCents = toleranceCents
        self.goal = goal
    }
}

public struct SayrPackTrail: Codable, Sendable, Equatable, Identifiable {
    public var id: String { title }
    public let title: String
    public let teacher: String?
    public let description: String?
    public let steps: [SayrPackTrailStep]

    public init(
        title: String,
        teacher: String? = nil,
        description: String? = nil,
        steps: [SayrPackTrailStep] = []
    ) {
        self.title = title
        self.teacher = teacher
        self.description = description
        self.steps = steps
    }
}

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
    public var trail: SayrPackTrail?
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
        originPlatform: String = "macos-native",
        trail: SayrPackTrail? = nil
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
        self.trail = trail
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

    /// Normalizes Web/Portal temperament identifiers to native `TemperamentProfile.rawValue`.
    public static func normalizeTemperamentId(_ raw: String?) -> String {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return TemperamentProfile.tet24.rawValue
        }
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if TemperamentProfile(rawValue: key) != nil {
            return key
        }
        switch key.lowercased() {
        case "24-tet", "24tet", "arabic_24tet", "tet24":
            return TemperamentProfile.tet24.rawValue
        case "cairo", "egyptian_cairo":
            return TemperamentProfile.cairo.rawValue
        case "levant", "syrian_levant":
            return TemperamentProfile.levant.rawValue
        case "istanbul53", "turkish_53tet", "53-tet", "53tet":
            return TemperamentProfile.istanbul53.rawValue
        case "just_zalzal", "justzalzal", "zalzal":
            return TemperamentProfile.justZalzal.rawValue
        case "equal_32tet", "32-tet", "32tet", "edo32":
            return TemperamentProfile.edo32.rawValue
        case "just_5limit", "just5", "5limit":
            return TemperamentProfile.just5.rawValue
        case "just_7limit", "just7limit", "7limit":
            return TemperamentProfile.just7Limit.rawValue
        case "pythagorean":
            return TemperamentProfile.pythagorean.rawValue
        case "meantone_quarter", "meantonequarter":
            return TemperamentProfile.meantoneQuarter.rawValue
        case "werckmeister_iii", "werckmeisteriii":
            return TemperamentProfile.werckmeisterIII.rawValue
        case "kirnberger_iii", "kirnbergeriii":
            return TemperamentProfile.kirnbergerIII.rawValue
        case "vallotti":
            return TemperamentProfile.vallotti.rawValue
        case "young_ii", "youngii":
            return TemperamentProfile.youngII.rawValue
        default:
            return TemperamentProfile.tet24.rawValue
        }
    }

    /// Normalizes Web/Portal rhythm identifiers (e.g. `samai_thaqil`, `iqa_maqsum`) to native `IqaPattern.id`.
    public static func normalizeIqaId(_ raw: String?) -> String {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "maqsum"
        }
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if cleaned.hasPrefix("iqa_") {
            cleaned = String(cleaned.dropFirst(4))
        }
        switch cleaned {
        case "samai_thaqil", "samaithaqil", "samai_10_8":
            return "samai"
        case "wahda_kabira", "wahda_saghira":
            return "wahda"
        case "jurjina_10_16":
            return "jurjina"
        default:
            return cleaned
        }
    }

    /// Universal cross-platform decoder accepting native `SayrPackBundle` (sayrpack/1.0..2.0),
    /// Web/Tauri nested envelopes (`sayrpack/v1`, `sayrpack/v2`, `oudpack/v1`), and `sayrpack/v3` multi-studio trails,
    /// normalizing all schemas into a unified `SayrPackBundle`.
    public static func decodeUniversal(_ data: Data) throws -> SayrPackBundle {
        guard data.count <= maxBundleBytes else {
            throw SayrPackError.oversizeBundle
        }
        if let native = try? decode(data) {
            return native
        }
        struct WebSessionBlock: Decodable {
            let entityId: String?
            let scaleId: String?
            let rootQ: Int?
            let bpm: Int?
            let a4Hz: Double?
            let rhythmId: String?
            let iqaId: String?
            let temperamentId: String?
        }
        struct WebMetaBlock: Decodable {
            let title: String?
            let author: String?
            let description: String?
        }
        struct WebTrailBlock: Decodable {
            let title: String?
            let teacher: String?
            let description: String?
            let steps: [SayrPackTrailStep]?
        }
        struct WebSayrPackPayload: Decodable {
            let schema: String
            let originPlatform: String?
            let app: String?
            let source: String?
            let entityId: String?
            let rootQ: Int?
            let bpm: Int?
            let a4Hz: Double?
            let iqaId: String?
            let rhythmId: String?
            let temperamentId: String?
            let customCentsTable: [Double]?
            let title: String?
            let session: WebSessionBlock?
            let assignment: WebSessionBlock?
            let meta: WebMetaBlock?
            let trail: WebTrailBlock?
        }
        let web = try JSONDecoder().decode(WebSayrPackPayload.self, from: data)
        guard web.schema.hasPrefix("sayrpack/") || web.schema == "oudpack/v1" else {
            throw SayrPackError.invalidSchema(web.schema)
        }
        let rawEntity = web.assignment?.entityId ?? web.assignment?.scaleId
            ?? web.session?.entityId ?? web.session?.scaleId
            ?? web.entityId ?? "rast"
        let maqamId = rawEntity.hasPrefix("maqam_") ? String(rawEntity.dropFirst(6)) : rawEntity
        let rawRoot = web.assignment?.rootQ ?? web.session?.rootQ ?? web.rootQ ?? 0
        let rootQ = max(0, min(23, ((rawRoot % 24) + 24) % 24))
        let rawBpm = web.assignment?.bpm ?? web.session?.bpm ?? web.bpm ?? 108
        let bpm = max(30, min(260, rawBpm))
        let rawA4 = web.assignment?.a4Hz ?? web.session?.a4Hz ?? web.a4Hz ?? 440.0
        let a4 = max(415.0, min(446.0, rawA4.isFinite ? rawA4 : 440.0))
        let rawIqa = web.assignment?.rhythmId ?? web.session?.rhythmId ?? web.session?.iqaId ?? web.iqaId ?? web.rhythmId ?? "maqsum"
        let iqaId = normalizeIqaId(rawIqa)
        let tempRaw = normalizeTemperamentId(web.assignment?.temperamentId ?? web.session?.temperamentId ?? web.temperamentId)
        let title = web.trail?.title ?? web.meta?.title ?? web.title ?? "Web Session · \(maqamId.capitalized)"
        let origin = web.originPlatform ?? web.source ?? web.app ?? "web"
        let parsedTrail: SayrPackTrail? = web.trail.map { t in
            SayrPackTrail(
                title: t.title ?? title,
                teacher: t.teacher ?? web.meta?.author,
                description: t.description ?? web.meta?.description,
                steps: t.steps ?? []
            )
        }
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
            originPlatform: origin,
            trail: parsedTrail
        )
    }

    /// Exports a `SayrPackBundle` as a canonical Web/Tauri `sayrpack/v1` JSON envelope for direct import in Web studios.
    public static func exportWebCompatibleV1(_ bundle: SayrPackBundle) -> Data? {
        struct WebV1Session: Encodable {
            let entityId: String
            let rootQ: Int
            let a4Hz: Double
            let temperamentId: String
            let rhythmId: String
            let bpm: Int
        }
        struct WebV1Meta: Encodable {
            let title: String
            let author: String
            let description: String
        }
        struct WebV1Envelope: Encodable {
            let schema: String
            let app: String
            let kind: String
            let exportedAt: String
            let session: WebV1Session
            let meta: WebV1Meta
        }
        let iso = ISO8601DateFormatter()
        let env = WebV1Envelope(
            schema: "sayrpack/v1",
            app: "sayr-studio-macos",
            kind: "session",
            exportedAt: iso.string(from: Date(timeIntervalSince1970: bundle.exportedAt)),
            session: WebV1Session(
                entityId: bundle.project.maqamId,
                rootQ: max(0, min(23, bundle.project.rootQuarterTone)),
                a4Hz: max(415.0, min(446.0, bundle.project.a4Hz)),
                temperamentId: bundle.project.temperament,
                rhythmId: bundle.project.iqaId,
                bpm: max(30, min(260, bundle.project.bpm))
            ),
            meta: WebV1Meta(
                title: bundle.title,
                author: bundle.originPlatform,
                description: "Exported from Sayr Studio macOS"
            )
        )
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? enc.encode(env)
    }
}

// MARK: - Frente 6 + ADR-003 Fase C: Distribution & 8-AUv3 Cross-Platform Parity Diagnostics

public struct SayrDistributionDiagnostics: Codable, Sendable, Equatable {
    public let appVersion: String
    public let architecture: String
    public let schemaParityVersion: String
    public let hasEmbeddedInstrumentAUv3: Bool
    public let hasEmbeddedRetunerAUv3: Bool
    public let hasEmbeddedResonatorAUv3: Bool
    public let hasEmbeddedOudRigAUv3: Bool
    public let hasEmbeddedTapeAUv3: Bool
    public let hasEmbeddedBodyAUv3: Bool
    public let hasEmbeddedKinetixAUv3: Bool
    public let hasEmbeddedOpticAUv3: Bool
    public let embeddedAUv3Count: Int
    public let hasCompiledMetalLib: Bool
    public let documentTypesSupported: [String]
    public let timestamp: TimeInterval

    public static func collect(bundleURL: URL? = Bundle.main.bundleURL, versionOverride: String? = nil) -> SayrDistributionDiagnostics {
        let fm = FileManager.default
        let ver = versionOverride
            ?? (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
            ?? "47.0.0"
        #if arch(arm64)
        let arch = "arm64"
        #elseif arch(x86_64)
        let arch = "x86_64"
        #else
        let arch = "unknown"
        #endif

        let pluginsDir = bundleURL?.appendingPathComponent("Contents/PlugIns")
        let hasPlugin: (String) -> Bool = { name in
            pluginsDir.map { fm.fileExists(atPath: $0.appendingPathComponent(name).path) } ?? false
        }
        let instExists = hasPlugin("SayrAUv3.appex")
        let retunerExists = hasPlugin("SayrRetunerAUv3.appex")
        let resonatorExists = hasPlugin("SayrResonatorAUv3.appex")
        let oudRigExists = hasPlugin("SayrOudRigAUv3.appex")
        let tapeExists = hasPlugin("SayrTapeAUv3.appex")
        let bodyExists = hasPlugin("SayrBodyAUv3.appex")
        let kinetixExists = hasPlugin("SayrKinetixAUv3.appex")
        let opticExists = hasPlugin("SayrOpticAUv3.appex")
        let totalEmbedded = [
            instExists, retunerExists, resonatorExists, oudRigExists,
            tapeExists, bodyExists, kinetixExists, opticExists
        ].filter { $0 }.count
        let metalExists = bundleURL.map { fm.fileExists(atPath: $0.appendingPathComponent("Contents/Resources/default.metallib").path) } ?? false

        return SayrDistributionDiagnostics(
            appVersion: ver,
            architecture: arch,
            schemaParityVersion: "sayrpack/v3+sayrproj/2.0+adr003",
            hasEmbeddedInstrumentAUv3: instExists,
            hasEmbeddedRetunerAUv3: retunerExists,
            hasEmbeddedResonatorAUv3: resonatorExists,
            hasEmbeddedOudRigAUv3: oudRigExists,
            hasEmbeddedTapeAUv3: tapeExists,
            hasEmbeddedBodyAUv3: bodyExists,
            hasEmbeddedKinetixAUv3: kinetixExists,
            hasEmbeddedOpticAUv3: opticExists,
            embeddedAUv3Count: totalEmbedded,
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
