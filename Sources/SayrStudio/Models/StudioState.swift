import AppKit
import Combine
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
        case .oud: return "Braço fretless 24-TET com pentagrama, acordes modais, treino auditivo e repertório."
        case .fretlab: return "Escala trastejada com posições CAGED, acordes modais, bends -50¢ e física 60fps."
        case .microlab: return "Teclado microtonal 24-TET, diagrama polar 360°, comparador A/B e Scala (.scl)."
        case .melograph: return "Analisador de entonação YIN em tempo real com estatísticas de precisão (±15¢)."
        case .iqa: return "Roda rítmica 360° editável com polirritmia Riqq, swing e exportação MIDI GM."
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
    case staff
    case chords
    case earTrainer
    case tuner
    case repertoire
    case motif

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .staff: return "Pentagrama & Sayr"
        case .chords: return "Acordes Modais"
        case .earTrainer: return "Ouvido 24-TET"
        case .tuner: return "CoreAudio & Afinador"
        case .repertoire: return "Repertório & Taqsim"
        case .motif: return "Motif & MIDI/XML"
        }
    }

    public var icon: String {
        switch self {
        case .staff: return "music.quarternote.3"
        case .chords: return "square.grid.3x3.fill"
        case .earTrainer: return "ear"
        case .tuner: return "tuningfork"
        case .repertoire: return "text.book.closed"
        case .motif: return "square.and.arrow.up"
        }
    }
}

public struct EarTrainerQuestion {
    public let mode: String // "maqam" or "interval"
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
        MirrorRitual(id: "intonation", code: "I+IV", title: "Oud + Melograph", primary: .oud, mirror: .melograph),
        MirrorRitual(id: "rhythm", code: "I+V", title: "Oud + Iqa'", primary: .oud, mirror: .iqa),
        MirrorRitual(id: "luthier", code: "II+I", title: "FretLab + Oud", primary: .fretlab, mirror: .oud),
        MirrorRitual(id: "micro", code: "III+IV", title: "MicroLab + Melograph", primary: .microlab, mirror: .melograph)
    ]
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

    public init(stringIndex: Int, stepIndex: Int, pitchClassQ: Int, frequencyHz: Double, startedAt: TimeInterval, amplitude: Double = 1.0) {
        self.id = UUID()
        self.stringIndex = stringIndex
        self.stepIndex = stepIndex
        self.pitchClassQ = pitchClassQ
        self.frequencyHz = frequencyHz
        self.startedAt = startedAt
        self.amplitude = amplitude
    }
}

public struct SayrPackDocument: Codable {
    public var schema: String = "sayrpack/v1"
    public var source: String = "sayr-macos-native"
    public var entityId: String
    public var rootQ: Int
    public var bpm: Int
    public var a4Hz: Double
    public var iqaId: String?
    public var themeId: String?
    public var architectureId: String?
    public var temperamentId: String?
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
}

@MainActor
public final class StudioState: ObservableObject {
    @Published public var inSanctuary: Bool = true
    @Published public var activePortal: PortalKind = .oud
    @Published public var mirrorOpen: Bool = false
    @Published public var mirrorPortal: PortalKind = .melograph
    @Published public var mirrorAxisPref: MirrorAxisPreference = .auto
    @Published public var mirrorRatio: CGFloat = 0.54
    @Published public var railExpanded: Bool = true

    @Published public var maqamId: String = "rast"
    @Published public var customScalaMaqam: MaqamDefinition? = nil
    @Published public var rootQ: Int = 0
    @Published public var bpm: Int = 108
    @Published public var a4Hz: Double = 440.0
    @Published public var iqaId: String = "maqsum"
    @Published public var activeIqaBeats: [IqaBeatKind] = MicrotonalTheory.iqaPatterns[0].beats
    @Published public var paletteId: String = "damascus_oud"
    @Published public var architecture: SayrArchitecture = .fluid
    @Published public var temperament: TemperamentProfile = .tet24
    @Published public var oudTuningId: String = "arabic_cc"
    @Published public var guitarTuningId: String = "std_e"

    // Instrument Stage & Workbench Controls (Web Parity)
    @Published public var neckLabelMode: NeckLabelMode = .notes
    @Published public var showNeckGuides: Bool = true
    @Published public var leftHandedMode: Bool = false
    @Published public var fretPositionFilter: Int = 0 // 0 = All, 1 = 0..4, 2 = 4..8, 3 = 7..11, 4 = 10..15
    @Published public var workbenchOpen: Bool = true
    @Published public var activeWorkbenchTab: WorkbenchTab = .staff
    @Published public var highlightedChordId: String? = nil
    @Published public var highlightedChordSteps: Set<Int> = []
    @Published public var activeStaffPitchQ: Int? = nil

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
    @Published public var taqsimActiveAct: Int = 0 // 0..3 (Istihlal, Ghammaz, Jawab, Qafla)

    // SayrDSP Core Phase 2: C++20 Lock-Free Engine + Accelerate vDSP Body IR Convolution
    @Published public var acousticTimbre: AcousticTimbre = .oud
    @Published public var rishaPosition: Double = 0.42
    @Published public var roomAmbience: Double = 0.24
    @Published public var irMix: Double = 0.58
    @Published public var audioHardware: CoreAudioHardwareStatus = CoreAudioHAL.queryHardwareStatus()

    // Expanded Portal Controls (Iqa' Polyrhythm & Swing, Melograph Freeze)
    @Published public var iqaPolyrhythmLayer: Int = 0 // 0=Off, 1=Riqq 8ths, 2=Contratempo, 3=3:2
    @Published public var iqaSwingAmount: Double = 0.0 // 0.0 .. 0.30
    @Published public var melographFrozen: Bool = false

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

    // Real-time WAV Recording State
    @Published public var isRecording: Bool = false
    @Published public var recordingSeconds: Int = 0
    @Published public var recordingMarkerCount: Int = 0
    @Published public var lastTake: RecordedTake? = nil

    // CoreMIDI Live State
    @Published public var midiDevices: [String] = []
    @Published public var midiLiveStatus: String = "MIDI: aguardando"

    // Overlays & Drawers
    @Published public var commandMirrorOpen: Bool = false
    @Published public var themeGalleryOpen: Bool = false
    @Published public var studyDrawerOpen: Bool = false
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
    private var transportTimer: Timer?
    private var recordingTimer: Timer?
    private var tapTimes: [Date] = []
    private var whisperTask: Task<Void, Never>?
    private var previewTask: Task<Void, Never>?
    private let prefsKey = "labs.sayraudio.studio.macos.prefs.v4"

    public init() {
        loadPersistedPrefs()
        syncAcousticModel()

        audio.onMicPitch = { [weak self] sample in
            Task { @MainActor [weak self] in
                self?.appendPitchSample(sample)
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

    public var currentRoot: RootNote {
        MicrotonalTheory.roots.first { $0.id == rootQ } ?? MicrotonalTheory.roots[0]
    }

    public var currentIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaId } ?? MicrotonalTheory.iqaPatterns[0]
    }

    public var currentOudTuning: InstrumentTuning {
        MicrotonalTheory.oudTunings.first { $0.id == oudTuningId } ?? MicrotonalTheory.oudTunings[0]
    }

    public var currentGuitarTuning: InstrumentTuning {
        MicrotonalTheory.guitarTunings.first { $0.id == guitarTuningId } ?? MicrotonalTheory.guitarTunings[0]
    }

    public var palette: SayrPalette {
        SayrPalette.find(paletteId)
    }

    public var selectedDossier: StudyDossier {
        StudyDossierLibrary.all.first { $0.id == selectedDossierId } ?? StudyDossierLibrary.all[0]
    }

    public var filteredDossiers: [StudyDossier] {
        if studyChapterFilter == "Todos" { return StudyDossierLibrary.all }
        return StudyDossierLibrary.all.filter { $0.chapter == studyChapterFilter }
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
            scenes: scenes
        )
        if let data = try? JSONEncoder().encode(prefs) {
            UserDefaults.standard.set(data, forKey: prefsKey)
        }
    }

    private func loadPersistedPrefs() {
        guard let data = UserDefaults.standard.data(forKey: prefsKey),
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

    public func applyDossier(_ dossier: StudyDossier, playPreview: Bool = true) {
        maqamId = dossier.maqamId
        rootQ = dossier.rootQ
        bpm = dossier.bpm
        oudTuningId = dossier.oudTuningId
        selectIqa(dossier.iqaId)
        activePortal = dossier.portal
        inSanctuary = false
        studyDrawerOpen = false
        clearChordHighlight()
        syncDrone()
        rescheduleTransportIfRunning()
        whisper("Dossiê aplicado: \(dossier.title)")
        if playPreview {
            playSayrPreview()
        }
    }

    public func modulateTo(_ targetMaqamId: String) {
        guard let m = allMaqamat.first(where: { $0.id == targetMaqamId }) else { return }
        maqamId = m.id
        clearChordHighlight()
        persistPrefs()
        whisper("Intiqal → Maqam \(m.name)")
        playSayrPreview()
    }

    public func playSayrPreview() {
        previewTask?.cancel()
        playingPhraseId = nil
        activePhraseStepIndex = -1
        let baseQ = 120 + rootQ
        let steps = currentMaqam.steps24
        let sequence = steps + [24] + steps.reversed()
        previewTask = Task {
            for (idx, offset) in sequence.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + offset
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: idx == 0 || offset == 24 ? 0.90 : 0.72, recordToMotif: false)
                    self.activeStaffPitchQ = q
                    let pc = ((q % 24) + 24) % 24
                    self.oudLastPluckedPitchClassQ = pc
                    self.fretLastPluckedPitchClass = (pc / 2) % 12
                }
                let delayNs: UInt64 = (idx == steps.count) ? 340_000_000 : 195_000_000
                try? await Task.sleep(nanoseconds: delayNs)
            }
            await MainActor.run { self.activeStaffPitchQ = nil }
        }
    }

    // MARK: - Modal Chord Builder & Arpeggio Playback

    public func selectAndPlayChord(_ chord: ModalChord) {
        if highlightedChordId == chord.id {
            // Replay arpeggio on second click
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
        previewTask?.cancel()
        let baseQ = 108 + rootQ
        previewTask = Task {
            for (i, off) in chord.voicingOffsets.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + off
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: 0.80 - Double(i) * 0.05, recordToMotif: false)
                    self.activeStaffPitchQ = q
                }
                try? await Task.sleep(nanoseconds: 85_000_000)
            }
        }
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
        let beatSec = 60.0 / Double(max(40, phrase.bpm))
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
            let options = chosen.shuffled().map { (id: $0.id, label: "\($0.name) (\($0.arabicName))") }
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
                ("2n", "2ª Neutra Bayati (150¢)", 3),
                ("2m", "2ª Maior (200¢)", 4),
                ("b3", "3ª Menor (300¢)", 6),
                ("3n", "3ª Neutra Rast (350¢)", 7),
                ("3m", "3ª Maior (400¢)", 8),
                ("4j", "4ª Justa (500¢)", 10),
                ("5j", "5ª Justa Ghammaz (700¢)", 14)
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

    public func triggerOudPluck(courseIndex: Int, stepQ: Int, quarterTone q: Int) {
        let now = Date().timeIntervalSinceReferenceDate
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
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
            amplitude: 1.0
        ))

        playNote(quarterTone: q, velocity: 0.90)
    }

    public func triggerGuitarPluck(stringIndex: Int, fret: Int, quarterTone q: Int) {
        let now = Date().timeIntervalSinceReferenceDate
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
            amplitude: 1.0
        ))

        playNote(quarterTone: q, velocity: 0.88)
    }

    // MARK: - Iqa'

    public func selectIqa(_ id: String) {
        iqaId = id
        if let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == id }) {
            activeIqaBeats = pat.beats
            currentIqaStep = 0
        }
        persistPrefs()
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
        activeIqaBeats = currentIqa.beats
        whisper("Padrão \(currentIqa.name) restaurado")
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

    public func enterPortal(_ portal: PortalKind) {
        activePortal = portal
        inSanctuary = false
        if mirrorOpen && mirrorPortal == portal {
            mirrorPortal = portal == .melograph ? .iqa : .melograph
        }
    }

    public func showSanctuary() {
        inSanctuary = true
    }

    public func launchRitual(_ ritual: MirrorRitual) {
        activePortal = ritual.primary
        mirrorPortal = ritual.mirror
        mirrorOpen = true
        inSanctuary = false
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
        let label = MicrotonalTheory.noteLabel(forQuarterTone: q)
        lastPlayedLabel = label
        lastPlayedHz = hz
        if recordToMotif && motifRecording {
            let relQ = q - (120 + rootQ)
            motifSteps.append(MotifStep(offsetQ: relQ, beats: motifStepDuration, velocity: velocity))
            if motifSteps.count > 64 { motifSteps.removeFirst() }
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

    // MARK: - SayrDSP CoreAudio Physical Modeling & HAL Controls

    public func syncAcousticModel() {
        audio.updateAcousticModel(timbre: acousticTimbre, rishaPosition: rishaPosition, roomAmbience: roomAmbience, irMix: irMix)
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
        let beatSec = 60.0 / Double(max(40, bpm))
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
        guard !melographFrozen else { return }
        pitchHistory.append(sample)
        if pitchHistory.count > 120 {
            pitchHistory.removeFirst(pitchHistory.count - 120)
        }
    }

    public func syncDrone() {
        audio.setDrone(enabled: droneEnabled, rootQ: rootQ, a4Hz: a4Hz, volume: droneVolume)
        persistPrefs()
    }

    public func toggleDrone() {
        droneEnabled.toggle()
        syncDrone()
        whisper(droneEnabled ? "Drone Mestre 3:2 ativo (\(currentRoot.label))" : "Drone silenciado")
    }

    public func toggleMic() {
        micListening.toggle()
        audio.setMicrophoneListening(micListening) { [weak self] in
            self?.a4Hz ?? 440.0
        }
        whisper(micListening ? "Microfone YIN ativo" : "Microfone pausado")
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

    // MARK: - Transport & Tap Tempo

    public func toggleTransport() {
        if transportRunning { stopTransport() } else { startTransport() }
    }

    public func startTransport() {
        stopTransport()
        transportRunning = true
        currentIqaStep = 0
        scheduleTransportTimer()
        triggerCurrentBeat()
    }

    public func stopTransport() {
        transportTimer?.invalidate()
        transportTimer = nil
        transportRunning = false
    }

    public func rescheduleTransportIfRunning() {
        persistPrefs()
        guard transportRunning else { return }
        transportTimer?.invalidate()
        scheduleTransportTimer()
    }

    private func scheduleTransportTimer() {
        let interval = max(0.08, 60.0 / Double(max(40, min(220, bpm))) / 2.0)
        transportTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.transportRunning else { return }
                let beatsCount = max(1, self.activeIqaBeats.count)
                self.currentIqaStep = (self.currentIqaStep + 1) % beatsCount
                self.triggerCurrentBeat()
            }
        }
    }

    private func triggerCurrentBeat() {
        guard !activeIqaBeats.isEmpty else { return }
        let idx = currentIqaStep % activeIqaBeats.count
        let kind = activeIqaBeats[idx]
        let swingDelayMs = (idx % 2 == 1 && iqaSwingAmount > 0.01) ? (60.0 / Double(max(40, bpm)) * 0.5 * iqaSwingAmount) : 0.0
        let fireBlock = {
            if kind != .rest {
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = kind
                self.audio.triggerDrum(kind)
            }
            let playRiqq = (self.iqaPolyrhythmLayer == 1)
                || (self.iqaPolyrhythmLayer == 2 && idx % 2 == 1)
                || (self.iqaPolyrhythmLayer == 3 && idx % 3 == 0)
            if playRiqq {
                self.audio.triggerRiqq(velocity: idx == 0 ? 0.85 : 0.62)
            }
        }
        if swingDelayMs > 0.002 {
            DispatchQueue.main.asyncAfter(deadline: .now() + swingDelayMs) { fireBlock() }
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

    public func panicStopAll() {
        previewTask?.cancel()
        playingPhraseId = nil
        activePhraseStepIndex = -1
        activeStaffPitchQ = nil
        stopTransport()
        droneEnabled = false
        audio.panicStopAll()
        whisper("Áudio silenciado")
    }

    // MARK: - Scenes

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
        syncDrone()
        rescheduleTransportIfRunning()
        whisper("Cena carregada: \(scene.name)")
    }

    // MARK: - Native macOS .sayrpack & Scala .scl Open / Save

    public func saveSayrPackPanel() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-macos-\(maqamId)-\(bpm)bpm.sayrpack"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            let doc = SayrPackDocument(
                entityId: maqamId,
                rootQ: rootQ,
                bpm: bpm,
                a4Hz: a4Hz,
                iqaId: iqaId,
                themeId: paletteId,
                architectureId: architecture.rawValue,
                temperamentId: temperament.rawValue
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(doc) {
                try? data.write(to: url, options: .atomic)
                whisper("Salvo: \(url.lastPathComponent)")
            }
        }
    }

    public func openSayrPackPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            if url.pathExtension.lowercased() == "scl",
               let raw = try? String(contentsOf: url, encoding: .utf8) {
                applyImportedScala(raw: raw, filename: url.deletingPathExtension().lastPathComponent)
                return
            }
            if let data = try? Data(contentsOf: url),
               let doc = try? JSONDecoder().decode(SayrPackDocument.self, from: data) {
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
                syncDrone()
                rescheduleTransportIfRunning()
                whisper("Carregado: \(url.lastPathComponent)")
            }
        }
    }

    public func exportScalaPanel() {
        let sclText = ScalaCodec.exportMaqamToScl(maqam: currentMaqam, root: currentRoot)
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
           let raw = try? String(contentsOf: url, encoding: .utf8) {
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
        whisper("Escala .scl carregada: \(parsed.name) (\(steps.count) graus)")
    }
}
