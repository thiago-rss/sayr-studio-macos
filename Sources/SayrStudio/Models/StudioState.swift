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
        case .oud: return "Braço fretless 24-TET interativo com 6 ordens árabes e síntese CoreAudio."
        case .fretlab: return "Escala trastejada interativa com destaque modal, graus e afinação A4."
        case .microlab: return "Teclado microtonal 24-TET e astrolábio de classes de altura em 360°."
        case .melograph: return "Traçador de entonação em tempo real (microfone ou síntese) em ±cents."
        case .iqa: return "Roda rítmica circular de 360° (Dum/Tak/Ka) sincronizada ao pulso mestre."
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

public struct SayrPackDocument: Codable {
    public var schema: String = "sayrpack/v1"
    public var source: String = "sayr-macos-native"
    public var entityId: String
    public var rootQ: Int
    public var bpm: Int
    public var a4Hz: Double
    public var iqaId: String?
    public var themeId: String?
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
    @Published public var rootQ: Int = 0
    @Published public var bpm: Int = 108
    @Published public var a4Hz: Double = 440.0
    @Published public var iqaId: String = "maqsum"
    @Published public var paletteId: String = "baghdad_night"

    @Published public var droneEnabled: Bool = false
    @Published public var droneVolume: Double = 0.45
    @Published public var transportRunning: Bool = false
    @Published public var currentIqaStep: Int = 0
    @Published public var micListening: Bool = false

    @Published public var commandMirrorOpen: Bool = false
    @Published public var whisperMessage: String? = nil
    @Published public var lastPlayedLabel: String = "—"
    @Published public var lastPlayedHz: Double = 0.0
    @Published public var pitchHistory: [PitchSample] = []

    // UI interaction state (100% CommandLineTools-compatible without SwiftUIMacros)
    @Published public var oudLastPluckedCourse: Int = -1
    @Published public var oudLastPluckedStep: Int = -1
    @Published public var fretLastPluckedString: Int = -1
    @Published public var fretLastPluckedFret: Int = -1
    @Published public var microOctaveBaseQ: Int = 120
    @Published public var newSceneName: String = ""
    @Published public var cmdQuery: String = ""

    @Published public var scenes: [StudyScene] = [
        StudyScene(id: UUID(), name: "Rast em C · 108 BPM", maqamId: "rast", rootQ: 0, bpm: 108, a4Hz: 440, iqaId: "maqsum", primaryPortal: .oud, mirrorPortal: .melograph),
        StudyScene(id: UUID(), name: "Bayati em D · Sama'i", maqamId: "bayati", rootQ: 4, bpm: 92, a4Hz: 440, iqaId: "samai", primaryPortal: .oud, mirrorPortal: .iqa),
        StudyScene(id: UUID(), name: "Hijaz em D · Baladi", maqamId: "hijaz", rootQ: 4, bpm: 116, a4Hz: 440, iqaId: "baladi", primaryPortal: .microlab, mirrorPortal: .melograph)
    ]

    public let audio = SayrAudioEngine()
    private var transportTimer: Timer?
    private var tapTimes: [Date] = []
    private var whisperTask: Task<Void, Never>?

    public init() {
        audio.onMicPitch = { [weak self] sample in
            Task { @MainActor [weak self] in
                self?.appendPitchSample(sample)
            }
        }
    }

    public var currentMaqam: MaqamDefinition {
        MicrotonalTheory.maqamat.first { $0.id == maqamId } ?? MicrotonalTheory.maqamat[0]
    }

    public var currentRoot: RootNote {
        MicrotonalTheory.roots.first { $0.id == rootQ } ?? MicrotonalTheory.roots[0]
    }

    public var currentIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaId } ?? MicrotonalTheory.iqaPatterns[0]
    }

    public var palette: SayrPalette {
        SayrPalette.find(paletteId)
    }

    public func whisper(_ message: String) {
        whisperTask?.cancel()
        whisperMessage = message
        whisperTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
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
        whisper("Ritual ativo: \(ritual.title)")
    }

    public func toggleMirror() {
        if inSanctuary {
            inSanctuary = false
        }
        mirrorOpen.toggle()
        if mirrorOpen && mirrorPortal == activePortal {
            mirrorPortal = activePortal == .melograph ? .iqa : .melograph
        }
    }

    public func cyclePalette() {
        let all = SayrPalette.all
        if let idx = all.firstIndex(where: { $0.id == paletteId }) {
            let next = all[(idx + 1) % all.count]
            paletteId = next.id
            whisper("Paleta: \(next.name)")
        }
    }

    public func playNote(quarterTone q: Int, velocity: Double = 0.85) {
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), a4Hz: a4Hz)
        audio.playPluck(frequencyHz: hz, velocity: velocity)
        let label = MicrotonalTheory.noteLabel(forQuarterTone: q)
        lastPlayedLabel = label
        lastPlayedHz = hz
        let sample = PitchSample(
            timestamp: Date().timeIntervalSince1970,
            frequencyHz: hz,
            quarterTone: Double(q),
            centsDeviation: 0.0,
            noteLabel: label
        )
        appendPitchSample(sample)
    }

    public func appendPitchSample(_ sample: PitchSample) {
        lastPlayedLabel = sample.noteLabel
        lastPlayedHz = sample.frequencyHz
        pitchHistory.append(sample)
        if pitchHistory.count > 90 {
            pitchHistory.removeFirst(pitchHistory.count - 90)
        }
    }

    public func syncDrone() {
        audio.setDrone(enabled: droneEnabled, rootQ: rootQ, a4Hz: a4Hz, volume: droneVolume)
    }

    public func toggleDrone() {
        droneEnabled.toggle()
        syncDrone()
        whisper(droneEnabled ? "Drone Mestre 3:2 ativo (\(currentRoot.label))" : "Drone silenciado")
    }

    public func toggleMic() {
        micListening.toggle()
        audio.setMicrophoneListening(micListening, a4Hz: a4Hz)
        whisper(micListening ? "Microfone Melograph ativo" : "Microfone pausado")
    }

    public func toggleTransport() {
        if transportRunning {
            stopTransport()
        } else {
            startTransport()
        }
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
        guard transportRunning else { return }
        transportTimer?.invalidate()
        scheduleTransportTimer()
    }

    private func scheduleTransportTimer() {
        // Eighth-note subdivision for Arabic Iqa' patterns
        let interval = max(0.08, 60.0 / Double(max(40, min(220, bpm))) / 2.0)
        transportTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.transportRunning else { return }
                let beatsCount = max(1, self.currentIqa.beats.count)
                self.currentIqaStep = (self.currentIqaStep + 1) % beatsCount
                self.triggerCurrentBeat()
            }
        }
    }

    private func triggerCurrentBeat() {
        let beats = currentIqa.beats
        guard !beats.isEmpty else { return }
        let kind = beats[currentIqaStep % beats.count]
        audio.triggerDrum(kind)
    }

    public func tapTempo() {
        let now = Date()
        if let last = tapTimes.last, now.timeIntervalSince(last) > 2.2 {
            tapTimes.removeAll()
        }
        tapTimes.append(now)
        if tapTimes.count > 6 { tapTimes.removeFirst() }
        guard tapTimes.count >= 2 else { return }
        var sum = 0.0
        for i in 1..<tapTimes.count {
            sum += tapTimes[i].timeIntervalSince(tapTimes[i - 1])
        }
        let avg = sum / Double(tapTimes.count - 1)
        if avg > 0.25 && avg < 1.6 {
            bpm = max(40, min(220, Int(round(60.0 / avg))))
            rescheduleTransportIfRunning()
        }
    }

    public func panicStopAll() {
        stopTransport()
        droneEnabled = false
        audio.panicStopAll()
        whisper("Áudio silenciado")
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
        whisper("Cena salva: \(finalName)")
    }

    public func applyScene(_ scene: StudyScene) {
        maqamId = scene.maqamId
        rootQ = scene.rootQ
        bpm = scene.bpm
        a4Hz = scene.a4Hz
        iqaId = scene.iqaId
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

    // MARK: - Native macOS .sayrpack Open / Save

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
                themeId: paletteId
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
        if panel.runModal() == .OK, let url = panel.url,
           let data = try? Data(contentsOf: url),
           let doc = try? JSONDecoder().decode(SayrPackDocument.self, from: data) {
            if MicrotonalTheory.maqamat.contains(where: { $0.id == doc.entityId }) {
                maqamId = doc.entityId
            }
            rootQ = max(0, min(22, doc.rootQ))
            bpm = max(40, min(220, doc.bpm))
            a4Hz = max(415, min(446, doc.a4Hz))
            if let iqa = doc.iqaId, MicrotonalTheory.iqaPatterns.contains(where: { $0.id == iqa }) {
                iqaId = iqa
            }
            if let th = doc.themeId, SayrPalette.all.contains(where: { $0.id == th }) {
                paletteId = th
            }
            syncDrone()
            rescheduleTransportIfRunning()
            whisper("Carregado: \(url.lastPathComponent)")
        }
    }
}
