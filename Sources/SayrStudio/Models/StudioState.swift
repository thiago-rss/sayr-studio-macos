import AppKit
import Combine
import CoreAudio
import Foundation
import SwiftUI

public enum PortalKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case oud
    case fretlab
    case basslab
    case microlab
    case melograph
    case iqa
    case takht

    public var id: String { rawValue }

    public var numeral: String {
        switch self {
        case .oud: return "I"
        case .fretlab: return "II"
        case .basslab: return "III"
        case .microlab: return "IV"
        case .melograph: return "V"
        case .iqa: return "VI"
        case .takht: return "VII"
        }
    }

    public var title: String {
        switch self {
        case .oud: return "Oud Visualizer"
        case .fretlab: return "Sayr FretLab"
        case .basslab: return "Sayr BassLab"
        case .microlab: return "Sayr MicroLab"
        case .melograph: return "Sayr Melograph"
        case .iqa: return "Sayr Iqa' Studio"
        case .takht: return "Sayr Ensemble"
        }
    }

    public var shortTitle: String {
        switch self {
        case .oud: return "Oud"
        case .fretlab: return "FretLab"
        case .basslab: return "BassLab"
        case .microlab: return "MicroLab"
        case .melograph: return "Melograph"
        case .iqa: return "Iqa'"
        case .takht: return "Ensemble"
        }
    }

    public var subtitle: String {
        switch self {
        case .oud: return "Braço fretless 24-TET com modulação visual, dedilhado, glissando com vibrato e bancada de estudo."
        case .fretlab: return "Escala trastejada com CAGED, sobreposição de modulação, acordes modais, bends -50¢ e física 60fps."
        case .basslab: return "Baixo elétrico 4/5/6c, Fretless 24-TET (mwah) e Contrabaixo 3/4 com Pizzicato/Arco e Simandl 1–2–4."
        case .microlab: return "Teclado 24-TET, editor EDO/Cents ao vivo, diagrama polar 360° e Scala (.scl / .kbm)."
        case .melograph: return "Análise YIN em tempo real e offline (.wav/.mp3/.m4a) com zoom, rolagem e cursor interativo."
        case .iqa: return "Roda rítmica 360° com mixer por peça, modo Base/Ornamentado, sequenciador A→B e MIDI GM."
        case .takht: return "Arranjador de câmara 24-TET com instrumentação livre, modulação por compasso e partitura escultórica."
        }
    }

    public var sfSymbol: String {
        switch self {
        case .oud: return "guitars"
        case .fretlab: return "music.note.list"
        case .basslab: return "guitars.fill"
        case .microlab: return "hexagon"
        case .melograph: return "waveform.path.ecg"
        case .iqa: return "circle.dashed.inset.filled"
        case .takht: return "rectangle.stack.badge.play"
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

/// Contexto musical isolado por estúdio de instrumento (Oud, FretLab, BassLab, MicroLab).
public struct PortalMusicalContext: Codable, Equatable, Sendable {
    public var entityMode: EntityMode
    public var maqamId: String
    public var selectedJinsId: String
    public var selectedScaleId: String
    public var selectedChordId: String
    public var selectedCadenceId: String
    public var activeCadenceStepIndex: Int
    public var rootQ: Int
    public var temperament: TemperamentProfile
    public var showIntiqalOverlay: Bool
    public var intiqalTargetMaqamId: String

    public init(
        entityMode: EntityMode,
        maqamId: String,
        selectedJinsId: String,
        selectedScaleId: String,
        selectedChordId: String,
        selectedCadenceId: String,
        activeCadenceStepIndex: Int,
        rootQ: Int,
        temperament: TemperamentProfile,
        showIntiqalOverlay: Bool,
        intiqalTargetMaqamId: String
    ) {
        self.entityMode = entityMode
        self.maqamId = maqamId
        self.selectedJinsId = selectedJinsId
        self.selectedScaleId = selectedScaleId
        self.selectedChordId = selectedChordId
        self.selectedCadenceId = selectedCadenceId
        self.activeCadenceStepIndex = activeCadenceStepIndex
        self.rootQ = rootQ
        self.temperament = temperament
        self.showIntiqalOverlay = showIntiqalOverlay
        self.intiqalTargetMaqamId = intiqalTargetMaqamId
    }

    public static func idiomaticDefault(for portal: PortalKind) -> PortalMusicalContext {
        switch portal {
        case .oud:
            return PortalMusicalContext(
                entityMode: .maqam,
                maqamId: "rast",
                selectedJinsId: "jins_rast",
                selectedScaleId: "scale_ionian",
                selectedChordId: "chord_neutral",
                selectedCadenceId: "cad_rast_classic",
                activeCadenceStepIndex: 0,
                rootQ: 0,
                temperament: .tet24,
                showIntiqalOverlay: false,
                intiqalTargetMaqamId: "hijaz"
            )
        case .fretlab:
            return PortalMusicalContext(
                entityMode: .scale,
                maqamId: "hijaz",
                selectedJinsId: "jins_hijaz",
                selectedScaleId: "scale_dorian",
                selectedChordId: "chord_min",
                selectedCadenceId: "cad_rast_classic",
                activeCadenceStepIndex: 0,
                rootQ: 8,
                temperament: .tet24,
                showIntiqalOverlay: false,
                intiqalTargetMaqamId: "nahawand"
            )
        case .basslab:
            return PortalMusicalContext(
                entityMode: .scale,
                maqamId: "nahawand",
                selectedJinsId: "jins_nahawand",
                selectedScaleId: "scale_pentatonic_minor",
                selectedChordId: "chord_min7",
                selectedCadenceId: "cad_rast_classic",
                activeCadenceStepIndex: 0,
                rootQ: 8,
                temperament: .tet24,
                showIntiqalOverlay: false,
                intiqalTargetMaqamId: "kurd"
            )
        case .microlab:
            return PortalMusicalContext(
                entityMode: .maqam,
                maqamId: "rast",
                selectedJinsId: "jins_rast",
                selectedScaleId: "scale_ionian",
                selectedChordId: "chord_neutral",
                selectedCadenceId: "cad_rast_classic",
                activeCadenceStepIndex: 0,
                rootQ: 0,
                temperament: .tet24,
                showIntiqalOverlay: false,
                intiqalTargetMaqamId: "bayati"
            )
        case .melograph, .iqa, .takht:
            return idiomaticDefault(for: .oud)
        }
    }
}

struct PersistedPrefs: Codable {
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
    var bassTuningId: String?
    var portalContexts: [String: PortalMusicalContext]?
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
    var workspaceProfileId: String?
}

extension SayrWorkspaceProfile {
    public var visiblePortals: [PortalKind] {
        visiblePortalRawValues.compactMap(PortalKind.init(rawValue:))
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

/// Marcador de ataque/transiente (onset) detectado em tempo real no ring buffer lock-free.
public struct MelographOnsetMarker: Identifiable, Sendable {
    public let id = UUID()
    public let timestamp: TimeInterval
    public let strength: Float
}

/// Snapshot reversível para Undo/Redo nos estúdios melódicos e rítmicos (Oud, FretLab, BassLab, MicroLab, Melograph, Iqa').
public struct MelodicEditSnapshot: Equatable {
    public let maqamId: String
    public let rootQ: Int
    public let temperament: TemperamentProfile
    public let oudTuningId: String
    public let fretTuningId: String
    public let customCentsTable: [Double]
    public let iqaId: String
    public let bpm: Int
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
    @Published public var melographOnsets: [MelographOnsetMarker] = []
    @Published public var taqsimSnapshot: TaqsimSessionSnapshot? = nil
    public var taqsimSession: TaqsimArcSession? = nil
    @Published public var sayrSyncEnabled: Bool = false
    @Published public var sayrSyncPeers: Int = 0
    @Published public var fretHarmonicTensionOverlay: Bool = false
    public let syncBridge = SayrSyncBridge()
    public let referenceAudio = SayrReferenceAudioEngine()
    internal var lastCompanionAutoSwitchAt: TimeInterval = 0
    var melodicUndoStack: [MelodicEditSnapshot] = []
    var melodicRedoStack: [MelodicEditSnapshot] = []
    var pendingAudioWorkItems: [DispatchWorkItem] = []
    @Published public var inSanctuary: Bool = true
    @Published public var activePortal: PortalKind = .oud
    @Published public var mirrorOpen: Bool = false
    @Published public var mirrorPortal: PortalKind = .melograph
    @Published public var mirrorAxisPref: MirrorAxisPreference = .auto
    @Published public var mirrorRatio: CGFloat = 0.54
    @Published public var workspaceProfile: SayrWorkspaceProfile = .production
    @Published public var railExpanded: Bool = false
    @Published public var zenMode: Bool = false
    @Published public var rightInspectorOpen: Bool = false
    @Published public var rightInspectorTab: RightInspectorTab = .theory
    @Published public var vocalRegister: VocalRegister = .baritone
    @Published public var vocalExerciseKind: VocalExerciseKind = .jinsCell
    @Published public var vocalActiveChapterId: String = "vocal_01_decondition"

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
    @Published public var bassTuningId: String = "bass_4_std"
    @Published public var fretCount: Int = 24
    public var portalContexts: [PortalKind: PortalMusicalContext] = [:]
    public var lastInstrumentPortal: PortalKind = .oud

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
    public let auv3Host = SayrAUv3PluginHost()
    // Phase 8A–8D State: Microtonal FX v3, Saved Chains, Retroactive Capture, Temperament Morphing, Takht Companion, Ornament Lab, 2D Stage & Live Performance Deck
    @Published public var fxPhase8 = SayrFXPhase8Settings()
    @Published public var savedFXChains: [SayrFXChainPreset] = []
    @Published public var temperamentMorph = TemperamentMorphEngine()
    @Published public var stage2DPositions: [Stage2DPosition] = Stage2DPosition.defaultTakhtChamber
    @Published public var selectedOrnamentKind: OrnamentKind = .zahfaSlide
    @Published public var lastOrnamentResult: OrnamentEvaluationResult?
    @Published public var takhtCompanionEnabled: Bool = false
    @Published public var showPhase8LabSheet: Bool = false
    @Published public var phase8LabSelectedTab: Int = 0
    @Published public var phase8NewChainName: String = ""
    @Published public var showLiveStageDeck: Bool = false
    @Published public var liveStageLocked: Bool = false
    // Phase 9A, 9C & 9D State: Micro-Realism, Mic/Preamp, Live Monitor, Audio Looper Iqa', MIDI Learn Universal, Score 24-TET & Preset Vault
    @Published public var microRealism = SayrMicroRealismSettings()
    @Published public var micPreamp = SayrMicPreampSettings()
    @Published public var liveMonitor = SayrLiveMonitorSettings()
    @Published public var audioLooperState: AudioIqaLooperTransportState = .idle
    @Published public var audioLooperProgress: Double = 0.0
    @Published public var audioLooperHasAudio: Bool = false
    @Published public var audioLooperCycles: Int = 2
    @Published public var audioLooperGain: Double = 0.90
    @Published public var audioLooperBars: [Float] = []
    @Published public var midiLearnMappings: [MidiLearnMapping] = []
    @Published public var midiLearnArmedTarget: MidiLearnTarget? = nil
    @Published public var presetVaultItems: [SayrUnifiedPreset] = []
    @Published public var presetVaultQuery: String = ""
    @Published public var presetVaultSelectedTag: String = "Todos"
    @Published public var presetVaultNewName: String = ""
    @Published public var showPhase9StudioSheet: Bool = false
    @Published public var phase9StudioTab: Int = 0
    // Phase 10A: Command Palette & Quick-Start Onboarding
    @Published public var showCommandPaletteSheet: Bool = false
    @Published public var commandPaletteQuery: String = ""
    @Published public var activeUserProfile: SayrUserProfilePreset = .oudist
    // Phase 11A–11D: Expressive DSP, Arranger & Scenes, DAW Drag/App Group, ProMotion 120Hz Metal
    @Published public var expressiveArticulation = SayrExpressiveArticulationSettings()
    @Published public var arrangerTimeline = SayrArrangerTimelineState()
    @Published public var sceneMixSnapshots: [SayrSceneMixSnapshot] = SayrSceneMixSnapshot.factoryScenes
    @Published public var activeSceneSnapshotId: String? = "scene_intimate_solo"
    @Published public var sharedScalaScales: [SayrSharedScalaEntry] = []
    @Published public var appGroupSyncStatus: SayrAppGroupSyncStatus? = nil
    @Published public var proMotion120HzEnabled: Bool = true
    @Published public var showPhase11StudioSheet: Bool = false
    @Published public var phase11StudioTab: Int = 0
    @Published public var phase11NewSceneName: String = ""
    @Published public var phase11IsDropTargetedIR: Bool = false
    // v42.0 Trilha A+B: Unified Studio Rack + Live Expressive Legato & Arranger Transport
    @Published public var showUnifiedStudioRack: Bool = false
    @Published public var unifiedStudioRackTab: Int = 0
    @Published public var arrangerSectionCycleCounter: Int = 0
    internal var heldMidiNoteCount: Int = 0
    internal var lastNotePlayedAt: TimeInterval = 0
    internal var sceneCrossfadeTask: Task<Void, Never>? = nil
    public let midiLearnStore = MidiLearnMappingStore()
    public let presetVaultStore = SayrPresetVaultStore()
    public let retroactiveBuffer = RetroactiveCaptureBuffer(maxWindowSec: 90.0)
    public let takhtCompanion = TakhtCompanionEngine()
    public let midi = SayrMidiEngine()
    public let analytics = StudyAnalyticsStore()
    public let looper = MultitrackLooperEngine()
    public let ensemble = EnsembleSessionController()
    public let drumLab = DrumLabSessionController()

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
    var activeArrangerBpmOffset: Int = 0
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
    public let mtsEspMaster = SayrMTSESPMasterBridge()
    @Published public var activeTrailPack: SayrPackTrail? = nil
    @Published public var activeTrailStepIndex: Int = 0
    @Published public var lastMTSESPStatus: String = ""
    @Published public var connectivitySheetOpen: Bool = false

    @Published public var appLanguage: SayrLanguage = .ptBR

    @Published public var classroomVaultSheetOpen: Bool = false
    @Published public var activeAssignment: ClassroomAssignment? = nil
    @Published public var vaultPacks: [SayrVaultPack] = SayrVaultPack.curatedDefaults
    internal var vampTask: Task<Void, Never>?

    internal let realtimeMaqamDetector = RealtimeMaqamDetector()
    var transportTimer: DispatchSourceTimer?
    let transportQueue = DispatchQueue(label: "labs.sayraudio.transport.clock", qos: .userInteractive)
    var recordingTimer: Timer?
    var meterTimer: DispatchSourceTimer?
    let meterQueue = DispatchQueue(label: "labs.sayraudio.telemetry.meter", qos: .utility)
    var keyMonitor: Any?
    var keyUpMonitor: Any?
    var tapTimes: [Date] = []
    var whisperTask: Task<Void, Never>?
    internal var previewTask: Task<Void, Never>?
    internal var lastIntonationStatsAt: TimeInterval = 0.0
    let prefsKey = "labs.sayraudio.studio.macos.prefs.v7"

    public init() {
        loadPersistedPrefs()
        seedMissingPortalContexts()
        if isInstrumentPortal(activePortal) {
            lastInstrumentPortal = activePortal
            captureCurrentPortalContext(for: activePortal)
        }
        loadParitySuitePrefs()
        loadMicroLabQwertyCustomBindings()
        syncSystemAppearance()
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
        audio.onMicOnset = { [weak self] timestamp, strength in
            MainActor.assumeIsolated {
                guard let self, !self.melographFrozen else { return }
                self.melographOnsets.append(MelographOnsetMarker(timestamp: timestamp, strength: strength))
                if self.melographOnsets.count > 120 {
                    self.melographOnsets.removeFirst(self.melographOnsets.count - 120)
                }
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
                let now = Date().timeIntervalSinceReferenceDate
                let isLegatoOverlap = self.expressiveArticulation.legatoMode
                    && (self.heldMidiNoteCount > 0 || (now - self.lastNotePlayedAt) < 0.45)
                self.heldMidiNoteCount += 1
                self.lastNotePlayedAt = now
                self.audio.setPitchBend(cents: 0.0)
                if isLegatoOverlap {
                    self.audio.playLegatoNote(frequencyHz: evt.frequencyHz, velocity: evt.velocity)
                } else {
                    self.audio.playPluck(frequencyHz: evt.frequencyHz, velocity: evt.velocity)
                }
                let bendStr = abs(evt.bendCents) >= 1.0 ? String(format: " (%+.0f¢)", evt.bendCents) : ""
                let legTag = isLegatoOverlap ? " [Legato]" : ""
                self.midiLiveStatus = "MIDI Ch\(evt.channel): \(evt.noteLabel)\(bendStr)\(legTag)"
                let qNearest = Int(round(evt.quarterTone))
                let residualCents = (evt.quarterTone - Double(qNearest)) * 50.0 + evt.bendCents
                self.ensemble.captureIncomingNote(
                    quarterTone: qNearest,
                    velocity: evt.velocity,
                    centsDeviation: residualCents,
                    state: self
                )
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
                // Trilha A1: Aftertouch / Channel Pressure modula profundidade do Tremolo Rash ao vivo
                if self.expressiveArticulation.legatoMode || self.expressiveArticulation.rashTremoloDepth > 0.01 || pressure > 0.12 {
                    let modulatedDepth = min(1.0, max(self.expressiveArticulation.rashTremoloDepth, pressure * 0.85))
                    self.audio.setExpressiveArticulation(
                        legatoMode: self.expressiveArticulation.legatoMode,
                        zahfaGlideMs: self.expressiveArticulation.zahfaGlideMs,
                        rashTremoloRateHz: self.expressiveArticulation.rashTremoloRateHz,
                        rashTremoloDepth: modulatedDepth
                    )
                }
            }
        }
        midi.onNoteOff = { [weak self] _, hz in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.heldMidiNoteCount = max(0, self.heldMidiNoteCount - 1)
                self.audio.noteOff(frequencyHz: hz)
            }
        }
        midi.onSustainPedal = { [weak self] pressed in
            Task { @MainActor [weak self] in
                self?.setMicroLabSustain(pressed)
            }
        }
        midi.onControlChange = { [weak self] ch, cc, val in
            Task { @MainActor [weak self] in
                self?.handleIncomingMidiCC(channel: ch, cc: cc, value: val)
            }
        }
        midiLearnMappings = midiLearnStore.mappings
        presetVaultItems = presetVaultStore.presets
        syncMicroRealismAndPreamp()
        syncExpressiveArticulation()
        sharedScalaScales = SayrAppGroupVaultSync.loadSharedScalaScales()
        _ = mtsEspMaster.registerMasterIfAvailable()
        publishActiveMaqamToMTSESP()
    }

    /// ADR-002: Alterna entre os perfis modulares de superfície (Pedagogia, Modo Lousa, Produção).
    public func setWorkspaceProfile(_ profile: SayrWorkspaceProfile) {
        workspaceProfile = profile
        if profile.autoCollapseRail {
            railExpanded = false
        }
        if profile.recommendsHighContrast {
            highContrastEnabled = true
        } else if profile == .pedagogy || profile == .production {
            highContrastEnabled = false
        }
        if !profile.visiblePortals.contains(activePortal) {
            activePortal = .oud
        }
        persistPrefs()
        whisper("Modo de Trabalho: \(profile.title)")
    }

}
