import Foundation
import AppKit

// MARK: - Pillar 6: Classroom Assignments, Pack Vault, URL State Codec, Interactive Manual, Term Popovers & Workbook PDF Exporter

// MARK: 6A. Classroom & Teacher-Student Assignment Engine

public struct ClassroomAssignment: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var teacherName: String
    public var studentName: String
    public var maqamId: String
    public var rootQ: Int
    public var tuningId: String
    public var iqaId: String
    public var targetBpm: Int
    public var instructions: String
    public var targetStabilityPercent: Int
    public var submittedStabilityPercent: Int?
    public var submittedAdherencePercent: Double?
    public var teacherFeedback: String
    public var isCompleted: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        teacherName: String = "Professor(a) Sayr",
        studentName: String = "",
        maqamId: String = "rast",
        rootQ: Int = 0,
        tuningId: String = "arabic_cc",
        iqaId: String = "maqsum",
        targetBpm: Int = 92,
        instructions: String = "Execute o Sayr ascendente e descendente mantendo o 3º grau neutro (E-) dentro de ±12 cents.",
        targetStabilityPercent: Int = 80,
        submittedStabilityPercent: Int? = nil,
        submittedAdherencePercent: Double? = nil,
        teacherFeedback: String = "",
        isCompleted: Bool = false
    ) {
        self.id = id
        self.title = title
        self.teacherName = teacherName
        self.studentName = studentName
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.tuningId = tuningId
        self.iqaId = iqaId
        self.targetBpm = targetBpm
        self.instructions = instructions
        self.targetStabilityPercent = targetStabilityPercent
        self.submittedStabilityPercent = submittedStabilityPercent
        self.submittedAdherencePercent = submittedAdherencePercent
        self.teacherFeedback = teacherFeedback
        self.isCompleted = isCompleted
    }
}

public enum AssignmentCodec {
    public static func encode(_ assignment: ClassroomAssignment) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(assignment)
    }

    public static func decode(_ data: Data) throws -> ClassroomAssignment {
        try JSONDecoder().decode(ClassroomAssignment.self, from: data)
    }

    public static func encodeShareCode(_ assignment: ClassroomAssignment) -> String {
        guard let data = try? encode(assignment) else { return "" }
        return "sayrassign://v1/\(data.base64EncodedString())"
    }

    public static func decodeShareCode(_ code: String) -> ClassroomAssignment? {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        let b64 = trimmed.replacingOccurrences(of: "sayrassign://v1/", with: "")
        guard let data = Data(base64Encoded: b64) else { return nil }
        return try? decode(data)
    }
}

// MARK: 6B. Pack Vault Store

public enum SayrVaultPackKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case study = "Estudo"
    case setlist = "Setlist"
    case assignment = "Tarefa"
    case tuning = "Afinação / Scala"

    public var id: String { rawValue }
}

public struct SayrVaultPack: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var kind: SayrVaultPackKind
    public var author: String
    public var maqamId: String
    public var rootQ: Int
    public var iqaId: String
    public var bpm: Int
    public var notes: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        kind: SayrVaultPackKind,
        author: String = "Sayr Audio Labs",
        maqamId: String = "rast",
        rootQ: Int = 0,
        iqaId: String = "maqsum",
        bpm: Int = 96,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.author = author
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.iqaId = iqaId
        self.bpm = bpm
        self.notes = notes
        self.createdAt = createdAt
    }

    public static let curatedDefaults: [SayrVaultPack] = [
        SayrVaultPack(title: "Pacote Fundamentos de Maqam Rast", kind: .study, maqamId: "rast", rootQ: 0, iqaId: "maqsum", bpm: 92, notes: "Jins Rast + Dulab Clássico + Estudo de E- no Melograph."),
        SayrVaultPack(title: "Oficina Hijaz & Flamenco (FretLab)", kind: .study, maqamId: "hijaz", rootQ: 4, iqaId: "baladi", bpm: 104, notes: "CAGED Forma D + Vamp Hijaz + Voicings Drop-2."),
        SayrVaultPack(title: "Laboratório 53-TET Holdrian & Segah", kind: .tuning, maqamId: "sikah", rootQ: 7, iqaId: "aksak_9_8", bpm: 118, notes: "Exploração de komas otomanos em teclado 53-TET."),
        SayrVaultPack(title: "Tarefa Semana 1 — Intonação Bayati", kind: .assignment, maqamId: "bayati", rootQ: 4, iqaId: "samai", bpm: 88, notes: "Meta: ≥82% de estabilidade no 2º grau neutro.")
    ]
}

// MARK: 6C. Sayr URL State Codec (Web-Compatible Shareable Links)

public struct SayrUrlState: Equatable, Sendable {
    public var portal: String
    public var maqamId: String
    public var rootQ: Int
    public var iqaId: String
    public var bpm: Int
    public var temperament: String
    public var tuningId: String

    public init(portal: String, maqamId: String, rootQ: Int, iqaId: String, bpm: Int, temperament: String, tuningId: String) {
        self.portal = portal
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.iqaId = iqaId
        self.bpm = bpm
        self.temperament = temperament
        self.tuningId = tuningId
    }
}

public enum SayrUrlCodec {
    public static func encode(_ state: SayrUrlState, scheme: String = "sayr") -> String {
        var comps = URLComponents()
        comps.scheme = scheme
        comps.host = "studio"
        comps.path = "/\(state.portal)"
        comps.queryItems = [
            URLQueryItem(name: "maqam", value: state.maqamId),
            URLQueryItem(name: "root", value: "\(state.rootQ)"),
            URLQueryItem(name: "iqa", value: state.iqaId),
            URLQueryItem(name: "bpm", value: "\(state.bpm)"),
            URLQueryItem(name: "temp", value: state.temperament),
            URLQueryItem(name: "tuning", value: state.tuningId)
        ]
        return comps.string ?? "sayr://studio/oud?maqam=\(state.maqamId)"
    }

    public static func decode(_ urlString: String) -> SayrUrlState? {
        guard let comps = URLComponents(string: urlString.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return nil
        }
        let items = comps.queryItems ?? []
        func val(_ name: String) -> String? { items.first(where: { $0.name == name })?.value }
        let pathPortal = comps.path.replacingOccurrences(of: "/", with: "")
        let portal = pathPortal.isEmpty ? (val("portal") ?? "oud") : pathPortal
        guard let maqam = val("maqam") ?? val("mode") else { return nil }
        return SayrUrlState(
            portal: portal,
            maqamId: maqam.replacingOccurrences(of: "maqam_", with: ""),
            rootQ: Int(val("root") ?? "0") ?? 0,
            iqaId: (val("iqa") ?? "maqsum").replacingOccurrences(of: "iqa_", with: ""),
            bpm: Int(val("bpm") ?? "96") ?? 96,
            temperament: val("temp") ?? "tet24",
            tuningId: val("tuning") ?? "arabic_cc"
        )
    }
}

// MARK: 6D. Interactive Manual & Inline Term Popovers

public struct SayrManualSection: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let category: String
    public let body: String
    public let shortcuts: [String]
}

public enum SayrManualCatalog {
    public static let sections: [SayrManualSection] = [
        SayrManualSection(
            id: "man_quickstart",
            title: "Visão Geral & Navegação Rápida",
            category: "Início",
            body: "O Sayr Studio unifica Oud (24-TET fretless), FretLab (guitarra 6/7/8 cordas), MicroLab (teclados 12/24/32/53/N-EDO), Iqa' (percussão e arranger) e Melograph (afinação YIN vDSP, Poly-CQT e TakeLab) sobre um único barramento de áudio C++20.",
            shortcuts: ["⌘K: Paleta de Comandos", "⌘1–⌘5: Alternar Portais", "Espaço: Sustain (MicroLab) / Play"]
        ),
        SayrManualSection(
            id: "man_fretlab",
            title: "FretLab: CAGED, 3NPS, Voicings, Modal Diff & Tensão",
            category: "FretLab",
            body: "Ative CAGED ou 3NPS para sobrepor caixas de digitação diretamente no braço. Use Clareza de Braço para isolar notas do acorde ou características, o Gerador de Voicings para montar Drop-2/Drop-3/Shell, e Modal Diff + Motor de Tensão para comparar modos lado a lado.",
            shortcuts: ["Clique nas casas para audição instantânea", "Botão Afinação Customizada para criar cordas próprias"]
        ),
        SayrManualSection(
            id: "man_microlab",
            title: "MicroLab: Teclados Microtonais & QWERTY",
            category: "MicroLab",
            body: "Alterne entre 12-TET, 24-TET, 32-TET, 53-TET Holdrian, Isomórfico e N-EDO Dinâmico/Scala diretamente no seletor Scala. Use presets de fileira (P1=Z, P1=A, P1=Q, P1=1, ABNT2) ou remapeie qualquer tecla. Segure Espaço para Sustain, Option para +50¢ e Shift para dinâmica.",
            shortcuts: ["Z..M / A..L / Q..P: Tocar notas", "Espaço: Sustain", "Option: +50¢", "Shift: Velocity Forte"]
        ),
        SayrManualSection(
            id: "man_stage",
            title: "Palco: Vamp Engine, Setlist & Hands-Free",
            category: "Palco",
            body: "Monte sua sequência de músicas no Setlist (cada item guarda portal, Maqam, tônica, afinação, Iqa' e BPM), ative o Vamp Engine para acompanhamento harmônico/modal em loop e mapeie pedais MIDI (CC64/CC66/CC67) ou teclas PageUp/PageDown no modo Hands-Free.",
            shortcuts: ["⌘L: Modo Palco / Setlist", "⌘V: Vamp Engine", "⌘H: Pedal Hands-Free"]
        ),
        SayrManualSection(
            id: "man_analysis",
            title: "Melograph: YIN vDSP, Poly-CQT & TakeLab A/B",
            category: "Análise",
            body: "O motor YIN em Accelerate vDSP rastreia alturas monofônicas em 0,027 ms. Ative o Poly-CQT para detecção polifônica de acordes e díades simultâneas, capture múltiplos takes no TakeLab para comparação A/B e exporte um Relatório de Campo.",
            shortcuts: ["Capturar Take no painel TakeLab", "Exportar CSV/JSON/Relatório de Campo"]
        ),
        SayrManualSection(
            id: "man_connectivity",
            title: "Conectividade: CoreMIDI, MPE, BLE-MIDI, OSC & AUv3",
            category: "Integração",
            body: "Conecte controladores USB/CoreMIDI com MPE (±48 semitons), escaneie dispositivos Bluetooth BLE-MIDI nativamente via CoreBluetooth, troque mensagens OSC 1.0 UDP (/sayr/note/on, /sayr/maqam, /sayr/iqa/bpm) e carregue o plugin SayrAUv3 na sua DAW.",
            shortcuts: ["Porta Virtual: Sayr Studio Virtual Out", "OSC UDP padrão: in 9001 / out 9000"]
        )
    ]

    public static let quickGlossary: [(term: String, definition: String)] = [
        ("Qarar", "Nota tônica ou centro gravitacional principal de um Maqam."),
        ("Ghammaz", "Nota dominante ou pivô onde se inicia o Jins superior do Maqam."),
        ("Jins (pl. Ajnas)", "Bloco melódico de 3, 4 ou 5 notas (tricorde, tetracorde ou pentacorde) que constrói o Maqam."),
        ("Sayr", "Percurso melódico idiomático de um Maqam — define quais graus enfatizar na subida, desenvolvimento e cadência."),
        ("Intiqal", "Modulação de um Maqam ou Jins para outro durante o fraseado."),
        ("Koma (53-TET)", "Unidade microtonal da teoria otomana Holdrian (1 oitava = 53 komas ≈ 22,64 cents por koma)."),
        ("Iqa' / Usul", "Ciclo rítmico estruturado pela alternância de golpes graves (Dum), agudos (Tak) e ornamentos (Ka)."),
        ("Risha", "Palheta tradicional do Oud; movimentos descendentes (↓) marcam acentos e ascendentes (↑) articulam subdivisões.")
    ]

    public static func lookupTerm(_ term: String) -> String? {
        let lower = term.lowercased()
        if let found = quickGlossary.first(where: { $0.term.lowercased().contains(lower) || lower.contains($0.term.lowercased()) }) {
            return found.definition
        }
        if let webFound = MicroLabWebDatabase.glossaryTerms.first(where: { $0.term.lowercased().contains(lower) }) {
            return webFound.definition
        }
        return nil
    }
}

// MARK: 6E. Multi-Page Vector PDF Workbook Exporter

public enum SayrWorkbookExporter {
    /// Renders a multi-page vector PDF Workbook (Page 1: Cover & Theory Dossier, Page 2: Scale/Tension/Ajnas Table, Page 3: Repertoire & Practice Plan).
    public static func renderWorkbookPDF(
        maqam: MaqamDefinition,
        rootQ: Int,
        iqa: IqaPattern,
        bpm: Int,
        tuning: InstrumentTuning,
        temperament: TemperamentProfile,
        tensionReport: TensionReport,
        repertoire: [ExtendedRepertoireEntry],
        lang: SayrLanguage = .ptBR
    ) -> Data? {
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4 points
        let pdfData = NSMutableData()
        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData) else { return nil }
        var mediaBox = pageRect
        guard let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else { return nil }

        let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ)
        let titleFont = NSFont.boldSystemFont(ofSize: 22)
        let h2Font = NSFont.boldSystemFont(ofSize: 14)
        let bodyFont = NSFont.systemFont(ofSize: 10.5)
        let monoFont = NSFont.monospacedSystemFont(ofSize: 9.5, weight: .regular)
        let ink = NSColor(calibratedWhite: 0.12, alpha: 1.0)
        let muted = NSColor(calibratedWhite: 0.38, alpha: 1.0)
        let gold = NSColor(calibratedRed: 0.62, green: 0.42, blue: 0.12, alpha: 1.0)

        func drawText(_ text: String, at rect: CGRect, font: NSFont, color: NSColor) {
            NSGraphicsContext.saveGraphicsState()
            let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
            NSGraphicsContext.current = nsCtx
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            (text as NSString).draw(in: rect, withAttributes: attrs)
            NSGraphicsContext.restoreGraphicsState()
        }

        // PAGE 1: Cover & Dossier
        ctx.beginPDFPage(nil)
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fill(pageRect)
        ctx.setStrokeColor(gold.cgColor)
        ctx.setLineWidth(1.5)
        ctx.stroke(CGRect(x: 32, y: 32, width: 531, height: 778))

        drawText("SAYR STUDIO · CADERNO DE ESTUDO (\(lang.shortCode))", at: CGRect(x: 48, y: 760, width: 500, height: 24), font: monoFont, color: gold)
        drawText("Maqam \(maqam.name) em \(rootLbl)", at: CGRect(x: 48, y: 720, width: 500, height: 34), font: titleFont, color: ink)
        drawText("Ajnas: \(maqam.ajnas) | Temperamento: \(temperament.name)", at: CGRect(x: 48, y: 694, width: 500, height: 20), font: bodyFont, color: muted)
        drawText("Afinação: \(tuning.name) | Iqa': \(iqa.name) (\(iqa.meterLabel)) · \(bpm) BPM", at: CGRect(x: 48, y: 676, width: 500, height: 20), font: bodyFont, color: muted)

        drawText("1. Caráter Modal & Estrutura", at: CGRect(x: 48, y: 632, width: 500, height: 22), font: h2Font, color: ink)
        drawText(maqam.character, at: CGRect(x: 48, y: 550, width: 495, height: 76), font: bodyFont, color: ink)

        drawText("2. Mapa de Graus & Tensão Harmônica", at: CGRect(x: 48, y: 518, width: 500, height: 22), font: h2Font, color: ink)
        var y: CGFloat = 492
        for prof in tensionReport.profiles {
            let note = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ + prof.relativeQ)
            let ivPad = prof.intervalLabel.padding(toLength: 4, withPad: " ", startingAt: 0)
            let notePad = note.padding(toLength: 4, withPad: " ", startingAt: 0)
            let rolePad = prof.role.rawValue.padding(toLength: 24, withPad: " ", startingAt: 0)
            let tensPct = Int(round(prof.tensionScore * 100.0))
            let line = "\(ivPad)  \(notePad)  | Tensão: \(tensPct)%  | \(rolePad) | \(prof.resolutionHint)"
            drawText(line, at: CGRect(x: 48, y: y, width: 500, height: 18), font: monoFont, color: ink)
            y -= 20
            if y < 90 { break }
        }
        drawText("Página 1 de 2 · Gerado por Sayr Studio macOS", at: CGRect(x: 48, y: 44, width: 500, height: 16), font: monoFont, color: muted)
        ctx.endPDFPage()

        // PAGE 2: Repertoire & Practice Checklist
        ctx.beginPDFPage(nil)
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fill(pageRect)
        ctx.setStrokeColor(gold.cgColor)
        ctx.setLineWidth(1.5)
        ctx.stroke(CGRect(x: 32, y: 32, width: 531, height: 778))

        drawText("3. Repertório Recomendado & Roteiro de Prática", at: CGRect(x: 48, y: 750, width: 500, height: 24), font: h2Font, color: ink)
        let matching = repertoire.filter { $0.maqamId == maqam.id }.prefix(6)
        let shown = matching.isEmpty ? Array(repertoire.prefix(6)) : Array(matching)
        var y2: CGFloat = 716
        for entry in shown {
            drawText("• \(entry.titlePt) [\(entry.category) · \(entry.bpm) BPM]", at: CGRect(x: 48, y: y2, width: 495, height: 18), font: NSFont.boldSystemFont(ofSize: 11), color: ink)
            y2 -= 18
            drawText(entry.summaryPt, at: CGRect(x: 60, y: y2 - 22, width: 480, height: 36), font: bodyFont, color: muted)
            y2 -= 48
            if y2 < 240 { break }
        }

        drawText("4. Checklist de Sessão", at: CGRect(x: 48, y: 200, width: 500, height: 22), font: h2Font, color: ink)
        let checklist = [
            "[ ] Aquecimento com Drone em \(rootLbl) + Sayr ascendente/descendente",
            "[ ] Conferir estabilidade dos graus neutros no Melograph (meta ≤ 12¢ RMS)",
            "[ ] Praticar ciclo \(iqa.name) (\(iqa.meterLabel)) a \(max(60, bpm - 16)) BPM → \(bpm) BPM",
            "[ ] Gravar 2 takes no TakeLab e comparar aderência modal A/B"
        ]
        var cy: CGFloat = 172
        for item in checklist {
            drawText(item, at: CGRect(x: 48, y: cy, width: 495, height: 18), font: bodyFont, color: ink)
            cy -= 22
        }
        drawText("Página 2 de 2 · Gerado por Sayr Studio macOS", at: CGRect(x: 48, y: 44, width: 500, height: 16), font: monoFont, color: muted)
        ctx.endPDFPage()
        ctx.closePDF()

        return pdfData as Data
    }
}
