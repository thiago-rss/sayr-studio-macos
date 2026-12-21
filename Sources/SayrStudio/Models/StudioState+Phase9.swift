import AppKit
import Foundation
import SwiftUI

// MARK: - Fase 9A, 9C & 9D: StudioState Actions

extension StudioState {

    // MARK: - Fase 9C: Micro-Realismo & Mic/Preamp + Fase 9A: Monitoramento Ao Vivo

    public func syncMicroRealismAndPreamp() {
        audio.setMicroRealism(
            amount: microRealism.amount,
            fretNoise: microRealism.fretNoise,
            keyRelease: microRealism.keyRelease,
            breathNoise: microRealism.breathNoise
        )
        audio.setMicPreamp(
            profileId: micPreamp.profile.rawValue,
            drive: micPreamp.drive,
            color: micPreamp.color
        )
    }

    public func syncLiveMicMonitoring() {
        if liveMonitor.enabled && !micListening {
            toggleMic()
        }
        audio.setLiveMicMonitoring(
            enabled: liveMonitor.enabled,
            inputGain: liveMonitor.inputGain,
            wetMix: liveMonitor.wetMix,
            feedbackGuard: liveMonitor.feedbackGuard
        )
        whisper(liveMonitor.enabled ? "Monitor Ao Vivo com FX ativo (use fones)" : "Monitor Ao Vivo desativado")
    }

    // MARK: - Fase 9D-1: Audio Looper Real Sincronizado ao Iqa'

    public func refreshAudioLooperUI() {
        let snap = audio.audioLooperEngine.statusSnapshot()
        audioLooperState = snap.state
        audioLooperProgress = snap.progress
        audioLooperHasAudio = snap.hasAudio
        audioLooperBars = audio.audioLooperEngine.waveformBars(count: 48).map { Float($0) }
    }

    public func audioLooperStartRec() {
        if !micListening {
            toggleMic()
        }
        audio.audioLooperEngine.configureCycleSync(
            bpm: Double(bpm),
            beatsPerCycle: max(2, activeIqaBeats.count),
            cycles: audioLooperCycles,
            sampleRate: 48000.0
        )
        audio.audioLooperEngine.setPlaybackGain(audioLooperGain)
        audio.audioLooperEngine.startRecording()
        refreshAudioLooperUI()
        whisper("Audio Looper gravando (\(audioLooperCycles) ciclos de \(currentIqa.name))")
    }

    public func audioLooperOverdub() {
        if !micListening {
            toggleMic()
        }
        audio.audioLooperEngine.setPlaybackGain(audioLooperGain)
        audio.audioLooperEngine.startOverdub()
        refreshAudioLooperUI()
        whisper("Audio Looper em modo Overdub")
    }

    public func audioLooperTogglePlay() {
        audio.audioLooperEngine.setPlaybackGain(audioLooperGain)
        audio.audioLooperEngine.togglePlay()
        refreshAudioLooperUI()
    }

    public func audioLooperStop() {
        audio.audioLooperEngine.stop()
        refreshAudioLooperUI()
    }

    public func audioLooperClear() {
        audio.audioLooperEngine.clear()
        refreshAudioLooperUI()
        whisper("Audio Looper limpo")
    }

    public func exportAudioLooperWav24Panel() {
        guard let wav = audio.audioLooperEngine.exportWav24Data() else {
            whisper("Grave um loop de áudio antes de exportar")
            return
        }
        let panel = NSSavePanel()
        panel.title = "Exportar Audio Looper (WAV 24-bit Estéreo)"
        panel.nameFieldStringValue = "sayr-audio-loop-\(currentIqa.id)-\(bpm)bpm.wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            writeFileWithFeedback(wav, to: url, successMessage: "Audio Looper WAV 24-bit salvo: \(url.lastPathComponent)")
        }
    }

    // MARK: - Fase 9D-2: MIDI Learn Universal

    public func armMidiLearn(target: MidiLearnTarget?) {
        midiLearnStore.armLearn(for: target)
        midiLearnArmedTarget = target
        if let t = target {
            whisper("MIDI Learn armado para '\(t.rawValue)' — mova um knob ou pedal MIDI")
        } else {
            whisper("MIDI Learn cancelado")
        }
    }

    public func removeMidiLearnMapping(target: MidiLearnTarget) {
        midiLearnStore.remove(target: target)
        midiLearnMappings = midiLearnStore.mappings
        whisper("Mapeamento MIDI removido: \(target.rawValue)")
    }

    public func clearAllMidiLearnMappings() {
        midiLearnStore.clearAll()
        midiLearnMappings = midiLearnStore.mappings
        midiLearnArmedTarget = nil
        whisper("Todos os mapeamentos MIDI Learn removidos")
    }

    public func handleIncomingMidiCC(channel: Int, cc: Int, value: Int) {
        let events = midiLearnStore.handleIncomingCC(cc: cc, value: value, channel: channel)
        guard !events.isEmpty else { return }

        if events.contains(where: { $0.learned }) {
            midiLearnMappings = midiLearnStore.mappings
            midiLearnArmedTarget = nil
            if let first = events.first {
                whisper("MIDI CC \(cc) vinculado a '\(first.target.rawValue)'")
            }
            return
        }

        for ev in events {
            switch ev.target {
            case .droneToggle:
                if value >= 64 { toggleDrone() }
            case .iqaPlayToggle:
                if value >= 64 { toggleTransport() }
            case .morphAlpha:
                temperamentMorph.alpha = ev.normalized
            case .retroactiveCapture:
                if value >= 64 { captureRetroactiveLastMinute(seconds: 60.0) }
            case .harmonizerMix:
                fxPhase8.harmonizerMix = ev.normalized
                syncFXRack()
            case .tapeEchoMix:
                fxPhase8.tapeEchoMix = ev.normalized
                syncFXRack()
            case .stageLock:
                if value >= 64 { liveStageLocked.toggle() }
            case .liveMicMonitor:
                if value >= 64 {
                    liveMonitor.enabled.toggle()
                    syncLiveMicMonitoring()
                }
            case .microRealism:
                microRealism.amount = ev.normalized
                syncMicroRealismAndPreamp()
            case .looperRecord:
                if value >= 64 {
                    if audioLooperState == .recording {
                        audioLooperTogglePlay()
                    } else {
                        audioLooperStartRec()
                    }
                }
            }
        }
    }

    // MARK: - Fase 9D-3: Partitura & Tablatura Microtonal 24-TET ao Vivo

    public func liveMicrotonalScoreNotes() -> [MicrotonalScoreNote] {
        let baseQ = 96 + rootQ
        let qList: [Double]
        let durations: [Double]
        if !motifSteps.isEmpty {
            qList = motifSteps.prefix(16).map { Double(baseQ + $0.offsetQ) }
            durations = motifSteps.prefix(16).map { $0.beats }
        } else {
            let steps = activeEntity.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21, 24] : activeEntity.steps24 + [24]
            qList = steps.map { Double(baseQ + $0) }
            durations = Array(repeating: 1.0, count: qList.count)
        }
        return MicrotonalScoreEngine.buildNotes(
            quarterTones: qList,
            stringRoots24: MicrotonalScoreEngine.defaultOudTuning24,
            durations: durations
        )
    }

    // MARK: - Fase 9D-4: Preset Vault Unificado (.sayrpreset)

    public func filteredPresetVaultItems() -> [SayrUnifiedPreset] {
        presetVaultStore.filtered(query: presetVaultQuery, tag: presetVaultSelectedTag)
    }

    public func applyUnifiedPreset(_ preset: SayrUnifiedPreset) {
        if let tm = AcousticTimbre(rawValue: preset.timbreRawValue) {
            acousticTimbre = tm
        }
        if allMaqamat.contains(where: { $0.id == preset.maqamId }) {
            maqamId = preset.maqamId
        }
        rootQ = max(0, min(22, preset.rootPitchClass * 2))
        fxRack = preset.fxRack
        fxPhase8 = preset.fxPhase8
        microRealism = preset.microRealism
        micPreamp = preset.micPreamp
        syncAcousticModel()
        syncFXRack()
        syncDrone()
        whisper("Preset aplicado: \(preset.name)")
    }

    public func saveCurrentToUnifiedPresetVault() {
        let clean = presetVaultNewName.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = clean.isEmpty ? "\(acousticTimbre.name) · \(currentMaqam.name)" : clean
        let preset = SayrUnifiedPreset(
            name: title,
            category: "Usuário",
            tags: [acousticTimbre.name, currentMaqam.name, micPreamp.profile.label],
            timbreRawValue: acousticTimbre.rawValue,
            maqamId: maqamId,
            rootPitchClass: rootQ / 2,
            tuningSchoolRaw: temperament.name,
            fxRack: fxRack,
            fxPhase8: fxPhase8,
            microRealism: microRealism,
            micPreamp: micPreamp
        )
        presetVaultStore.savePreset(preset)
        presetVaultItems = presetVaultStore.presets
        presetVaultNewName = ""
        whisper("Preset salvo no Vault: \(title)")
    }

    public func deleteUnifiedPreset(id: String) {
        presetVaultStore.deletePreset(id: id)
        presetVaultItems = presetVaultStore.presets
        whisper("Preset removido do Vault")
    }

    public func exportUnifiedPresetPanel(_ preset: SayrUnifiedPreset) {
        guard let data = presetVaultStore.exportPresetJSON(preset) else { return }
        let slug = Self.safeFilenameSlug(preset.name, fallback: "preset")
        let panel = NSSavePanel()
        panel.title = "Exportar Preset Unificado (.sayrpreset)"
        panel.nameFieldStringValue = "sayr-\(slug).sayrpreset"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            writeFileWithFeedback(data, to: url, successMessage: "Preset .sayrpreset exportado: \(url.lastPathComponent)")
        }
    }

    public func importUnifiedPresetPanel() {
        let panel = NSOpenPanel()
        panel.title = "Importar Preset Unificado (.sayrpreset)"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url,
           let data = Self.readBoundedData(from: url, maxBytes: 2 * 1024 * 1024),
           let imported = presetVaultStore.importPresetJSON(data) {
            presetVaultItems = presetVaultStore.presets
            applyUnifiedPreset(imported)
        }
    }
}
