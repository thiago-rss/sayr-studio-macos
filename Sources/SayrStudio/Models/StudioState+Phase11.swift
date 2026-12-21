import AppKit
import Foundation
import UniformTypeIdentifiers

extension StudioState {

    // MARK: - Phase 11A: Expressive Articulation & True Stereo 4ch Convolution

    public func syncExpressiveArticulation() {
        audio.setExpressiveArticulation(
            legatoMode: expressiveArticulation.legatoMode,
            zahfaGlideMs: expressiveArticulation.zahfaGlideMs,
            rashTremoloRateHz: expressiveArticulation.rashTremoloRateHz,
            rashTremoloDepth: expressiveArticulation.rashTremoloDepth
        )
    }

    public func loadTrueStereoIRPreset(_ presetIndex: Int) {
        let presetNames = ["Damasco Cedar Hall 4ch", "Istambul Marble Dome 4ch", "Cairo Intimate Salon 4ch"]
        let name = presetNames[max(0, min(presetNames.count - 1, presetIndex))]
        let taps = audio.loadTrueStereoPreset(presetIndex)
        expressiveArticulation.trueStereoIRName = name
        expressiveArticulation.trueStereoIRTaps = taps
        expressiveArticulation.trueStereoIRChannels = 4
        customIRName = name
        customIRTaps = taps
        whisper("IR True Stereo 4ch carregada: \(name) (\(taps) taps)")
    }

    public func loadTrueStereoIRFile(url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard let result = audio.loadTrueStereoImpulseResponse(from: url) else {
            whisper("Falha ao carregar IR: \(url.lastPathComponent)")
            return
        }
        let name = url.deletingPathExtension().lastPathComponent
        expressiveArticulation.trueStereoIRName = name
        expressiveArticulation.trueStereoIRTaps = result.taps
        expressiveArticulation.trueStereoIRChannels = result.channels
        customIRName = name
        customIRTaps = result.taps
        whisper("IR \(result.channels)ch carregada: \(name) (\(result.taps) taps)")
    }

    public func importTrueStereoIRPanel() {
        let panel = NSOpenPanel()
        panel.title = "Importar Impulse Response True Stereo (.wav / .aiff / .caf)"
        panel.allowedContentTypes = [.wav, .aiff, .audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            loadTrueStereoIRFile(url: url)
        }
    }

    // MARK: - Phase 11B-1: Arranger Timeline

    public func applyArrangerTemplate(_ template: SayrArrangerTemplate) {
        arrangerTimeline.title = template.rawValue
        arrangerTimeline.sections = SayrArrangerTimelineState.templateSections(template)
        arrangerTimeline.activeSectionIndex = 0
        whisper("Template de arranjo aplicado: \(template.rawValue)")
    }

    public func addArrangerSection(kind: SayrArrangerSectionKind = .khana) {
        let idx = arrangerTimeline.sections.count + 1
        let sec = SayrArrangerSection(
            name: "\(kind.rawValue) \(idx)",
            kind: kind,
            maqamId: maqamId,
            iqaId: iqaId,
            cycles: 4,
            beatsPerCycle: max(4, activeIqaBeats.count),
            enableLooper: true,
            enableDrumLab: true,
            enableTakht: true
        )
        arrangerTimeline.sections.append(sec)
        whisper("Seção adicionada ao arranjo: \(sec.name)")
    }

    public func removeArrangerSection(id: String) {
        guard arrangerTimeline.sections.count > 1 else {
            whisper("O arranjo precisa de pelo menos uma seção")
            return
        }
        arrangerTimeline.sections.removeAll { $0.id == id }
        if arrangerTimeline.activeSectionIndex >= arrangerTimeline.sections.count {
            arrangerTimeline.activeSectionIndex = max(0, arrangerTimeline.sections.count - 1)
        }
    }

    public func activateArrangerSection(at index: Int, triggerSceneRecall: Bool = false) {
        guard arrangerTimeline.sections.indices.contains(index) else { return }
        arrangerTimeline.activeSectionIndex = index
        arrangerSectionCycleCounter = 0
        let sec = arrangerTimeline.sections[index]
        maqamId = sec.maqamId
        iqaId = sec.iqaId
        if let pattern = MicrotonalTheory.iqaPatterns.first(where: { $0.id == sec.iqaId }) {
            activeIqaBeats = iqaOrnamented ? ornamentedBeats(from: pattern.beats) : pattern.beats
        }
        syncDrone()
        syncSympatheticScale()
        if triggerSceneRecall, let matchedScene = sceneSnapshotForSection(sec) {
            recallSceneSnapshot(matchedScene)
        }
        whisper("Seção ativa: \(sec.name) (\(sec.maqamId) · \(sec.iqaId))")
    }

    public func toggleArrangerPlayback() {
        if arrangerTimeline.isPlaying {
            stopArrangerPlayback()
        } else {
            guard !arrangerTimeline.sections.isEmpty else { return }
            arrangerTimeline.isPlaying = true
            arrangerSectionCycleCounter = 0
            activateArrangerSection(at: min(arrangerTimeline.activeSectionIndex, arrangerTimeline.sections.count - 1), triggerSceneRecall: true)
            if !transportRunning {
                startTransport()
            }
            whisper("Arranjador ao vivo iniciado: \(arrangerTimeline.title)")
        }
    }

    public func stopArrangerPlayback() {
        arrangerTimeline.isPlaying = false
        arrangerSectionCycleCounter = 0
        if transportRunning {
            stopTransport()
        }
        whisper("Arranjador pausado")
    }

    /// Trilha A2: Avança automaticamente as seções do Arranjador Timeline na fronteira de cada ciclo do Iqa'.
    public func advanceArrangerTimelineOnCycleBoundary() {
        guard arrangerTimeline.isPlaying, !arrangerTimeline.sections.isEmpty else { return }
        let idx = max(0, min(arrangerTimeline.sections.count - 1, arrangerTimeline.activeSectionIndex))
        let currentSec = arrangerTimeline.sections[idx]
        arrangerSectionCycleCounter += 1
        if arrangerSectionCycleCounter >= max(1, currentSec.cycles) {
            arrangerSectionCycleCounter = 0
            let nextIdx = (idx + 1) % arrangerTimeline.sections.count
            activateArrangerSection(at: nextIdx, triggerSceneRecall: true)
        }
    }

    private func sceneSnapshotForSection(_ section: SayrArrangerSection) -> SayrSceneMixSnapshot? {
        let lowerName = section.name.lowercased()
        if let exact = sceneMixSnapshots.first(where: { lowerName.contains($0.name.lowercased()) || $0.name.lowercased().contains(lowerName) }) {
            return exact
        }
        switch section.kind {
        case .taqsim, .coda:
            return sceneMixSnapshots.first(where: { $0.id == "scene_intimate_solo" })
        case .samai, .khana, .taslim:
            return sceneMixSnapshots.first(where: { $0.id == "scene_concert_takht" })
        case .bridge:
            return sceneMixSnapshots.first(where: { $0.id == "scene_ambient_shimmer" })
        }
    }

    // MARK: - Phase 11B-2: Click-Free Scene Mix Snapshots

    public func saveCurrentAsSceneSnapshot(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = trimmed.isEmpty ? "Cena \(sceneMixSnapshots.count + 1)" : trimmed
        let snap = SayrSceneMixSnapshot(
            name: title,
            category: "Usuário",
            instrumentGain: instrumentGain,
            percussionGain: percussionGain,
            droneGain: droneVolume,
            roomAmbience: roomAmbience,
            irMix: irMix,
            stageAzimuth: fxPhase8.stageAzimuth,
            stageDistance: fxPhase8.stageDistance,
            crossfadeMs: 200.0,
            fxRack: fxRack,
            fxPhase8: fxPhase8,
            microRealism: microRealism,
            micPreamp: micPreamp,
            articulation: expressiveArticulation
        )
        sceneMixSnapshots.append(snap)
        activeSceneSnapshotId = snap.id
        whisper("Cena salva: \(title)")
    }

    public func recallSceneSnapshot(_ target: SayrSceneMixSnapshot) {
        sceneCrossfadeTask?.cancel()
        activeSceneSnapshotId = target.id

        let startInst = instrumentGain
        let startPerc = percussionGain
        let startDrone = droneVolume
        let startRoom = roomAmbience
        let startIR = irMix
        let startAz = fxPhase8.stageAzimuth
        let startDist = fxPhase8.stageDistance

        let steps = 12
        let totalNs = UInt64(max(20.0, min(1200.0, target.crossfadeMs)) * 1_000_000.0)
        let stepNs = totalNs / UInt64(steps)

        sceneCrossfadeTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for i in 1...steps {
                if Task.isCancelled { return }
                let t = Double(i) / Double(steps)
                self.instrumentGain = SayrSceneMixSnapshot.lerp(startInst, target.instrumentGain, t: t)
                self.percussionGain = SayrSceneMixSnapshot.lerp(startPerc, target.percussionGain, t: t)
                self.droneVolume = SayrSceneMixSnapshot.lerp(startDrone, target.droneGain, t: t)
                self.roomAmbience = SayrSceneMixSnapshot.lerp(startRoom, target.roomAmbience, t: t)
                self.irMix = SayrSceneMixSnapshot.lerp(startIR, target.irMix, t: t)
                self.fxPhase8.stageAzimuth = SayrSceneMixSnapshot.lerp(startAz, target.stageAzimuth, t: t)
                self.fxPhase8.stageDistance = SayrSceneMixSnapshot.lerp(startDist, target.stageDistance, t: t)
                self.syncMixerAndEQ()
                self.syncAcousticModel()
                if i < steps {
                    try? await Task.sleep(nanoseconds: stepNs)
                }
            }
            self.fxRack = target.fxRack
            self.fxPhase8 = target.fxPhase8
            self.microRealism = target.microRealism
            self.micPreamp = target.micPreamp
            self.expressiveArticulation.legatoMode = target.articulation.legatoMode
            self.expressiveArticulation.zahfaGlideMs = target.articulation.zahfaGlideMs
            self.expressiveArticulation.rashTremoloRateHz = target.articulation.rashTremoloRateHz
            self.expressiveArticulation.rashTremoloDepth = target.articulation.rashTremoloDepth
            self.syncMicroRealismAndPreamp()
            self.syncExpressiveArticulation()
            self.whisper("Cena aplicada sem clique: \(target.name)")
        }
    }

    // MARK: - Phase 11B-3: Simultaneous Studio Bundle Export

    public func exportStudioBundlePanel() {
        let panel = NSOpenPanel()
        panel.title = "Escolher pasta de destino para Bundle de Estúdio (Stems 24-bit + MIDI + MusicXML)"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Exportar Bundle"
        guard panel.runModal() == .OK, let baseDir = panel.url else { return }

        let safeFolderName = SayrDAWDragExportHelper.sanitizeFilename(arrangerTimeline.title, ext: "bundle")
            .replacingOccurrences(of: ".bundle", with: "-Bundle")
        let destFolder = baseDir.appendingPathComponent(safeFolderName, isDirectory: true)
        do {
            let res = try SayrStudioBundleExporter.exportStudioBundle(
                to: destFolder,
                timeline: arrangerTimeline,
                bpm: bpm,
                rootQ: rootQ,
                a4Hz: a4Hz,
                timbreRawValue: Int(SayrAudioEngine.dspTimbreID(for: acousticTimbre))
            )
            let kb = max(1, res.totalBytes / 1024)
            whisper("Bundle exportado: \(res.filesWritten.count) arquivos (\(kb) KB) em \(destFolder.lastPathComponent)")
        } catch {
            whisper("Erro ao exportar bundle: \(error.localizedDescription)")
        }
    }

    // MARK: - Phase 11C-1: DAW Drag-and-Drop Materializers

    public func prepareDAWDragMIDIURL() -> URL? {
        SayrDAWDragExportHelper.materializeMIDIForDAWDrag(
            clipName: "\(arrangerTimeline.title)-\(maqamId)-\(bpm)bpm",
            sections: arrangerTimeline.sections,
            bpm: bpm,
            rootQ: rootQ
        )
    }

    public func prepareDAWDragWAVURL() -> URL? {
        if let loopWav = audio.audioLooperEngine.exportWav24Data() {
            return SayrDAWDragExportHelper.materializeWAVForDAWDrag(
                clipName: "sayr-looper-\(maqamId)-\(bpm)bpm",
                wavData: loopWav
            )
        }
        // Fallback: render a 4-second stereo preview of the active arrangement
        let tempDir = SayrDAWDragExportHelper.dragStagingDirectory
        let sampleRate = 48000.0
        let totalFrames = Int(4.0 * sampleRate)
        var left = [Float](repeating: 0, count: totalFrames)
        var right = [Float](repeating: 0, count: totalFrames)
        if let k = sayr_dsp_create(sampleRate) {
            defer { sayr_dsp_destroy(k) }
            sayr_dsp_set_acoustic_model(k, SayrAudioEngine.dspTimbreID(for: acousticTimbre), rishaPosition, roomAmbience, irMix)
            let maqam = MicrotonalTheory.maqamat.first(where: { $0.id == maqamId }) ?? MicrotonalTheory.maqamat[0]
            let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10] : maqam.steps24
            let beatFrames = max(4096, Int((60.0 / Double(max(40, bpm))) * sampleRate))
            var offset = 0
            var beat = 0
            while offset < totalFrames {
                let chunk = min(1024, totalFrames - offset)
                if offset >= beat * beatFrames {
                    let q = Double(96 + rootQ + steps[beat % steps.count])
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: q, a4Hz: a4Hz)
                    sayr_dsp_enqueue_pluck(k, hz, 0.85)
                    beat += 1
                }
                left.withUnsafeMutableBufferPointer { lBuf in
                    right.withUnsafeMutableBufferPointer { rBuf in
                        sayr_dsp_render(k, lBuf.baseAddress!.advanced(by: offset), rBuf.baseAddress!.advanced(by: offset), Int32(chunk))
                    }
                }
                offset += chunk
            }
        }
        let wav = SayrStudioBundleExporter.encodeStereo24BitWav(left: left, right: right, sampleRate: Int(sampleRate))
        let url = tempDir.appendingPathComponent(SayrDAWDragExportHelper.sanitizeFilename("sayr-clip-\(maqamId)-\(bpm)bpm", ext: "wav"))
        try? wav.write(to: url, options: .atomic)
        return url
    }

    // MARK: - Phase 11C-2: Shared App Group Vault Sync

    public func syncSharedAppGroupVault() {
        let status = SayrAppGroupVaultSync.syncPresetsToSharedVault(presetVaultItems)
        appGroupSyncStatus = status
        sharedScalaScales = SayrAppGroupVaultSync.loadSharedScalaScales()
        let modeLabel = status.isNativeAppGroup ? "App Group Nativo" : "SharedVault Local"
        whisper("Vault sincronizado (\(modeLabel)): \(status.syncedPresetCount) presets · \(status.syncedScalaCount) escalas .scl · \(status.syncedIRCount) IRs")
    }

    public func loadSharedVaultIRs() -> [SayrSharedIREntry] {
        SayrAppGroupVaultSync.loadSharedIRs()
    }

    public func applySharedVaultIR(_ entry: SayrSharedIREntry) {
        let url = URL(fileURLWithPath: entry.filePath)
        loadTrueStereoIRFile(url: url)
    }

    public func saveCurrentScaleToSharedVault() {
        let entity = activeEntity
        let steps = entity.steps24.filter { $0 > 0 && $0 <= 24 }
        var lines = [
            "! \(entity.shortName).scl",
            "Sayr Studio 24-TET (\(temperament.rawValue))",
            " \(steps.count)",
            "!"
        ]
        for s in steps {
            lines.append(String(format: " %.3f", Double(s) * 50.0))
        }
        let entry = SayrSharedScalaEntry(name: "\(entity.shortName)-\(temperament.rawValue)", sclText: lines.joined(separator: "\n") + "\n")
        sharedScalaScales = SayrAppGroupVaultSync.saveSharedScalaScale(entry)
        syncSharedAppGroupVault()
    }
}
