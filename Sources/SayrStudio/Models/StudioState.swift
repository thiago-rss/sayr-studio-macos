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
        case .about, .neighbors, .guide, .repertoire: return true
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
    internal var lastCompanionAutoSwitchAt: TimeInterval = 0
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

    internal let realtimeMaqamDetector = RealtimeMaqamDetector()
    private var transportTimer: DispatchSourceTimer?
    private let transportQueue = DispatchQueue(label: "labs.sayraudio.transport.clock", qos: .userInteractive)
    private var recordingTimer: Timer?
    private var meterTimer: Timer?
    private var keyMonitor: Any?
    private var keyUpMonitor: Any?
    private var tapTimes: [Date] = []
    private var whisperTask: Task<Void, Never>?
    internal var previewTask: Task<Void, Never>?
    internal var lastIntonationStatsAt: TimeInterval = 0.0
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

}
