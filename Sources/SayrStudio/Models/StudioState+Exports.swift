import AppKit
import CoreAudio
import Foundation
import SwiftUI

// MARK: - StudioState Audio, MIDI, MusicXML, PDF & PNG Exports

extension StudioState {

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
        let baseQ = playbackBaseOctaveQ() + rootQ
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
            fxPhase8: fxPhase8,
            microRealism: microRealism,
            micPreamp: micPreamp,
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
        let baseQ = playbackBaseOctaveQ(rootQ: etude.rootQ) + etude.rootQ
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

    public func exportDrumLabMidiPanel() {
        let tracksSnap = drumLab.tracks
        let presetSlug = Self.safeFilenameSlug(drumLab.activePresetId, fallback: "kit")
        let data = DrumLabExporter.exportMIDI(
            tracks: tracksSnap,
            bpm: bpm,
            swingAmount: iqaSwingAmount,
            cycles: 4,
            title: "Sayr DrumLab - \(presetSlug)"
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-drumlab-\(presetSlug)-\(bpm)bpm.mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try data.write(to: url, options: .atomic)
                whisper("DrumLab MIDI Multi-Pista (SMF-1) salvo: \(url.lastPathComponent)")
            } catch {
                whisper("Erro ao salvar MIDI do DrumLab: \(error.localizedDescription)")
            }
        }
    }

    public func exportDrumLabStemsWav24Panel() {
        let panel = NSOpenPanel()
        panel.title = "Escolher Pasta para Master + Stems 24-bit do DrumLab"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Exportar Stems 24-bit"
        guard panel.runModal() == .OK, let dirURL = panel.url else { return }

        let tracksSnap = drumLab.tracks
        let bpmSnap = bpm
        let swingSnap = iqaSwingAmount
        let gainSnap = drumLabGain
        let presetSlug = Self.safeFilenameSlug(drumLab.activePresetId, fallback: "drumlab")
        whisper("Renderizando Master + Stems 24-bit WAV do DrumLab (\(tracksSnap.count) pistas)...")

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let files = DrumLabExporter.renderWavMasterAndStems24Bit(
                tracks: tracksSnap,
                bpm: bpmSnap,
                swingAmount: swingSnap,
                cycles: 4,
                masterGain: gainSnap,
                sampleRate: 48000
            )
            var written = 0
            for (name, data) in files {
                let fileURL = dirURL.appendingPathComponent("sayr-drumlab-\(presetSlug)-\(name)")
                if (try? data.write(to: fileURL, options: .atomic)) != nil { written += 1 }
            }
            DispatchQueue.main.async {
                if written > 0 {
                    self?.whisper("\(written) arquivos 24-bit WAV (Master + Stems) do DrumLab salvos em \(dirURL.lastPathComponent)/")
                } else {
                    self?.whisper("Nenhuma pista ativa com passos programados no DrumLab para exportar")
                }
            }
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
        let baseQ = playbackBaseOctaveQ() + rootQ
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
            let absQ = playbackBaseOctaveQ() + rootQ + relQ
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

}
