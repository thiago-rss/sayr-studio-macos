import Foundation

// MARK: - Pillar 2: Vamp Engine, Stage Setlist Manager, Command Palette, Hands-Free Pedal & Custom Tuning Builder

// MARK: 2A. Vamp Engine

public struct VampChordEvent: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var label: String
    public var rootOffsetQ: Int
    public var intervalsQ: [Int]
    public var beats: Double

    public init(id: UUID = UUID(), label: String, rootOffsetQ: Int, intervalsQ: [Int], beats: Double = 4.0) {
        self.id = id
        self.label = label
        self.rootOffsetQ = rootOffsetQ
        self.intervalsQ = intervalsQ
        self.beats = max(1.0, beats)
    }
}

public struct VampPreset: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let title: String
    public let style: String
    public let maqamId: String
    public let defaultBpm: Int
    public let events: [VampChordEvent]
}

public enum VampCatalog {
    public static let presets: [VampPreset] = [
        VampPreset(
            id: "vamp_rast_sayr",
            title: "Vamp Maqam Rast (I(n) – bVII – IV – I(n))",
            style: "Maqam Modal",
            maqamId: "rast",
            defaultBpm: 94,
            events: [
                VampChordEvent(label: "I (Rast 3-)", rootOffsetQ: 0, intervalsQ: [0, 7, 14], beats: 4),
                VampChordEvent(label: "bVII", rootOffsetQ: 20, intervalsQ: [0, 8, 14], beats: 2),
                VampChordEvent(label: "IV", rootOffsetQ: 10, intervalsQ: [0, 8, 14], beats: 2)
            ]
        ),
        VampPreset(
            id: "vamp_hijaz_andalus",
            title: "Vamp Hijaz / Flamenco (I – bII – bIII – bII)",
            style: "Andaluz / Hijaz",
            maqamId: "hijaz",
            defaultBpm: 104,
            events: [
                VampChordEvent(label: "I (Hijaz)", rootOffsetQ: 0, intervalsQ: [0, 8, 14], beats: 4),
                VampChordEvent(label: "bII", rootOffsetQ: 2, intervalsQ: [0, 8, 14], beats: 4),
                VampChordEvent(label: "iv", rootOffsetQ: 10, intervalsQ: [0, 6, 14], beats: 4),
                VampChordEvent(label: "bII", rootOffsetQ: 2, intervalsQ: [0, 8, 14], beats: 4)
            ]
        ),
        VampPreset(
            id: "vamp_bayati_drone",
            title: "Vamp Bayati Aberto (i5 – iv – bVII – i5)",
            style: "Levante / Taqsim",
            maqamId: "bayati",
            defaultBpm: 86,
            events: [
                VampChordEvent(label: "i (Power 5)", rootOffsetQ: 0, intervalsQ: [0, 14, 24], beats: 4),
                VampChordEvent(label: "iv (Ghammaz)", rootOffsetQ: 10, intervalsQ: [0, 6, 14], beats: 4),
                VampChordEvent(label: "bVII", rootOffsetQ: 20, intervalsQ: [0, 8, 14], beats: 4),
                VampChordEvent(label: "i (Power 5)", rootOffsetQ: 0, intervalsQ: [0, 14], beats: 4)
            ]
        ),
        VampPreset(
            id: "vamp_dorian_so_what",
            title: "Vamp Dórico Quartal (i11 – ii11)",
            style: "Jazz Modal",
            maqamId: "dorian_fusion",
            defaultBpm: 112,
            events: [
                VampChordEvent(label: "i (Quartal)", rootOffsetQ: 0, intervalsQ: [0, 10, 20, 28], beats: 4),
                VampChordEvent(label: "ii (Quartal)", rootOffsetQ: 4, intervalsQ: [0, 10, 20, 28], beats: 4)
            ]
        ),
        VampPreset(
            id: "vamp_lydian_baiao",
            title: "Vamp Lídio b7 / Baião (I7 – II – bVII – I7)",
            style: "Brasil Modal",
            maqamId: "lydian_b7",
            defaultBpm: 102,
            events: [
                VampChordEvent(label: "I7", rootOffsetQ: 0, intervalsQ: [0, 8, 14, 20], beats: 4),
                VampChordEvent(label: "II (#4)", rootOffsetQ: 4, intervalsQ: [0, 8, 14], beats: 2),
                VampChordEvent(label: "bVII", rootOffsetQ: 20, intervalsQ: [0, 8, 14], beats: 2)
            ]
        ),
        VampPreset(
            id: "vamp_edo_harmonic7",
            title: "Vamp Espectral 7-Limit (4:5:6:7)",
            style: "Microtonal / EDO",
            maqamId: "rast",
            defaultBpm: 80,
            events: [
                VampChordEvent(label: "I (Harm7)", rootOffsetQ: 0, intervalsQ: [0, 8, 14, 20], beats: 4),
                VampChordEvent(label: "IV (Sus4)", rootOffsetQ: 10, intervalsQ: [0, 10, 14, 20], beats: 4)
            ]
        )
    ]
}

// MARK: 2B. Stage Setlist Manager

public struct SetlistItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var portalRaw: String
    public var maqamId: String
    public var rootQ: Int
    public var tuningId: String
    public var iqaId: String
    public var bpm: Int
    public var timbreRaw: String
    public var stageNotes: String

    public init(
        id: UUID = UUID(),
        title: String,
        portalRaw: String = "oud",
        maqamId: String = "rast",
        rootQ: Int = 0,
        tuningId: String = "arabic_cc",
        iqaId: String = "maqsum",
        bpm: Int = 96,
        timbreRaw: String = "oud_syrian",
        stageNotes: String = ""
    ) {
        self.id = id
        self.title = title
        self.portalRaw = portalRaw
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.tuningId = tuningId
        self.iqaId = iqaId
        self.bpm = bpm
        self.timbreRaw = timbreRaw
        self.stageNotes = stageNotes
    }
}

public struct SetlistStore: Codable, Sendable {
    public var name: String
    public var items: [SetlistItem]
    public var activeIndex: Int

    public init(name: String = "Concerto Sayr Studio", items: [SetlistItem] = SetlistStore.defaultItems, activeIndex: Int = 0) {
        self.name = name
        self.items = items
        self.activeIndex = max(0, min(max(0, items.count - 1), activeIndex))
    }

    public static let defaultItems: [SetlistItem] = [
        SetlistItem(title: "1. Taqsim & Dulab Rast (C)", portalRaw: "oud", maqamId: "rast", rootQ: 0, tuningId: "arabic_cc", iqaId: "maqsum", bpm: 92, stageNotes: "Abertura solo com drone em C; entrar Maqsum após cadência."),
        SetlistItem(title: "2. Sama'i Bayati al-'Aryan (D)", portalRaw: "oud", maqamId: "bayati", rootQ: 4, tuningId: "arabic_cc", iqaId: "samai", bpm: 92, stageNotes: "10/8 — atenção ao 2º grau neutro E- no Taslim."),
        SetlistItem(title: "3. Suite Hijaz / FretLab DADGAD", portalRaw: "fretlab", maqamId: "hijaz", rootQ: 4, tuningId: "dadgad", iqaId: "baladi", bpm: 100, stageNotes: "CAGED Forma D + Vamp Hijaz em D."),
        SetlistItem(title: "4. Laboratório 53-TET & Segah", portalRaw: "microlab", maqamId: "sikah", rootQ: 7, tuningId: "arabic_cc", iqaId: "aksak_9_8", bpm: 118, stageNotes: "Teclado 53-TET Holdrian · Sustain no espaço.")
    ]

    public var activeItem: SetlistItem? {
        guard items.indices.contains(activeIndex) else { return nil }
        return items[activeIndex]
    }

    public mutating func next() -> SetlistItem? {
        guard !items.isEmpty else { return nil }
        activeIndex = (activeIndex + 1) % items.count
        return items[activeIndex]
    }

    public mutating func previous() -> SetlistItem? {
        guard !items.isEmpty else { return nil }
        activeIndex = (activeIndex - 1 + items.count) % items.count
        return items[activeIndex]
    }

    public mutating func move(from source: Int, to destination: Int) {
        guard items.indices.contains(source), items.indices.contains(destination), source != destination else { return }
        let item = items.remove(at: source)
        items.insert(item, at: destination)
        activeIndex = destination
    }
}

// MARK: 2C. Command Palette (⌘K) Engine

public enum SayrCommandCategory: String, CaseIterable, Identifiable, Sendable {
    case portal = "Portais"
    case maqam = "Maqamat & Escalas"
    case iqa = "Iqa'at & Ritmos"
    case action = "Ações Rápidas"
    case setlist = "Setlist"
    case theme = "Temas"

    public var id: String { rawValue }
}

public struct SayrCommandItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let category: SayrCommandCategory
    public let shortcutHint: String
    public let payload: String

    public init(id: String, title: String, subtitle: String, category: SayrCommandCategory, shortcutHint: String = "", payload: String = "") {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.shortcutHint = shortcutHint
        self.payload = payload
    }
}

public enum SayrCommandPaletteEngine {
    public static func buildIndex(setlist: [SetlistItem]) -> [SayrCommandItem] {
        var list: [SayrCommandItem] = [
            SayrCommandItem(id: "portal_oud", title: "Ir para Oud", subtitle: "Braço fretless 24-TET & Maqam", category: .portal, shortcutHint: "⌘1", payload: "oud"),
            SayrCommandItem(id: "portal_fretlab", title: "Ir para FretLab", subtitle: "Guitarra 6/7/8 cordas, CAGED, 3NPS & Voicings", category: .portal, shortcutHint: "⌘2", payload: "fretlab"),
            SayrCommandItem(id: "portal_microlab", title: "Ir para MicroLab", subtitle: "Teclados 12/24/32/53/N-EDO & Scala", category: .portal, shortcutHint: "⌘3", payload: "microlab"),
            SayrCommandItem(id: "portal_iqa", title: "Ir para Iqa'", subtitle: "Ciclos rítmicos, Arranger & Percussão", category: .portal, shortcutHint: "⌘4", payload: "iqa"),
            SayrCommandItem(id: "portal_melograph", title: "Ir para Melograph", subtitle: "YIN vDSP, Poly-CQT, TakeLab & Intiqal", category: .portal, shortcutHint: "⌘5", payload: "melograph"),
            SayrCommandItem(id: "act_vamp", title: "Alternar Vamp Engine", subtitle: "Inicia/pausa o acompanhamento modal em loop", category: .action, shortcutHint: "⌘V", payload: "toggle_vamp"),
            SayrCommandItem(id: "act_setlist", title: "Abrir Modo Palco / Setlist", subtitle: "Gerenciar repertório de show e cues", category: .action, shortcutHint: "⌘L", payload: "open_setlist"),
            SayrCommandItem(id: "act_handsfree", title: "Abrir Controle Hands-Free (Pedal)", subtitle: "Mapeamento de pedal MIDI/teclado para palco", category: .action, shortcutHint: "⌘H", payload: "open_handsfree"),
            SayrCommandItem(id: "act_tuning_builder", title: "Criar Afinação Customizada", subtitle: "Editor de cordas e micro-offsets", category: .action, shortcutHint: "⌘T", payload: "open_tuning_builder"),
            SayrCommandItem(id: "act_classroom", title: "Abrir Sala de Aula & Cofre de Pacotes", subtitle: "Tarefas Professor-Aluno, URL Codec & Pack Vault", category: .action, payload: "open_classroom"),
            SayrCommandItem(id: "act_connectivity", title: "Abrir BLE-MIDI & OSC Bridge", subtitle: "Bluetooth MIDI e rede OSC UDP", category: .action, payload: "open_connectivity"),
            SayrCommandItem(id: "act_manual", title: "Abrir Manual Interativo & Glossário", subtitle: "Atalhos, teoria microtonal e guia de uso", category: .action, shortcutHint: "⌘?", payload: "open_manual"),
            SayrCommandItem(id: "act_workbook", title: "Exportar Caderno de Estudo (PDF Multipágina)", subtitle: "Gera workbook vetorial completo", category: .action, payload: "export_workbook"),
            SayrCommandItem(id: "act_drone", title: "Alternar Drone", subtitle: "Liga/desliga pedal contínuo na tônica", category: .action, payload: "toggle_drone"),
            SayrCommandItem(id: "act_iqa_play", title: "Iniciar / Parar Iqa'", subtitle: "Controla o transporte rítmico", category: .action, payload: "toggle_iqa")
        ]

        for m in MicrotonalTheory.maqamat {
            list.append(SayrCommandItem(
                id: "maqam_\(m.id)",
                title: "Maqam \(m.name)",
                subtitle: m.ajnas,
                category: .maqam,
                payload: m.id
            ))
        }
        for iqa in MicrotonalTheory.iqaPatterns {
            list.append(SayrCommandItem(
                id: "iqa_\(iqa.id)",
                title: "Iqa' \(iqa.name) (\(iqa.meterLabel))",
                subtitle: iqa.notePt,
                category: .iqa,
                payload: iqa.id
            ))
        }
        for (idx, item) in setlist.enumerated() {
            list.append(SayrCommandItem(
                id: "setlist_\(item.id.uuidString)",
                title: "Setlist #\(idx + 1): \(item.title)",
                subtitle: "Maqam \(item.maqamId) · \(item.bpm) BPM",
                category: .setlist,
                payload: "\(idx)"
            ))
        }
        for pal in SayrPalette.all {
            list.append(SayrCommandItem(
                id: "theme_\(pal.id)",
                title: "Tema \(pal.fullTitle)",
                subtitle: pal.subtitle,
                category: .theme,
                payload: pal.id
            ))
        }
        return list
    }

    public static func search(query: String, in items: [SayrCommandItem], limit: Int = 24) -> [SayrCommandItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return Array(items.prefix(limit)) }
        let tokens = q.split(separator: " ").map(String.init)
        let scored: [(SayrCommandItem, Int)] = items.compactMap { item in
            let hay = (item.title + " " + item.subtitle + " " + item.category.rawValue).lowercased()
            var score = 0
            for tok in tokens {
                if item.title.lowercased().hasPrefix(tok) { score += 12 }
                else if item.title.lowercased().contains(tok) { score += 7 }
                else if hay.contains(tok) { score += 3 }
                else { return nil }
            }
            return (item, score)
        }
        return scored.sorted { $0.1 > $1.1 }.prefix(limit).map(\.0)
    }
}

// MARK: 2D. Hands-Free Foot Pedal Controller

public enum HandsFreeAction: String, CaseIterable, Identifiable, Codable, Sendable {
    case nextSetlistItem = "Próximo Item do Setlist"
    case prevSetlistItem = "Item Anterior do Setlist"
    case toggleIqa = "Iniciar/Parar Iqa'"
    case toggleVamp = "Iniciar/Parar Vamp"
    case toggleDrone = "Alternar Drone"
    case toggleLooperRecord = "Gravar/Overdub Looper"
    case captureTake = "Capturar Take (TakeLab)"
    case tapTempo = "Tap Tempo"

    public var id: String { rawValue }
}

public struct HandsFreePedalMapping: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var label: String
    public var midiCC: Int? // e.g., 64 (Sustain), 66 (Sostenuto), 67 (Soft)
    public var keyEquivalent: String // e.g., "PageDown", "PageUp", "F5", "F6"
    public var action: HandsFreeAction

    public init(id: UUID = UUID(), label: String, midiCC: Int?, keyEquivalent: String, action: HandsFreeAction) {
        self.id = id
        self.label = label
        self.midiCC = midiCC
        self.keyEquivalent = keyEquivalent
        self.action = action
    }
}

public struct HandsFreePedalConfig: Codable, Sendable {
    public var isEnabled: Bool
    public var mappings: [HandsFreePedalMapping]

    public init(isEnabled: Bool = false, mappings: [HandsFreePedalMapping] = HandsFreePedalConfig.defaultMappings) {
        self.isEnabled = isEnabled
        self.mappings = mappings
    }

    public static let defaultMappings: [HandsFreePedalMapping] = [
        HandsFreePedalMapping(label: "Pedal A (Avançar)", midiCC: 64, keyEquivalent: "PageDown", action: .nextSetlistItem),
        HandsFreePedalMapping(label: "Pedal B (Voltar)", midiCC: 67, keyEquivalent: "PageUp", action: .prevSetlistItem),
        HandsFreePedalMapping(label: "Pedal C (Iqa' Play/Stop)", midiCC: 66, keyEquivalent: "F5", action: .toggleIqa),
        HandsFreePedalMapping(label: "Pedal D (Vamp / Drone)", midiCC: 68, keyEquivalent: "F6", action: .toggleVamp)
    ]

    public func action(forMidiCC cc: Int) -> HandsFreeAction? {
        guard isEnabled else { return nil }
        return mappings.first(where: { $0.midiCC == cc })?.action
    }

    public func action(forKey key: String) -> HandsFreeAction? {
        guard isEnabled else { return nil }
        return mappings.first(where: { $0.keyEquivalent.lowercased() == key.lowercased() })?.action
    }
}

// MARK: 2E. Custom String Tuning Builder

public struct CustomStringSpec: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var openQ: Int // 24-TET quarter-tone (e.g. 120 = C4)
    public var fineCents: Double // -50...+50¢ micro-offset

    public init(id: UUID = UUID(), openQ: Int, fineCents: Double = 0.0) {
        self.id = id
        self.openQ = openQ
        self.fineCents = max(-50.0, min(50.0, fineCents))
    }
}

public struct CustomTuningRecord: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public var name: String
    public var targetInstrument: String // "oud" or "fretlab"
    public var strings: [CustomStringSpec] // index 0 = highest string

    public init(id: String = "custom_\(UUID().uuidString.prefix(8))", name: String, targetInstrument: String, strings: [CustomStringSpec]) {
        self.id = id
        self.name = name
        self.targetInstrument = targetInstrument
        self.strings = strings
    }

    public func toInstrumentTuning() -> InstrumentTuning {
        let courses = strings.enumerated().map { idx, spec in
            let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: spec.openQ)
            let centsTag = abs(spec.fineCents) >= 1.0 ? String(format: "%+.0f¢", spec.fineCents) : ""
            return StringCourse(id: idx, name: "\(idx + 1)ª \(lbl)\(centsTag)", openQ: spec.openQ)
        }
        return InstrumentTuning(
            id: id,
            name: name,
            shortName: name,
            group: "Customizadas",
            description: "Afinação personalizada (\(strings.count) cordas)",
            courses: courses
        )
    }
}
