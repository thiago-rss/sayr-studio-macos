import AppKit
import Combine
import CoreAudio
import Foundation
import SwiftUI

public enum PortalKind: String, CaseIterable, Identifiable, Codable {
    case oud
    case fretlab
    case microlab
    case melograph
    case iqa

    public var id: String { rawValue }

    public var numeral: String {
        switch self {
        case .oud: return "I"
        case .fretlab: return "II"
        case .microlab: return "III"
        case .melograph: return "IV"
        case .iqa: return "V"
        }
    }

    public var title: String {
        switch self {
        case .oud: return "Oud Visualizer"
        case .fretlab: return "Sayr FretLab"
        case .microlab: return "Sayr MicroLab"
        case .melograph: return "Sayr Melograph"
        case .iqa: return "Sayr Iqa' Studio"
        }
    }

    public var shortTitle: String {
        switch self {
        case .oud: return "Oud"
        case .fretlab: return "FretLab"
        case .microlab: return "MicroLab"
        case .melograph: return "Melograph"
        case .iqa: return "Iqa'"
        }
    }

    public var subtitle: String {
        switch self {
        case .oud: return "Braço fretless 24-TET com modulação visual, dedilhado, glissando com vibrato e bancada de estudo."
        case .fretlab: return "Escala trastejada com CAGED, sobreposição de modulação, acordes modais, bends -50¢ e física 60fps."
        case .microlab: return "Teclado 24-TET, editor EDO/Cents ao vivo, diagrama polar 360° e Scala (.scl / .kbm)."
        case .melograph: return "Análise YIN em tempo real e offline (.wav/.mp3/.m4a) com zoom, rolagem e cursor interativo."
        case .iqa: return "Roda rítmica 360° com mixer por peça, modo Base/Ornamentado, sequenciador A→B e MIDI GM."
        }
    }

    public var sfSymbol: String {
        switch self {
        case .oud: return "guitars"
        case .fretlab: return "music.note.list"
        case .microlab: return "hexagon"
        case .melograph: return "waveform.path.ecg"
        case .iqa: return "circle.dashed.inset.filled"
        }
    }
}

public enum WorkbenchTab: String, CaseIterable, Identifiable {
    case about
    case neighbors
    case guide
    case chords
    case tensionDiff
    case taqsimPedal
    case earTrainer
    case tuner
    case repertoire
    case motif

    public var id: String { rawValue }

    public var isCoreTheory: Bool {
        switch self {
        case .about, .neighbors, .guide: return true
        default: return false
        }
    }

    public var title: String {
        switch self {
        case .about: return "Sobre a Escala"
        case .neighbors: return "Escalas Vizinhas"
        case .guide: return "Guia de Estudos"
        case .chords: return "Acordes"
        case .tensionDiff: return "Tensão & Diff"
        case .taqsimPedal: return "Taqsim & Pedal"
        case .earTrainer: return "Ouvido 24-TET"
        case .tuner: return "Afinador & DSP"
        case .repertoire: return "Repertório"
        case .motif: return "Motif & MIDI"
        }
    }

    public var icon: String {
        switch self {
        case .about: return "info.circle"
        case .neighbors: return "arrow.triangle.branch"
        case .guide: return "text.book.closed"
        case .chords: return "square.grid.3x3.fill"
        case .tensionDiff: return "waveform.path.ecg"
        case .taqsimPedal: return "music.note.list"
        case .earTrainer: return "ear"
        case .tuner: return "tuningfork"
        case .repertoire: return "books.vertical"
        case .motif: return "square.and.arrow.up"
        }
    }
}

public struct EarTrainerQuestion {
    public let mode: String
    public let promptTitle: String
    public let correctId: String
    public let correctLabel: String
    public let options: [(id: String, label: String)]
    public let notesQ: [Int]
}

public struct MirrorRitual: Identifiable {
    public let id: String
    public let code: String
    public let title: String
    public let primary: PortalKind
    public let mirror: PortalKind

    public static let presets: [MirrorRitual] = [
        MirrorRitual(id: "intonation", code: "OUD+MEL", title: "Oud + Melograph", primary: .oud, mirror: .melograph),
        MirrorRitual(id: "rhythm", code: "OUD+IQA", title: "Oud + Iqa'", primary: .oud, mirror: .iqa),
        MirrorRitual(id: "luthier", code: "FRT+OUD", title: "FretLab + Oud", primary: .fretlab, mirror: .oud),
        MirrorRitual(id: "micro", code: "MIC+MEL", title: "MicroLab + Melograph", primary: .microlab, mirror: .melograph)
    ]
}

public enum IqaOverlayMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case off
    case compact
    case hidden

    public var id: String { rawValue }

    public var isFloatingCompact: Bool { self == .compact }

    public var label: String {
        switch self {
        case .compact: return "Compacto"
        case .off, .hidden: return "Embutido"
        }
    }
}

public enum IqaDrumMixMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case iqaOnly
    case drumLabOnly
    case both

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .iqaOnly: return "Iqa'"
        case .drumLabOnly: return "DrumLab"
        case .both: return "Ambos"
        }
    }
}

public enum PercussionKitCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case arabicLevant
    case persianOttomanIndia
    case brazilianAfroLatin
    case drumLab

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .arabicLevant: return "Árabe & Levante"
        case .persianOttomanIndia: return "Pérsia, Turquia & Índia"
        case .brazilianAfroLatin: return "Brasil & Afro-Latino"
        case .drumLab: return "Bateria DrumLab"
        }
    }
}

public enum PercussionKitProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case egyptianDarbuka
    case turkishDarbuka
    case clayDoholla
    case classicRiqq
    case sufiBendirDaf
    case persianTombak
    case tablaBaya
    case mridangam
    case cajonPalmas
    case pandeiroZabumba
    case atabaqueAgogo
    case congaClave
    case drumLabAcoustic
    case drumLabJazzBrush
    case drumLabFunkDry
    case drumLabElectronic

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .egyptianDarbuka: return "Darbuka Egípcia (Alumínio)"
        case .turkishDarbuka: return "Darbuka Turca (Cobre Seco)"
        case .clayDoholla: return "Doholla de Barro (Grave)"
        case .classicRiqq: return "Riq Clássico (Platinelas)"
        case .sufiBendirDaf: return "Bendir & Daf Sufi"
        case .persianTombak: return "Tombak Persa (Madeira)"
        case .tablaBaya: return "Tabla & Baya (Hindustani)"
        case .mridangam: return "Mridangam (Carnático)"
        case .cajonPalmas: return "Cajón & Palmas (Flamenco)"
        case .pandeiroZabumba: return "Pandeiro & Zabumba (Brasil)"
        case .atabaqueAgogo: return "Atabaque & Agogô (Ijexá)"
        case .congaClave: return "Conga & Clave (Afro-Cubano)"
        case .drumLabAcoustic: return "DrumLab Acústica (Estúdio)"
        case .drumLabJazzBrush: return "DrumLab Jazz (Vassourinhas)"
        case .drumLabFunkDry: return "DrumLab Funk (Caixa Seca)"
        case .drumLabElectronic: return "DrumLab Eletrônica (808/909)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .egyptianDarbuka: return "Darbuka Eg."
        case .turkishDarbuka: return "Darbuka Tr."
        case .clayDoholla: return "Doholla"
        case .classicRiqq: return "Riq"
        case .sufiBendirDaf: return "Bendir/Daf"
        case .persianTombak: return "Tombak"
        case .tablaBaya: return "Tabla"
        case .mridangam: return "Mridangam"
        case .cajonPalmas: return "Cajón"
        case .pandeiroZabumba: return "Zabumba"
        case .atabaqueAgogo: return "Atabaque"
        case .congaClave: return "Conga"
        case .drumLabAcoustic: return "DrumLab Ac."
        case .drumLabJazzBrush: return "DrumLab Jazz"
        case .drumLabFunkDry: return "DrumLab Funk"
        case .drumLabElectronic: return "DrumLab 808"
        }
    }

    public var category: PercussionKitCategory {
        switch self {
        case .egyptianDarbuka, .turkishDarbuka, .clayDoholla, .classicRiqq, .sufiBendirDaf:
            return .arabicLevant
        case .persianTombak, .tablaBaya, .mridangam:
            return .persianOttomanIndia
        case .cajonPalmas, .pandeiroZabumba, .atabaqueAgogo, .congaClave:
            return .brazilianAfroLatin
        case .drumLabAcoustic, .drumLabJazzBrush, .drumLabFunkDry, .drumLabElectronic:
            return .drumLab
        }
    }

    public static func kits(in category: PercussionKitCategory) -> [PercussionKitProfile] {
        allCases.filter { $0.category == category }
    }
}

public struct StudyScene: Identifiable, Codable, Hashable {
    public let id: UUID
    public var name: String
    public var maqamId: String
    public var rootQ: Int
    public var bpm: Int
    public var a4Hz: Double
    public var iqaId: String
    public var primaryPortal: PortalKind
    public var mirrorPortal: PortalKind?
}

public enum MicroLabQwertyProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto
    case rowZ
    case rowA
    case rowQ
    case row1
    case piano2Row
    case pianoHomeRow
    case linear4Row
    case isomorphic4Row
    case abnt2
    case custom

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: return "Auto (Adaptativo ao Teclado)"
        case .rowZ: return "P1 = Z (Fileira Inferior Z–/ → A → Q → 1)"
        case .rowA: return "P1 = A (Fileira Central A–; → Q → 1 → Z)"
        case .rowQ: return "P1 = Q (Fileira Superior Q–P → 1 → A → Z)"
        case .row1: return "P1 = 1 (Fileira Numérica 1–0 → Q → A → Z)"
        case .piano2Row: return "Piano 2 Fileiras (Z–M + Q–P)"
        case .pianoHomeRow: return "Piano Fileira Central (A–L + W–U)"
        case .linear4Row: return "Contínuo 4 Fileiras (36 passos)"
        case .isomorphic4Row: return "Isomórfico (Quintas × Tons)"
        case .abnt2: return "ABNT2 Brasil (Inclui Ç e acentos)"
        case .custom: return "Personalizado (Mapeamento Livre)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .auto: return "Auto"
        case .rowZ: return "P1 = Z"
        case .rowA: return "P1 = A"
        case .rowQ: return "P1 = Q"
        case .row1: return "P1 = 1"
        case .piano2Row: return "Piano 2F"
        case .pianoHomeRow: return "Piano A–L"
        case .linear4Row: return "4 Fileiras"
        case .isomorphic4Row: return "Isomórfico"
        case .abnt2: return "ABNT2"
        case .custom: return "Custom"
        }
    }

    public var summary: String {
        switch self {
        case .auto: return "Seleciona Piano A–L para 12/24-TET, Contínuo 4 Fileiras para 32/53-TET."
        case .rowZ: return "Começa P1 na fileira inferior (Z X C V B N M , . /) e sobe para A, Q e 1."
        case .rowA: return "Começa P1 na fileira central (A S D F G H J K L ;) e sobe para Q, 1 e Z."
        case .rowQ: return "Começa P1 na fileira superior (Q W E R T Y U I O P) e segue para 1, A e Z."
        case .row1: return "Começa P1 na fileira numérica (1 2 3 4 5 6 7 8 9 0) e desce para Q, A e Z."
        case .piano2Row: return "Duas oitavas cromáticas: Z–M (oitava grave) e Q–P (oitava aguda) com sustenidos acima."
        case .pianoHomeRow: return "Clássico DAW: A S D F G H J K L (brancas) e W E T Y U O P (pretas)."
        case .linear4Row: return "Mapeia até 36 passos microtonais sequenciais de Z–/ até 1–0 sem lacunas."
        case .isomorphic4Row: return "Eixo horizontal por graus vizinhos e fileiras superiores transpostas por quarta/quinta."
        case .abnt2: return "Estende a fileira central com Ç e teclas adjacentes do teclado brasileiro ABNT2."
        case .custom: return "Usa suas teclas personalizadas salvas localmente — clique em Personalizar Teclas para redefinir."
        }
    }
}

public enum MirrorAxisPreference: String {
    case auto
    case horizontal
    case vertical
}

public struct StringVibrationEvent: Identifiable, Hashable {
    public let id: UUID
    public let stringIndex: Int
    public let stepIndex: Int
    public let pitchClassQ: Int
    public let frequencyHz: Double
    public let startedAt: TimeInterval
    public let amplitude: Double
    public let isSympathetic: Bool

    public init(
        stringIndex: Int,
        stepIndex: Int,
        pitchClassQ: Int,
        frequencyHz: Double,
        startedAt: TimeInterval,
        amplitude: Double = 1.0,
        isSympathetic: Bool = false
    ) {
        self.id = UUID()
        self.stringIndex = stringIndex
        self.stepIndex = stepIndex
        self.pitchClassQ = pitchClassQ
        self.frequencyHz = frequencyHz
        self.startedAt = startedAt
        self.amplitude = amplitude
        self.isSympathetic = isSympathetic
    }
}

public struct SayrPackDocument: Codable {
    public var schema: String = "sayrpack/v3"
    public var source: String = "sayr-macos-native"
    public var entityId: String
    public var rootQ: Int
    public var bpm: Int
    public var a4Hz: Double
    public var iqaId: String?
    public var themeId: String?
    public var architectureId: String?
    public var temperamentId: String?
    public var customCentsTable: [Double]? = nil
    public var useCustomCentsMode: Bool? = nil
    public var iqaSecondaryId: String? = nil
    public var iqaSequencerMode: Int? = nil
    public var selectedIRPresetId: Int? = nil
    public var selectedDossierId: String? = nil
    public var markdownNote: String? = nil
    // v23–v28 fields (optional for backward compatibility)
    public var vibratoRateHz: Double? = nil
    public var vibratoDepthCents: Double? = nil
    public var portamentoGlideMs: Double? = nil
    public var compThresholdDb: Double? = nil
    public var compRatio: Double? = nil
    public var compMakeupDb: Double? = nil
    public var iqaRegionalFeelId: String? = nil
    public var iqaCountInBars: Int? = nil
    public var midiMpeRangeSemitones: Int? = nil
    // v29–v34 fields (sayrpack/v3 Web ↔ macOS sync)
    public var fretCount: Int? = nil
    public var hybridPickAttack: Double? = nil
    public var hybridBodyResonance: Double? = nil
    public var scenes: [StudyScene]? = nil
}

private struct PersistedPrefs: Codable {
    var maqamId: String
    var rootQ: Int
    var bpm: Int
    var a4Hz: Double
    var iqaId: String
    var paletteId: String
    var architectureId: String?
    var temperamentId: String?
    var neckLabelModeId: String?
    var leftHandedMode: Bool?
    var oudTuningId: String
    var guitarTuningId: String
    var scenes: [StudyScene]
    // v7.0 Auto-Save fields
    var lastPortalId: String?
    var workbenchHeight: Double?
    var rishaPosition: Double?
    var roomAmbience: Double?
    var irMix: Double?
    var instrumentGain: Double?
    var droneBusGain: Double?
    var percussionGain: Double?
    var dumGain: Double?
    var takGain: Double?
    var kaGain: Double?
    var riqqGain: Double?
    var eqLowDb: Double?
    var eqMidDb: Double?
    var eqHighDb: Double?
    var iqaPolyrhythmLayer: Int?
    var iqaSwingAmount: Double?
    var showIntiqalOverlay: Bool?
    var showOudFingering: Bool?
    var artisticFormOverride: String?
    var acousticTimbreId: String?
    var droneTimbreId: String?
    var sympatheticResonance: Double?
    var colorblindModeId: String?
    var highContrastEnabled: Bool?
    var showOudToneGuides: Bool?
    var showOudSemitoneGuides: Bool?
    var showOudQuarterToneGuides: Bool?
    var fretInlayStyleId: String?
    var iqaOverlayModeId: String?
    var iqaDrumMixModeId: String?
    var percussionKitId: String?
    var drumLabCoupled: Bool?
    var drumLabGain: Double?
}

public struct ActiveEntitySnapshot {
    public let mode: EntityMode
    public let title: String
    public let shortName: String
    public let subtitle: String
    public let description: String
    public let steps24: [Int]
    public let orderedIntervalsQ: [Int]
    public let degrees: [String]
    public let ghammazQ: Int
    public let traditionalRootQ: Int
    public let centsDev: [Int: Double]
    public let bridgeMaqamId: String?
    public let bridgeText: String?
    public let cadence: CadenceDefinition?
    public let activeCadenceStep: CadenceStep?
    public let activeRootOffsetQ: Int

    public func contains(quarterToneFromRoot q: Int) -> Bool {
        let mod = ((q % 24) + 24) % 24
        return steps24.contains(mod)
    }

    public func degreeLabel(forRelativeQ relQ: Int) -> String? {
        let mod = ((relQ % 24) + 24) % 24
        if let idx = steps24.firstIndex(of: mod) {
            if idx < degrees.count { return degrees[idx] }
            return "\(idx + 1)" + (mod % 2 != 0 ? "-" : "")
        }
        return nil
    }
}

public struct DetectedMaqamMatch: Identifiable, Hashable {
    public let id: String
    public let maqam: MaqamDefinition
    public let scorePct: Int
    public let matchedDegrees: Int
}

/// Modos de Posição Pedagógica do Oud (Paridade 1:1 Web App-Oud-Visualizer)
public enum OudPositionMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case firstPos
    case secondPos
    case thirdPos
    case movableBox
    case fullNeck

    public var id: String { rawValue }

    public var shortTitle: String {
        switch self {
        case .firstPos: return "I · 1ª Pos (Pestana)"
        case .secondPos: return "II · 2ª Pos (Média)"
        case .thirdPos: return "III · 3ª Pos (Tampo)"
        case .movableBox: return "Shape Móvel"
        case .fullNeck: return "Espelho Todo"
        }
    }

    public var compactLabel: String {
        switch self {
        case .firstPos: return "1ª Pos"
        case .secondPos: return "2ª Pos"
        case .thirdPos: return "3ª Pos"
        case .movableBox: return "Shape Móvel"
        case .fullNeck: return "Espelho Todo"
        }
    }

    public func rangeQ(boxAnchorQ: Int) -> ClosedRange<Int> {
        switch self {
        case .firstPos: return 0...8
        case .secondPos: return 4...12
        case .thirdPos: return 10...20
        case .movableBox:
            let lo = max(1, min(18, boxAnchorQ))
            return lo...min(24, lo + 6)
        case .fullNeck: return 0...24
        }
    }

    public func thumbAnchorQ(boxAnchorQ: Int) -> Int {
        switch self {
        case .firstPos: return 3
        case .secondPos: return 6
        case .thirdPos: return 11
        case .movableBox: return min(24, max(2, boxAnchorQ + 1))
        case .fullNeck: return 3
        }
    }

    public func finger1AnchorQ(boxAnchorQ: Int) -> Int {
        switch self {
        case .firstPos: return 2
        case .secondPos: return 4
        case .thirdPos: return 10
        case .movableBox: return max(1, min(18, boxAnchorQ))
        case .fullNeck: return 2
        }
    }
}

/// Modos da Barra de Clareza do Oud (Paridade Web: Livre | Posição | 1ª Oitava | Espelho Todo)
public enum OudClarityMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case free
    case position
    case firstOctave
    case fullNeck

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .free: return "Livre"
        case .position: return "Posição"
        case .firstOctave: return "1ª Oitava"
        case .fullNeck: return "Espelho Todo"
        }
    }
}

/// Modos da Barra de Clareza do FretLab (Paridade Web: Livre | Posição | 1ª Oitava | Braço Todo)
public enum FretDisplayClarityMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case free
    case position
    case firstOctave
    case fullNeck

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .free: return "Livre"
        case .position: return "Posição"
        case .firstOctave: return "1ª Oitava"
        case .fullNeck: return "Braço Todo"
        }
    }
}

/// Modo de Trastes do FretLab (12-TET padrão vs 24-TET com guias microtonais)
public enum FretMicroMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case frets12
    case frets24

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .frets12: return "12-TET"
        case .frets24: return "24-TET"
        }
    }
}

/// Marcações de Casa (Inlays) autorais inspiradas na luteria clássica — desacopladas do tema visual
public enum FretInlayStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case crownTrapezoids
    case marquetryBlocks
    case obliqueArrows
    case constellation
    case continuousFiligree
    case splitFlags
    case bassOffsetDots
    case motherOfPearlDots
    case none

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .crownTrapezoids: return "Coroas Trapezoidais · Luteria Clássica"
        case .marquetryBlocks: return "Blocos de Marchetaria · Moldura Dupla"
        case .obliqueArrows: return "Flechas Oblíquas · Corte Direcional"
        case .constellation: return "Constelação · Astrolábio & Órbitas"
        case .continuousFiligree: return "Filigrana Contínua · Fio de Latão"
        case .splitFlags: return "Bandeiras Bipartidas · Espelho Duplo"
        case .bassOffsetDots: return "Pontos Marginais · Linha dos Bordões"
        case .motherOfPearlDots: return "Pontos Clássicos · Madrepérola"
        case .none: return "Escala Limpa · Sem Marcação"
        }
    }

    public static func fromPersisted(_ raw: String) -> FretInlayStyle {
        if let exact = FretInlayStyle(rawValue: raw) { return exact }
        switch raw {
        case "trapezoids": return .crownTrapezoids
        case "blocks": return .marquetryBlocks
        case "sharkfins": return .obliqueArrows
        case "birds": return .constellation
        case "treeOfLife": return .continuousFiligree
        case "splitBlocks": return .splitFlags
        case "offsetDots": return .bassOffsetDots
        case "classicDots": return .motherOfPearlDots
        default: return .crownTrapezoids
        }
    }
}

@MainActor
/// Telemetria de alta frequência isolada (VU, pico, vozes) para evitar redraws globais em Tela Dividida.
public final class StudioTelemetry: ObservableObject {
    @Published public var peakLevel: Float = 0
    @Published public var rmsLevel: Float = 0
    @Published public var activeVoices: Int = 0
    @Published public var cpuLoad: Float = 0
    @Published public var lufsMomentary: Float = -60
}

/// Snapshot reversível para Undo/Redo nos estúdios melódicos (Oud, FretLab, MicroLab, Melograph).
public struct MelodicEditSnapshot: Equatable {
    public let maqamId: String
    public let rootQ: Int
    public let temperament: TemperamentProfile
    public let oudTuningId: String
    public let fretTuningId: String
    public let customCentsTable: [Double]
}

@MainActor
public final class StudioState: ObservableObject {
    public let telemetry = StudioTelemetry()
    @Published public var canUndoMelodic: Bool = false
    @Published public var canRedoMelodic: Bool = false
    @Published public var modalBackingTrackEnabled: Bool = false
    @Published public var smartCompanionEnabled: Bool = false
    @Published public var smartCompanionSuggestedMaqam: String? = nil
    @Published public var cloudSyncStatus: String = ""
    public let referenceAudio = SayrReferenceAudioEngine()
    private var lastCompanionAutoSwitchAt: TimeInterval = 0
    private var melodicUndoStack: [MelodicEditSnapshot] = []
    private var melodicRedoStack: [MelodicEditSnapshot] = []
    private var pendingAudioWorkItems: [DispatchWorkItem] = []
    @Published public var inSanctuary: Bool = true
    @Published public var activePortal: PortalKind = .oud
    @Published public var mirrorOpen: Bool = false
    @Published public var mirrorPortal: PortalKind = .melograph
    @Published public var mirrorAxisPref: MirrorAxisPreference = .auto
    @Published public var mirrorRatio: CGFloat = 0.54
    @Published public var railExpanded: Bool = true
    @Published public var zenMode: Bool = false

    @Published public var entityMode: EntityMode = .free
    @Published public var maqamId: String = "rast"
    @Published public var selectedJinsId: String = "jins_rast"
    @Published public var selectedScaleId: String = "scale_ionian"
    @Published public var selectedChordId: String = "chord_neutral"
    @Published public var selectedCadenceId: String = "cad_rast_classic"
    @Published public var activeCadenceStepIndex: Int = 0
    @Published public var customScalaMaqam: MaqamDefinition? = nil
    @Published public var rootQ: Int = 0
    @Published public var bpm: Int = 108
    @Published public var a4Hz: Double = 440.0
    @Published public var iqaId: String = "maqsum"
    @Published public var rhythmRegionFilter: String = "all"
    @Published public var activeIqaBeats: [IqaBeatKind] = MicrotonalTheory.iqaPatterns[0].beats
    @Published public var paletteId: String = "damascus_oud"
    @Published public var architecture: SayrArchitecture = .fluid
    @Published public var artisticFormOverride: String = "auto"
    @Published public var temperament: TemperamentProfile = .tet24
    @Published public var oudTuningId: String = "arabic_cc"
    @Published public var guitarTuningId: String = "std_e"
    @Published public var fretCount: Int = 24

    // Instrument Stage, Separate Staff & Bottom Deck Controls (v9.0 Web Parity)
    @Published public var showStaffAboveNeck: Bool = true
    @Published public var neckLabelMode: NeckLabelMode = .notes
    @Published public var showNeckGuides: Bool = true
    @Published public var showOudToneGuides: Bool = true
    @Published public var showOudSemitoneGuides: Bool = true
    @Published public var showOudQuarterToneGuides: Bool = true
    @Published public var fretLuthierSheetOpen: Bool = false
    @Published public var leftHandedMode: Bool = false
    @Published public var showIntiqalOverlay: Bool = false
    @Published public var intiqalTargetMaqamId: String = "hijaz"
    @Published public var showOudFingering: Bool = false
    @Published public var oudClarityMode: OudClarityMode = .position
    @Published public var oudPositionMode: OudPositionMode = .firstPos
    @Published public var oudBoxAnchorQ: Int = 4
    @Published public var fretPositionFilter: Int = 0
    @Published public var fretDisplayClarityMode: FretDisplayClarityMode = .position
    @Published public var fretWindowStart: Int = 0
    @Published public var fretWindowSpan: Int = 5
    @Published public var fretMicroMode: FretMicroMode = .frets12
    @Published public var fretInlayStyle: FretInlayStyle = .crownTrapezoids
    @Published public var iqaOverlayMode: IqaOverlayMode = .off
    @Published public var iqaDrumMixMode: IqaDrumMixMode = .iqaOnly
    @Published public var percussionKit: PercussionKitProfile = .egyptianDarbuka
    @Published public var drumLabCoupled: Bool = false
    @Published public var drumLabGain: Double = 0.78
    @Published public var drumLabKickGain: Double = 0.90
    @Published public var drumLabSnareGain: Double = 0.80
    @Published public var drumLabHatGain: Double = 0.70
    @Published public var rishaTremoloEnabled: Bool = false
    @Published public var oudStringAtlasEnabled: Bool = false
    @Published public var fretTensionHeatEnabled: Bool = false
    @Published public var riffRecorderActive: Bool = false
    @Published public var riffRecorderNotes: [MotifStep] = []
    @Published public var stagePerformanceMode: Bool = false
    @Published public var workbenchOpen: Bool = false
    @Published public var workbenchHeight: CGFloat = 248
    @Published public var activeWorkbenchTab: WorkbenchTab = .about
    @Published public var highlightedChordId: String? = nil
    @Published public var highlightedChordSteps: Set<Int> = []
    @Published public var activeStaffPitchQ: Int? = nil

    // Musical QWERTY Keyboard (Onda A + MicroLab Multi-Profile & Custom Bindings + Sustain)
    @Published public var qwertyPlayEnabled: Bool = true
    @Published public var qwertyOctaveShift: Int = 0 // -1, 0, +1
    @Published public var microLabSustainEnabled: Bool = false
    @Published public var microLabQwertyProfile: MicroLabQwertyProfile = .auto
    @Published public var microLabCustomQwertyBindings: [Int: String] = [:]
    @Published public var microLabQwertyLearnStep: Int? = nil
    public var microLabKeyHandler: ((Character) -> Bool)? = nil

    // Ear Trainer 24-TET State
    @Published public var earTrainerMode: String = "maqam"
    @Published public var earQuestion: EarTrainerQuestion? = nil
    @Published public var earScore: Int = 0
    @Published public var earTotal: Int = 0
    @Published public var earStreak: Int = 0
    @Published public var earFeedback: String? = nil

    // Playable Repertoire & Taqsim Coach State
    @Published public var playingPhraseId: String? = nil
    @Published public var activePhraseStepIndex: Int = -1
    @Published public var taqsimActiveAct: Int = 0

    // SayrDSP Core Phase 4: C++20 Lock-Free Engine + 5 Physical Models + Sympathetic Strings + 3-Texture Drone + Osciloscópio
    @Published public var acousticTimbre: AcousticTimbre = .oud
    @Published public var droneTimbre: DroneTimbre = .bourdon
    @Published public var sympatheticResonance: Double = 0.32
    @Published public var rishaPosition: Double = 0.42
    @Published public var roomAmbience: Double = 0.24
    @Published public var irMix: Double = 0.58
    @Published public var courseDetuneCents: Double = 2.2
    @Published public var exciterProfile: ExciterProfile = .risha
    @Published public var rhythmHumanize: Double = 0.25
    @Published public var smartDroneFollowModulation: Bool = false
    @Published public var takhtEnsembleEnabled: Bool = false
    @Published public var stereoMicPosition: Double = 0.35
    @Published public var stereoWidth: Double = 1.0
    @Published public var highContrastEnabled: Bool = false
    @Published public var colorblindMode: SayrColorblindMode = .off
    @Published public var studyPackNote: String = ""
    @Published public var activeEtude: StudyEtude? = nil
    @Published public var followAlongSession: FollowAlongSession? = nil
    @Published public var followAlongActive: Bool = false
    @Published public var customIRName: String? = nil
    @Published public var customIRTaps: Int = 192
    @Published public var instrumentGain: Double = 1.0
    @Published public var droneBusGain: Double = 1.0
    @Published public var percussionGain: Double = 1.0
    @Published public var eqLowDb: Double = 0.0
    @Published public var eqMidDb: Double = 0.0
    @Published public var eqHighDb: Double = 0.0
    @Published public var mixerSheetOpen: Bool = false
    @Published public var dspPeakLevel: Float = 0.0
    @Published public var dspRmsLevel: Float = 0.0
    @Published public var dspActiveVoices: Int = 0
    @Published public var dspCpuLoad: Float = 0.0
    @Published public var dspGainReductionDb: Float = 0.0

    // v23.0 Expressive DSP: LFO Vibrato, Portamento Glide, Soft-Knee Master Compressor
    @Published public var vibratoRateHz: Double = 5.2
    @Published public var vibratoDepthCents: Double = 0.0
    @Published public var portamentoGlideMs: Double = 0.0
    @Published public var compThresholdDb: Double = -8.0
    @Published public var compRatio: Double = 2.4
    @Published public var compMakeupDb: Double = 0.0
    @Published public var dspWaveform: [Float] = [Float](repeating: 0.0, count: 128)
    @Published public var dspSpectrum: [Float] = [Float](repeating: 0.0, count: 32)
    @Published public var dspSpectrumHistory: [[Float]] = []
    @Published public var selectedIRPresetId: Int = 0
    @Published public var visualizerShowSpectrum: Bool = false
    @Published public var visualizerMode: Int = 0 // 0 = Osciloscópio, 1 = Espectro FFT, 2 = Waterfall
    @Published public var intiqalMapOpen: Bool = false
    @Published public var audioHardware: CoreAudioHardwareStatus = CoreAudioHAL.queryHardwareStatus()

    // Iqa' Studio Depth (Onda B: Per-Piece Mixer, Asl vs Muzakhraf, A->B Sequencer)
    @Published public var iqaPolyrhythmLayer: Int = 0
    @Published public var iqaSwingAmount: Double = 0.0
    @Published public var dumGain: Double = 1.0
    @Published public var takGain: Double = 1.0
    @Published public var kaGain: Double = 0.90
    @Published public var riqqGain: Double = 0.85
    @Published public var iqaOrnamented: Bool = false // false = Asl (Básico), true = Muzakhraf (Ornamentado)
    @Published public var iqaSequencerAB: Bool = false
    @Published public var iqaSecondaryId: String = "baladi"
    @Published public var iqaTertiaryId: String = "saidi"
    @Published public var iqaSequencerMode: Int = 0 // 0 = Off, 1 = A->B, 2 = A->B->C
    @Published public var iqaActiveSlot: Int = 0 // 0 = A, 1 = B, 2 = C
    @Published public var iqaActiveSlotB: Bool = false
    @Published public var iqaAutoFill: Bool = false
    @Published public var iqaStepMicroMs: [Double] = Array(repeating: 0.0, count: 16)
    @Published public var midiVirtualOutEnabled: Bool = false
    @Published public var midiClockOutEnabled: Bool = false

    // MicroLab Depth (Onda B: .kbm Mapping + Live Custom EDO/Cents Editor)
    @Published public var kbmMapping: ScalaKeyboardMapping = ScalaKeyboardMapping()
    @Published public var customEdoDivisions: Int = 24
    @Published public var customCentsTable: [Double] = [0, 200, 350, 500, 700, 900, 1050, 1200]
    @Published public var useCustomCentsMode: Bool = false

    // Melograph Depth (Onda B: Offline Audio Analysis + Zoom/Scroll + Interactive Cursor)
    @Published public var melographFrozen: Bool = false
    @Published public var offlineAnalysis: OfflinePitchAnalysis? = nil
    @Published public var melographZoom: Double = 1.0
    @Published public var melographScroll: Double = 0.0
    @Published public var melographCursorSec: Double = 0.0

    // v24.0 Melograph Pro: A/B Temperament Overlay & Live Jins Intonation Stability
    @Published public var melographCompareTemperament: TemperamentProfile? = nil
    @Published public var degreeIntonationStats: [DegreeIntonationStat] = []
    @Published public var melographOverallStability: Int = 100

    // v25.0 Iqa' Pro: Regional Humanization, A→B→C→Break Chain, Count-in & Ornaments
    @Published public var iqaRegionalFeel: IqaRegionalFeel = .neutral
    @Published public var iqaChainEnabled: Bool = false
    @Published public var iqaChainSlots: [IqaChainSlot] = IqaChainSlot.defaultChain
    @Published public var iqaChainSlotIndex: Int = 0
    @Published public var iqaChainRepeatCounter: Int = 0
    @Published public var iqaCountInBars: Int = 0
    @Published public var iqaCountInRemaining: Int = 0
    @Published public var iqaSubdivisionOrnament: IqaSubdivisionOrnament = .none

    // v26.0 Academia Viva & Traditional Repertoire Notebook
    @Published public var activeLessonValidationId: String? = nil
    @Published public var lessonValidatedDegrees: Set<Int> = []
    @Published public var selectedRepertoireId: String = TraditionalRepertoireCatalog.pieces[0].id
    @Published public var repertoireLoopStart: Int = 1
    @Published public var repertoireLoopEnd: Int = 4
    @Published public var repertoirePlaying: Bool = false
    @Published public var repertoireActiveMeasure: Int = 1

    // Motif Studio (Capture from Neck + 14-bit Microtonal MIDI & MusicXML 4.0)
    @Published public var motifSteps: [MotifStep] = [
        MotifStep(offsetQ: 0, beats: 1.0),
        MotifStep(offsetQ: 4, beats: 0.5),
        MotifStep(offsetQ: 7, beats: 0.5),
        MotifStep(offsetQ: 10, beats: 1.0),
        MotifStep(offsetQ: 14, beats: 1.0),
        MotifStep(offsetQ: 10, beats: 0.5),
        MotifStep(offsetQ: 7, beats: 0.5),
        MotifStep(offsetQ: 4, beats: 1.0),
        MotifStep(offsetQ: 0, beats: 2.0)
    ]
    @Published public var motifRecording: Bool = false
    @Published public var motifStepDuration: Double = 1.0

    @Published public var droneEnabled: Bool = false
    @Published public var droneVolume: Double = 0.45
    @Published public var transportRunning: Bool = false
    @Published public var currentIqaStep: Int = 0
    @Published public var micListening: Bool = false
    @Published public var micCaptureLatencyMs: Double = 0.0
    // v35–v38 Pro Input, Spectrogram, Smart Practice & Cloud Sync
    @Published public var availableInputDevices: [CoreAudioInputDevice] = []
    @Published public var selectedInputDeviceID: AudioDeviceID = 0
    @Published public var micPreprocess: MicInputPreprocessConfig = MicInputPreprocessConfig()
    @Published public var micInputPeak: Float = 0.0
    @Published public var micInputRms: Float = 0.0
    @Published public var micInputClipped: Bool = false
    @Published public var isCalibratingRoom: Bool = false
    @Published public var activeLiveJinsLabel: String = ""
    @Published public var activeLiveJinsSteps: Set<Int> = []
    @Published public var melographShowSpectrogram: Bool = true
    @Published public var melographSpectrumHistory: [[Float]] = []
    @Published public var iqaBpmRampEnabled: Bool = false
    @Published public var iqaBpmRampStep: Int = 4
    @Published public var iqaBpmRampEveryCycles: Int = 2
    @Published public var iqaBpmRampTarget: Int = 140
    @Published public var iqaBpmRampCycleCounter: Int = 0
    @Published public var iqaCycleCounter: Int = 0
    @Published public var practiceSpeedFactor: Double = 1.0
    @Published public var lastCloudSyncStatus: String = ""

    // Real-time WAV Recording State
    @Published public var isRecording: Bool = false
    @Published public var recordingSeconds: Int = 0
    @Published public var recordingMarkerCount: Int = 0
    @Published public var lastTake: RecordedTake? = nil

    // CoreMIDI Live State & MPE (±48st, Aftertouch, CC74 Slide)
    @Published public var midiDevices: [String] = []
    @Published public var midiLiveStatus: String = "MIDI: aguardando"
    @Published public var midiMpeEnabled: Bool = true
    @Published public var midiMpeRangeSemitones: Int = 48

    // Overlays & Drawers
    @Published public var commandMirrorOpen: Bool = false
    @Published public var themeGalleryOpen: Bool = false
    @Published public var studyDrawerOpen: Bool = false
    @Published public var chordDictionaryOpen: Bool = false
    @Published public var scenesSheetOpen: Bool = false
    @Published public var selectedDossierId: String = StudyDossierLibrary.all[0].id
    @Published public var studyChapterFilter: String = "Todos"

    @Published public var whisperMessage: String? = nil
    @Published public var lastPlayedLabel: String = "—"
    @Published public var lastPlayedHz: Double = 0.0
    @Published public var pitchHistory: [PitchSample] = []

    // 60fps Animated String & Acoustic Physics State
    @Published public var oudLastPluckedCourse: Int = -1
    @Published public var oudLastPluckedStep: Int = -1
    @Published public var oudLastPluckedPitchClassQ: Int = -1
    @Published public var oudVibrations: [StringVibrationEvent] = []

    @Published public var fretLastPluckedString: Int = -1
    @Published public var fretLastPluckedFret: Int = -1
    @Published public var fretLastPluckedPitchClass: Int = -1
    @Published public var guitarVibrations: [StringVibrationEvent] = []

    @Published public var lastDrumHitAt: TimeInterval = 0
    @Published public var lastDrumHitKind: IqaBeatKind = .dum
    @Published public var lastIqaStepAt: TimeInterval = 0
    @Published public var lastRiqqHitAt: TimeInterval = 0
    @Published public var lastIqaWasFill: Bool = false

    @Published public var microOctaveBaseQ: Int = 120
    @Published public var newSceneName: String = ""
    @Published public var cmdQuery: String = ""

    @Published public var scenes: [StudyScene] = [
        StudyScene(id: UUID(), name: "Rast em C · 108 BPM", maqamId: "rast", rootQ: 0, bpm: 108, a4Hz: 440, iqaId: "maqsum", primaryPortal: .oud, mirrorPortal: .melograph),
        StudyScene(id: UUID(), name: "Bayati em D · Sama'i", maqamId: "bayati", rootQ: 4, bpm: 92, a4Hz: 440, iqaId: "samai", primaryPortal: .oud, mirrorPortal: .iqa),
        StudyScene(id: UUID(), name: "Hijaz Kar em C · Jurjina", maqamId: "hijaz_kar", rootQ: 0, bpm: 112, a4Hz: 440, iqaId: "jurjina", primaryPortal: .microlab, mirrorPortal: .melograph)
    ]

    public let audio = SayrAudioEngine()
    public let midi = SayrMidiEngine()
    public let analytics = StudyAnalyticsStore()
    public let looper = MultitrackLooperEngine()

    // v29–v34 Pro Studio State
    @Published public var hybridPickAttack: Double = 0.32
    @Published public var hybridBodyResonance: Double = 0.38
    @Published public var intiqalReport: IntiqalAnalysisReport? = nil
    @Published public var importedRepertoirePieces: [RepertoirePiece] = []
    @Published public var onboardingSheetOpen: Bool = false
    @Published public var auv3SheetOpen: Bool = false
    // v42.0 Roadmap Pillars 1–6 Pro State
    @Published public var fxRack: SayrFXRackSettings = SayrFXRackSettings()
    @Published public var dspLufsMomentary: Float = -70.0
    @Published public var soundBodyAtmosphere: SoundBodyAtmosphere = .obsidianGold
    @Published public var showSayrFlowOverlay: Bool = false
    @Published public var showAjnasHighlightOverlay: Bool = false
    @Published public var showHarmonicNodesOverlay: Bool = false
    @Published public var iqaArranger: IqaSectionArranger = IqaSectionArranger()
    @Published public var iqaArrangerEnabled: Bool = false
    @Published public var iqaCulturalSwing: IqaCulturalSwingPreset = .straight
    @Published public var activeArrangerSectionIndex: Int = 0
    private var activeArrangerBpmOffset: Int = 0
    @Published public var regionalIntonationSchool: RegionalIntonationSchool = .cairo
    @Published public var realtimeMaqamMatches: [MaqamMatchCandidate] = []
    @Published public var proEarTrainer: MicrotonalEarTrainerEngine = MicrotonalEarTrainerEngine()
    @Published public var proEarFeedback: String? = nil
    @Published public var isMicTakeRecording: Bool = false
    @Published public var playingTakeLabId: UUID? = nil
    public var microLabKeyUpHandler: ((Character) -> Void)? = nil
    public var microLabModifierKeyHandler: ((Character, Double, Double) -> Bool)? = nil

    // v43.0 Full Web Parity Suite (7 Pillars)
    @Published public var fretFingeringSystem: FretFingeringSystem = .none
    @Published public var fretSelectedBoxIndex: Int = 0
    @Published public var fretClarityMode: FretClarityMode = .all
    @Published public var fretLineModeEnabled: Bool = false
    @Published public var fretLineStringIndex: Int = 0
    @Published public var fretLineIncludeAdjacent: Bool = true
    @Published public var fretVoicingStyle: GuitarVoicingStyle = .drop2
    @Published public var fretSelectedVoicingIndex: Int = -1
    @Published public var fretModalDiffTargetId: String = "hijaz"
    @Published public var fretPedagogyPanelOpen: Bool = false

    @Published public var vampPresetId: String = VampCatalog.presets[0].id
    @Published public var vampPlaying: Bool = false
    @Published public var vampActiveEventIndex: Int = 0
    @Published public var setlistStore: SetlistStore = SetlistStore()
    @Published public var handsFreeConfig: HandsFreePedalConfig = HandsFreePedalConfig()
    @Published public var customTunings: [CustomTuningRecord] = []
    @Published public var stageWorkflowSheetOpen: Bool = false

    @Published public var polyCqtFrame: PolyChordFrame? = nil
    @Published public var takeLabTakes: [TakeLabTake] = []
    @Published public var takeLabCompareAId: UUID? = nil
    @Published public var takeLabCompareBId: UUID? = nil
    @Published public var takeLabComparison: TakeComparisonResult? = nil

    public let oscBridge = SayrOSCBridge()
    public let bleMidi = SayrBLEMidiManager()
    @Published public var connectivitySheetOpen: Bool = false

    @Published public var appLanguage: SayrLanguage = .ptBR

    @Published public var classroomVaultSheetOpen: Bool = false
    @Published public var activeAssignment: ClassroomAssignment? = nil
    @Published public var vaultPacks: [SayrVaultPack] = SayrVaultPack.curatedDefaults
    internal var vampTask: Task<Void, Never>?

    private let realtimeMaqamDetector = RealtimeMaqamDetector()
    private var transportTimer: DispatchSourceTimer?
    private let transportQueue = DispatchQueue(label: "labs.sayraudio.transport.clock", qos: .userInteractive)
    private var recordingTimer: Timer?
    private var meterTimer: Timer?
    private var keyMonitor: Any?
    private var keyUpMonitor: Any?
    private var tapTimes: [Date] = []
    private var whisperTask: Task<Void, Never>?
    private var previewTask: Task<Void, Never>?
    private var lastIntonationStatsAt: TimeInterval = 0.0
    private let prefsKey = "labs.sayraudio.studio.macos.prefs.v7"

    public init() {
        loadPersistedPrefs()
        loadParitySuitePrefs()
        loadMicroLabQwertyCustomBindings()
        coerceTimbreForActivePortal(silent: true)
        syncAcousticModel()
        syncMixerAndEQ()
        syncDrumMix()
        installQwertyKeyboardMonitor()
        startTelemetryMeterTimer()
        wireConnectivityBridges()

        refreshInputDevices()
        audio.updateMicPreprocess(micPreprocess)

        audio.onMicPitch = { [weak self] sample in
            MainActor.assumeIsolated {
                self?.appendPitchSample(sample)
            }
        }
        audio.onMicLatencyUpdated = { [weak self] latencyMs in
            MainActor.assumeIsolated {
                self?.micCaptureLatencyMs = latencyMs
            }
        }
        audio.onMicLevelUpdated = { [weak self] peak, rms, clipped in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.micInputPeak = peak
                self.micInputRms = rms
                self.micInputClipped = clipped
            }
        }
        audio.onMicSpectrumUpdated = { [weak self] bands in
            MainActor.assumeIsolated {
                guard let self, !self.melographFrozen else { return }
                self.melographSpectrumHistory.append(bands)
                if self.melographSpectrumHistory.count > 120 {
                    self.melographSpectrumHistory.removeFirst(self.melographSpectrumHistory.count - 120)
                }
            }
        }
        audio.onMicError = { [weak self] message in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.micListening = false
                self.micCaptureLatencyMs = 0.0
                self.micInputPeak = 0.0
                self.micInputRms = 0.0
                self.micInputClipped = false
                self.whisper(message)
            }
        }
        audio.onMicStateChanged = { [weak self] active in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.micListening = active
                if !active {
                    self.micCaptureLatencyMs = 0.0
                    self.micInputPeak = 0.0
                    self.micInputRms = 0.0
                    self.micInputClipped = false
                }
                self.whisper(active ? "Microfone YIN de baixa latência ativo" : "Microfone pausado")
            }
        }

        midi.getA4Hz = { [weak self] in
            self?.a4Hz ?? 440.0
        }
        midi.onDevicesChanged = { [weak self] names in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.midiDevices = names
                self.midiLiveStatus = names.isEmpty ? "MIDI: pronto" : "MIDI: \(names[0])"
            }
        }
        midi.onNoteOn = { [weak self] evt in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.audio.setPitchBend(cents: 0.0)
                self.audio.playPluck(frequencyHz: evt.frequencyHz, velocity: evt.velocity)
                let bendStr = abs(evt.bendCents) >= 1.0 ? String(format: " (%+.0f¢)", evt.bendCents) : ""
                self.midiLiveStatus = "MIDI Ch\(evt.channel): \(evt.noteLabel)\(bendStr)"
                let sample = PitchSample(
                    timestamp: Date().timeIntervalSince1970,
                    frequencyHz: evt.frequencyHz,
                    quarterTone: evt.quarterTone,
                    centsDeviation: evt.bendCents,
                    noteLabel: evt.noteLabel
                )
                self.appendPitchSample(sample)
            }
        }
        midi.onPitchBend = { [weak self] ch, bendCents in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.audio.setPitchBend(cents: bendCents)
                if abs(bendCents) >= 2.0 {
                    self.midiLiveStatus = String(format: "MPE Ch%d Bend: %+.0f¢", ch, bendCents)
                }
            }
        }
        midi.onExpression = { [weak self] _, pressure, slide in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.audio.setExpression(pressure: pressure, slide: slide)
            }
        }
        midi.onNoteOff = { [weak self] _, hz in
            Task { @MainActor [weak self] in
                self?.audio.noteOff(frequencyHz: hz)
            }
        }
        midi.onSustainPedal = { [weak self] pressed in
            Task { @MainActor [weak self] in
                self?.setMicroLabSustain(pressed)
            }
        }
    }

    // MARK: - Live dBFS & Momentary LUFS Telemetry Timer (18 Hz)

    private func startTelemetryMeterTimer() {
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.055, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let t = self.audio.dspTelemetry()
                // Atualiza telemetria isolada em alta frequência
                self.telemetry.peakLevel = t.peakLevel
                self.telemetry.rmsLevel = t.rmsLevel
                self.telemetry.activeVoices = Int(t.activeVoices)
                self.telemetry.cpuLoad = t.cpuLoadEstimate
                self.telemetry.lufsMomentary = t.lufsMomentary
                // Só notifica @Published do StudioState global quando há delta perceptível ou mixer aberto
                let significantDelta = abs(self.dspPeakLevel - t.peakLevel) > 0.015
                    || abs(self.dspRmsLevel - t.rmsLevel) > 0.015
                    || self.dspActiveVoices != Int(t.activeVoices)
                    || self.customIRTaps != Int(t.irLengthTaps)
                if self.mixerSheetOpen || significantDelta {
                    self.dspPeakLevel = t.peakLevel
                    self.dspRmsLevel = t.rmsLevel
                    self.dspActiveVoices = Int(t.activeVoices)
                    self.dspCpuLoad = t.cpuLoadEstimate
                    self.dspGainReductionDb = t.gainReductionDb
                    self.dspLufsMomentary = t.lufsMomentary
                    self.customIRTaps = Int(t.irLengthTaps)
                }
                if self.mixerSheetOpen || t.peakLevel > 0.004 {
                    self.dspWaveform = self.audio.copyWaveform(count: 128)
                    if self.mixerSheetOpen && self.visualizerShowSpectrum {
                        let spec = self.audio.copySpectrum(bins: 32)
                        self.dspSpectrum = spec
                        self.dspSpectrumHistory.append(spec)
                        if self.dspSpectrumHistory.count > 24 {
                            self.dspSpectrumHistory.removeFirst(self.dspSpectrumHistory.count - 24)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Musical QWERTY Keyboard Monitor (Onda A)

    private func installQwertyKeyboardMonitor() {
        if let existing = keyMonitor {
            NSEvent.removeMonitor(existing)
        }
        if let existingUp = keyUpMonitor {
            NSEvent.removeMonitor(existingUp)
        }
        keyUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
            guard let self else { return event }
            let inMicroLab = !self.inSanctuary && (self.activePortal == .microlab || (self.mirrorOpen && self.mirrorPortal == .microlab))
            guard inMicroLab && self.qwertyPlayEnabled else { return event }
            if event.keyCode == 49 {
                self.setMicroLabSustain(false)
                return nil
            }
            if let chars = event.charactersIgnoringModifiers?.lowercased(), let ch = chars.first {
                self.microLabKeyUpHandler?(ch)
            }
            return event
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            // Ignore shortcuts with Cmd/Ctrl modifiers; Shift = Forte, Option = +1/4 tom (+50c) in MicroLab
            let blockedMods = event.modifierFlags.intersection([.command, .control])
            guard blockedMods.isEmpty else { return event }
            let isShiftHeld = event.modifierFlags.contains(.shift)
            let isOptionHeld = event.modifierFlags.contains(.option)

            // Escape closes overlays, cancels QWERTY key-learn, or exits Zen Mode cleanly
            if event.keyCode == 53 {
                if self.microLabQwertyLearnStep != nil {
                    self.microLabQwertyLearnStep = nil
                    self.whisper("Mapeamento QWERTY cancelado")
                    return nil
                }
                if self.commandMirrorOpen || self.themeGalleryOpen || self.studyDrawerOpen || self.chordDictionaryOpen || self.mixerSheetOpen || self.scenesSheetOpen || self.stageWorkflowSheetOpen || self.classroomVaultSheetOpen || self.connectivitySheetOpen || self.zenMode {
                    self.commandMirrorOpen = false
                    self.themeGalleryOpen = false
                    self.studyDrawerOpen = false
                    self.chordDictionaryOpen = false
                    self.mixerSheetOpen = false
                    self.scenesSheetOpen = false
                    self.stageWorkflowSheetOpen = false
                    self.classroomVaultSheetOpen = false
                    self.connectivitySheetOpen = false
                    self.zenMode = false
                    return nil
                }
            }

            // Hands-Free Stage Pedal Key Triggers
            if self.handsFreeConfig.isEnabled {
                let pedalKeyName: String?
                switch event.keyCode {
                case 121: pedalKeyName = "PageDown"
                case 116: pedalKeyName = "PageUp"
                case 96: pedalKeyName = "F5"
                case 97: pedalKeyName = "F6"
                case 98: pedalKeyName = "F7"
                case 100: pedalKeyName = "F8"
                default: pedalKeyName = nil
                }
                if let pk = pedalKeyName, let act = self.handsFreeConfig.action(forKey: pk) {
                    self.triggerHandsFreeAction(act)
                    return nil
                }
            }

            // Do not intercept typing inside TextFields / TextViews
            if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
                return event
            }
            guard !self.commandMirrorOpen,
                  !self.themeGalleryOpen,
                  !self.studyDrawerOpen,
                  !self.chordDictionaryOpen,
                  !self.scenesSheetOpen,
                  !self.stageWorkflowSheetOpen,
                  !self.classroomVaultSheetOpen,
                  !self.connectivitySheetOpen else {
                return event
            }

            let inMicroLab = !self.inSanctuary && (self.activePortal == .microlab || (self.mirrorOpen && self.mirrorPortal == .microlab))

            // Interactive QWERTY key-rebinding capture in MicroLab
            if let learnStep = self.microLabQwertyLearnStep,
               inMicroLab,
               let chars = event.charactersIgnoringModifiers?.lowercased(),
               let ch = chars.first,
               !ch.isWhitespace {
                self.setCustomQwertyBinding(step: learnStep, key: String(ch))
                self.microLabQwertyLearnStep = nil
                return nil
            }

            guard self.qwertyPlayEnabled else {
                return event
            }

            // Spacebar engages momentary Sustain pedal in MicroLab
            if event.keyCode == 49, inMicroLab {
                if !event.isARepeat && !self.microLabSustainEnabled {
                    self.setMicroLabSustain(true)
                }
                return nil
            }

            guard let chars = event.charactersIgnoringModifiers?.lowercased(), let ch = chars.first else {
                return event
            }

            // Route QWERTY directly to MicroLab keyboard when MicroLab is active (or open in Mirror)
            if inMicroLab {
                if event.isARepeat { return nil }
                let vel = isShiftHeld ? 1.0 : 0.84
                let extraCents = isOptionHeld ? 50.0 : 0.0
                if let modHandler = self.microLabModifierKeyHandler, modHandler(ch, vel, extraCents) {
                    return nil
                }
                if self.microLabKeyHandler?(ch) == true {
                    return nil
                }
            }
            guard !isOptionHeld else { return event }

            // Scale degrees (2 Octaves): A-L (base) and Q-O (+1 octave)
            let lowerKeys: [Character] = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
            let upperKeys: [Character] = ["q", "w", "e", "r", "t", "y", "u", "i", "o"]
            if let degIdx = lowerKeys.firstIndex(of: ch) ?? upperKeys.firstIndex(of: ch) {
                let isUpperRow = upperKeys.contains(ch)
                let steps = self.activeEntity.steps24
                guard !steps.isEmpty else { return event }
                let octaveOffset = ((degIdx / steps.count) + (isUpperRow ? 1 : 0)) * 24
                let stepQ = steps[degIdx % steps.count]
                let absQ = 120 + self.rootQ + (self.qwertyOctaveShift * 24) + octaveOffset + stepQ
                self.playNote(quarterTone: absQ, velocity: isUpperRow ? 0.82 : 0.88)
                self.activeStaffPitchQ = absQ
                let pc = ((absQ % 24) + 24) % 24
                self.oudLastPluckedPitchClassQ = pc
                self.fretLastPluckedPitchClass = (pc / 2) % 12
                return nil
            }

            // Octave shift Z / X
            if ch == "z" {
                self.qwertyOctaveShift = max(-1, self.qwertyOctaveShift - 1)
                self.whisper("Teclado QWERTY: Oitava \(self.qwertyOctaveShift >= 0 ? "+\(self.qwertyOctaveShift)" : "\(self.qwertyOctaveShift)")")
                return nil
            }
            if ch == "x" {
                self.qwertyOctaveShift = min(1, self.qwertyOctaveShift + 1)
                self.whisper("Teclado QWERTY: Oitava +\(self.qwertyOctaveShift)")
                return nil
            }

            // Percussion triggers 1 2 3 4 (Dum, Tak, Ka, Riqq)
            switch ch {
            case "1":
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = .dum
                self.audio.triggerDrum(.dum, velocity: 0.95)
                return nil
            case "2":
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = .tak
                self.audio.triggerDrum(.tak, velocity: 0.90)
                return nil
            case "3":
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = .ka
                self.audio.triggerDrum(.ka, velocity: 0.85)
                return nil
            case "4":
                self.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                self.audio.triggerRiqq(velocity: 0.82)
                return nil
            default:
                return event
            }
        }
    }

    public var allMaqamat: [MaqamDefinition] {
        if let custom = customScalaMaqam {
            return [custom] + MicrotonalTheory.maqamat
        }
        return MicrotonalTheory.maqamat
    }

    public var currentMaqam: MaqamDefinition {
        allMaqamat.first { $0.id == maqamId } ?? MicrotonalTheory.maqamat[0]
    }

    public var currentJins: JinsDefinition {
        MicrotonalTheory.ajnasList.first { $0.id == selectedJinsId } ?? MicrotonalTheory.ajnasList[0]
    }

    public var currentScale: ScaleModeDefinition {
        MicrotonalTheory.scalesCatalog.first { $0.id == selectedScaleId } ?? MicrotonalTheory.scalesCatalog[0]
    }

    public var currentChord: ChordDefinition {
        MicrotonalTheory.chordsCatalog.first { $0.id == selectedChordId } ?? MicrotonalTheory.chordsCatalog[0]
    }

    public var currentCadence: CadenceDefinition {
        MicrotonalTheory.cadencesCatalog.first { $0.id == selectedCadenceId } ?? MicrotonalTheory.cadencesCatalog[0]
    }

    public var activeEntity: ActiveEntitySnapshot {
        switch entityMode {
        case .free:
            return ActiveEntitySnapshot(
                mode: .free,
                title: "Modo Livre",
                shortName: "Livre",
                subtitle: "Exploração livre sem escala ativa",
                description: "Toque livremente no braço ou teclado. Selecione um Maqam, Escala, Acorde, Bloco ou Cadência quando desejar visualizar graus e notas.",
                steps24: [],
                orderedIntervalsQ: [],
                degrees: [],
                ghammazQ: -1,
                traditionalRootQ: rootQ,
                centsDev: [:],
                bridgeMaqamId: nil,
                bridgeText: nil,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .maqam:
            let m = currentMaqam
            return ActiveEntitySnapshot(
                mode: .maqam,
                title: "Maqam \(m.name)",
                shortName: m.name,
                subtitle: m.lowerJins,
                description: m.character,
                steps24: m.steps24,
                orderedIntervalsQ: m.steps24 + [24],
                degrees: m.degreesAsc,
                ghammazQ: m.ghammazQ,
                traditionalRootQ: m.traditionalRootQ,
                centsDev: m.centsDev,
                bridgeMaqamId: nil,
                bridgeText: nil,
                cadence: m.linkedCadenceId.flatMap { cid in MicrotonalTheory.cadencesCatalog.first { $0.id == cid } },
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .jins:
            let j = currentJins
            let norm = j.intervalsQ.map { (($0 % 24) + 24) % 24 }
            var devs: [Int: Double] = [:]
            for (i, q) in j.intervalsQ.enumerated() where i < j.centsDev.count && j.centsDev[i] != 0 {
                devs[q % 24] = j.centsDev[i]
            }
            return ActiveEntitySnapshot(
                mode: .jins,
                title: j.name,
                shortName: j.name,
                subtitle: j.degrees.joined(separator: " – "),
                description: j.description,
                steps24: norm,
                orderedIntervalsQ: j.intervalsQ,
                degrees: j.degrees,
                ghammazQ: j.ghammazQ,
                traditionalRootQ: j.traditionalRootQ,
                centsDev: devs,
                bridgeMaqamId: nil,
                bridgeText: nil,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .scale:
            let sc = currentScale
            let steps = sc.intervalsQ.filter { $0 < 24 }
            return ActiveEntitySnapshot(
                mode: .scale,
                title: sc.name,
                shortName: sc.name,
                subtitle: "Ponte: \(sc.bridgeText) · \(sc.degrees.prefix(steps.count).joined(separator: " – "))",
                description: sc.description,
                steps24: steps,
                orderedIntervalsQ: sc.intervalsQ,
                degrees: sc.degrees,
                ghammazQ: sc.ghammazQ.first ?? 14,
                traditionalRootQ: sc.traditionalRootQ,
                centsDev: [:],
                bridgeMaqamId: sc.bridgeMaqamId,
                bridgeText: sc.bridgeText,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .chord:
            let ch = currentChord
            let steps = ch.intervalsQ.map { (($0 % 24) + 24) % 24 }
            return ActiveEntitySnapshot(
                mode: .chord,
                title: "\(ch.name) (\(ch.shortSymbol.isEmpty ? "Maj" : ch.shortSymbol))",
                shortName: ch.name,
                subtitle: "Voicing: \(ch.degrees.joined(separator: " – ")) · Ponte: \(ch.bridgeText)",
                description: ch.description,
                steps24: steps,
                orderedIntervalsQ: ch.intervalsQ,
                degrees: ch.degrees,
                ghammazQ: steps.contains(14) ? 14 : (steps.last ?? 0),
                traditionalRootQ: ch.traditionalRootQ,
                centsDev: ch.centsDev,
                bridgeMaqamId: ch.bridgeMaqamId,
                bridgeText: ch.bridgeText,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .cadence:
            let cad = currentCadence
            let safeIdx = max(0, min(max(0, cad.steps.count - 1), activeCadenceStepIndex))
            let step = cad.steps.isEmpty ? nil : cad.steps[safeIdx]
            let stepChord = step.flatMap { st in MicrotonalTheory.chordsCatalog.first { $0.id == st.chordId } } ?? MicrotonalTheory.chordsCatalog[0]
            let offset = step?.offsetQ ?? 0
            let transposed = stepChord.intervalsQ.map { ((($0 + offset) % 24) + 24) % 24 }
            let ordered = stepChord.intervalsQ.map { $0 + offset }
            let chordRootName = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ + offset)
            return ActiveEntitySnapshot(
                mode: .cadence,
                title: cad.name,
                shortName: "\(cad.name) · \(step?.roman ?? "I")",
                subtitle: "Passo \(safeIdx + 1)/\(cad.steps.count): \(step?.roman ?? "I") (\(chordRootName)\(stepChord.shortSymbol)) — \(step?.role ?? "")",
                description: cad.description,
                steps24: transposed,
                orderedIntervalsQ: ordered,
                degrees: stepChord.degrees,
                ghammazQ: ((offset + (stepChord.intervalsQ.contains(14) ? 14 : 0)) % 24),
                traditionalRootQ: cad.traditionalRootQ,
                centsDev: stepChord.centsDev,
                bridgeMaqamId: cad.bridgeMaqamId,
                bridgeText: cad.bridgeText,
                cadence: cad,
                activeCadenceStep: step,
                activeRootOffsetQ: offset
            )
        }
    }

    public var intiqalTargetMaqam: MaqamDefinition {
        allMaqamat.first { $0.id == intiqalTargetMaqamId } ?? MicrotonalTheory.maqamat[2]
    }

    public var currentRoot: RootNote {
        MicrotonalTheory.roots.first { $0.id == rootQ } ?? MicrotonalTheory.roots[0]
    }

    public var currentIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaId } ?? MicrotonalTheory.iqaPatterns[0]
    }

    public var filteredIqaPatterns: [IqaPattern] {
        if rhythmRegionFilter == "all" { return MicrotonalTheory.iqaPatterns }
        return MicrotonalTheory.iqaPatterns.filter { $0.region == rhythmRegionFilter }
    }

    public var secondaryIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaSecondaryId } ?? MicrotonalTheory.iqaPatterns[1]
    }

    public var tertiaryIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaTertiaryId } ?? MicrotonalTheory.iqaPatterns[min(2, MicrotonalTheory.iqaPatterns.count - 1)]
    }

    public var activeSequencerIqa: IqaPattern {
        let mode = max(iqaSequencerMode, iqaSequencerAB ? 1 : 0)
        if mode == 2 && iqaActiveSlot == 2 { return tertiaryIqa }
        if mode >= 1 && (iqaActiveSlot == 1 || iqaActiveSlotB) { return secondaryIqa }
        return currentIqa
    }

    public var allOudTunings: [InstrumentTuning] {
        MicrotonalTheory.oudTunings + customTunings.filter { $0.targetInstrument == "oud" }.map { $0.toInstrumentTuning() }
    }

    public var allGuitarTunings: [InstrumentTuning] {
        MicrotonalTheory.guitarTunings + customTunings.filter { $0.targetInstrument == "fretlab" }.map { $0.toInstrumentTuning() }
    }

    public var currentOudTuning: InstrumentTuning {
        allOudTunings.first { $0.id == oudTuningId } ?? MicrotonalTheory.oudTunings[0]
    }

    public var currentGuitarTuning: InstrumentTuning {
        allGuitarTunings.first { $0.id == guitarTuningId } ?? MicrotonalTheory.guitarTunings[0]
    }

    public var guitarStringCount: Int {
        currentGuitarTuning.stringCount
    }

    public func selectGuitarStringCount(_ count: Int) {
        guard count != guitarStringCount else { return }
        if let firstMatch = MicrotonalTheory.guitarTunings(forStringCount: count).first {
            guitarTuningId = firstMatch.id
            guitarVibrations.removeAll()
            fretLastPluckedString = -1
            persistPrefs()
            whisper("FretLab: \(count) cordas · \(firstMatch.shortName)")
        }
    }

    public var palette: SayrPalette {
        SayrPalette.find(paletteId).applyingColorblind(colorblindMode)
    }

    public var effectiveOudFormId: String {
        artisticFormOverride == "auto" ? palette.oudArtisticForm : artisticFormOverride
    }

    public var effectiveGuitarFormId: String {
        if artisticFormOverride == "auto" { return palette.guitarArtisticForm }
        return SayrArtisticFormCatalog.guitarId(forUnifiedId: artisticFormOverride)
    }

    public var selectedDossier: StudyDossier {
        StudyDossierLibrary.all.first { $0.id == selectedDossierId } ?? StudyDossierLibrary.all[0]
    }

    public var filteredDossiers: [StudyDossier] {
        if studyChapterFilter == "Todos" { return StudyDossierLibrary.all }
        if studyChapterFilter == "Revisão" {
            return analytics.dueReviews(in: StudyDossierLibrary.all).map(\.lesson)
        }
        return StudyDossierLibrary.all.filter { $0.level.labelPt == studyChapterFilter || $0.chapter == studyChapterFilter }
    }

    public func openStudyLesson(_ lessonId: String) {
        selectedDossierId = lessonId
        studyDrawerOpen = true
    }

    public var formattedRecordingTime: String {
        let mins = recordingSeconds / 60
        let secs = recordingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    public func persistPrefs() {
        let prefs = PersistedPrefs(
            maqamId: maqamId == "custom_scala" ? "rast" : maqamId,
            rootQ: rootQ,
            bpm: bpm,
            a4Hz: a4Hz,
            iqaId: iqaId,
            paletteId: paletteId,
            architectureId: architecture.rawValue,
            temperamentId: temperament.rawValue,
            neckLabelModeId: neckLabelMode.rawValue,
            leftHandedMode: leftHandedMode,
            oudTuningId: oudTuningId,
            guitarTuningId: guitarTuningId,
            scenes: scenes,
            lastPortalId: activePortal.rawValue,
            workbenchHeight: Double(workbenchHeight),
            rishaPosition: rishaPosition,
            roomAmbience: roomAmbience,
            irMix: irMix,
            instrumentGain: instrumentGain,
            droneBusGain: droneBusGain,
            percussionGain: percussionGain,
            dumGain: dumGain,
            takGain: takGain,
            kaGain: kaGain,
            riqqGain: riqqGain,
            eqLowDb: eqLowDb,
            eqMidDb: eqMidDb,
            eqHighDb: eqHighDb,
            iqaPolyrhythmLayer: iqaPolyrhythmLayer,
            iqaSwingAmount: iqaSwingAmount,
            showIntiqalOverlay: showIntiqalOverlay,
            showOudFingering: showOudFingering,
            artisticFormOverride: artisticFormOverride,
            acousticTimbreId: acousticTimbre.rawValue,
            droneTimbreId: droneTimbre.rawValue,
            sympatheticResonance: sympatheticResonance,
            colorblindModeId: colorblindMode.rawValue,
            highContrastEnabled: highContrastEnabled,
            showOudToneGuides: showOudToneGuides,
            showOudSemitoneGuides: showOudSemitoneGuides,
            showOudQuarterToneGuides: showOudQuarterToneGuides,
            fretInlayStyleId: fretInlayStyle.rawValue,
            iqaOverlayModeId: iqaOverlayMode.rawValue,
            iqaDrumMixModeId: iqaDrumMixMode.rawValue,
            percussionKitId: percussionKit.rawValue,
            drumLabCoupled: drumLabCoupled,
            drumLabGain: drumLabGain
        )
        if let data = try? JSONEncoder().encode(prefs) {
            UserDefaults.standard.set(data, forKey: prefsKey)
        }
    }

    private func loadPersistedPrefs() {
        let fallbackKey = "labs.sayraudio.studio.macos.prefs.v4"
        guard let data = UserDefaults.standard.data(forKey: prefsKey) ?? UserDefaults.standard.data(forKey: fallbackKey),
              let prefs = try? JSONDecoder().decode(PersistedPrefs.self, from: data) else {
            return
        }
        if MicrotonalTheory.maqamat.contains(where: { $0.id == prefs.maqamId }) { maqamId = prefs.maqamId }
        rootQ = max(0, min(22, prefs.rootQ))
        bpm = max(40, min(220, prefs.bpm))
        a4Hz = max(415, min(446, prefs.a4Hz))
        if let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == prefs.iqaId }) {
            iqaId = pat.id
            activeIqaBeats = pat.beats
        }
        paletteId = SayrPalette.find(prefs.paletteId).id
        if let archId = prefs.architectureId, let arch = SayrArchitecture(rawValue: archId) {
            architecture = arch
        } else {
            architecture = SayrPalette.find(paletteId).defaultArch
        }
        if let tempId = prefs.temperamentId, let t = TemperamentProfile(rawValue: tempId) {
            temperament = t
        }
        if let lblId = prefs.neckLabelModeId, let m = NeckLabelMode(rawValue: lblId) {
            neckLabelMode = m
        }
        if let lh = prefs.leftHandedMode { leftHandedMode = lh }
        if MicrotonalTheory.oudTunings.contains(where: { $0.id == prefs.oudTuningId }) { oudTuningId = prefs.oudTuningId }
        if MicrotonalTheory.guitarTunings.contains(where: { $0.id == prefs.guitarTuningId }) { guitarTuningId = prefs.guitarTuningId }
        if !prefs.scenes.isEmpty { scenes = prefs.scenes }
        if let pId = prefs.lastPortalId, let p = PortalKind(rawValue: pId) { activePortal = p }
        if let wh = prefs.workbenchHeight { workbenchHeight = CGFloat(max(175, min(460, wh))) }
        if let rp = prefs.rishaPosition { rishaPosition = rp }
        if let ra = prefs.roomAmbience { roomAmbience = ra }
        if let im = prefs.irMix { irMix = im }
        if let ig = prefs.instrumentGain { instrumentGain = ig }
        if let dg = prefs.droneBusGain { droneBusGain = dg }
        if let pg = prefs.percussionGain { percussionGain = pg }
        if let v = prefs.dumGain { dumGain = v }
        if let v = prefs.takGain { takGain = v }
        if let v = prefs.kaGain { kaGain = v }
        if let v = prefs.riqqGain { riqqGain = v }
        if let v = prefs.eqLowDb { eqLowDb = v }
        if let v = prefs.eqMidDb { eqMidDb = v }
        if let v = prefs.eqHighDb { eqHighDb = v }
        if let v = prefs.iqaPolyrhythmLayer { iqaPolyrhythmLayer = v }
        if let v = prefs.iqaSwingAmount { iqaSwingAmount = v }
        if let v = prefs.showIntiqalOverlay { showIntiqalOverlay = v }
        if let v = prefs.showOudFingering { showOudFingering = v }
        if let v = prefs.artisticFormOverride { artisticFormOverride = v }
        if let tId = prefs.acousticTimbreId, let t = AcousticTimbre(rawValue: tId) { acousticTimbre = t }
        if let dId = prefs.droneTimbreId, let d = DroneTimbre(rawValue: dId) { droneTimbre = d }
        if let sr = prefs.sympatheticResonance { sympatheticResonance = max(0.0, min(1.0, sr)) }
        if let cbId = prefs.colorblindModeId, let cb = SayrColorblindMode(rawValue: cbId) { colorblindMode = cb }
        if let hc = prefs.highContrastEnabled { highContrastEnabled = hc }
        if let v = prefs.showOudToneGuides { showOudToneGuides = v }
        if let v = prefs.showOudSemitoneGuides { showOudSemitoneGuides = v }
        if let v = prefs.showOudQuarterToneGuides { showOudQuarterToneGuides = v }
        if let id = prefs.fretInlayStyleId { fretInlayStyle = FretInlayStyle.fromPersisted(id) }
        if let id = prefs.iqaOverlayModeId, let mode = IqaOverlayMode(rawValue: id) { iqaOverlayMode = mode }
        if let id = prefs.iqaDrumMixModeId, let mix = IqaDrumMixMode(rawValue: id) { iqaDrumMixMode = mix }
        if let id = prefs.percussionKitId, let kit = PercussionKitProfile(rawValue: id) { percussionKit = kit }
        if let v = prefs.drumLabCoupled { drumLabCoupled = v }
        if let v = prefs.drumLabGain { drumLabGain = max(0.0, min(1.0, v)) }
    }

    // MARK: - Palette, Architecture, Temperament & Dossiers

    public func selectPalette(_ id: String) {
        let target = SayrPalette.find(id)
        paletteId = target.id
        architecture = target.defaultArch
        persistPrefs()
        whisper("Tema: \(target.fullTitle)")
    }

    public func selectArchitecture(_ arch: SayrArchitecture) {
        architecture = arch
        persistPrefs()
        whisper("Arquitetura: \(arch.label)")
    }

    public func selectTemperament(_ profile: TemperamentProfile) {
        temperament = profile
        syncSympatheticScale()
        persistPrefs()
        whisper("Temperamento: \(profile.name)")
    }

    public func cyclePalette() {
        let all = SayrPalette.all
        if let idx = all.firstIndex(where: { $0.id == paletteId }) {
            let next = all[(idx + 1) % all.count]
            selectPalette(next.id)
        }
    }

    public func selectColorblindMode(_ mode: SayrColorblindMode) {
        colorblindMode = mode
        persistPrefs()
        whisper(mode == .off ? "Modo daltônico desligado" : "Modo daltônico ativo: \(mode.label)")
    }

    public func toggleColorblindMode() {
        selectColorblindMode(colorblindMode.isEnabled ? .off : .universal)
    }

    public func applyDossier(_ dossier: StudyDossier, playPreview: Bool = true, keepDrawerOpen: Bool = false) {
        switch dossier.entityMode.lowercased() {
        case "jins":
            entityMode = .jins
            selectedJinsId = dossier.entityId
            maqamId = dossier.maqamId
        case "scale":
            entityMode = .scale
            selectedScaleId = dossier.entityId
            maqamId = dossier.maqamId
        case "chord":
            entityMode = .chord
            selectedChordId = dossier.entityId
            maqamId = dossier.maqamId
        case "cadence":
            entityMode = .cadence
            selectedCadenceId = dossier.entityId
            activeCadenceStepIndex = 0
            maqamId = dossier.maqamId
        default:
            entityMode = .maqam
            maqamId = dossier.maqamId
        }
        rootQ = dossier.rootQ
        bpm = dossier.bpm
        oudTuningId = dossier.oudTuningId
        selectIqa(dossier.iqaId)
        activePortal = PortalKind(rawValue: dossier.portal) ?? .oud
        inSanctuary = false
        coerceTimbreForActivePortal(silent: true)
        activeLessonValidationId = dossier.id
        lessonValidatedDegrees.removeAll()
        if !keepDrawerOpen {
            studyDrawerOpen = false
        }
        clearChordHighlight()
        syncDrone()
        syncSympatheticScale()
        rescheduleTransportIfRunning()
        analytics.recordLessonPractice(dossier.id, avgCents: nil, addMinutes: 2)
        whisper("Lição #\(dossier.number) aplicada: \(dossier.title)")
        if playPreview {
            playSayrPreview()
        }
    }

    public func modulateTo(_ targetMaqamId: String) {
        guard let m = allMaqamat.first(where: { $0.id == targetMaqamId }) else { return }
        entityMode = .maqam
        maqamId = m.id
        clearChordHighlight()
        if smartDroneFollowModulation && droneEnabled {
            rootQ = m.traditionalRootQ
            syncDrone()
            whisper("Intiqal → \(m.name) · Drone 3:2 ajustado para \(currentRoot.label)")
        } else {
            whisper("Modulação → Maqam \(m.name)")
        }
        persistPrefs()
        playSayrPreview()
    }

    public func selectCadenceStep(_ index: Int, play: Bool = true) {
        let cad = currentCadence
        guard index >= 0 && index < cad.steps.count else { return }
        activeCadenceStepIndex = index
        let step = cad.steps[index]
        if let ch = MicrotonalTheory.chordsCatalog.first(where: { $0.id == step.chordId }) {
            let offsets = ch.intervalsQ.map { $0 + step.offsetQ }
            if play {
                let voicing = ModalChord(id: ch.id, degreeRoman: step.roman, name: ch.name, quality: ch.name, relSteps24: offsets.map { $0 % 24 }, voicingOffsets: offsets)
                playChordArpeggio(voicing)
            }
        }
    }

    public func playActiveCadence() {
        previewTask?.cancel()
        let cad = currentCadence
        let baseQ = 108 + rootQ
        previewTask = Task {
            for (idx, step) in cad.steps.enumerated() {
                if Task.isCancelled { return }
                await MainActor.run { self.activeCadenceStepIndex = idx }
                let ch = MicrotonalTheory.chordsCatalog.first { $0.id == step.chordId } ?? MicrotonalTheory.chordsCatalog[0]
                for (nIdx, iv) in ch.intervalsQ.enumerated() {
                    if Task.isCancelled { return }
                    let q = baseQ + step.offsetQ + iv
                    await MainActor.run {
                        self.playNote(quarterTone: q, velocity: 0.84 - Double(nIdx) * 0.04, recordToMotif: false)
                        self.activeStaffPitchQ = q
                        let pc = ((q % 24) + 24) % 24
                        self.oudLastPluckedPitchClassQ = pc
                        self.fretLastPluckedPitchClass = (pc / 2) % 12
                    }
                    try? await Task.sleep(nanoseconds: 72_000_000)
                }
                try? await Task.sleep(nanoseconds: 620_000_000)
            }
            await MainActor.run { self.activeStaffPitchQ = nil }
        }
    }

    public func playSayrPreview() {
        if entityMode == .free {
            whisper("Modo Livre ativo — selecione um Maqam ou Escala para ouvir o fraseado")
            return
        }
        if entityMode == .cadence {
            playActiveCadence()
            return
        }
        previewTask?.cancel()
        playingPhraseId = nil
        activePhraseStepIndex = -1
        let entity = activeEntity
        let baseQ = (entity.mode == .chord ? 108 : 120) + rootQ
        let ordered = entity.orderedIntervalsQ
        let sequence: [Int]
        if entity.mode == .chord {
            sequence = ordered + ordered.reversed().dropFirst()
        } else {
            sequence = ordered + ordered.reversed().dropFirst()
        }
        previewTask = Task {
            for (idx, offset) in sequence.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + offset
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: idx == 0 || offset == 24 ? 0.90 : 0.74, recordToMotif: false)
                    self.activeStaffPitchQ = q
                    let pc = ((q % 24) + 24) % 24
                    self.oudLastPluckedPitchClassQ = pc
                    self.fretLastPluckedPitchClass = (pc / 2) % 12
                }
                let delayNs: UInt64 = entity.mode == .chord ? 110_000_000 : ((idx == ordered.count - 1) ? 320_000_000 : 195_000_000)
                try? await Task.sleep(nanoseconds: delayNs)
            }
            await MainActor.run { self.activeStaffPitchQ = nil }
        }
    }

    public func playSayrPhrase(_ phrase: SayrPhrase) {
        previewTask?.cancel()
        playingPhraseId = phrase.id
        activePhraseStepIndex = 0
        let baseQ = 120 + rootQ
        whisper("Fraseado: \(phrase.title)")
        previewTask = Task {
            for (idx, step) in phrase.steps.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + step.intervalQ
                await MainActor.run {
                    self.activePhraseStepIndex = idx
                    self.playNote(quarterTone: q, velocity: step.accent ? 0.92 : 0.74, recordToMotif: false)
                    self.activeStaffPitchQ = q
                    let pc = ((q % 24) + 24) % 24
                    self.oudLastPluckedPitchClassQ = pc
                    self.fretLastPluckedPitchClass = (pc / 2) % 12
                }
                let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
                let ns = UInt64((Double(max(120, step.durMs)) / spd) * 1_000_000)
                try? await Task.sleep(nanoseconds: ns)
            }
            await MainActor.run {
                self.playingPhraseId = nil
                self.activePhraseStepIndex = -1
                self.activeStaffPitchQ = nil
            }
        }
    }

    // MARK: - Modal Chord Builder & Arpeggio Playback

    public func selectAndPlayChord(_ chord: ModalChord) {
        if highlightedChordId == chord.id {
            playChordArpeggio(chord)
            return
        }
        highlightedChordId = chord.id
        highlightedChordSteps = Set(chord.relSteps24)
        playChordArpeggio(chord)
    }

    public func clearChordHighlight() {
        highlightedChordId = nil
        highlightedChordSteps = []
    }

    public func playChordArpeggio(_ chord: ModalChord) {
        playChordArpeggio(intervalsQ: chord.voicingOffsets, rootQ: rootQ)
    }

    public func playChordArpeggio(intervalsQ: [Int], rootQ customRootQ: Int? = nil) {
        let notes = intervalsQ.isEmpty ? [0] : intervalsQ
        previewTask?.cancel()
        let baseQ = 108 + (customRootQ ?? rootQ)
        previewTask = Task {
            for (i, off) in notes.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + off
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: max(0.35, 0.82 - Double(i) * 0.05), recordToMotif: false)
                    self.activeStaffPitchQ = q
                }
                try? await Task.sleep(nanoseconds: 95_000_000)
            }
        }
    }

    public func playChordStrum(intervalsQ: [Int], rootQ customRootQ: Int? = nil) {
        let notes = intervalsQ.isEmpty ? [0] : intervalsQ
        previewTask?.cancel()
        let baseQ = 108 + (customRootQ ?? rootQ)
        previewTask = Task {
            for (i, off) in notes.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + off
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: max(0.38, 0.84 - Double(i) * 0.04), recordToMotif: false)
                    self.activeStaffPitchQ = q
                }
                try? await Task.sleep(nanoseconds: 24_000_000)
            }
        }
    }

    public func applyChordFromDictionary(intervalsQ: [Int], name: String, catalogId: String? = nil) {
        let norm = ChordDictionaryEngine.normalizeIntervals(intervalsQ)
        if let cid = catalogId, MicrotonalTheory.chordsCatalog.contains(where: { $0.id == cid }) {
            selectedChordId = cid
            entityMode = .chord
        }
        highlightedChordId = catalogId ?? "custom_dict"
        highlightedChordSteps = Set(norm)
        persistPrefs()
        playChordArpeggio(intervalsQ: intervalsQ, rootQ: rootQ)
        whisper("Acorde destacado: \(name)")
    }

    // MARK: - Playable Dulab & Taqsim Repertoire

    public func playRepertoirePhrase(_ phrase: RepertoirePhrase) {
        previewTask?.cancel()
        maqamId = phrase.maqamId
        rootQ = phrase.rootQ
        bpm = phrase.bpm
        selectIqa(phrase.iqaId)
        clearChordHighlight()
        playingPhraseId = phrase.id
        activePhraseStepIndex = 0
        whisper("Tocando: \(phrase.title)")

        let baseQ = 108 + phrase.rootQ
        let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
        let beatSec = (60.0 / Double(max(40, phrase.bpm))) / spd
        previewTask = Task {
            for (idx, item) in phrase.notes.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + item.offsetQ
                await MainActor.run {
                    self.activePhraseStepIndex = idx
                    self.activeStaffPitchQ = q
                    self.playNote(quarterTone: q, velocity: idx == 0 ? 0.90 : 0.78, recordToMotif: false)
                    let pc = ((q % 24) + 24) % 24
                    self.oudLastPluckedPitchClassQ = pc
                    self.fretLastPluckedPitchClass = (pc / 2) % 12
                }
                let ns = UInt64(max(0.12, item.beats * beatSec) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: ns)
            }
            await MainActor.run {
                self.playingPhraseId = nil
                self.activePhraseStepIndex = -1
                self.activeStaffPitchQ = nil
            }
        }
    }

    // MARK: - Interactive 24-TET Ear Trainer

    public func nextEarQuestion() {
        earFeedback = nil
        let baseQ = 120 + rootQ
        if earTrainerMode == "maqam" {
            let pool = Array(MicrotonalTheory.maqamat.prefix(10))
            let chosen = pool.shuffled().prefix(4)
            guard let target = chosen.first else { return }
            let options = chosen.shuffled().map { (id: $0.id, label: $0.name) }
            let notes = target.steps24.map { baseQ + $0 } + [baseQ + 24]
            earQuestion = EarTrainerQuestion(
                mode: "maqam",
                promptTitle: "Qual Maqam está soando em \(currentRoot.label)?",
                correctId: target.id,
                correctLabel: target.name,
                options: options,
                notesQ: notes
            )
        } else {
            let intervals: [(id: String, label: String, q: Int)] = [
                ("b2", "2ª Menor (100¢)", 2),
                ("2n", "2ª Neutra (150¢)", 3),
                ("2m", "2ª Maior (200¢)", 4),
                ("b3", "3ª Menor (300¢)", 6),
                ("3n", "3ª Neutra (350¢)", 7),
                ("3m", "3ª Maior (400¢)", 8),
                ("4j", "4ª Justa (500¢)", 10),
                ("5j", "5ª Justa · Dominante (700¢)", 14)
            ]
            let chosen = intervals.shuffled().prefix(4)
            guard let target = chosen.first else { return }
            let options = chosen.shuffled().map { (id: $0.id, label: $0.label) }
            earQuestion = EarTrainerQuestion(
                mode: "interval",
                promptTitle: "Qual intervalo 24-TET a partir de \(currentRoot.label)?",
                correctId: target.id,
                correctLabel: target.label,
                options: options,
                notesQ: [baseQ, baseQ + target.q]
            )
        }
        replayEarQuestion()
    }

    public func replayEarQuestion() {
        guard let q = earQuestion else {
            nextEarQuestion()
            return
        }
        previewTask?.cancel()
        previewTask = Task {
            for (idx, noteQ) in q.notesQ.enumerated() {
                if Task.isCancelled { return }
                await MainActor.run {
                    self.playNote(quarterTone: noteQ, velocity: idx == 0 ? 0.9 : 0.78, recordToMotif: false)
                }
                let ns: UInt64 = q.mode == "interval" ? 420_000_000 : 210_000_000
                try? await Task.sleep(nanoseconds: ns)
            }
        }
    }

    public func submitEarAnswer(_ optionId: String) {
        guard let q = earQuestion else { return }
        earTotal += 1
        if optionId == q.correctId {
            earScore += 1
            earStreak += 1
            earFeedback = "Correto! \(q.correctLabel) · Sequência: \(earStreak)"
        } else {
            earStreak = 0
            earFeedback = "Quase! A resposta era \(q.correctLabel)."
        }
    }

    // MARK: - String & Acoustic Physics Triggers

    public func triggerOudPluck(courseIndex: Int, stepQ: Int, quarterTone q: Int, extraCents: Double = 0.0, velocity: Double = 0.90) {
        let now = Date().timeIntervalSinceReferenceDate
        let vel = max(0.32, min(1.0, velocity))
        let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
        let hz = abs(extraCents) > 0.5 ? baseHz * pow(2.0, extraCents / 1200.0) : baseHz
        let pc = ((q % 24) + 24) % 24

        oudLastPluckedCourse = courseIndex
        oudLastPluckedStep = stepQ
        oudLastPluckedPitchClassQ = pc
        activeStaffPitchQ = q

        oudVibrations.removeAll { now - $0.startedAt > 2.6 || $0.stringIndex == courseIndex }
        oudVibrations.append(StringVibrationEvent(
            stringIndex: courseIndex,
            stepIndex: stepQ,
            pitchClassQ: pc,
            frequencyHz: hz,
            startedAt: now,
            amplitude: vel,
            isSympathetic: false
        ))

        // Visual sympathetic resonance on harmonically coupled open courses (unison/octave & 3:2 fifth)
        if sympatheticResonance > 0.05 {
            let openCourses = currentOudTuning.openQuarterTones
            for otherIdx in 0..<openCourses.count where otherIdx != courseIndex {
                let openQ = openCourses[otherIdx]
                let openPc = ((openQ % 24) + 24) % 24
                let isUnison = (openPc == pc)
                let diff = (openPc - pc + 24) % 24
                let isFifth = (diff == 14 || diff == 10)
                guard isUnison || isFifth else { continue }
                let hasActivePrimary = oudVibrations.contains { !$0.isSympathetic && $0.stringIndex == otherIdx && (now - $0.startedAt) < 1.2 }
                guard !hasActivePrimary else { continue }
                oudVibrations.removeAll { $0.isSympathetic && $0.stringIndex == otherIdx }
                let sympAmp = min(0.76, sympatheticResonance * vel * (isUnison ? 0.58 : 0.36))
                let openHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(openQ), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                oudVibrations.append(StringVibrationEvent(
                    stringIndex: otherIdx,
                    stepIndex: 0,
                    pitchClassQ: openPc,
                    frequencyHz: openHz,
                    startedAt: now,
                    amplitude: sympAmp,
                    isSympathetic: true
                ))
            }
        }

        if abs(extraCents) > 0.5 {
            audio.playPluck(frequencyHz: hz, velocity: vel)
            lastPlayedLabel = "\(MicrotonalTheory.noteLabel(forQuarterTone: q)) (\(String(format: "%+.0f¢", extraCents)))"
            lastPlayedHz = hz
        } else {
            playNote(quarterTone: q, velocity: vel)
        }
    }

    public func triggerGuitarPluck(stringIndex: Int, fret: Int, quarterTone q: Int, velocity: Double = 0.88) {
        let now = Date().timeIntervalSinceReferenceDate
        let vel = max(0.32, min(1.0, velocity))
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
        let pc12 = (((q / 2) % 12) + 12) % 12

        fretLastPluckedString = stringIndex
        fretLastPluckedFret = fret
        fretLastPluckedPitchClass = pc12
        activeStaffPitchQ = q

        guitarVibrations.removeAll { now - $0.startedAt > 2.6 || $0.stringIndex == stringIndex }
        guitarVibrations.append(StringVibrationEvent(
            stringIndex: stringIndex,
            stepIndex: fret,
            pitchClassQ: pc12 * 2,
            frequencyHz: hz,
            startedAt: now,
            amplitude: vel,
            isSympathetic: false
        ))

        // Visual sympathetic resonance on harmonically coupled open strings (unison/octave & 3:2 fifth)
        if sympatheticResonance > 0.05 {
            let openStrings = currentGuitarTuning.openQuarterTones
            for otherIdx in 0..<openStrings.count where otherIdx != stringIndex {
                let openQ = openStrings[otherIdx]
                let openPc12 = (((openQ / 2) % 12) + 12) % 12
                let isUnison = (openPc12 == pc12)
                let diff = (openPc12 - pc12 + 12) % 12
                let isFifth = (diff == 7 || diff == 5)
                guard isUnison || isFifth else { continue }
                let hasActivePrimary = guitarVibrations.contains { !$0.isSympathetic && $0.stringIndex == otherIdx && (now - $0.startedAt) < 1.2 }
                guard !hasActivePrimary else { continue }
                guitarVibrations.removeAll { $0.isSympathetic && $0.stringIndex == otherIdx }
                let sympAmp = min(0.74, sympatheticResonance * vel * (isUnison ? 0.54 : 0.34))
                let openHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(openQ), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                guitarVibrations.append(StringVibrationEvent(
                    stringIndex: otherIdx,
                    stepIndex: 0,
                    pitchClassQ: openPc12 * 2,
                    frequencyHz: openHz,
                    startedAt: now,
                    amplitude: sympAmp,
                    isSympathetic: true
                ))
            }
        }

        playNote(quarterTone: q, velocity: vel)
    }

    // MARK: - Iqa' (Asl vs Muzakhraf + A->B Sequencer + Per-Piece Mixer)

    public func selectIqa(_ id: String) {
        iqaId = id
        iqaActiveSlotB = false
        if let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == id }) {
            activeIqaBeats = iqaOrnamented ? ornamentedBeats(from: pat.beats) : pat.beats
            currentIqaStep = 0
        }
        persistPrefs()
    }

    public func toggleIqaOrnamented() {
        iqaOrnamented.toggle()
        let base = (iqaSequencerAB && iqaActiveSlotB) ? secondaryIqa.beats : currentIqa.beats
        activeIqaBeats = iqaOrnamented ? ornamentedBeats(from: base) : base
        whisper(iqaOrnamented ? "Variação: Ornamentado" : "Variação: Base")
    }

    private func ornamentedBeats(from base: [IqaBeatKind]) -> [IqaBeatKind] {
        var out = base
        for i in 0..<out.count {
            if out[i] == .rest {
                if i % 2 == 1 {
                    out[i] = .ka
                } else if i > 0 && out[i - 1] == .dum {
                    out[i] = .ka
                }
            }
        }
        return out
    }

    public func cycleIqaBeat(at index: Int) {
        guard index >= 0 && index < activeIqaBeats.count else { return }
        activeIqaBeats[index] = activeIqaBeats[index].next
        if activeIqaBeats[index] != .rest {
            lastDrumHitAt = Date().timeIntervalSinceReferenceDate
            lastDrumHitKind = activeIqaBeats[index]
            audio.triggerDrum(activeIqaBeats[index])
        }
    }

    public func resetIqaPattern() {
        iqaOrnamented = false
        iqaActiveSlotB = false
        activeIqaBeats = currentIqa.beats
        whisper("Padrão \(currentIqa.name) restaurado (Base)")
    }

    public func whisper(_ message: String) {
        whisperTask?.cancel()
        whisperMessage = message
        whisperTask = Task {
            try? await Task.sleep(nanoseconds: 2_300_000_000)
            if !Task.isCancelled {
                whisperMessage = nil
            }
        }
    }

    /// Lista os timbres permitidos conforme o estúdio (Oud = apenas Oud; FretLab = cordas trastejadas; demais = catálogo completo).
    public func allowedTimbres(for portal: PortalKind) -> [AcousticTimbre] {
        switch portal {
        case .oud: return AcousticTimbre.oudTimbres
        case .fretlab: return AcousticTimbre.fretLabTimbres
        case .microlab, .melograph, .iqa: return AcousticTimbre.allCases
        }
    }

    public var allowedTimbresForCurrentPortal: [AcousticTimbre] {
        guard !inSanctuary else { return AcousticTimbre.allCases }
        return allowedTimbres(for: activePortal)
    }

    public func coerceTimbreForActivePortal(silent: Bool = false) {
        let allowed = allowedTimbresForCurrentPortal
        if !allowed.contains(acousticTimbre), let fallback = allowed.first {
            acousticTimbre = fallback
            syncAcousticModel()
            if !silent {
                whisper("Timbre ajustado para \(fallback.shortName)")
            }
        }
    }

    public func setOudClarityMode(_ mode: OudClarityMode) {
        oudClarityMode = mode
        switch mode {
        case .free:
            entityMode = .free
        case .position:
            if entityMode == .free { entityMode = .maqam }
            if oudPositionMode == .fullNeck { oudPositionMode = .firstPos }
        case .firstOctave:
            if entityMode == .free { entityMode = .maqam }
        case .fullNeck:
            if entityMode == .free { entityMode = .maqam }
            oudPositionMode = .fullNeck
        }
        persistPrefs()
    }

    public func setOudPositionMode(_ pos: OudPositionMode) {
        oudPositionMode = pos
        if entityMode == .free { entityMode = .maqam }
        oudClarityMode = (pos == .fullNeck) ? .fullNeck : .position
        persistPrefs()
        whisper("Oud · \(pos.shortTitle)")
    }

    public func toggleOudMasterGuides() {
        if showNeckGuides {
            showNeckGuides = false
        } else {
            showNeckGuides = true
            if !showOudToneGuides && !showOudSemitoneGuides && !showOudQuarterToneGuides {
                showOudToneGuides = true
                showOudSemitoneGuides = true
            }
        }
        persistPrefs()
    }

    public func toggleOudGuideKind(_ kind: String) {
        switch kind {
        case "tone":
            if !showNeckGuides {
                showNeckGuides = true
                showOudToneGuides = true
            } else {
                showOudToneGuides.toggle()
            }
        case "semitone":
            if !showNeckGuides {
                showNeckGuides = true
                showOudSemitoneGuides = true
            } else {
                showOudSemitoneGuides.toggle()
            }
        case "quarter":
            if !showNeckGuides {
                showNeckGuides = true
                showOudQuarterToneGuides = true
            } else {
                showOudQuarterToneGuides.toggle()
            }
        default:
            break
        }
        if !showOudToneGuides && !showOudSemitoneGuides && !showOudQuarterToneGuides {
            showNeckGuides = false
        }
        persistPrefs()
    }

    public func playOudPositionSequence(_ pos: OudPositionMode) {
        let entity = activeEntity
        guard entity.mode != .free, !entity.steps24.isEmpty else {
            whisper("Selecione um Maqam ou Escala para tocar a posição")
            return
        }
        let range = pos.rangeQ(boxAnchorQ: oudBoxAnchorQ)
        let tuning = currentOudTuning
        let scaleSet = Set(entity.steps24)
        var found: [(course: Int, stepQ: Int, absQ: Int)] = []
        for c in (0..<tuning.openQuarterTones.count).reversed() {
            let openQ = tuning.openQuarterTones[c]
            for q in range {
                let absQ = openQ + q
                let relQ = ((absQ - rootQ) % 24 + 24) % 24
                if scaleSet.contains(relQ) {
                    found.append((c, q, absQ))
                }
            }
        }
        var seenPitch = Set<Int>()
        let ordered = found.sorted { $0.absQ == $1.absQ ? $0.stepQ < $1.stepQ : $0.absQ < $1.absQ }.filter { item in
            if seenPitch.contains(item.absQ) { return false }
            seenPitch.insert(item.absQ)
            return true
        }
        guard !ordered.isEmpty else { return }
        previewTask?.cancel()
        whisper("Tocando \(pos.shortTitle) (\(ordered.count) notas)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for item in ordered {
                if Task.isCancelled { return }
                self.triggerOudPluck(courseIndex: item.course, stepQ: item.stepQ, quarterTone: item.absQ, velocity: 0.84)
                try? await Task.sleep(nanoseconds: 210_000_000)
            }
        }
    }

    public func setFretDisplayClarityMode(_ mode: FretDisplayClarityMode) {
        fretDisplayClarityMode = mode
        switch mode {
        case .free:
            entityMode = .free
        case .position, .firstOctave, .fullNeck:
            if entityMode == .free { entityMode = .maqam }
        }
        persistPrefs()
    }

    public func shiftFretWindow(delta: Int) {
        let maxStart = max(0, fretCount - fretWindowSpan)
        fretWindowStart = max(0, min(maxStart, fretWindowStart + delta))
        if fretDisplayClarityMode != .position {
            fretDisplayClarityMode = .position
        }
        if entityMode == .free { entityMode = .maqam }
        persistPrefs()
    }

    public func applyFretPositionFilter(_ filter: Int) {
        fretPositionFilter = filter
        switch filter {
        case 1: fretWindowStart = 0; fretWindowSpan = 4; fretDisplayClarityMode = .position
        case 2: fretWindowStart = 4; fretWindowSpan = 4; fretDisplayClarityMode = .position
        case 3: fretWindowStart = 7; fretWindowSpan = 4; fretDisplayClarityMode = .position
        case 4: fretWindowStart = 10; fretWindowSpan = 5; fretDisplayClarityMode = .position
        case 5: fretWindowStart = 14; fretWindowSpan = 5; fretDisplayClarityMode = .position
        case 6: fretWindowStart = 19; fretWindowSpan = 5; fretDisplayClarityMode = .position
        default: fretDisplayClarityMode = .fullNeck
        }
        if entityMode == .free && filter != 0 { entityMode = .maqam }
        persistPrefs()
    }

    public func enterPortal(_ portal: PortalKind) {
        activePortal = portal
        inSanctuary = false
        if mirrorOpen && mirrorPortal == portal {
            mirrorPortal = portal == .melograph ? .iqa : .melograph
        }
        coerceTimbreForActivePortal(silent: true)
        persistPrefs()
    }

    public func showSanctuary() {
        inSanctuary = true
    }

    public func launchRitual(_ ritual: MirrorRitual) {
        activePortal = ritual.primary
        mirrorPortal = ritual.mirror
        mirrorOpen = true
        inSanctuary = false
        coerceTimbreForActivePortal(silent: true)
        whisper("Tela dividida ativa: \(ritual.title)")
    }

    public func toggleMirror() {
        if inSanctuary { inSanctuary = false }
        mirrorOpen.toggle()
        if mirrorOpen && mirrorPortal == activePortal {
            mirrorPortal = activePortal == .melograph ? .iqa : .melograph
        }
    }

    public func playNote(quarterTone q: Int, velocity: Double = 0.85, recordToMotif: Bool = true) {
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
        audio.playPluck(frequencyHz: hz, velocity: velocity)
        if midiVirtualOutEnabled {
            let qOffset = Double(q) + temperament.centsOffset(forRelativeQ: q - rootQ) / 50.0
            midi.sendMicrotonalNote(quarterTone: qOffset, velocity: velocity)
        }
        let label = MicrotonalTheory.noteLabel(forQuarterTone: q)
        lastPlayedLabel = label
        lastPlayedHz = hz
        if recordToMotif && motifRecording {
            let relQ = q - (120 + rootQ)
            motifSteps.append(MotifStep(offsetQ: relQ, beats: motifStepDuration, velocity: velocity))
            if motifSteps.count > 64 { motifSteps.removeFirst() }
        }
        if recordToMotif && riffRecorderActive {
            let relQ = q - (120 + rootQ)
            riffRecorderNotes.append(MotifStep(offsetQ: relQ, beats: 0.5, velocity: velocity))
            if riffRecorderNotes.count > 64 { riffRecorderNotes.removeFirst() }
        }
        if rishaTremoloEnabled && velocity >= 0.45 {
            let subVel = velocity * 0.58
            scheduleAudioWork(after: 0.085) { [weak self] in
                self?.audio.playPluck(frequencyHz: hz, velocity: subVel)
            }
            scheduleAudioWork(after: 0.17) { [weak self] in
                self?.audio.playPluck(frequencyHz: hz, velocity: subVel * 0.72)
            }
        }
        if recordToMotif {
            looper.recordNoteIfArmed(quarterTone: q, velocity: velocity, step: currentIqaStep, cycleSteps: max(4, activeIqaBeats.count), globalCycle: iqaCycleCounter)
        }
        let sample = PitchSample(
            timestamp: Date().timeIntervalSince1970,
            frequencyHz: hz,
            quarterTone: Double(q),
            centsDeviation: temperament.centsOffset(forRelativeQ: q - rootQ),
            noteLabel: label
        )
        appendPitchSample(sample)
    }

    public func playCustomCents(_ cents: Double, baseOctaveQ: Int? = nil) {
        let baseQ = Double(baseOctaveQ ?? microOctaveBaseQ) + Double(rootQ)
        let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: baseQ, a4Hz: a4Hz)
        let hz = baseHz * pow(2.0, cents / 1200.0)
        audio.playPluck(frequencyHz: hz, velocity: 0.86)
        lastPlayedLabel = String(format: "%.1f¢", cents)
        lastPlayedHz = hz
    }

    // MARK: - SayrDSP Core Phase 3 (IR Loader, Master EQ, Mini-Mixer, Per-Drum Mix)

    public func syncAcousticModel() {
        audio.updateAcousticModel(timbre: acousticTimbre, rishaPosition: rishaPosition, roomAmbience: roomAmbience, irMix: irMix)
        audio.updateSympatheticResonance(sympatheticResonance)
        audio.updateDroneTimbre(droneTimbre)
        audio.updateArticulation(courseDetuneCents: courseDetuneCents, exciter: exciterProfile, humanize: rhythmHumanize)
        audio.updateStereoStage(micPosition: stereoMicPosition, stereoWidth: stereoWidth)
        audio.updateVibrato(rateHz: vibratoRateHz, depthCents: vibratoDepthCents)
        audio.updatePortamento(glideMs: portamentoGlideMs)
        audio.updateCompressor(thresholdDb: compThresholdDb, ratio: compRatio, makeupDb: compMakeupDb)
        audio.updateHybridBody(pickAttack: hybridPickAttack, bodyResonance: hybridBodyResonance)
        syncSympatheticScale()
        persistPrefs()
    }

    public func syncSympatheticScale() {
        let steps = activeEntity.steps24
        let baseQ = 96 + rootQ
        let picks: [Int]
        if steps.isEmpty {
            picks = [0, 7, 14, 24, 38]
        } else {
            let gham = activeEntity.ghammazQ >= 0 ? activeEntity.ghammazQ : 14
            picks = [0, steps.count > 2 ? steps[2] : 7, gham, 24, 24 + gham]
        }
        let freqs = picks.map { off in
            MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ + off), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
        }
        audio.updateSympatheticScale(frequenciesHz: freqs)
    }

    public func applyAcousticPreset(_ presetId: String) {
        switch presetId {
        case "oud_warm":
            eqLowDb = 2.8; eqMidDb = 1.2; eqHighDb = -1.8
            roomAmbience = 0.28; sympatheticResonance = 0.42
            whisper("Preset Acústico: Oud Quente")
        case "qanun_bright":
            eqLowDb = -1.5; eqMidDb = 1.6; eqHighDb = 3.5
            roomAmbience = 0.22; sympatheticResonance = 0.36
            whisper("Preset Acústico: Brilho Qanun")
        case "intimate_room":
            eqLowDb = 1.2; eqMidDb = 0.5; eqHighDb = -0.8
            roomAmbience = 0.52; sympatheticResonance = 0.55
            whisper("Preset Acústico: Sala Íntima")
        default:
            eqLowDb = 0.0; eqMidDb = 0.0; eqHighDb = 0.0
            roomAmbience = 0.24; sympatheticResonance = 0.32
            whisper("Preset Acústico: Flat (Neutro)")
        }
        syncAcousticModel()
        syncMixerAndEQ()
    }

    public func syncMixerAndEQ() {
        audio.updateMixer(instrumentGain: instrumentGain, droneGain: droneBusGain, percussionGain: percussionGain)
        audio.updateMasterEQ(lowDb: eqLowDb, midDb: eqMidDb, highDb: eqHighDb)
        persistPrefs()
    }

    public func syncDrumMix() {
        audio.updateDrumMix(dum: dumGain, tak: takGain, ka: kaGain, riqq: riqqGain)
        persistPrefs()
    }

    public func selectIRPreset(_ id: Int, name: String) {
        selectedIRPresetId = id
        let taps = audio.loadIRPreset(id)
        customIRTaps = taps
        customIRName = id == 0 ? nil : name
        whisper("IR Acústico: \(name) (\(taps) taps vDSP)")
    }

    public func loadCustomIRPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Carregar Impulse Response (.wav / .aiff)"
        if panel.runModal() == .OK, let url = panel.url {
            if let taps = audio.loadCustomImpulseResponse(from: url) {
                selectedIRPresetId = -1
                customIRName = url.lastPathComponent
                customIRTaps = taps
                whisper("IR carregado: \(url.lastPathComponent) (\(taps) taps vDSP)")
            } else {
                whisper("Não foi possível ler o arquivo IR selecionado")
            }
        }
    }

    public func resetCustomIR() {
        selectedIRPresetId = 0
        audio.resetImpulseResponse()
        customIRName = nil
        customIRTaps = 192
        whisper("IR acústico interno restaurado (192 taps)")
    }

    // MARK: - MicroLab EDO / Cents & .kbm Import/Export

    public func applyEdoPreset(_ divisions: Int) {
        customEdoDivisions = divisions
        let step = 1200.0 / Double(divisions)
        // Build a 7-degree neutral/diatonic subset inside the chosen EDO
        let ratios: [Double] = [0.0, 2.0/12.0, 3.5/12.0, 5.0/12.0, 7.0/12.0, 9.0/12.0, 10.5/12.0, 1.0]
        customCentsTable = ratios.map { r in
            let idx = round(r * Double(divisions))
            return idx * step
        }
        useCustomCentsMode = true
        whisper("MicroLab: grade \(divisions)-EDO aplicada")
    }

    public func exportKbmPanel() {
        var map = kbmMapping
        map.referenceFrequencyHz = a4Hz
        map.formalOctaveDegree = max(1, currentMaqam.steps24.count)
        let text = ScalaCodec.exportKbm(mapping: map, label: "Maqam \(currentMaqam.name) (\(currentRoot.label))")
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(currentMaqam.id).kbm"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try text.write(to: url, atomically: true, encoding: .utf8)
                whisper("Mapeamento .kbm exportado: \(url.lastPathComponent)")
            } catch {
                whisper("Erro ao salvar .kbm: \(error.localizedDescription)")
            }
        }
    }

    public func exportTunPanel() {
        let text = useCustomCentsMode
            ? ScalaCodec.exportCustomCentsToTun(name: "Sayr Custom \(customEdoDivisions)-EDO", cents: customCentsTable, a4Hz: a4Hz)
            : ScalaCodec.exportMaqamToTun(maqam: currentMaqam, root: currentRoot, a4Hz: a4Hz)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(currentMaqam.id)-\(currentRoot.label.lowercased()).tun"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try text.write(to: url, atomically: true, encoding: .utf8)
                whisper("Afinação AnaMark .tun exportada: \(url.lastPathComponent)")
            } catch {
                whisper("Erro ao salvar .tun: \(error.localizedDescription)")
            }
        }
    }

    /// Exports a 408-byte MIDI Tuning Standard (MTS) Bulk Tuning Dump (.syx) for hardware/DAW synths
    public func exportMtsSysexPanel() {
        let data = SayrMidiEngine.buildMTSBulkTuningSysEx(
            name: "Sayr \(currentMaqam.name)",
            steps24: currentMaqam.steps24,
            rootQ: rootQ,
            temperament: temperament,
            a4Hz: a4Hz
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(currentMaqam.id)-\(currentRoot.label.lowercased()).syx"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try data.write(to: url, options: .atomic)
                whisper("Tabela MIDI MTS (.syx) exportada: \(url.lastPathComponent)")
            } catch {
                whisper("Erro ao salvar .syx: \(error.localizedDescription)")
            }
        }
    }

    /// Applies historical musicological temperament curves to customCentsTable (v16.0)
    public func applyHistoricalTemperamentPreset(_ presetId: String) {
        switch presetId {
        case "al_farabi":
            customEdoDivisions = 24
            customCentsTable = [0.0, 203.9, 354.5, 498.0, 702.0, 905.9, 1056.5, 1200.0]
            useCustomCentsMode = true
            whisper("Temperamento Histórico: Al-Farabi (terça neutra 27:22 · 354,5¢)")
        case "safi_al_din":
            customEdoDivisions = 17
            customCentsTable = [0.0, 203.9, 384.4, 498.0, 702.0, 905.9, 1086.3, 1200.0]
            useCustomCentsMode = true
            whisper("Temperamento Histórico: Safi al-Din (17 limas pitagóricas)")
        case "arel_ezgi_53":
            customEdoDivisions = 53
            customCentsTable = [0.0, 203.8, 339.6, 498.1, 701.9, 905.7, 1041.5, 1200.0]
            useCustomCentsMode = true
            whisper("Temperamento Histórico: Arel-Ezgi-Uzdilek (53-TET · komas 22,6¢)")
        default:
            customEdoDivisions = 24
            customCentsTable = [0.0, 203.9, 386.3, 498.0, 702.0, 884.4, 1088.3, 1200.0]
            useCustomCentsMode = true
            whisper("Temperamento Histórico: Entonação Justa 5-Limit (Pura)")
        }
    }

    /// Offline 24-TET Maqam & Intiqal statistical detector from live or offline YIN pitch samples
    public func detectMaqamFromSamples(_ samples: [PitchSample]) -> [DetectedMaqamMatch] {
        guard samples.count >= 5 else { return [] }
        var hist = Array(repeating: 0, count: 24)
        for s in samples {
            let qInt = Int(round(s.quarterTone))
            let rel = ((qInt - rootQ) % 24 + 24) % 24
            hist[rel] += 1
        }
        let total = max(1, samples.count)
        var seen = Set<String>()
        var scored: [DetectedMaqamMatch] = []
        for m in allMaqamat {
            guard !seen.contains(m.id) else { continue }
            seen.insert(m.id)
            let stepSet = Set(m.steps24.map { (($0 % 24) + 24) % 24 })
            var inScaleHits = 0
            var emphasisHits = 0
            var distinctMatched = 0
            for q in stepSet {
                if hist[q] > 0 {
                    inScaleHits += hist[q]
                    distinctMatched += 1
                    if m.emphasisSteps.contains(q) { emphasisHits += hist[q] }
                }
            }
            let coverage = Double(inScaleHits) / Double(total)
            let emphasisBonus = (Double(emphasisHits) / Double(total)) * 0.12
            let pct = max(0, min(100, Int(round((coverage + emphasisBonus) * 100.0))))
            scored.append(DetectedMaqamMatch(id: m.id, maqam: m, scorePct: pct, matchedDegrees: distinctMatched))
        }
        return Array(
            scored
                .sorted { $0.scorePct == $1.scorePct ? $0.matchedDegrees > $1.matchedDegrees : $0.scorePct > $1.scorePct }
                .prefix(3)
        )
    }

    /// Transcribes Melograph YIN pitch curve into quantized quarter-tone MusicXML 4.0
    public func transcribeMelographToMusicXmlPanel() {
        let sourceSamples = offlineAnalysis?.samples ?? pitchHistory
        guard sourceSamples.count >= 4 else {
            whisper("Grave ou importe um áudio no Melograph antes de transcrever")
            return
        }
        var transcribed: [MotifStep] = []
        let baseQ = 120 + rootQ
        let beatSec = 60.0 / Double(max(40, bpm))
        var runQ = Int(round(sourceSamples[0].quarterTone))
        var runStart = sourceSamples[0].timestamp
        var runCount = 1

        func flushRun(endTimestamp: Double) {
            guard runCount >= 2 else { return }
            let durSec = max(0.08, endTimestamp - runStart)
            let rawBeats = max(0.25, min(4.0, durSec / beatSec))
            let quantizedBeats = max(0.25, (round(rawBeats * 4.0) / 4.0))
            transcribed.append(MotifStep(offsetQ: runQ - baseQ, beats: quantizedBeats, velocity: 0.85))
        }

        for i in 1..<sourceSamples.count {
            let s = sourceSamples[i]
            let qInt = Int(round(s.quarterTone))
            if abs(qInt - runQ) <= 0 {
                runCount += 1
            } else {
                flushRun(endTimestamp: s.timestamp)
                runQ = qInt
                runStart = s.timestamp
                runCount = 1
            }
        }
        if let lastT = sourceSamples.last?.timestamp {
            flushRun(endTimestamp: lastT + 0.12)
        }
        guard !transcribed.isEmpty else {
            whisper("Nenhuma nota sustentada detectada para transcrição")
            return
        }
        let xml = MotifExporter.exportMusicXML(
            steps: Array(transcribed.prefix(96)),
            rootQ: rootQ,
            bpm: bpm,
            title: "Transcrição Taqsim (Melograph)",
            maqamName: currentMaqam.name
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-taqsim-\(currentMaqam.id)-\(bpm)bpm.musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            whisper("Transcrição MusicXML 4.0 salva (\(min(96, transcribed.count)) notas)")
        }
    }

    public func exportIqaStemsPanel() {
        let panel = NSOpenPanel()
        panel.title = "Escolher Pasta para Stems WAV (Dum, Tak, Ka, Riqq, Drone)"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Exportar Stems"
        guard panel.runModal() == .OK, let dirURL = panel.url else { return }
        let beatsSnap = activeIqaBeats
        let bpmSnap = bpm
        let polySnap = iqaPolyrhythmLayer
        let swingSnap = iqaSwingAmount
        let rootHzSnap = MicrotonalTheory.frequencyHz(forQuarterTone: Double(96 + rootQ), a4Hz: a4Hz)
        let droneSnap = droneEnabled
        let iqaNameSnap = activeSequencerIqa.name
        whisper("Renderizando stems WAV de \(iqaNameSnap) (4 ciclos)...")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let stems = SayrAudioEngine.renderIqaStems(
                beats: beatsSnap,
                bpm: bpmSnap,
                polyrhythmLayer: polySnap,
                swingAmount: swingSnap,
                rootHz: rootHzSnap,
                includeDrone: droneSnap,
                cycles: 4
            )
            var written = 0
            let safePrefix = StudioState.safeFilenameSlug(iqaNameSnap, fallback: "iqa")
            for (name, data) in stems {
                let safeSuffix = StudioState.safeFilenameSlug(name, fallback: "stem.wav")
                let fileURL = dirURL.appendingPathComponent("\(safePrefix)-\(safeSuffix)")
                if (try? data.write(to: fileURL, options: .atomic)) != nil { written += 1 }
            }
            DispatchQueue.main.async {
                self?.whisper("\(written) stems WAV exportados em \(dirURL.lastPathComponent)/")
            }
        }
    }

    public func exportMultitrackSessionPanel() {
        let panel = NSOpenPanel()
        panel.title = "Exportar Sessão Multi-Pista (4 Canais WAV: Solo, Takht, Drone, Percussão)"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Exportar 4 Canais WAV"
        guard panel.runModal() == .OK, let dirURL = panel.url else { return }
        let stepsSnap = activeEntity.steps24
        let rootQSnap = rootQ
        let a4Snap = a4Hz
        let tempSnap = temperament
        let timbreSnap = acousticTimbre
        let beatsSnap = activeIqaBeats
        let bpmSnap = bpm
        let polySnap = iqaPolyrhythmLayer
        let swingSnap = iqaSwingAmount
        let titleSlug = StudioState.safeFilenameSlug(activeEntity.shortName, fallback: "session")
        whisper("Renderizando sessão multi-pista 4 canais WAV...")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let tracks = SayrAudioEngine.renderMultitrackSession(
                maqamSteps: stepsSnap,
                rootQ: rootQSnap,
                a4Hz: a4Snap,
                temperament: tempSnap,
                timbre: timbreSnap,
                beats: beatsSnap,
                bpm: bpmSnap,
                polyrhythmLayer: polySnap,
                swingAmount: swingSnap,
                cycles: 4
            )
            var written = 0
            for (name, data) in tracks {
                let safeSuffix = StudioState.safeFilenameSlug(name, fallback: "track.wav")
                let fileURL = dirURL.appendingPathComponent("sayr-\(titleSlug)-\(safeSuffix)")
                if (try? data.write(to: fileURL, options: .atomic)) != nil { written += 1 }
            }
            DispatchQueue.main.async {
                self?.whisper("\(written) pistas WAV exportadas em \(dirURL.lastPathComponent)/")
            }
        }
    }

    /// Frente 1: Offline 24-bit Stereo WAV Master Mix + Complete Stems (Looper 4x + Drone + Iqa' + FX/IR/EQ)
    public func exportCompleteMixAndStemsWav24Panel() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Exportar Mix + Stems 24-bit"
        guard panel.runModal() == .OK, let dirURL = panel.url else { return }

        let droneHz = MicrotonalTheory.frequencyHz(
            forQuarterTone: Double(96 + rootQ),
            rootQ: rootQ,
            temperament: temperament,
            a4Hz: a4Hz
        )
        let config = SayrStudioRenderConfig(
            timbre: acousticTimbre,
            rishaPosition: rishaPosition,
            roomAmbience: roomAmbience,
            irMix: irMix,
            sympatheticResonance: sympatheticResonance,
            stereoMicPosition: stereoMicPosition,
            stereoWidth: stereoWidth,
            eqLowDb: eqLowDb,
            eqMidDb: eqMidDb,
            eqHighDb: eqHighDb,
            droneEnabled: droneEnabled,
            droneRootHz: droneHz,
            droneVolume: droneVolume,
            droneTimbre: droneTimbre,
            instrumentGain: instrumentGain,
            droneBusGain: droneBusGain,
            percussionGain: percussionGain,
            dumGain: dumGain,
            takGain: takGain,
            kaGain: kaGain,
            riqqGain: riqqGain,
            fxRack: fxRack,
            rootQ: rootQ,
            a4Hz: a4Hz,
            temperament: temperament,
            bpm: bpm,
            polyrhythmLayer: iqaPolyrhythmLayer,
            swingAmount: iqaSwingAmount,
            irPresetId: selectedIRPresetId
        )
        let tracksSnap = looper.tracks
        let beatsSnap = currentIqa.beats
        let titleSlug = StudioState.safeFilenameSlug(currentMaqam.name, fallback: "sayr-mix")
        whisper("Renderizando Mix Master + Stems 24-bit WAV offline...")

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let files = SayrAudioEngine.renderCompleteStudioMixAndStems24Bit(
                config: config,
                looperTracks: tracksSnap,
                beats: beatsSnap,
                cycles: 4,
                sampleRate: 48000
            )
            var written = 0
            for (name, data) in files {
                let fileURL = dirURL.appendingPathComponent("sayr-\(titleSlug)-\(name)")
                if (try? data.write(to: fileURL, options: .atomic)) != nil { written += 1 }
            }
            DispatchQueue.main.async {
                self?.whisper("\(written) arquivos 24-bit WAV (Master + Stems) salvos em \(dirURL.lastPathComponent)/")
            }
        }
    }

    public func playEtude(_ etude: StudyEtude) {
        previewTask?.cancel()
        activeEtude = etude
        let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
        let beatSec = (60.0 / Double(max(48, etude.bpm))) / spd
        let baseQ = 120 + etude.rootQ
        whisper("Tocando Étude: \(etude.title)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for note in etude.notes {
                if Task.isCancelled { return }
                self.playNote(quarterTone: baseQ + note.offsetQ, velocity: note.isAccent ? 0.92 : 0.76, recordToMotif: false)
                let waitNs = UInt64(max(0.08, note.beats * beatSec) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: waitNs)
            }
        }
    }

    // MARK: - Frente 4: Active Follow-Along, Adaptive Drill & Dossier Audition

    public func startEtudeFollowAlong(_ etude: StudyEtude) {
        previewTask?.cancel()
        activeEtude = etude
        followAlongSession = FollowAlongSession(etude: etude)
        followAlongActive = true
        if let first = etude.notes.first {
            activeStaffPitchQ = 120 + etude.rootQ + first.offsetQ
        }
        if !micListening {
            toggleMic()
        }
        whisper("Follow-Along ativo: \(etude.title) — toque \(etude.notes.first?.noteLabel ?? "a tônica")")
    }

    public func stopEtudeFollowAlong() {
        followAlongActive = false
        whisper("Follow-Along pausado")
    }

    public func adaptiveDrillRecommendation() -> AdaptiveDrillRecommendation {
        AdaptivePracticeEngine.recommendDrill(
            history: analytics.intonationSessions,
            catalog: allMaqamat,
            fallbackMaqamId: maqamId,
            rootQ: rootQ
        )
    }

    public func launchAdaptiveDrill() {
        let rec = adaptiveDrillRecommendation()
        entityMode = .maqam
        maqamId = rec.maqamId
        rootQ = rec.rootQ
        bpm = rec.targetBpm
        syncDrone()
        syncSympatheticScale()
        rescheduleTransportIfRunning()
        let maqam = allMaqamat.first(where: { $0.id == rec.maqamId }) ?? currentMaqam
        let etude = StudyEtudeGenerator.generate(
            kind: rec.etudeKind,
            maqam: maqam,
            rootQ: rec.rootQ,
            bpm: rec.targetBpm
        )
        startEtudeFollowAlong(etude)
    }

    public func auditionDossierTonic(_ dossier: StudyDossier) {
        previewTask?.cancel()
        let baseQ = 120 + dossier.rootQ
        whisper("Audição da Tônica (Qarar) · \(dossier.title)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            self.activeStaffPitchQ = baseQ
            self.playNote(quarterTone: baseQ, velocity: 0.90, recordToMotif: false)
            try? await Task.sleep(nanoseconds: 520_000_000)
            if Task.isCancelled { return }
            self.activeStaffPitchQ = baseQ + 24
            self.playNote(quarterTone: baseQ + 24, velocity: 0.72, recordToMotif: false)
            try? await Task.sleep(nanoseconds: 520_000_000)
            if Task.isCancelled { return }
            self.activeStaffPitchQ = baseQ
            self.playNote(quarterTone: baseQ, velocity: 0.86, recordToMotif: false)
        }
    }

    public func auditionDossierLowerJins(_ dossier: StudyDossier) {
        previewTask?.cancel()
        let maqam = allMaqamat.first(where: { $0.id == dossier.maqamId }) ?? currentMaqam
        let lowerSteps = Array(maqam.steps24.prefix(5))
        let contour = lowerSteps + lowerSteps.dropLast().reversed()
        let baseQ = 120 + dossier.rootQ
        whisper("Audição do Jins Inferior · \(maqam.name)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, stepQ) in contour.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + stepQ
                self.activeStaffPitchQ = q
                self.playNote(quarterTone: q, velocity: idx == 0 || idx == contour.count - 1 ? 0.90 : 0.78, recordToMotif: false)
                try? await Task.sleep(nanoseconds: 340_000_000)
            }
        }
    }

    public func auditionDossierSayr(_ dossier: StudyDossier) {
        previewTask?.cancel()
        let maqam = allMaqamat.first(where: { $0.id == dossier.maqamId }) ?? currentMaqam
        let steps = maqam.steps24
        guard !steps.isEmpty else { return }
        var contour: [Int] = []
        let lower = Array(steps.prefix(4))
        contour.append(contentsOf: lower)
        if steps.count > 4 {
            contour.append(contentsOf: steps.dropFirst(4))
        }
        contour.append(24)
        contour.append(contentsOf: steps.reversed())
        let baseQ = 120 + dossier.rootQ
        let stepNs = UInt64(max(0.18, 60.0 / Double(max(60, dossier.bpm)) * 0.65) * 1_000_000_000)
        whisper("Audição da Trajetória Sayr · \(maqam.name)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, stepQ) in contour.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + stepQ
                self.activeStaffPitchQ = q
                self.playNote(quarterTone: q, velocity: idx == 0 || idx == contour.count - 1 ? 0.92 : 0.78, recordToMotif: false)
                try? await Task.sleep(nanoseconds: stepNs)
            }
        }
    }

    public func loadEtudeIntoMotif(_ etude: StudyEtude) {
        activeEtude = etude
        motifSteps = etude.notes.map { note in
            MotifStep(offsetQ: note.offsetQ, beats: note.beats, velocity: note.isAccent ? 0.92 : 0.76)
        }
        whisper("Étude carregado no Motif Studio (\(motifSteps.count) notas)")
    }

    public func exportEtudeMusicXmlPanel(_ etude: StudyEtude) {
        let steps = etude.notes.map { note in
            MotifStep(offsetQ: note.offsetQ, beats: note.beats, velocity: note.isAccent ? 0.92 : 0.76)
        }
        let xml = MotifExporter.exportMusicXML(
            steps: steps,
            rootQ: etude.rootQ,
            bpm: etude.bpm,
            title: etude.title,
            maqamName: etude.maqamName
        )
        let panel = NSSavePanel()
        let slug = etude.kind.rawValue
        panel.nameFieldStringValue = "sayr-etude-\(slug)-\(etude.bpm)bpm.musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            whisper("Étude MusicXML 4.0 salvo: \(url.lastPathComponent)")
        }
    }

    public func exportStudentBackupPanel() {
        guard let data = analytics.exportBackupJSON() else {
            whisper("Falha ao serializar backup da Academia")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-academia-backup.json"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Backup portátil salvo: \(url.lastPathComponent)")
        }
    }

    public func importStudentBackupPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url,
           let data = StudioState.readBoundedData(from: url, maxBytes: 4 * 1024 * 1024),
           analytics.importBackupJSON(data) {
            whisper("Progresso da Academia restaurado de \(url.lastPathComponent)")
        } else {
            whisper("Arquivo de backup inválido, grande demais (>4 MB) ou cancelado")
        }
    }

    public func exportStudentReportPDFPanel() {
        guard let pdf = StudySheetExporter.renderStudentReportPDF(
            journal: analytics.journal,
            lessonProgress: analytics.lessonProgress,
            lessons: StudyDossierLibrary.all,
            intonationSessions: analytics.intonationSessions,
            rhythmSessions: analytics.rhythmSessions
        ) else {
            whisper("Falha ao gerar boletim PDF")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-boletim-academia.pdf"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? pdf.write(to: url, options: .atomic)
            whisper("Boletim PDF vetorial salvo: \(url.lastPathComponent)")
        }
    }

    public func importKbmPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url,
           let raw = StudioState.readBoundedString(from: url, maxBytes: 512 * 1024),
           let parsed = ScalaCodec.parseKbm(raw) {
            kbmMapping = parsed
            a4Hz = max(415, min(446, parsed.referenceFrequencyHz))
            syncDrone()
            whisper(".kbm importado: A4=\(String(format: "%.1fHz", a4Hz)) · \(parsed.mapSize) teclas")
        } else {
            whisper("Arquivo .kbm inválido, grande demais (>512 KB) ou cancelado")
        }
    }

    // MARK: - Melograph Offline Audio Analysis

    public func importAudioForMelographPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Analisar Áudio Offline no Melograph (.wav, .mp3, .m4a)"
        if panel.runModal() == .OK, let url = panel.url {
            whisper("Analisando curva YIN de \(url.lastPathComponent)...")
            let refA4 = a4Hz
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let result = SayrAudioEngine.analyzeAudioFile(url: url, a4Hz: refA4)
                DispatchQueue.main.async {
                    guard let self else { return }
                    if let result, !result.samples.isEmpty {
                        self.offlineAnalysis = result
                        self.melographZoom = 1.0
                        self.melographScroll = 0.0
                        self.melographCursorSec = 0.0
                        self.whisper("Análise concluída: \(result.samples.count) quadros (\(String(format: "%.1fs", result.durationSec)))")
                    } else {
                        self.whisper("Não foi possível extrair entonação do áudio selecionado")
                    }
                }
            }
        }
    }

    public func analyzeLatestTakeInMelograph() {
        guard let take = lastTake else {
            whisper("Grave um take primeiro para analisar no Melograph")
            return
        }
        let refA4 = a4Hz
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = SayrAudioEngine.analyzeRecordedTake(take, a4Hz: refA4)
            DispatchQueue.main.async {
                guard let self else { return }
                if let result, !result.samples.isEmpty {
                    self.offlineAnalysis = result
                    self.melographZoom = 1.0
                    self.melographScroll = 0.0
                    self.melographCursorSec = 0.0
                    self.whisper("Take analisado: \(result.samples.count) quadros")
                } else {
                    self.whisper("Take sem sinal tonal detectável")
                }
            }
        }
    }

    public func clearOfflineMelograph() {
        offlineAnalysis = nil
        melographZoom = 1.0
        melographScroll = 0.0
    }

    public func autoCalibrateA4FromOffline() {
        guard let off = offlineAnalysis, off.samples.count >= 6 else {
            whisper("Importe ou grave um áudio primeiro para auto-calibrar A4")
            return
        }
        let sorted = off.samples.map(\.centsDeviation).sorted()
        let medianCents = sorted[sorted.count / 2]
        let proposed = a4Hz * pow(2.0, medianCents / 1200.0)
        let newA4 = max(415.0, min(446.0, round(proposed * 10.0) / 10.0))
        a4Hz = newA4
        let recalculated: [PitchSample] = off.samples.map { s in
            let q = 138.0 + 24.0 * log2(max(20.0, s.frequencyHz) / newA4)
            let nearest = round(q)
            let cents = (q - nearest) * 50.0
            let label = MicrotonalTheory.noteLabel(forQuarterTone: Int(nearest))
            return PitchSample(timestamp: s.timestamp, frequencyHz: s.frequencyHz, quarterTone: q, centsDeviation: cents, noteLabel: label)
        }
        let mods = ReferenceAcousticAnalyzer.segmentMaqamTimeline(
            samples: recalculated,
            durationSec: off.durationSec,
            catalog: allMaqamat,
            defaultRootQ: rootQ
        )
        let notes = MicrotonalTranscriptionEngine.transcribe(samples: recalculated)
        offlineAnalysis = OfflinePitchAnalysis(
            fileName: off.fileName,
            durationSec: off.durationSec,
            samples: recalculated,
            waveformEnvelope: off.waveformEnvelope,
            estimatedA4Hz: newA4,
            detectedModulations: mods,
            transcribedNotes: notes
        )
        syncDrone()
        whisper("A4 auto-calibrado para \(String(format: "%.1f Hz", newA4)) (desvio mediano \(String(format: "%+.1f¢", medianCents)))")
    }

    // MARK: - Vector PDF Study Sheet & High-Res PNG Snapshot Export (Onda B)

    public func exportVectorPDFPanel() {
        let modTarget: MaqamDefinition? = showIntiqalOverlay ? intiqalTargetMaqam : nil
        guard let data = StudySheetExporter.renderVectorPDF(
            maqam: currentMaqam,
            root: currentRoot,
            a4Hz: a4Hz,
            iqa: currentIqa,
            temperament: temperament,
            modulationTarget: modTarget
        ) else {
            whisper("Erro ao gerar PDF vetorial")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-estudo-\(currentMaqam.id)-\(currentRoot.label.lowercased()).pdf"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Folha de Estudo PDF exportada: \(url.lastPathComponent)")
        }
    }

    public func exportSnapshotPNGPanel() {
        let p = palette
        let maqam = currentMaqam
        let root = currentRoot
        let rQ = rootQ
        let iqa = currentIqa
        let temp = temperament
        let portalTitle = activePortal.title.uppercased()
        let currentBpm = bpm
        let currentA4 = Int(a4Hz)

        let snapshotView = VStack(alignment: .leading, spacing: 12) {
            HStack {
                SayrBrandMedallionView(palette: p, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SAYR STUDIO · \(portalTitle)")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Text("Maqam \(maqam.name) · \(root.label) · \(temp.name)")
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Text("Iqa' \(iqa.name) · \(currentBpm) BPM · A4 \(currentA4)Hz")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            Text("\(maqam.ajnas) — \(maqam.character)")
                .font(.system(size: 12))
                .foregroundStyle(p.muted)
            HStack(spacing: 8) {
                ForEach(maqam.steps24, id: \.self) { step in
                    let absQ = 96 + rQ + step
                    VStack(spacing: 3) {
                        Text(MicrotonalTheory.noteLabel(forQuarterTone: absQ))
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .foregroundStyle(p.ink)
                        Text("+\(step * 50)¢")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(step % 2 == 1 ? p.micro : p.brass)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(step == 0 ? p.statusDanger : p.brass.opacity(0.45), lineWidth: 1))
                }
            }
        }
        .padding(24)
        .background(p.ground)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.brass.opacity(0.5), lineWidth: 1.5))

        guard let pngData = StudySheetExporter.renderHighResPNG(snapshotView, width: 1040, height: 260) else {
            whisper("Erro ao renderizar captura PNG")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(maqam.id)-\(p.id).png"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? pngData.write(to: url, options: .atomic)
            whisper("PNG Alta Resolução exportado: \(url.lastPathComponent)")
        }
    }

    public func exportIqaMidiPanel() {
        let data = MotifExporter.exportIqaMIDI(
            beats: activeIqaBeats,
            polyrhythmLayer: iqaPolyrhythmLayer,
            bpm: bpm,
            bars: 4,
            title: "Sayr Iqa - \(currentIqa.name)"
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-iqa-\(currentIqa.id)-\(bpm)bpm.mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("MIDI Percussivo (Ch 10) exportado: \(url.lastPathComponent)")
        }
    }

    /// Frente 5: Exporta sessão completa multi-pista (Tempo + Iqa' Ch 10 + Pistas Microtonais do Looper) em SMF Format 1.
    public func exportStudioSessionMidiPanel() {
        let data = MotifExporter.exportStudioSessionMIDI(
            looperTracks: looper.tracks,
            beats: activeIqaBeats,
            polyrhythmLayer: iqaPolyrhythmLayer,
            rootQ: rootQ,
            bpm: bpm,
            temperament: temperament,
            cycles: 4,
            title: "Sayr Session - \(currentMaqam.name) + \(currentIqa.name)"
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-sessao-\(currentMaqam.id)-\(currentIqa.id)-\(bpm)bpm.mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Sessão MIDI Multi-Pista (SMF-1) salva: \(url.lastPathComponent)")
        }
    }

    public func makeDraggableSessionMidiURL() -> URL? {
        let data = MotifExporter.exportStudioSessionMIDI(
            looperTracks: looper.tracks,
            beats: activeIqaBeats,
            polyrhythmLayer: iqaPolyrhythmLayer,
            rootQ: rootQ,
            bpm: bpm,
            temperament: temperament,
            cycles: 4,
            title: "Sayr Session - \(currentMaqam.name) + \(currentIqa.name)"
        )
        let safeMaqam = Self.safeFilenameSlug(currentMaqam.id, fallback: "maqam")
        let safeIqa = Self.safeFilenameSlug(currentIqa.id, fallback: "iqa")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Sayr_Session_\(safeMaqam)_\(safeIqa)_\(bpm)bpm.mid")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public func seedLooperModalOstinato(trackId: Int) {
        let steps = activeEntity.steps24.isEmpty ? currentMaqam.steps24 : activeEntity.steps24
        let ghammaz = activeEntity.ghammazQ > 0 ? activeEntity.ghammazQ : currentMaqam.ghammazQ
        looper.seedModalOstinato(
            trackId: trackId,
            steps24: steps,
            rootQ: rootQ,
            ghammazQ: ghammaz,
            cycleSteps: max(4, activeIqaBeats.count)
        )
        whisper("Ostinato modal 24-TET gerado na Pista \(trackId + 1) (\(currentMaqam.name))")
    }

    public func refreshAudioHardware() {
        audioHardware = CoreAudioHAL.queryHardwareStatus()
    }

    public func setAudioBufferFrames(_ frames: UInt32) {
        audioHardware = CoreAudioHAL.setBufferFrames(frames)
        whisper(String(format: "CoreAudio Buffer: %u frames (%.1f ms)", audioHardware.bufferFrames, audioHardware.latencyMs))
    }

    // MARK: - Motif Studio & 14-bit MIDI / MusicXML 4.0 Export

    public func loadMotifFromCurrentMaqam() {
        let steps = currentMaqam.steps24
        motifSteps = steps.map { MotifStep(offsetQ: $0, beats: 0.5, velocity: 0.82) } + [MotifStep(offsetQ: 24, beats: 1.5, velocity: 0.92)]
        whisper("Motif preenchido com Maqam \(currentMaqam.name)")
    }

    public func undoMotifStep() {
        if !motifSteps.isEmpty { motifSteps.removeLast() }
    }

    public func clearMotif() {
        motifSteps.removeAll()
        whisper("Motif limpo")
    }

    public func playMotif() {
        guard !motifSteps.isEmpty else { return }
        previewTask?.cancel()
        let stepsSnapshot = motifSteps
        let baseQ = 120 + rootQ
        let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
        let beatSec = (60.0 / Double(max(40, bpm))) / spd
        previewTask = Task {
            for step in stepsSnapshot {
                if Task.isCancelled { return }
                let q = baseQ + step.offsetQ
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: step.velocity, recordToMotif: false)
                    self.activeStaffPitchQ = q
                }
                let ns = UInt64(max(0.10, step.beats * beatSec) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: ns)
            }
            await MainActor.run { self.activeStaffPitchQ = nil }
        }
    }

    public func exportMotifMidiPanel() {
        guard !motifSteps.isEmpty else {
            whisper("Adicione notas ao Motif antes de exportar")
            return
        }
        let midiData = MotifExporter.exportMIDI(
            steps: motifSteps,
            rootQ: rootQ,
            bpm: bpm,
            temperament: temperament,
            title: "Sayr Motif - \(currentMaqam.name)"
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-motif-\(currentMaqam.id)-\(bpm)bpm.mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? midiData.write(to: url, options: .atomic)
            whisper("MIDI 14-bit exportado: \(url.lastPathComponent)")
        }
    }

    public func exportMotifMusicXmlPanel() {
        guard !motifSteps.isEmpty else {
            whisper("Adicione notas ao Motif antes de exportar")
            return
        }
        let xml = MotifExporter.exportMusicXML(
            steps: motifSteps,
            rootQ: rootQ,
            bpm: bpm,
            title: "Sayr Motif",
            maqamName: currentMaqam.name
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-motif-\(currentMaqam.id)-\(bpm)bpm.musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            whisper("MusicXML 4.0 exportado: \(url.lastPathComponent)")
        }
    }

    public func appendPitchSample(_ sample: PitchSample) {
        lastPlayedLabel = sample.noteLabel
        lastPlayedHz = sample.frequencyHz
        if activeLessonValidationId != nil {
            let relQ = ((Int(round(sample.quarterTone)) - rootQ) % 24 + 24) % 24
            if activeEntity.steps24.contains(relQ) && abs(sample.centsDeviation) <= 22.0 {
                lessonValidatedDegrees.insert(relQ)
            }
        }
        if followAlongActive, var session = followAlongSession, !session.completed {
            let eval = session.ingest(quarterTone: sample.quarterTone, centsDeviation: sample.centsDeviation)
            followAlongSession = session
            activeStaffPitchQ = Int(round(sample.quarterTone))
            if eval.completed {
                followAlongActive = false
                analytics.recordLessonPractice(selectedDossierId, avgCents: abs(eval.deltaCents), addMinutes: 3)
                whisper("Follow-Along concluído! Precisão \(eval.accuracyPct)% · Sequência \(session.bestStreak)")
            }
        }
        guard !melographFrozen else { return }
        pitchHistory.append(sample)
        if pitchHistory.count > 180 {
            pitchHistory.removeFirst(pitchHistory.count - 180)
        }
        realtimeMaqamDetector.ingest(quarterTone: sample.quarterTone, centsDeviation: sample.centsDeviation, weight: max(0.25, sample.confidence))
        let now = Date().timeIntervalSinceReferenceDate
        if now - lastIntonationStatsAt >= 0.20 {
            lastIntonationStatsAt = now
            recomputeIntonationStats()
            realtimeMaqamMatches = realtimeMaqamDetector.topMatches(catalog: allMaqamat, rootQ: rootQ, limit: 3)
            if smartCompanionEnabled, let top = realtimeMaqamMatches.first, top.confidence >= 0.72 {
                smartCompanionSuggestedMaqam = "\(top.name) (\(Int(round(top.confidence * 100)))%)"
                if top.confidence >= 0.86 && top.maqamId != maqamId && (now - lastCompanionAutoSwitchAt >= 3.5) {
                    lastCompanionAutoSwitchAt = now
                    pushMelodicUndoSnapshot()
                    entityMode = .maqam
                    maqamId = top.maqamId
                    whisper("Auto-Jins: modulação detectada → \(top.name)")
                }
            }
        }
    }

    public func recomputeIntonationStats() {
        let samples = offlineAnalysis?.samples ?? pitchHistory
        guard !samples.isEmpty else {
            degreeIntonationStats = []
            melographOverallStability = 100
            activeLiveJinsLabel = ""
            activeLiveJinsSteps = []
            return
        }
        let allowed = Set(activeEntity.steps24)
        var buckets: [Int: (hits: Int, absSum: Double, signedSum: Double)] = [:]
        for s in samples {
            let rel = ((Int(round(s.quarterTone)) - rootQ) % 24 + 24) % 24
            guard allowed.contains(rel) else { continue }
            let cur = buckets[rel] ?? (0, 0.0, 0.0)
            buckets[rel] = (cur.hits + 1, cur.absSum + abs(s.centsDeviation), cur.signedSum + s.centsDeviation)
        }
        let stats: [DegreeIntonationStat] = activeEntity.steps24.compactMap { rel in
            guard let b = buckets[rel], b.hits > 0 else { return nil }
            let label = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ + rel)
            return DegreeIntonationStat(
                id: rel,
                relativeQ: rel,
                noteLabel: label,
                hits: b.hits,
                avgAbsCents: b.absSum / Double(b.hits),
                signedMeanCents: b.signedSum / Double(b.hits)
            )
        }
        degreeIntonationStats = stats
        if stats.isEmpty {
            melographOverallStability = 100
        } else {
            let sum = stats.reduce(0) { $0 + $1.accuracyPercent }
            melographOverallStability = sum / stats.count
        }

        // Live Jins / Sayr region detection on recent 16 samples
        let recent = Array(samples.suffix(16))
        if recent.count >= 4 {
            let relSet = Set(recent.map { ((Int(round($0.quarterTone)) - rootQ) % 24 + 24) % 24 })
            let ghammaz = activeEntity.ghammazQ
            let lowerHits = recent.filter { (((Int(round($0.quarterTone)) - rootQ) % 24 + 24) % 24) <= ghammaz }.count
            let isUpperRegister = Double(lowerHits) / Double(recent.count) < 0.42
            let offsetBase = isUpperRegister ? ghammaz : 0
            var bestJins: JinsDefinition? = nil
            var bestScore = 0.0
            for j in MicrotonalTheory.ajnasList {
                let jSteps = Set(j.intervalsQ.map { ((($0 + offsetBase) % 24) + 24) % 24 })
                let hits = relSet.intersection(jSteps).count
                let score = Double(hits) / Double(max(1, jSteps.count))
                if score > bestScore && hits >= 2 {
                    bestScore = score
                    bestJins = j
                }
            }
            if let bj = bestJins, bestScore >= 0.45 {
                let regTag = isUpperRegister ? "Superior" : "Base"
                activeLiveJinsLabel = "\(bj.name) · \(regTag)"
                activeLiveJinsSteps = Set(bj.intervalsQ.map { ((($0 + offsetBase) % 24) + 24) % 24 })
            } else {
                activeLiveJinsLabel = isUpperRegister ? "Registro Superior (Ghammaz)" : "Jins Base (Qarar)"
                activeLiveJinsSteps = []
            }
        }
    }

    public func exportMelographCSVPanel() {
        let src = offlineAnalysis?.samples ?? pitchHistory
        guard !src.isEmpty else {
            whisper("Sem amostras no Melograph para exportar")
            return
        }
        let t0 = src.first?.timestamp ?? 0.0
        let tuples = src.map { s in
            (timeSec: max(0.0, s.timestamp - t0), hz: s.frequencyHz, quarterTone: s.quarterTone, cents: s.centsDeviation, note: s.noteLabel)
        }
        let csv = MelographPitchExporter.exportCSV(samples: tuples, maqamName: activeEntity.title, temperamentName: temperament.name)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-melograph-\(maqamId).csv"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? csv.write(to: url, atomically: true, encoding: .utf8)
            whisper("Curva Melograph CSV salva (\(tuples.count) pontos)")
        }
    }

    public func exportMelographJSONPanel() {
        let src = offlineAnalysis?.samples ?? pitchHistory
        guard !src.isEmpty else {
            whisper("Sem amostras no Melograph para exportar")
            return
        }
        let t0 = src.first?.timestamp ?? 0.0
        let tuples = src.map { s in
            (timeSec: max(0.0, s.timestamp - t0), hz: s.frequencyHz, quarterTone: s.quarterTone, cents: s.centsDeviation, note: s.noteLabel)
        }
        let json = MelographPitchExporter.exportJSON(samples: tuples, maqamName: activeEntity.title, temperamentName: temperament.name, overallScore: melographOverallStability)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-melograph-\(maqamId).json"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? json.write(to: url, atomically: true, encoding: .utf8)
            whisper("Curva Melograph JSON salva (\(tuples.count) pontos)")
        }
    }

    public func syncDrone() {
        audio.setDrone(enabled: droneEnabled, rootQ: rootQ, a4Hz: a4Hz, volume: droneVolume)
        syncSympatheticScale()
        persistPrefs()
    }

    public func toggleDrone() {
        droneEnabled.toggle()
        syncDrone()
        whisper(droneEnabled ? "Drone Mestre 3:2 ativo (\(currentRoot.label))" : "Drone silenciado")
    }

    public func toggleMic() {
        let target = !micListening
        audio.setMicrophoneListening(target) { [weak self] in
            self?.a4Hz ?? 440.0
        }
    }

    public func refreshInputDevices() {
        availableInputDevices = CoreAudioHAL.listInputDevices()
        if selectedInputDeviceID != 0 && !availableInputDevices.contains(where: { $0.id == selectedInputDeviceID }) {
            selectedInputDeviceID = 0
            audio.setSelectedInputDevice(0)
        }
    }

    public func selectInputDevice(_ id: AudioDeviceID) {
        selectedInputDeviceID = id
        audio.setSelectedInputDevice(id)
        let devName = availableInputDevices.first(where: { $0.id == id })?.name ?? "Padrão do Sistema"
        if micListening {
            audio.setMicrophoneListening(false) { [weak self] in self?.a4Hz ?? 440.0 }
            audio.setMicrophoneListening(true) { [weak self] in self?.a4Hz ?? 440.0 }
        }
        whisper("Entrada CoreAudio: \(devName)")
    }

    public func syncMicPreprocess() {
        audio.updateMicPreprocess(micPreprocess)
    }

    public func applyMicAcousticProfile(_ profile: MicAcousticProfile) {
        micPreprocess.applyProfile(profile)
        syncMicPreprocess()
        whisper("Perfil de microfone: \(profile.label) (HPF \(Int(profile.recommendedHpfHz))Hz · Gate \(Int(profile.recommendedGateDb))dB)")
    }

    public func calibrateRoomNoiseFloor() {
        guard !isCalibratingRoom else { return }
        if !micListening {
            toggleMic()
        }
        isCalibratingRoom = true
        whisper("Calibrando ruído da sala (1,2s em silêncio)...")
        Task { @MainActor [weak self] in
            guard let self else { return }
            var peakRms: Float = 0.0001
            for _ in 0..<12 {
                try? await Task.sleep(nanoseconds: 100_000_000)
                peakRms = max(peakRms, self.micInputRms)
            }
            let floorDb = 20.0 * log10(Double(max(1e-5, peakRms)))
            let targetGate = max(-62.0, min(-24.0, round(floorDb + 7.5)))
            self.micPreprocess.noiseGateEnabled = true
            self.micPreprocess.noiseGateThresholdDb = targetGate
            self.syncMicPreprocess()
            self.isCalibratingRoom = false
            self.whisper(String(format: "Sala calibrada: piso %.0f dB → Gate em %.0f dB", floorDb, targetGate))
        }
    }

    // MARK: - Recording & WAV Export

    public func toggleRecording() {
        if isRecording {
            recordingTimer?.invalidate()
            recordingTimer = nil
            isRecording = false
            if let take = audio.stopRecording() {
                lastTake = take
                whisper(String(format: "Gravação pronta: %.1fs · %d marca(s)", take.durationSec, take.markers.count))
            }
        } else {
            recordingSeconds = 0
            recordingMarkerCount = 0
            isRecording = true
            audio.startRecording()
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.recordingSeconds += 1
                }
            }
            whisper("Gravando áudio CoreAudio PCM 16-bit...")
        }
    }

    public func addRecordingMarker() {
        guard isRecording else { return }
        let sec = audio.addRecordingMarker()
        recordingMarkerCount += 1
        whisper(String(format: "Marca #%d em %.1fs", recordingMarkerCount, sec))
    }

    public func exportWavPanel() {
        guard let take = lastTake else {
            whisper("Nenhuma gravação pronta para exportar")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-rec-\(maqamId)-\(bpm)bpm.wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? take.wavData.write(to: url, options: .atomic)
            whisper("WAV exportado: \(url.lastPathComponent)")
        }
    }

    // MARK: - Transport & Tap Tempo (with A->B Sequencer)

    public func toggleTransport() {
        if transportRunning { stopTransport() } else { startTransport() }
    }

    public func startTransport() {
        stopTransport()
        transportRunning = true
        currentIqaStep = 0
        iqaCycleCounter = 0
        activeArrangerSectionIndex = 0
        activeArrangerBpmOffset = iqaArrangerEnabled ? (iqaArranger.sections.first?.bpmOffset ?? 0) : 0
        iqaChainSlotIndex = 0
        iqaChainRepeatCounter = 0
        iqaBpmRampCycleCounter = 0
        iqaCountInRemaining = iqaCountInBars * 4
        midi.midiClockOutEnabled = midiClockOutEnabled
        if midiClockOutEnabled { midi.startMidiClock(bpm: bpm) }
        scheduleTransportTimer()
        triggerCurrentBeat()
    }

    public func stopTransport() {
        transportTimer?.cancel()
        transportTimer = nil
        transportRunning = false
        iqaCountInRemaining = 0
        cancelPendingAudioWork()
        midi.stopMidiClock()
    }

    public func rescheduleTransportIfRunning() {
        persistPrefs()
        guard transportRunning else { return }
        transportTimer?.cancel()
        transportTimer = nil
        if midiClockOutEnabled { midi.updateMidiClock(bpm: bpm) }
        scheduleTransportTimer()
    }

    private func scheduleTransportTimer() {
        let effectiveBpm = max(40, min(220, bpm + (iqaArrangerEnabled ? activeArrangerBpmOffset : 0)))
        let interval = max(0.08, 60.0 / Double(effectiveBpm) / 2.0)
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: transportQueue)
        timer.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(1))
        timer.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.transportRunning else { return }
                if self.iqaCountInRemaining > 0 {
                    self.iqaCountInRemaining -= 1
                    self.audio.triggerDrum(self.iqaCountInRemaining % 4 == 3 ? .tak : .ka, velocity: 0.72)
                    if self.iqaCountInRemaining == 0 {
                        self.currentIqaStep = 0
                    }
                    return
                }
                let beatsCount = max(1, self.activeIqaBeats.count)
                let nextStep = (self.currentIqaStep + 1) % beatsCount
                if nextStep == 0 {
                    self.iqaCycleCounter += 1
                }
                if nextStep == 0 && self.iqaBpmRampEnabled && self.bpm < self.iqaBpmRampTarget {
                    self.iqaBpmRampCycleCounter += 1
                    if self.iqaBpmRampCycleCounter >= max(1, self.iqaBpmRampEveryCycles) {
                        self.iqaBpmRampCycleCounter = 0
                        self.bpm = min(self.iqaBpmRampTarget, self.bpm + max(1, self.iqaBpmRampStep))
                        self.rescheduleTransportIfRunning()
                        self.whisper("Auto-BPM: \(self.bpm) BPM")
                    }
                }
                if nextStep == 0 && self.iqaArrangerEnabled,
                   let hit = self.iqaArranger.section(forGlobalCycle: self.iqaCycleCounter) {
                    self.activeArrangerSectionIndex = hit.sectionIndex
                    if let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == hit.section.iqaId }) {
                        self.activeIqaBeats = self.iqaOrnamented ? self.ornamentedBeats(from: pat.beats) : pat.beats
                    }
                    if self.activeArrangerBpmOffset != hit.section.bpmOffset {
                        self.activeArrangerBpmOffset = hit.section.bpmOffset
                        self.rescheduleTransportIfRunning()
                    }
                } else if nextStep == 0 && self.iqaChainEnabled && !self.iqaChainSlots.isEmpty {
                    let curSlot = self.iqaChainSlots[self.iqaChainSlotIndex % self.iqaChainSlots.count]
                    self.iqaChainRepeatCounter += 1
                    if self.iqaChainRepeatCounter >= curSlot.repeats {
                        self.iqaChainRepeatCounter = 0
                        self.iqaChainSlotIndex = (self.iqaChainSlotIndex + 1) % self.iqaChainSlots.count
                    }
                    let slot = self.iqaChainSlots[self.iqaChainSlotIndex]
                    let target: [IqaBeatKind]
                    switch slot.section {
                    case .a:
                        self.iqaActiveSlot = 0
                        target = self.currentIqa.beats
                    case .b:
                        self.iqaActiveSlot = 1
                        target = self.secondaryIqa.beats
                    case .c:
                        self.iqaActiveSlot = 2
                        target = self.tertiaryIqa.beats
                    case .brk:
                        self.iqaActiveSlot = 3
                        target = Array(repeating: IqaBeatKind.rest, count: max(4, self.currentIqa.beats.count))
                    }
                    if slot.section == .brk {
                        var brk = target
                        if brk.count >= 4 {
                            brk[0] = .dum
                            brk[brk.count - 2] = .tak
                            brk[brk.count - 1] = .ka
                        }
                        self.activeIqaBeats = brk
                    } else {
                        self.activeIqaBeats = self.iqaOrnamented ? self.ornamentedBeats(from: target) : target
                    }
                } else {
                    let seqMode = max(self.iqaSequencerMode, self.iqaSequencerAB ? 1 : 0)
                    if nextStep == 0 && seqMode > 0 {
                        let slots = seqMode == 2 ? 3 : 2
                        self.iqaActiveSlot = (self.iqaActiveSlot + 1) % slots
                        self.iqaActiveSlotB = (self.iqaActiveSlot == 1)
                        let target: [IqaBeatKind] = self.iqaActiveSlot == 2 ? self.tertiaryIqa.beats : (self.iqaActiveSlot == 1 ? self.secondaryIqa.beats : self.currentIqa.beats)
                        self.activeIqaBeats = self.iqaOrnamented ? self.ornamentedBeats(from: target) : target
                    }
                }
                self.currentIqaStep = nextStep
                self.triggerCurrentBeat()
            }
        }
        timer.resume()
        transportTimer = timer
    }

    private func triggerCurrentBeat() {
        if iqaCountInRemaining > 0 {
            audio.triggerDrum(.tak, velocity: 0.78)
            iqaCountInRemaining -= 1
            return
        }
        guard !activeIqaBeats.isEmpty else { return }
        let idx = currentIqaStep % activeIqaBeats.count
        let seqMode = max(iqaSequencerMode, iqaSequencerAB ? 1 : 0)
        let isFourthCycle = (iqaCycleCounter % 4 == 3)
        let isFillStep = iqaAutoFill && activeIqaBeats.count >= 4 && idx >= activeIqaBeats.count - 2 && ((seqMode > 0 || iqaChainEnabled) || isFourthCycle)
        let kind: IqaBeatKind = isFillStep ? (idx == activeIqaBeats.count - 2 ? .tak : .ka) : activeIqaBeats[idx]
        self.lastIqaStepAt = Date().timeIntervalSinceReferenceDate
        self.lastIqaWasFill = isFillStep
        let stepDur = 60.0 / Double(max(40, bpm)) * 0.5
        let swingDelaySec = (idx % 2 == 1 && iqaSwingAmount > 0.01) ? (stepDur * iqaSwingAmount) : 0.0
        let feelFrac = iqaRegionalFeel.timingOffsetFraction(step: idx, totalSteps: activeIqaBeats.count)
        let feelDelaySec = max(0.0, feelFrac * stepDur)
        let microSec = (idx < iqaStepMicroMs.count ? max(0.0, iqaStepMicroMs[idx] / 1000.0) : 0.0)
        let humanizeJitterSec = (idx > 0 && rhythmHumanize > 0.02) ? Double.random(in: 0.0...(rhythmHumanize * 0.014)) : 0.0
        let culturalSwingSec = max(0.0, iqaCulturalSwing.timingOffsetFraction(step: idx, totalSteps: activeIqaBeats.count) * stepDur)
        let totalDelaySec = swingDelaySec + feelDelaySec + culturalSwingSec + microSec + humanizeJitterSec
        let humanizeVelDelta = (idx > 0 && rhythmHumanize > 0.02) ? Double.random(in: (-rhythmHumanize * 0.12)...(rhythmHumanize * 0.08)) : 0.0
        let velMult = max(0.55, min(1.12, iqaRegionalFeel.velocityMultiplier(step: idx, kind: kind) + humanizeVelDelta))
        let ornament = iqaSubdivisionOrnament
        let kit = self.percussionKit
        let mixMode = self.iqaDrumMixMode
        let playIqaLayer = (mixMode == .iqaOnly || mixMode == .both)
        let playDrumLabLayer = (mixMode == .drumLabOnly || mixMode == .both || self.drumLabCoupled)
        let dlGain = (mixMode == .drumLabOnly) ? max(0.75, self.drumLabGain) : self.drumLabGain
        let dlKick = self.drumLabKickGain
        let dlSnare = self.drumLabSnareGain
        let dlHat = self.drumLabHatGain
        let fireBlock = {
            if kind != .rest {
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = kind
            }
            if playIqaLayer && kind != .rest {
                let baseVel = min(1.0, 0.90 * velMult)
                switch kit {
                case .egyptianDarbuka:
                    self.audio.triggerDrum(kind, velocity: baseVel)
                case .turkishDarbuka:
                    if kind == .dum { self.audio.triggerDrum(.dum, velocity: baseVel * 0.92) }
                    else if kind == .tak { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.96) }
                    else { self.audio.triggerDrum(.ka, velocity: baseVel * 0.82) }
                case .clayDoholla:
                    if kind == .dum {
                        self.audio.triggerBendir(velocity: baseVel)
                        self.audio.triggerDrum(.dum, velocity: baseVel * 0.72)
                    } else if kind == .tak {
                        self.audio.triggerDaf(velocity: baseVel * 0.84)
                    } else {
                        self.audio.triggerDrum(.ka, velocity: baseVel * 0.55)
                    }
                case .classicRiqq:
                    if kind == .dum { self.audio.triggerDrum(.dum, velocity: baseVel * 0.82) }
                    self.audio.triggerRiqq(velocity: baseVel * (kind == .ka ? 0.65 : 0.92))
                case .sufiBendirDaf:
                    if kind == .dum { self.audio.triggerBendir(velocity: baseVel) }
                    else if kind == .tak { self.audio.triggerDaf(velocity: baseVel * 0.92) }
                    else { self.audio.triggerDaf(velocity: baseVel * 0.56) }
                case .persianTombak:
                    if kind == .dum { self.audio.triggerDrum(.dum, velocity: baseVel * 0.96) }
                    else if kind == .tak { self.audio.triggerDaf(velocity: baseVel * 0.88); self.audio.triggerDrum(.tak, velocity: baseVel * 0.48) }
                    else { self.audio.triggerDrum(.ka, velocity: baseVel * 0.74) }
                case .tablaBaya:
                    if kind == .dum { self.audio.triggerBendir(velocity: baseVel * 0.95) }
                    else if kind == .tak { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.88) }
                    else { self.audio.triggerDrum(.ka, velocity: baseVel * 0.65) }
                case .mridangam:
                    if kind == .dum { self.audio.triggerBendir(velocity: baseVel * 0.92); self.audio.triggerDaf(velocity: baseVel * 0.35) }
                    else if kind == .tak { self.audio.triggerDrum(.tak, velocity: baseVel * 0.95) }
                    else { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.62) }
                case .cajonPalmas:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel * 0.86) }
                    else if kind == .tak { self.audio.triggerDrumLabSnare(velocity: baseVel * 0.88) }
                    else { self.audio.triggerRiqq(velocity: baseVel * 0.48) }
                case .pandeiroZabumba:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel * 0.92); self.audio.triggerRiqq(velocity: baseVel * 0.25) }
                    else if kind == .tak { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.82); self.audio.triggerRiqq(velocity: baseVel * 0.52) }
                    else { self.audio.triggerDrumLabHat(velocity: baseVel * 0.68) }
                case .atabaqueAgogo:
                    if kind == .dum { self.audio.triggerBendir(velocity: baseVel * 0.98) }
                    else if kind == .tak { self.audio.triggerDrum(.tak, velocity: baseVel * 0.96) }
                    else { self.audio.triggerRiqq(velocity: baseVel * 0.66) }
                case .congaClave:
                    if kind == .dum { self.audio.triggerDaf(velocity: baseVel * 0.95) }
                    else if kind == .tak { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.94) }
                    else { self.audio.triggerDrum(.ka, velocity: baseVel * 0.70) }
                case .drumLabAcoustic:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel * 0.98) }
                    else if kind == .tak { self.audio.triggerDrumLabSnare(velocity: baseVel * 0.92) }
                    else { self.audio.triggerDrumLabHat(velocity: baseVel * 0.74) }
                case .drumLabJazzBrush:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel * 0.68) }
                    else if kind == .tak { self.audio.triggerDrumLabSnare(velocity: baseVel * 0.64); self.audio.triggerDrumLabHat(velocity: baseVel * 0.52) }
                    else { self.audio.triggerDrumLabHat(velocity: baseVel * 0.58) }
                case .drumLabFunkDry:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel) }
                    else if kind == .tak { self.audio.triggerDrumLabSnare(velocity: baseVel * 0.98) }
                    else { self.audio.triggerDrumLabHat(velocity: baseVel * 0.66) }
                case .drumLabElectronic:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel); self.audio.triggerDrum(.dum, velocity: baseVel * 0.35) }
                    else if kind == .tak { self.audio.triggerDrumLabSnare(velocity: baseVel); self.audio.triggerDarbukaSlap(velocity: baseVel * 0.42) }
                    else { self.audio.triggerDrumLabHat(velocity: baseVel * 0.85) }
                }
            }
            if playDrumLabLayer && dlGain > 0.02 {
                if kind == .dum && dlKick > 0.02 {
                    self.audio.triggerDrumLabKick(velocity: min(1.0, 0.94 * velMult * dlGain * dlKick))
                } else if kind == .tak && dlSnare > 0.02 {
                    self.audio.triggerDrumLabSnare(velocity: min(1.0, 0.88 * velMult * dlGain * dlSnare))
                }
                if dlHat > 0.02 {
                    let hatAccent = (idx % 2 == 0) ? 0.68 : 0.38
                    self.audio.triggerDrumLabHat(velocity: min(1.0, hatAccent * dlGain * dlHat))
                }
            }
            if self.modalBackingTrackEnabled {
                let steps = self.activeEntity.steps24
                let ghammazQ = steps.count >= 5 ? steps[3] : 14
                if let bassOffsetQ = SayrModalBackingTrackEngine.bassQuarterToneOffset(
                    cycleIndex: self.iqaCycleCounter,
                    stepIndex: idx,
                    totalSteps: self.activeIqaBeats.count,
                    ghammazQ: ghammazQ
                ) {
                    let bassAbsQ = 96 + self.rootQ + bassOffsetQ
                    self.playNote(quarterTone: bassAbsQ, velocity: 0.54, recordToMotif: false)
                }
            }
            // v25.0 Subdivision Ornaments (canceláveis no Stop/Panic)
            if ornament == .ghostKa && kind == .rest {
                self.scheduleAudioWork(after: stepDur * 0.5) { [weak self = self] in
                    self?.audio.triggerDrum(.ka, velocity: 0.36)
                }
            } else if ornament == .riqqRoll && idx % 2 == 1 {
                self.scheduleAudioWork(after: stepDur * 0.35) { [weak self = self] in
                    self?.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                    self?.audio.triggerRiqq(velocity: 0.48)
                }
                self.scheduleAudioWork(after: stepDur * 0.68) { [weak self = self] in
                    self?.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                    self?.audio.triggerRiqq(velocity: 0.58)
                }
            } else if ornament == .doubleTak && kind == .tak {
                self.scheduleAudioWork(after: stepDur * 0.45) { [weak self = self] in
                    self?.audio.triggerDrum(.tak, velocity: 0.62)
                }
            }
            let playRiqq = (self.iqaPolyrhythmLayer == 1)
                || (self.iqaPolyrhythmLayer == 2 && idx % 2 == 1)
                || (self.iqaPolyrhythmLayer == 3 && idx % 3 == 0)
                || isFillStep
            if playRiqq {
                self.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                self.audio.triggerRiqq(velocity: idx == 0 || isFillStep ? 0.85 : 0.62)
            }
            // v30.0 + Frente 5 Multitrack Looper 4x playback synced to Iqa' clock & multi-cycle counter
            let looperHits = self.looper.eventsToTrigger(atStep: idx, cycleSteps: max(4, self.activeIqaBeats.count), globalCycle: self.iqaCycleCounter)
            for hit in looperHits {
                let vel = max(0.15, min(1.0, hit.event.velocity * hit.track.volume))
                self.playNote(quarterTone: hit.event.quarterTone, velocity: vel, recordToMotif: false)
            }
            if self.takhtEnsembleEnabled {
                let steps = self.activeEntity.steps24
                switch kind {
                case .dum:
                    self.playNote(quarterTone: 108 + self.rootQ, velocity: 0.50, recordToMotif: false)
                case .tak:
                    self.playNote(quarterTone: 108 + self.rootQ + self.activeEntity.ghammazQ, velocity: 0.45, recordToMotif: false)
                case .ka where idx % 2 == 1:
                    let colorStep = steps.isEmpty ? 4 : steps[min(2, steps.count - 1)]
                    self.playNote(quarterTone: 108 + self.rootQ + colorStep, velocity: 0.40, recordToMotif: false)
                default:
                    break
                }
            }
        }
        if totalDelaySec > 0.002 {
            DispatchQueue.main.asyncAfter(deadline: .now() + totalDelaySec) { fireBlock() }
        } else {
            fireBlock()
        }
    }

    public func tapTempo() {
        let now = Date()
        if let last = tapTimes.last, now.timeIntervalSince(last) > 2.2 { tapTimes.removeAll() }
        tapTimes.append(now)
        if tapTimes.count > 6 { tapTimes.removeFirst() }
        guard tapTimes.count >= 2 else { return }
        var sum = 0.0
        for i in 1..<tapTimes.count { sum += tapTimes[i].timeIntervalSince(tapTimes[i - 1]) }
        let avg = sum / Double(tapTimes.count - 1)
        if avg > 0.25 && avg < 1.6 {
            bpm = max(40, min(220, Int(round(60.0 / avg))))
            rescheduleTransportIfRunning()
        }
    }

    // MARK: - v26.0 Traditional Repertoire Loop A–B & v28.0 MPE / 24-bit WAV

    public var allRepertoirePieces: [RepertoirePiece] {
        importedRepertoirePieces + TraditionalRepertoireCatalog.pieces
    }

    public var selectedRepertoirePiece: RepertoirePiece {
        allRepertoirePieces.first { $0.id == selectedRepertoireId } ?? TraditionalRepertoireCatalog.pieces[0]
    }

    public func loadRepertoirePiece(_ piece: RepertoirePiece) {
        selectedRepertoireId = piece.id
        repertoireLoopStart = 1
        repertoireLoopEnd = max(1, piece.measures.count)
        repertoireActiveMeasure = 1
        entityMode = .maqam
        maqamId = piece.maqamId
        rootQ = piece.rootQ
        bpm = piece.bpm
        selectIqa(piece.iqaId)
        syncDrone()
        whisper("Repertório carregado: \(piece.title) (\(piece.form))")
    }

    public func importMusicXmlRepertoirePanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Importar Partitura MusicXML 4.0 (.musicxml / .xml)"
        if panel.runModal() == .OK, let url = panel.url,
           let raw = StudioState.readBoundedString(from: url, maxBytes: 10 * 1024 * 1024),
           let parsed = MusicXMLImporter.parse(xmlString: raw, fallbackTitle: url.deletingPathExtension().lastPathComponent, rootQ: rootQ, maqamId: maqamId, iqaId: iqaId, bpm: bpm) {
            importedRepertoirePieces.insert(parsed, at: 0)
            loadRepertoirePiece(parsed)
            whisper("MusicXML 4.0 importado: \(parsed.title) (\(parsed.measures.count) compassos)")
        } else {
            whisper("Importação MusicXML cancelada, inválida ou >10 MB")
        }
    }

    public func runIntiqalTimelineAnalysis() {
        let src = offlineAnalysis?.samples ?? pitchHistory
        guard src.count >= 6 else {
            intiqalReport = nil
            whisper("Grave ou importe um áudio no Melograph para segmentar o Sayr")
            return
        }
        let report = MaqamIntiqalAnalyzer.analyze(samples: src, rootQ: rootQ, catalog: allMaqamat)
        intiqalReport = report
        whisper("Análise Sayr/Intiqal: \(report.segments.count) trechos · \(report.modulationCount) modulação(ões)")
    }

    public func exportLooperStemsWav24Panel() {
        let nonEmpty = looper.tracks.filter { !$0.events.isEmpty }
        guard !nonEmpty.isEmpty else {
            whisper("Grave ao menos 1 pista no Looper antes de exportar stems")
            return
        }
        let panel = NSOpenPanel()
        panel.title = "Escolher Pasta para Stems 24-bit WAV do Looper"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Exportar Stems 24-bit"
        guard panel.runModal() == .OK, let dirURL = panel.url else { return }
        var written = 0
        for tr in nonEmpty {
            let seq = tr.events.sorted { $0.stepIndex < $1.stepIndex }.map { (quarterTone: $0.quarterTone, durationBeats: $0.durationBeats, velocity: $0.velocity * tr.volume) }
            let timbre = AcousticTimbre(rawValue: tr.timbreId) ?? acousticTimbre
            if let wav = SayrAudioEngine.renderSequenceWav24Bit(notes: seq, bpm: bpm, rootQ: rootQ, a4Hz: a4Hz, temperament: temperament, timbre: timbre, includeDrone: false) {
                let safeName = "looper-pista-\(tr.id + 1)-24bit.wav"
                if (try? wav.write(to: dirURL.appendingPathComponent(safeName), options: .atomic)) != nil { written += 1 }
            }
        }
        whisper("\(written) stem(s) 24-bit WAV do Looper exportados em \(dirURL.lastPathComponent)/")
    }

    public func playRepertoireLoop() {
        stopRepertoireLoop()
        let piece = selectedRepertoirePiece
        let lo = max(1, min(repertoireLoopStart, piece.measures.count))
        let hi = max(lo, min(repertoireLoopEnd, piece.measures.count))
        let measures = piece.measures.filter { $0.id >= lo && $0.id <= hi }
        guard !measures.isEmpty else { return }
        repertoirePlaying = true
        let baseQ = 120 + piece.rootQ
        let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
        let beatSec = (60.0 / Double(max(44, bpm))) / spd
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.repertoirePlaying {
                for m in measures {
                    if Task.isCancelled || !self.repertoirePlaying { break }
                    self.repertoireActiveMeasure = m.id
                    for note in m.notes {
                        if Task.isCancelled || !self.repertoirePlaying { break }
                        let q = baseQ + note.offsetQ
                        self.playNote(quarterTone: q, velocity: note.velocity, recordToMotif: false)
                        self.activeStaffPitchQ = q
                        let pc = ((q % 24) + 24) % 24
                        self.oudLastPluckedPitchClassQ = pc
                        self.fretLastPluckedPitchClass = (pc / 2) % 12
                        let ns = UInt64(max(0.08, note.durationBeats * beatSec) * 1_000_000_000)
                        try? await Task.sleep(nanoseconds: ns)
                    }
                }
            }
            self.repertoirePlaying = false
            self.activeStaffPitchQ = nil
        }
    }

    public func stopRepertoireLoop() {
        repertoirePlaying = false
        previewTask?.cancel()
        activeStaffPitchQ = nil
    }

    public func setMidiMpeRange(_ semitones: Int) {
        midiMpeRangeSemitones = semitones
        midi.pitchBendRangeCents = Double(semitones) * 100.0
        whisper("MIDI MPE Pitch Bend: ±\(semitones) semitons")
    }

    public func exportRepertoireWav24Panel() {
        let piece = selectedRepertoirePiece
        let baseQ = 120 + piece.rootQ
        let notes: [(quarterTone: Int, durationBeats: Double, velocity: Double)] = piece.measures.flatMap { m in
            m.notes.map { n in
                (quarterTone: baseQ + n.offsetQ, durationBeats: n.durationBeats, velocity: n.velocity)
            }
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(piece.id)-24bit.wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            if let data = SayrAudioEngine.renderSequenceWav24Bit(
                notes: notes,
                bpm: bpm,
                rootQ: piece.rootQ,
                a4Hz: a4Hz,
                temperament: temperament,
                timbre: acousticTimbre,
                includeDrone: droneEnabled
            ) {
                try? data.write(to: url, options: .atomic)
                whisper("WAV 24-bit Estéreo exportado: \(url.lastPathComponent)")
            } else {
                whisper("Falha ao renderizar WAV 24-bit")
            }
        }
    }

    public func exportActiveSequenceWav24Panel() {
        let baseQ = 120 + rootQ
        let sourceNotes: [(quarterTone: Int, durationBeats: Double, velocity: Double)]
        if !motifSteps.isEmpty {
            sourceNotes = motifSteps.map { s in
                (quarterTone: baseQ + s.offsetQ, durationBeats: s.beats, velocity: s.velocity)
            }
        } else {
            let seq = activeEntity.orderedIntervalsQ
            sourceNotes = seq.map { off in
                (quarterTone: baseQ + off, durationBeats: 0.75, velocity: 0.85)
            }
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(maqamId)-\(bpm)bpm-24bit.wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            if let data = SayrAudioEngine.renderSequenceWav24Bit(
                notes: sourceNotes,
                bpm: bpm,
                rootQ: rootQ,
                a4Hz: a4Hz,
                temperament: temperament,
                timbre: acousticTimbre,
                includeDrone: droneEnabled
            ) {
                try? data.write(to: url, options: .atomic)
                whisper("WAV 24-bit Estéreo salvo: \(url.lastPathComponent)")
            } else {
                whisper("Falha ao renderizar WAV 24-bit")
            }
        }
    }

    public func panicStopAll() {
        repertoirePlaying = false
        previewTask?.cancel()
        cancelPendingAudioWork()
        playingPhraseId = nil
        activePhraseStepIndex = -1
        activeStaffPitchQ = nil
        stopTransport()
        droneEnabled = false
        audio.panicStopAll()
        whisper("Áudio silenciado")
    }

    // MARK: - MicroLab Sustain, QWERTY Profiles & Custom Key-Rebinding

    private let microLabQwertyCustomKey = "labs.sayraudio.microlab.qwerty.custom.v1"
    private let microLabQwertyProfileKey = "labs.sayraudio.microlab.qwerty.profile.v1"

    public func setMicroLabSustain(_ enabled: Bool) {
        microLabSustainEnabled = enabled
        audio.setSustain(enabled)
        whisper(enabled ? "Sustain ativado (Pedal DSP)" : "Sustain liberado")
    }

    // MARK: - v42.0 Roadmap Pillars 1–6 Pro Actions

    public func noteOff(frequencyHz: Double) {
        audio.noteOff(frequencyHz: frequencyHz)
    }

    public func syncFXRack() {
        audio.setFXRack(
            delayMix: fxRack.delayMix,
            delayTimeMs: fxRack.delayTimeMs,
            delayFeedback: fxRack.delayFeedback,
            chorusMix: fxRack.chorusMix,
            saturationDrive: fxRack.saturationDrive,
            shimmerMix: fxRack.shimmerMix
        )
    }

    public func triggerBendir(velocity: Double = 0.88) {
        lastDrumHitAt = Date().timeIntervalSinceReferenceDate
        lastDrumHitKind = .dum
        audio.triggerBendir(velocity: velocity)
    }

    public func triggerDarbukaSlap(velocity: Double = 0.90) {
        lastDrumHitAt = Date().timeIntervalSinceReferenceDate
        lastDrumHitKind = .tak
        audio.triggerDarbukaSlap(velocity: velocity)
    }

    public func triggerDaf(velocity: Double = 0.85) {
        lastDrumHitAt = Date().timeIntervalSinceReferenceDate
        lastDrumHitKind = .ka
        audio.triggerDaf(velocity: velocity)
    }

    public func setSoundBodyAtmosphere(_ atm: SoundBodyAtmosphere) {
        soundBodyAtmosphere = atm
        whisper("Atmosfera do Corpo: \(atm.rawValue)")
    }

    public func setRegionalIntonationSchool(_ school: RegionalIntonationSchool) {
        regionalIntonationSchool = school
        realtimeMaqamDetector.school = school
        realtimeMaqamMatches = realtimeMaqamDetector.topMatches(catalog: allMaqamat, rootQ: rootQ, limit: 3)
        whisper("Escola de Entonação: \(school.rawValue)")
    }

    public func resetRealtimeMaqamDetector() {
        realtimeMaqamDetector.reset()
        realtimeMaqamMatches = []
        whisper("Detector de Maqam reiniciado")
    }

    public func currentIntiqalBridges() -> [IntiqalBridge] {
        IntiqalModulationGraph.bridges(from: currentMaqam, rootQ: rootQ, catalog: allMaqamat, limit: 5)
    }

    public func playIntiqalBridge(_ bridge: IntiqalBridge) {
        previewTask?.cancel()
        whisper("Ponte Intiqal → \(bridge.targetName) (\(bridge.pivotLabel))")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, q) in bridge.bridgeSequenceQ.enumerated() {
                if Task.isCancelled { return }
                self.playNote(quarterTone: q, velocity: idx == 2 ? 0.94 : 0.78, recordToMotif: false)
                try? await Task.sleep(nanoseconds: 240_000_000)
            }
        }
    }

    public func startProEarDrill(category: EarDrillCategory) {
        proEarFeedback = nil
        _ = proEarTrainer.nextQuestion(category: category, rootQ: rootQ)
        replayProEarDrill()
    }

    public func replayProEarDrill() {
        guard let q = proEarTrainer.currentQuestion else { return }
        previewTask?.cancel()
        if q.category == .iqa, let targetIqa = q.iqaId,
           let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == targetIqa }) {
            previewTask = Task { @MainActor [weak self] in
                guard let self else { return }
                for beat in pat.beats {
                    if Task.isCancelled { return }
                    if beat != .rest { self.audio.triggerDrum(beat, velocity: 0.88) }
                    try? await Task.sleep(nanoseconds: 240_000_000)
                }
            }
            return
        }
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, noteQ) in q.notesQ.enumerated() {
                if Task.isCancelled { return }
                let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(noteQ), rootQ: self.rootQ, temperament: self.temperament, a4Hz: self.a4Hz)
                let shiftedHz = (idx == 1 && abs(q.centsShift) > 0.1) ? baseHz * pow(2.0, q.centsShift / 1200.0) : baseHz
                self.audio.playPluck(frequencyHz: shiftedHz, velocity: 0.86)
                try? await Task.sleep(nanoseconds: q.category == .fineCents ? 460_000_000 : 240_000_000)
            }
        }
    }

    public func answerProEarDrill(optionIndex: Int) {
        guard let q = proEarTrainer.currentQuestion else { return }
        let ok = proEarTrainer.submitAnswer(optionIndex: optionIndex)
        let ans = q.options[min(q.correctIndex, max(0, q.options.count - 1))]
        proEarFeedback = ok ? "Correto! \(ans) · Sequência: \(proEarTrainer.streak)" : "Quase — era \(ans)."
    }

    public func exportIqaSmfMidiPanel() {
        let data = IqaMidiExporter.exportStandardMidiFile(
            name: "Sayr Iqa - \(currentIqa.name)",
            beats: activeIqaBeats,
            bpm: bpm,
            swingAmount: iqaSwingAmount,
            cycles: 4,
            includeRiqq: iqaPolyrhythmLayer > 0
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-iqa-\(currentIqa.id)-\(bpm)bpm.mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("MIDI Padrão SMF (.mid) salvo: \(url.lastPathComponent)")
        }
    }

    public func exportArrangerIqaMidiPanel() {
        let data = IqaMidiExporter.exportArrangerStandardMidiFile(
            arranger: iqaArranger,
            catalog: MicrotonalTheory.iqaPatterns,
            baseBpm: bpm,
            swingAmount: iqaSwingAmount,
            includeRiqq: iqaPolyrhythmLayer > 0
        )
        let panel = NSSavePanel()
        panel.title = "Exportar Arranjo Multi-Seção Iqa' (.mid)"
        panel.nameFieldStringValue = "sayr-arranjo-\(iqaId)-\(bpm)bpm.mid"
        panel.allowedContentTypes = [.midi]
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Arranjo SMF (.mid) salvo: \(url.lastPathComponent)")
        }
    }

    public func exportSayrProjectPanel() {
        let stringBindings = Dictionary(uniqueKeysWithValues: microLabCustomQwertyBindings.map { (String($0.key), $0.value) })
        let doc = SayrProjectDocument(
            schemaVersion: "sayrproj/2.0",
            title: "Sayr \(currentMaqam.name) · \(currentRoot.label)",
            maqamId: maqamId,
            rootQuarterTone: rootQ,
            a4Hz: a4Hz,
            temperament: temperament.rawValue,
            timbre: acousticTimbre.rawValue,
            customEDO: customEdoDivisions,
            iqaId: iqaId,
            bpm: bpm,
            swingAmount: iqaSwingAmount,
            fxRack: fxRack,
            atmosphere: soundBodyAtmosphere.rawValue,
            scalaSclContent: useCustomCentsMode ? ScalaCodec.exportCustomCentsToScl(name: "Sayr \(customEdoDivisions)-EDO", cents: customCentsTable) : nil,
            arranger: iqaArranger,
            customCentsTable: customCentsTable,
            qwertyProfileRaw: microLabQwertyProfile.rawValue,
            customQwertyBindings: stringBindings,
            culturalSwingRaw: iqaCulturalSwing.rawValue,
            looperTracks: looper.tracks
        )
        guard let data = try? SayrProjectCodec.encode(doc) else {
            whisper("Falha ao serializar projeto .sayrproj")
            return
        }
        let panel = NSSavePanel()
        panel.title = "Salvar Projeto Unificado (.sayrproj v2.0)"
        panel.nameFieldStringValue = "sayr-\(maqamId)-\(iqaId).sayrproj"
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Projeto .sayrproj v2.0 salvo: \(url.lastPathComponent)")
        }
    }

    public func importSayrProjectPanel() {
        let panel = NSOpenPanel()
        panel.title = "Abrir Projeto Unificado (.sayrproj)"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url,
           let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? Int, size <= 10_485_760,
           let data = try? Data(contentsOf: url),
           let doc = try? SayrProjectCodec.decode(data) {
            maqamId = doc.maqamId
            rootQ = doc.rootQuarterTone
            a4Hz = doc.a4Hz
            if let t = TemperamentProfile(rawValue: doc.temperament) { temperament = t }
            if let tm = AcousticTimbre(rawValue: doc.timbre) { acousticTimbre = tm }
            customEdoDivisions = doc.customEDO
            if !doc.customCentsTable.isEmpty {
                customCentsTable = doc.customCentsTable
                useCustomCentsMode = true
            }
            iqaId = doc.iqaId
            bpm = doc.bpm
            iqaSwingAmount = doc.swingAmount
            fxRack = doc.fxRack
            if let atm = SoundBodyAtmosphere(rawValue: doc.atmosphere) { soundBodyAtmosphere = atm }
            if let sw = IqaCulturalSwingPreset(rawValue: doc.culturalSwingRaw) { iqaCulturalSwing = sw }
            if let qp = MicroLabQwertyProfile(rawValue: doc.qwertyProfileRaw) { microLabQwertyProfile = qp }
            if !doc.customQwertyBindings.isEmpty {
                var parsed: [Int: String] = [:]
                for (k, v) in doc.customQwertyBindings {
                    if let ik = Int(k) { parsed[ik] = v }
                }
                microLabCustomQwertyBindings = parsed
            }
            if !doc.looperTracks.isEmpty {
                looper.tracks = doc.looperTracks
            }
            iqaArranger = doc.arranger
            syncAcousticModel()
            syncFXRack()
            syncDrone()
            whisper("Projeto .sayrproj carregado: \(doc.title)")
        }
    }

    public func toggleMicroLabSustain() {
        setMicroLabSustain(!microLabSustainEnabled)
    }

    public func setMicroLabQwertyProfile(_ profile: MicroLabQwertyProfile) {
        microLabQwertyProfile = profile
        UserDefaults.standard.set(profile.rawValue, forKey: microLabQwertyProfileKey)
        whisper("Layout QWERTY: \(profile.shortLabel)")
    }

    public func setCustomQwertyBinding(step: Int, key: String) {
        let clean = key.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard let ch = clean.first else { return }
        let keyStr = String(ch)
        // Remove any previous step bound to the same physical key
        for (existingStep, existingKey) in microLabCustomQwertyBindings where existingKey == keyStr {
            microLabCustomQwertyBindings.removeValue(forKey: existingStep)
        }
        microLabCustomQwertyBindings[step] = keyStr
        if microLabQwertyProfile != .custom {
            microLabQwertyProfile = .custom
            UserDefaults.standard.set(MicroLabQwertyProfile.custom.rawValue, forKey: microLabQwertyProfileKey)
        }
        persistMicroLabQwertyCustomBindings()
        whisper("Tecla '\(keyStr.uppercased())' atribuída ao passo \(step + 1)")
    }

    public func clearCustomQwertyBinding(step: Int) {
        microLabCustomQwertyBindings.removeValue(forKey: step)
        persistMicroLabQwertyCustomBindings()
    }

    public func clonePresetToCustomQwertyBindings(_ map: [Int: String]) {
        microLabCustomQwertyBindings = map
        microLabQwertyProfile = .custom
        UserDefaults.standard.set(MicroLabQwertyProfile.custom.rawValue, forKey: microLabQwertyProfileKey)
        persistMicroLabQwertyCustomBindings()
        whisper("Preset clonado para mapa personalizado (\(map.count) teclas)")
    }

    public func resetCustomQwertyBindings() {
        microLabCustomQwertyBindings.removeAll()
        persistMicroLabQwertyCustomBindings()
        whisper("Mapa QWERTY personalizado restaurado")
    }

    private func persistMicroLabQwertyCustomBindings() {
        var encoded: [String: String] = [:]
        for (k, v) in microLabCustomQwertyBindings {
            encoded[String(k)] = v
        }
        if let data = try? JSONEncoder().encode(encoded) {
            UserDefaults.standard.set(data, forKey: microLabQwertyCustomKey)
        }
    }

    private func loadMicroLabQwertyCustomBindings() {
        if let raw = UserDefaults.standard.string(forKey: microLabQwertyProfileKey),
           let prof = MicroLabQwertyProfile(rawValue: raw) {
            microLabQwertyProfile = prof
        }
        if let data = UserDefaults.standard.data(forKey: microLabQwertyCustomKey),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            var map: [Int: String] = [:]
            for (k, v) in decoded {
                if let idx = Int(k), !v.isEmpty { map[idx] = v }
            }
            microLabCustomQwertyBindings = map
        }
    }

    public func applyMicroLabListenSeeLesson(_ lesson: MicroLabListenSeeLesson) {
        if let temp = TemperamentProfile(rawValue: lesson.temperamentRaw) {
            selectTemperament(temp)
        }
        rootQ = (lesson.rootPc * 2) % 24
        if let edo = lesson.edo {
            customEdoDivisions = edo
        }
        syncDrone()
        previewTask?.cancel()
        let midis = lesson.demoMidis
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, m) in midis.enumerated() {
                if Task.isCancelled { return }
                let q = (m - 60) * 2 + 120
                self.playNote(quarterTone: q, velocity: idx == 0 ? 0.90 : 0.80, recordToMotif: false)
                try? await Task.sleep(nanoseconds: 240_000_000)
            }
        }
        whisper("Lição Ouvir & Ver: \(lesson.title)")
    }

    // MARK: - Scenes

    public func deleteScene(_ scene: StudyScene) {
        scenes.removeAll { $0.id == scene.id }
        persistPrefs()
        whisper("Cena removida: \(scene.name)")
    }

    public func saveCurrentScene(named rawName: String) {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "\(currentMaqam.name) · \(currentRoot.label) · \(bpm) BPM" : trimmed
        let scene = StudyScene(
            id: UUID(),
            name: finalName,
            maqamId: maqamId,
            rootQ: rootQ,
            bpm: bpm,
            a4Hz: a4Hz,
            iqaId: iqaId,
            primaryPortal: activePortal,
            mirrorPortal: mirrorOpen ? mirrorPortal : nil
        )
        scenes.insert(scene, at: 0)
        persistPrefs()
        whisper("Cena salva: \(finalName)")
    }

    public func applyScene(_ scene: StudyScene) {
        entityMode = .maqam
        maqamId = scene.maqamId
        rootQ = scene.rootQ
        bpm = scene.bpm
        a4Hz = scene.a4Hz
        selectIqa(scene.iqaId)
        activePortal = scene.primaryPortal
        if let mp = scene.mirrorPortal {
            mirrorPortal = mp
            mirrorOpen = true
        } else {
            mirrorOpen = false
        }
        inSanctuary = false
        coerceTimbreForActivePortal(silent: true)
        syncDrone()
        rescheduleTransportIfRunning()
        whisper("Cena carregada: \(scene.name)")
    }

    // MARK: - Native macOS .sayrpack & Scala .scl Open / Save

    public func buildSayrPackDocument() -> SayrPackDocument {
        SayrPackDocument(
            schema: "sayrpack/v3",
            entityId: maqamId,
            rootQ: rootQ,
            bpm: bpm,
            a4Hz: a4Hz,
            iqaId: iqaId,
            themeId: paletteId,
            architectureId: architecture.rawValue,
            temperamentId: temperament.rawValue,
            customCentsTable: useCustomCentsMode ? customCentsTable : nil,
            useCustomCentsMode: useCustomCentsMode,
            iqaSecondaryId: iqaSecondaryId,
            iqaSequencerMode: iqaSequencerMode,
            selectedIRPresetId: selectedIRPresetId,
            selectedDossierId: selectedDossierId,
            markdownNote: studyPackNote.isEmpty ? nil : studyPackNote,
            vibratoRateHz: vibratoRateHz,
            vibratoDepthCents: vibratoDepthCents,
            portamentoGlideMs: portamentoGlideMs,
            compThresholdDb: compThresholdDb,
            compRatio: compRatio,
            compMakeupDb: compMakeupDb,
            iqaRegionalFeelId: iqaRegionalFeel.rawValue,
            iqaCountInBars: iqaCountInBars,
            midiMpeRangeSemitones: midiMpeRangeSemitones,
            fretCount: fretCount,
            hybridPickAttack: hybridPickAttack,
            hybridBodyResonance: hybridBodyResonance,
            scenes: scenes
        )
    }

    public func applySayrPackDocument(_ doc: SayrPackDocument, label: String) {
        if MicrotonalTheory.maqamat.contains(where: { $0.id == doc.entityId }) {
            maqamId = doc.entityId
        }
        rootQ = max(0, min(22, doc.rootQ))
        bpm = max(40, min(220, doc.bpm))
        a4Hz = max(415, min(446, doc.a4Hz))
        if let iqa = doc.iqaId, MicrotonalTheory.iqaPatterns.contains(where: { $0.id == iqa }) {
            selectIqa(iqa)
        }
        if let th = doc.themeId {
            paletteId = SayrPalette.find(th).id
        }
        if let archId = doc.architectureId, let arch = SayrArchitecture(rawValue: archId) {
            architecture = arch
        }
        if let tempId = doc.temperamentId, let t = TemperamentProfile(rawValue: tempId) {
            temperament = t
        }
        if let table = doc.customCentsTable, !table.isEmpty {
            customCentsTable = table
        }
        if let customMode = doc.useCustomCentsMode {
            useCustomCentsMode = customMode
        }
        if let secIqa = doc.iqaSecondaryId {
            iqaSecondaryId = secIqa
        }
        if let seqMode = doc.iqaSequencerMode {
            iqaSequencerMode = seqMode
        }
        if let irId = doc.selectedIRPresetId {
            let names = ["Estúdio Seco", "Oud Sírio", "Oud Turco", "Sala de Câmara", "Pátio de Pedra"]
            let irName = (irId >= 0 && irId < names.count) ? names[irId] : "IR #\(irId)"
            selectIRPreset(irId, name: irName)
        }
        if let lesId = doc.selectedDossierId, StudyDossierLibrary.all.contains(where: { $0.id == lesId }) {
            selectedDossierId = lesId
        }
        if let md = doc.markdownNote {
            studyPackNote = md
        }
        if let v = doc.vibratoRateHz { vibratoRateHz = v }
        if let v = doc.vibratoDepthCents { vibratoDepthCents = v }
        if let v = doc.portamentoGlideMs { portamentoGlideMs = v }
        if let v = doc.compThresholdDb { compThresholdDb = v }
        if let v = doc.compRatio { compRatio = v }
        if let v = doc.compMakeupDb { compMakeupDb = v }
        if let feelId = doc.iqaRegionalFeelId, let feel = IqaRegionalFeel(rawValue: feelId) { iqaRegionalFeel = feel }
        if let ci = doc.iqaCountInBars { iqaCountInBars = max(0, min(2, ci)) }
        if let mpe = doc.midiMpeRangeSemitones { setMidiMpeRange(mpe) }
        if let fc = doc.fretCount { fretCount = max(12, min(24, fc)) }
        if let hpa = doc.hybridPickAttack { hybridPickAttack = max(0, min(1, hpa)) }
        if let hbr = doc.hybridBodyResonance { hybridBodyResonance = max(0, min(1, hbr)) }
        if let sc = doc.scenes, !sc.isEmpty { scenes = sc }
        syncDrone()
        syncAcousticModel()
        rescheduleTransportIfRunning()
        whisper("Pacote \(doc.schema) carregado: \(label)")
    }

    public func resolveSharedSyncURL() -> URL {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let icloudRoot = home.appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs")
        let dir: URL
        if fm.fileExists(atPath: icloudRoot.path) {
            dir = icloudRoot.appendingPathComponent("Sayr Studio", isDirectory: true)
        } else {
            dir = home.appendingPathComponent("Documents/Sayr Studio Sync", isDirectory: true)
        }
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("sayr-studio-sync.sayrpack")
    }

    public func syncSayrPackToSharedFolder() {
        let url = resolveSharedSyncURL()
        let doc = buildSayrPackDocument()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(doc) else {
            whisper("Falha ao codificar .sayrpack/v3 para sincronização")
            return
        }
        do {
            try data.write(to: url, options: .atomic)
            let folderTag = url.path.contains("CloudDocs") ? "iCloud Drive" : "Pasta Local"
            lastCloudSyncStatus = "Sincronizado (\(folderTag))"
            whisper("Sessão .sayrpack/v3 enviada para \(folderTag)/Sayr Studio")
        } catch {
            whisper("Erro ao gravar sincronização: \(error.localizedDescription)")
        }
    }

    public func pullSayrPackFromSharedFolder() {
        let url = resolveSharedSyncURL()
        guard let data = StudioState.readBoundedData(from: url, maxBytes: 4 * 1024 * 1024),
              let doc = try? JSONDecoder().decode(SayrPackDocument.self, from: data) else {
            whisper("Nenhum pacote .sayrpack/v3 encontrado na pasta sincronizada")
            return
        }
        let folderTag = url.path.contains("CloudDocs") ? "iCloud Drive" : "Pasta Local"
        applySayrPackDocument(doc, label: folderTag)
        lastCloudSyncStatus = "Restaurado (\(folderTag))"
    }

    public func saveSayrPackPanel() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-macos-\(maqamId)-\(bpm)bpm.sayrpack"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            let doc = buildSayrPackDocument()
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(doc) {
                try? data.write(to: url, options: .atomic)
                whisper("Pacote .sayrpack/v3 (Web ↔ macOS) salvo: \(url.lastPathComponent)")
            }
        }
    }

    public func openSayrPackPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            if url.pathExtension.lowercased() == "scl",
               let raw = StudioState.readBoundedString(from: url, maxBytes: 512 * 1024) {
                applyImportedScala(raw: raw, filename: url.deletingPathExtension().lastPathComponent)
                return
            }
            if url.pathExtension.lowercased() == "kbm",
               let raw = StudioState.readBoundedString(from: url, maxBytes: 512 * 1024),
               let parsed = ScalaCodec.parseKbm(raw) {
                kbmMapping = parsed
                a4Hz = max(415, min(446, parsed.referenceFrequencyHz))
                syncDrone()
                whisper("Mapeamento .kbm carregado")
                return
            }
            if let data = StudioState.readBoundedData(from: url, maxBytes: 4 * 1024 * 1024),
               let doc = try? JSONDecoder().decode(SayrPackDocument.self, from: data) {
                applySayrPackDocument(doc, label: url.lastPathComponent)
            }
        }
    }

    public func exportScalaPanel() {
        let sclText = useCustomCentsMode
            ? ScalaCodec.exportCustomCentsToScl(name: "Sayr \(customEdoDivisions)-EDO Custom", cents: customCentsTable)
            : ScalaCodec.exportMaqamToScl(maqam: currentMaqam, root: currentRoot)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(currentMaqam.id)-\(currentRoot.label.lowercased()).scl"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? sclText.write(to: url, atomically: true, encoding: .utf8)
            whisper("Scala .scl exportado: \(url.lastPathComponent)")
        }
    }

    public func importScalaPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url,
           let raw = StudioState.readBoundedString(from: url, maxBytes: 512 * 1024) {
            applyImportedScala(raw: raw, filename: url.deletingPathExtension().lastPathComponent)
        }
    }

    private func applyImportedScala(raw: String, filename: String) {
        guard let parsed = ScalaCodec.parseScl(raw, fallbackName: filename) else {
            whisper("Arquivo .scl inválido")
            return
        }
        let steps = ScalaCodec.toQuarterToneSteps(parsed)
        let custom = MaqamDefinition(
            id: "custom_scala",
            name: "Scala: \(parsed.name)",
            arabicName: "سلم",
            ajnas: "\(steps.count) graus (.scl)",
            character: parsed.description,
            steps24: steps,
            emphasisSteps: Set(steps.filter { $0 % 2 != 0 })
        )
        customScalaMaqam = custom
        maqamId = custom.id
        customCentsTable = [0.0] + parsed.cents
        whisper("Escala .scl carregada: \(parsed.name) (\(steps.count) graus)")
    }

    // MARK: - Security & Integrity Helpers (Path Traversal & Bounded I/O)

    nonisolated public static func safeFilenameSlug(_ raw: String, fallback: String = "sayr") -> String {
        let folded = raw.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        var cleaned = ""
        cleaned.reserveCapacity(min(80, folded.count))
        var lastWasDash = false
        for scalar in folded.unicodeScalars {
            let v = scalar.value
            let isAlnum = (v >= 48 && v <= 57) || (v >= 97 && v <= 122) || (v >= 65 && v <= 90)
            let isSafePunct = (scalar == "_" || scalar == "." || scalar == "-")
            if isAlnum {
                cleaned.append(Character(scalar))
                lastWasDash = false
            } else if isSafePunct {
                if scalar == "." && cleaned.hasSuffix(".") { continue }
                if scalar == "-" && lastWasDash { continue }
                cleaned.append(Character(scalar))
                lastWasDash = (scalar == "-")
            } else if !lastWasDash && !cleaned.isEmpty {
                cleaned.append("-")
                lastWasDash = true
            }
            if cleaned.count >= 64 { break }
        }
        while cleaned.hasPrefix(".") || cleaned.hasPrefix("-") { cleaned.removeFirst() }
        while cleaned.hasSuffix(".") || cleaned.hasSuffix("-") { cleaned.removeLast() }
        let noTraversal = cleaned.replacingOccurrences(of: "..", with: "")
        return noTraversal.isEmpty ? fallback : noTraversal
    }

    nonisolated public static func readBoundedData(from url: URL, maxBytes: Int) -> Data? {
        guard maxBytes > 0 else { return nil }
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? NSNumber,
           size.intValue > maxBytes {
            return nil
        }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: maxBytes + 1) else { return nil }
        if data.count > maxBytes { return nil }
        return data
    }

    nonisolated public static func readBoundedString(from url: URL, maxBytes: Int) -> String? {
        guard let data = readBoundedData(from: url, maxBytes: maxBytes) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - v35.0 Paridade & Incrementos Nativos macOS

    public func openIqaStudioFromOverlay() {
        enterPortal(.iqa)
        whisper("Iqa' Studio aberto · \(currentIqa.name) · \(bpm) BPM")
    }

    public func playZahfaSlideDrill() {
        let baseQ = 120 + rootQ
        let steps = activeEntity.steps24
        let targetOffset = steps.first(where: { $0 % 2 != 0 }) ?? (steps.count > 2 ? steps[2] : 3)
        let startQ = baseQ + max(0, targetOffset - 1)
        let endQ = baseQ + targetOffset
        playNote(quarterTone: startQ, velocity: 0.78, recordToMotif: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { [weak self] in
            self?.playNote(quarterTone: endQ, velocity: 0.92, recordToMotif: false)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { [weak self] in
            self?.playNote(quarterTone: baseQ, velocity: 0.84, recordToMotif: false)
        }
        whisper("Exercício Zahfa: deslizamento microtonal → grau característico")
    }

    public func playRecordedRiff() {
        guard !riffRecorderNotes.isEmpty else {
            whisper("Nenhum riff gravado ainda — ative Gravar Riff e toque no braço")
            return
        }
        let stepSec = 60.0 / Double(max(40, bpm)) * 0.5
        for (i, note) in riffRecorderNotes.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * stepSec) { [weak self] in
                guard let self else { return }
                self.playNote(quarterTone: 120 + self.rootQ + note.offsetQ, velocity: note.velocity, recordToMotif: false)
            }
        }
        whisper("Reproduzindo riff gravado (\(riffRecorderNotes.count) notas)")
    }

    public func clearRecordedRiff() {
        riffRecorderNotes.removeAll()
        whisper("Riff gravado limpo")
    }

    public func importDroppedTuningFile(url: URL) {
        let ext = url.pathExtension.lowercased()
        guard ext == "scl" || ext == "tun" else {
            whisper("Formato não suportado: arraste arquivos .scl (Scala) ou .tun (AnaMark)")
            return
        }
        guard let raw = Self.readBoundedString(from: url, maxBytes: 512 * 1024) else {
            whisper("Não foi possível ler o arquivo de afinação")
            return
        }
        let name = url.deletingPathExtension().lastPathComponent
        if ext == "scl" {
            applyImportedScala(raw: raw, filename: name)
            enterPortal(.microlab)
            return
        }
        var cents: [Double] = []
        for lineRaw in raw.components(separatedBy: .newlines) {
            let line = lineRaw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("note ") && line.contains("=") {
                let rhs = line.components(separatedBy: "=").last?.trimmingCharacters(in: .whitespaces) ?? ""
                if let c = Double(rhs), c.isFinite, c >= 0.0, c <= 12000.0 { cents.append(c) }
            }
        }
        guard !cents.isEmpty else {
            whisper("Nenhuma altura válida encontrada em \(url.lastPathComponent)")
            return
        }
        var steps: [Int] = [0]
        for c in cents.prefix(24) {
            let q = ((Int((c / 50.0).rounded()) % 24) + 24) % 24
            if q > 0 && !steps.contains(q) { steps.append(q) }
        }
        steps.sort()
        let custom = MaqamDefinition(
            id: "custom_scala",
            name: "TUN: \(name)",
            arabicName: "سلم",
            ajnas: "\(steps.count) graus (.tun)",
            character: "Importado via Drag & Drop (.tun)",
            steps24: steps,
            emphasisSteps: Set(steps.filter { $0 % 2 != 0 })
        )
        customScalaMaqam = custom
        maqamId = custom.id
        customCentsTable = [0.0] + cents
        enterPortal(.microlab)
        whisper("Afinação .tun carregada: \(name) (\(steps.count) graus)")
    }

    public func makeDraggableIqaMidiURL() -> URL? {
        let data = IqaMidiExporter.exportStandardMidiFile(
            name: "Sayr Iqa - \(currentIqa.name)",
            beats: activeIqaBeats,
            bpm: bpm,
            swingAmount: iqaSwingAmount,
            cycles: 4,
            includeRiqq: iqaPolyrhythmLayer > 0
        )
        let safeName = Self.safeFilenameSlug(currentIqa.id, fallback: "iqa")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Sayr_\(safeName)_\(bpm)bpm.mid")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public func makeDraggableRiffMidiURL() -> URL? {
        guard !riffRecorderNotes.isEmpty else { return nil }
        let data = MotifExporter.exportMIDI(
            steps: riffRecorderNotes,
            rootQ: rootQ,
            bpm: bpm,
            temperament: temperament,
            title: "Sayr Riff - \(currentMaqam.name)"
        )
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Sayr_Riff_\(bpm)bpm.mid")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public func syncSharedPresetVault() {
        let fm = FileManager.default
        guard let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }
        let dir = appSupport.appendingPathComponent("SayrStudio", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let vaultURL = dir.appendingPathComponent("SharedVault.json")
        struct SharedVaultSnapshot: Codable {
            let updatedAt: Double
            let maqamId: String
            let rootQ: Int
            let bpm: Int
            let a4Hz: Double
            let iqaId: String
            let percussionKitId: String
            let drumLabCoupled: Bool
            let temperamentId: String
        }
        let snap = SharedVaultSnapshot(
            updatedAt: Date().timeIntervalSince1970,
            maqamId: maqamId,
            rootQ: rootQ,
            bpm: bpm,
            a4Hz: a4Hz,
            iqaId: iqaId,
            percussionKitId: percussionKit.rawValue,
            drumLabCoupled: drumLabCoupled,
            temperamentId: temperament.rawValue
        )
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: vaultURL, options: .atomic)
            whisper("Preset Vault sincronizado (Standalone ↔ AUv3)")
        }
    }

    public func setIqaDrumMixMode(_ mode: IqaDrumMixMode) {
        iqaDrumMixMode = mode
        drumLabCoupled = (mode == .both || mode == .drumLabOnly)
        persistPrefs()
    }

    // MARK: - Cancelamento Atômico de Ornamentos & Arpejos

    public func scheduleAudioWork(after delay: TimeInterval, _ action: @escaping () -> Void) {
        let item = DispatchWorkItem(block: action)
        pendingAudioWorkItems.append(item)
        if pendingAudioWorkItems.count > 64 {
            pendingAudioWorkItems.removeFirst(pendingAudioWorkItems.count - 64)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.0, delay), execute: item)
    }

    public func cancelPendingAudioWork() {
        for item in pendingAudioWorkItems { item.cancel() }
        pendingAudioWorkItems.removeAll()
    }

    // MARK: - Undo / Redo Melódico (Oud, FretLab, MicroLab, Melograph)

    private func currentMelodicSnapshot() -> MelodicEditSnapshot {
        MelodicEditSnapshot(
            maqamId: maqamId,
            rootQ: rootQ,
            temperament: temperament,
            oudTuningId: oudTuningId,
            fretTuningId: guitarTuningId,
            customCentsTable: customCentsTable
        )
    }

    public func pushMelodicUndoSnapshot() {
        let snap = currentMelodicSnapshot()
        if melodicUndoStack.last == snap { return }
        melodicUndoStack.append(snap)
        if melodicUndoStack.count > 40 { melodicUndoStack.removeFirst() }
        melodicRedoStack.removeAll()
        canUndoMelodic = !melodicUndoStack.isEmpty
        canRedoMelodic = false
    }

    public func undoMelodicEdit() {
        guard let prev = melodicUndoStack.popLast() else { return }
        melodicRedoStack.append(currentMelodicSnapshot())
        applyMelodicSnapshot(prev)
        canUndoMelodic = !melodicUndoStack.isEmpty
        canRedoMelodic = !melodicRedoStack.isEmpty
        whisper("Alteração melódica desfeita")
    }

    public func redoMelodicEdit() {
        guard let next = melodicRedoStack.popLast() else { return }
        melodicUndoStack.append(currentMelodicSnapshot())
        applyMelodicSnapshot(next)
        canUndoMelodic = !melodicUndoStack.isEmpty
        canRedoMelodic = !melodicRedoStack.isEmpty
        whisper("Alteração melódica refeita")
    }

    private func applyMelodicSnapshot(_ snap: MelodicEditSnapshot) {
        maqamId = snap.maqamId
        rootQ = snap.rootQ
        temperament = snap.temperament
        oudTuningId = snap.oudTuningId
        guitarTuningId = snap.fretTuningId
        customCentsTable = snap.customCentsTable
        persistPrefs()
    }

    // MARK: - Exportação WAV Offline (Estúdios Melódicos via SayrDSPKernel C++20)

    public static func renderScaleWAVData(frequenciesHz: [Double], sampleRate: Double = 48000.0, timbreId: Int32 = 0) -> Data {
        guard let k = sayr_dsp_create(sampleRate) else { return Data() }
        defer { sayr_dsp_destroy(k) }
        sayr_dsp_set_acoustic_model(k, timbreId, 0.42, 0.24, 0.55)
        let noteFrames = Int(sampleRate * 0.48)
        let tailFrames = Int(sampleRate * 1.10)
        let totalFrames = max(1, frequenciesHz.count * noteFrames + tailFrames)
        var outL = [Float](repeating: 0, count: totalFrames)
        var outR = [Float](repeating: 0, count: totalFrames)
        let blockSize = 512
        var cursor = 0
        var nextNoteIdx = 0
        while cursor < totalFrames {
            if nextNoteIdx < frequenciesHz.count && cursor >= nextNoteIdx * noteFrames {
                sayr_dsp_enqueue_pluck(k, frequenciesHz[nextNoteIdx], 0.88)
                nextNoteIdx += 1
            }
            let n = min(blockSize, totalFrames - cursor)
            outL.withUnsafeMutableBufferPointer { lBuf in
                outR.withUnsafeMutableBufferPointer { rBuf in
                    if let lBase = lBuf.baseAddress, let rBase = rBuf.baseAddress {
                        sayr_dsp_render(k, lBase.advanced(by: cursor), rBase.advanced(by: cursor), Int32(n))
                    }
                }
            }
            cursor += n
        }
        // Encode 16-bit Stereo PCM WAV
        let numChannels: UInt16 = 2
        let bitsPerSample: UInt16 = 16
        let byteRate: UInt32 = UInt32(sampleRate) * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign: UInt16 = numChannels * (bitsPerSample / 8)
        let dataBytes: UInt32 = UInt32(totalFrames) * UInt32(blockAlign)
        var wav = Data()
        wav.reserveCapacity(44 + Int(dataBytes))
        func appendLE<T: FixedWidthInteger>(_ v: T) { var le = v.littleEndian; withUnsafeBytes(of: &le) { wav.append(contentsOf: $0) } }
        wav.append(contentsOf: "RIFF".utf8)
        appendLE(UInt32(36 + dataBytes))
        wav.append(contentsOf: "WAVEfmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1))
        appendLE(numChannels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        wav.append(contentsOf: "data".utf8)
        appendLE(dataBytes)
        for i in 0..<totalFrames {
            let sL = Int16(max(-1.0, min(1.0, outL[i])) * 32767.0)
            let sR = Int16(max(-1.0, min(1.0, outR[i])) * 32767.0)
            appendLE(sL)
            appendLE(sR)
        }
        return wav
    }

    public func exportActiveScaleWAV() {
        let steps = activeEntity.steps24.isEmpty ? [0, 4, 8, 10, 14, 18, 22, 24] : activeEntity.steps24 + [24]
        let freqs = steps.map { relQ -> Double in
            let absQ = 120 + rootQ + relQ
            let cents = temperament.centsOffset(forRelativeQ: relQ)
            return MicrotonalTheory.frequencyHz(forQuarterTone: Double(absQ), a4Hz: a4Hz) * pow(2.0, cents / 1200.0)
        }
        let modelIdx = Int32(AcousticTimbre.allCases.firstIndex(of: acousticTimbre) ?? 0)
        let wav = Self.renderScaleWAVData(frequenciesHz: freqs, sampleRate: 48000.0, timbreId: modelIdx)
        guard !wav.isEmpty else { whisper("Falha ao renderizar WAV offline"); return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Sayr-\(currentMaqam.id)-\(currentRoot.label.lowercased()).wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try wav.write(to: url, options: .atomic)
                whisper("Áudio WAV offline salvo: \(url.lastPathComponent)")
            } catch {
                whisper("Erro ao salvar WAV: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Relatório de Campo da Sessão (Field Report PDF)

    @MainActor
    public func exportSessionFieldReportPDF() {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let pdfCtx = CGContext(consumer: consumer, mediaBox: nil, nil) else { return }
        var box = pageRect
        pdfCtx.beginPage(mediaBox: &box)
        let nsCtx = NSGraphicsContext(cgContext: pdfCtx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        let titleAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 20), .foregroundColor: NSColor.black]
        let headingAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 13), .foregroundColor: NSColor.darkGray]
        let bodyAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.black]
        let monoAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .medium), .foregroundColor: NSColor.darkGray]
        NSString(string: "Sayr Studio — Relatório de Campo (Field Report)").draw(at: CGPoint(x: 44, y: 730), withAttributes: titleAttrs)
        NSString(string: "Modalidade: \(activeEntity.title) · Tônica: \(currentRoot.label) · Temperamento: \(temperament.rawValue) · A4 = \(Int(a4Hz)) Hz").draw(at: CGPoint(x: 44, y: 704), withAttributes: monoAttrs)
        NSString(string: "Ciclo Rítmico: \(currentIqa.name) (\(currentIqa.meterLabel)) · \(bpm) BPM · Kit: \(percussionKit.label)").draw(at: CGPoint(x: 44, y: 686), withAttributes: monoAttrs)
        NSString(string: "1. Métricas Consolidadas de Prática").draw(at: CGPoint(x: 44, y: 648), withAttributes: headingAttrs)
        let completedLessons = analytics.lessonProgress.values.filter { $0.completed }.count
        let avgCents = analytics.intonationSessions.isEmpty ? 0.0 : (analytics.intonationSessions.map(\.avgAbsCents).reduce(0, +) / Double(analytics.intonationSessions.count))
        let avgRhythm = analytics.rhythmSessions.isEmpty ? 0.0 : (analytics.rhythmSessions.map(\.avgErrorMs).reduce(0, +) / Double(analytics.rhythmSessions.count))
        NSString(string: "• Lições concluídas no currículo: \(completedLessons)").draw(at: CGPoint(x: 54, y: 624), withAttributes: bodyAttrs)
        NSString(string: "• Sessões de entonação (Melograph): \(analytics.intonationSessions.count) · Desvio médio: \(String(format: "%.1f", avgCents)) cents").draw(at: CGPoint(x: 54, y: 604), withAttributes: bodyAttrs)
        NSString(string: "• Sessões de pulso (Iqa' Studio): \(analytics.rhythmSessions.count) · Desvio médio: \(String(format: "%.1f", avgRhythm)) ms").draw(at: CGPoint(x: 54, y: 584), withAttributes: bodyAttrs)
        NSString(string: "2. Recomendações Pedagógicas").draw(at: CGPoint(x: 44, y: 544), withAttributes: headingAttrs)
        let rec1 = avgCents > 12.0 ? "• Pratique os quartos de tom com Drone 3:2 ativo e Melograph em Tela Dividida." : "• Entonação estável: avance para modulações de Jins no Radar de Modulação."
        let rec2 = avgRhythm > 18.0 ? "• Reduza o andamento em 10 BPM e pratique na Pauta Rítmica com Auto-BPM progressivo." : "• Pulso consistente: experimente ativar o Anel 2 (polirritmia) ou o motor híbrido DrumLab."
        NSString(string: rec1).draw(at: CGPoint(x: 54, y: 520), withAttributes: bodyAttrs)
        NSString(string: rec2).draw(at: CGPoint(x: 54, y: 500), withAttributes: bodyAttrs)
        NSGraphicsContext.restoreGraphicsState()
        pdfCtx.endPage()
        pdfCtx.closePDF()
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Sayr-Field-Report-\(currentMaqam.id).pdf"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try (data as Data).write(to: url, options: .atomic)
                whisper("Relatório de Campo salvo: \(url.lastPathComponent)")
            } catch {
                whisper("Erro ao salvar Relatório de Campo: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Ecossistema: iCloud Sync, Áudio de Referência & Loopback

    public func syncToiCloud() {
        let completed = analytics.lessonProgress.filter { $0.value.completed }.map { $0.key }.sorted()
        let snap = SayrCloudSyncEngine.CloudSyncSnapshot(
            updatedAt: Date().timeIntervalSince1970,
            maqamId: maqamId,
            rootQ: rootQ,
            bpm: bpm,
            iqaId: iqaId,
            themeId: paletteId,
            completedLessonIds: completed
        )
        let msg = SayrCloudSyncEngine.shared.pushSnapshot(snap)
        cloudSyncStatus = msg
        whisper(msg)
    }

    public func pullFromiCloud() {
        guard let snap = SayrCloudSyncEngine.shared.pullSnapshot() else {
            whisper("Nenhum snapshot iCloud encontrado")
            return
        }
        pushMelodicUndoSnapshot()
        maqamId = snap.maqamId
        rootQ = snap.rootQ
        bpm = snap.bpm
        selectIqa(snap.iqaId)
        paletteId = snap.themeId
        persistPrefs()
        whisper("Sessão restaurada do iCloud (\(snap.maqamId) · \(snap.bpm) BPM)")
    }

    public func loadReferenceAudioPanel() {
        let panel = NSOpenPanel()
        panel.title = "Abrir Áudio de Referência para Estudo Lento"
        panel.allowedContentTypes = [.wav, .mp3, .mpeg4Audio, .aiff]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            let currentA4 = self.a4Hz
            referenceAudio.onAnalysisFrame = { [weak self] monoSamples, sr in
                let sample = monoSamples.withUnsafeBufferPointer { buf in
                    SayrAudioEngine.detectYinPitch(samples: buf, sampleRate: sr, a4Hz: currentA4)
                }
                if let s = sample {
                    Task { @MainActor [weak self] in
                        self?.appendPitchSample(s)
                    }
                }
            }
            referenceAudio.loadAudioFile(url: url)
            referenceAudio.isPrecomputingAnalysis = true
            let catalogSnap = allMaqamat
            let rootSnap = rootQ
            whisper("Carregado \(url.lastPathComponent) — pré-computando forma de onda, F0 e linha de Maqam/Intiqal...")
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let analysis = SayrAudioEngine.analyzeAudioFile(
                    url: url,
                    a4Hz: currentA4,
                    catalog: catalogSnap,
                    defaultRootQ: rootSnap
                )
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.referenceAudio.isPrecomputingAnalysis = false
                    if let analysis {
                        self.offlineAnalysis = analysis
                        self.melographZoom = 1.0
                        self.melographScroll = 0.0
                        self.melographCursorSec = 0.0
                        let segCount = analysis.detectedModulations.count
                        let noteCount = analysis.transcribedNotes.count
                        self.whisper("Análise pronta: \(segCount) seção(ões) modal(is) · \(noteCount) notas · A4 est. \(String(format: "%.1f Hz", analysis.estimatedA4Hz))")
                    }
                }
            }
        }
    }

    /// Frente 2: Seek reference audio playback and sync Melograph cursor.
    public func seekReferenceAudio(toSec sec: Double) {
        referenceAudio.seek(toSec: sec)
        melographCursorSec = sec
    }

    /// Frente 2: Export assisted microtonal transcription (MusicXML 4.0 with quarter-tone <alter>).
    public func exportOfflineTranscriptionMusicXMLPanel() {
        let notes: [TranscribedMicrotonalNote]
        let title: String
        if let off = offlineAnalysis, !off.transcribedNotes.isEmpty {
            notes = off.transcribedNotes
            title = off.fileName
        } else {
            let liveNotes = MicrotonalTranscriptionEngine.transcribe(samples: pitchHistory)
            guard !liveNotes.isEmpty else {
                whisper("Analise um áudio ou grave uma frase no Melograph antes de transcrever para MusicXML")
                return
            }
            notes = liveNotes
            title = "Transcricao-\(currentMaqam.name)"
        }
        let steps = MicrotonalTranscriptionEngine.toMotifSteps(notes: notes, rootQ: rootQ, bpm: bpm)
        let xml = MotifExporter.exportMusicXML(
            steps: steps,
            rootQ: rootQ,
            bpm: bpm,
            title: title,
            maqamName: currentMaqam.name
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-transcricao-\(StudioState.safeFilenameSlug(title, fallback: "melograph")).musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            whisper("Transcrição MusicXML 4.0 (\(steps.count) notas 24-TET) salva: \(url.lastPathComponent)")
        }
    }

    /// Frente 2: Export assisted microtonal transcription as Standard MIDI (.mid) with ±2st Pitch Bend.
    public func exportOfflineTranscriptionMidiPanel() {
        let notes: [TranscribedMicrotonalNote]
        let title: String
        if let off = offlineAnalysis, !off.transcribedNotes.isEmpty {
            notes = off.transcribedNotes
            title = off.fileName
        } else {
            let liveNotes = MicrotonalTranscriptionEngine.transcribe(samples: pitchHistory)
            guard !liveNotes.isEmpty else {
                whisper("Analise um áudio ou grave uma frase no Melograph antes de transcrever para MIDI")
                return
            }
            notes = liveNotes
            title = "Transcricao-\(currentMaqam.name)"
        }
        let steps = MicrotonalTranscriptionEngine.toMotifSteps(notes: notes, rootQ: rootQ, bpm: bpm)
        let midi = MotifExporter.exportMIDI(
            steps: steps,
            rootQ: rootQ,
            bpm: bpm,
            temperament: temperament,
            title: title
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-transcricao-\(StudioState.safeFilenameSlug(title, fallback: "melograph")).mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? midi.write(to: url, options: .atomic)
            whisper("Transcrição MIDI Microtonal (\(steps.count) notas) salva: \(url.lastPathComponent)")
        }
    }

}
