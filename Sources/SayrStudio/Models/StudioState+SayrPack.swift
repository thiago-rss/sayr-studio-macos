import AppKit
import CoreAudio
import Foundation
import SwiftUI

// MARK: - StudioState Scenes, .sayrpack Universal Bridge, Scala & Distribution Diagnostics

extension StudioState {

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
        if let iqa = doc.iqaId {
            let normalizedIqa = SayrPackCodec.normalizeIqaId(iqa)
            if MicrotonalTheory.iqaPatterns.contains(where: { $0.id == normalizedIqa }) {
                selectIqa(normalizedIqa)
            }
        }
        if let th = doc.themeId {
            let target = SayrPalette.find(th)
            paletteId = target.id
            architecture = target.defaultArch
            syncSystemAppearance()
        }
        if let archId = doc.architectureId, let arch = SayrArchitecture(rawValue: archId) {
            architecture = arch
        }
        if let tempId = doc.temperamentId,
           let t = TemperamentProfile(rawValue: SayrPackCodec.normalizeTemperamentId(tempId)) {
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
        publishActiveMaqamToMTSESP(labelOverride: label)
        whisper("Pacote \(doc.schema) carregado + MTS-ESP: \(label)")
    }

    /// Publica a tabela microtonal de 128 notas do Maqam ativo no MTS-ESP Master + SharedVault (para os 8 AUv3s e DAW).
    public func publishActiveMaqamToMTSESP(labelOverride: String? = nil) {
        let rootPC = ((rootQ / 2) % 12 + 12) % 12
        let scaleName = labelOverride ?? "\(currentMaqam.name) \(currentRoot.label)"
        _ = mtsEspMaster.publishMaqam(
            name: scaleName,
            rootPitchClass: rootPC,
            maqamSteps24: currentMaqam.steps24,
            a4Hz: a4Hz
        )
        if mtsEspMaster.isMasterRegistered {
            let clients = mtsEspMaster.connectedClientsCount()
            lastMTSESPStatus = "MTS-ESP Master · \(currentMaqam.name) (\(clients) clientes)"
        } else {
            lastMTSESPStatus = "MTS-ESP Vault · \(currentMaqam.name) (\(currentRoot.label))"
        }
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

    public func applySayrPackBundle(_ bundle: SayrPackBundle, label: String) {
        let doc = bundle.project
        if allMaqamat.contains(where: { $0.id == doc.maqamId }) { maqamId = doc.maqamId }
        entityMode = .maqam
        rootQ = max(0, min(22, doc.rootQuarterTone))
        a4Hz = max(415, min(446, doc.a4Hz))
        let normalizedTemp = SayrPackCodec.normalizeTemperamentId(doc.temperament)
        if let t = TemperamentProfile(rawValue: normalizedTemp) { temperament = t }
        if let tm = AcousticTimbre(rawValue: doc.timbre) { acousticTimbre = tm }
        customEdoDivisions = doc.customEDO
        if !doc.customCentsTable.isEmpty {
            customCentsTable = doc.customCentsTable
            useCustomCentsMode = true
        } else {
            useCustomCentsMode = false
        }
        let normalizedIqa = SayrPackCodec.normalizeIqaId(doc.iqaId)
        if MicrotonalTheory.iqaPatterns.contains(where: { $0.id == normalizedIqa }) { selectIqa(normalizedIqa) }
        bpm = max(40, min(220, doc.bpm))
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
        if !doc.looperTracks.isEmpty { looper.tracks = doc.looperTracks }
        iqaArranger = doc.arranger
        if let sl = bundle.setlist { setlistStore = sl }
        if !bundle.customTunings.isEmpty { customTunings = bundle.customTunings }
        if let assign = bundle.assignments.first { activeAssignment = assign }
        if let cbRaw = bundle.colorblindModeRaw, let cb = SayrColorblindMode(rawValue: cbRaw) { colorblindMode = cb }
        if let langRaw = bundle.languageRaw, let lang = SayrLanguage(rawValue: langRaw) { appLanguage = lang }
        activeTrailPack = bundle.trail
        activeTrailStepIndex = 0
        syncAcousticModel()
        syncFXRack()
        syncDrone()
        rescheduleTransportIfRunning()
        publishActiveMaqamToMTSESP(labelOverride: bundle.title)
        persistPrefs()
        persistParitySuitePrefs()
        whisper("Trilha .sayrpack/v3 (\(bundle.originPlatform)) aplicada + MTS-ESP: \(label)")
    }

    public func applyCommunityPack(_ preset: SayrCommunityPackPreset, stepIndex: Int = 0, openStudio: Bool = true) {
        applySayrPackBundle(preset.toBundle(), label: preset.title)
        applyTrailStep(index: stepIndex, openStudio: openStudio)
    }

    public func applyTrailStep(index: Int, openStudio: Bool = true) {
        guard let trail = activeTrailPack, !trail.steps.isEmpty else { return }
        let clamped = max(0, min(trail.steps.count - 1, index))
        let step = trail.steps[clamped]
        activeTrailStepIndex = clamped

        if let eid = step.entityId, allMaqamat.contains(where: { $0.id == eid }) {
            entityMode = .maqam
            maqamId = eid
        }
        if let rq = step.rootQ {
            rootQ = max(0, min(22, rq))
        }
        if let b = step.bpm {
            bpm = max(40, min(220, b))
        }
        if let tempRaw = step.temperamentId,
           let t = TemperamentProfile(rawValue: SayrPackCodec.normalizeTemperamentId(tempRaw)) {
            temperament = t
        }
        if let rid = step.rhythmId {
            let normIqa = SayrPackCodec.normalizeIqaId(rid)
            if MicrotonalTheory.iqaPatterns.contains(where: { $0.id == normIqa }) {
                selectIqa(normIqa)
            }
        }
        if openStudio, let targetPortal = PortalKind(rawValue: step.studio.lowercased()) {
            activePortal = targetPortal
            let nextIdx = (clamped + 1) % trail.steps.count
            if trail.steps.count > 1,
               let companion = PortalKind(rawValue: trail.steps[nextIdx].studio.lowercased()),
               companion != targetPortal {
                mirrorPortal = companion
                mirrorOpen = true
            } else {
                mirrorOpen = false
            }
            inSanctuary = false
            coerceTimbreForActivePortal(silent: true)
        }
        syncAcousticModel()
        syncDrone()
        rescheduleTransportIfRunning()
        publishActiveMaqamToMTSESP(labelOverride: "\(currentMaqam.name) · \(step.title)")
        whisper("Etapa \(clamped + 1)/\(trail.steps.count): \(step.title)")
    }

    public func advanceTrailStep() {
        guard let trail = activeTrailPack, !trail.steps.isEmpty else { return }
        let next = (activeTrailStepIndex + 1) % trail.steps.count
        applyTrailStep(index: next, openStudio: true)
    }

    public func previousTrailStep() {
        guard let trail = activeTrailPack, !trail.steps.isEmpty else { return }
        let prev = max(0, activeTrailStepIndex - 1)
        applyTrailStep(index: prev, openStudio: true)
    }

    public func dismissActiveTrail() {
        activeTrailPack = nil
        activeTrailStepIndex = 0
        whisper("Trilha .sayrpack/v3 encerrada")
    }

    public func openSayrPackPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            let ext = url.pathExtension.lowercased()
            if ext == "scl",
               let raw = StudioState.readBoundedString(from: url, maxBytes: 512 * 1024) {
                applyImportedScala(raw: raw, filename: url.deletingPathExtension().lastPathComponent)
                return
            }
            if ext == "kbm",
               let raw = StudioState.readBoundedString(from: url, maxBytes: 512 * 1024),
               let parsed = ScalaCodec.parseKbm(raw) {
                kbmMapping = parsed
                a4Hz = max(415, min(446, parsed.referenceFrequencyHz))
                syncDrone()
                whisper("Mapeamento .kbm carregado")
                return
            }
            guard let data = StudioState.readBoundedData(from: url, maxBytes: SayrPackCodec.maxBundleBytes) else {
                whisper("Arquivo excede o limite seguro (10 MB) ou não pôde ser lido")
                return
            }
            if let nativeBundle = try? SayrPackCodec.decode(data) {
                applySayrPackBundle(nativeBundle, label: url.lastPathComponent)
                return
            }
            if let doc = try? JSONDecoder().decode(SayrPackDocument.self, from: data) {
                applySayrPackDocument(doc, label: url.lastPathComponent)
                return
            }
            do {
                let universalBundle = try SayrPackCodec.decodeUniversal(data)
                applySayrPackBundle(universalBundle, label: url.lastPathComponent)
            } catch {
                whisper("Falha ao abrir .sayrpack: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Frente 6: Distribution & Cross-Platform Parity Diagnostics

    public var appVersionString: String {
        SayrDistributionDiagnostics.collect().appVersion
    }

    public func collectDistributionDiagnostics() -> SayrDistributionDiagnostics {
        SayrDistributionDiagnostics.collect()
    }

    public func copyDiagnosticsJSONToClipboard() {
        guard let json = collectDistributionDiagnostics().exportJSON() else {
            whisper("Falha ao gerar JSON de diagnóstico")
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(json, forType: .string)
        whisper("Diagnóstico JSON copiado para a Área de Transferência")
    }

    public func exportDiagnosticsJSONPanel() {
        let diag = collectDistributionDiagnostics()
        guard let json = diag.exportJSON() else {
            whisper("Falha ao gerar JSON de diagnóstico")
            return
        }
        let panel = NSSavePanel()
        panel.title = "Exportar Diagnóstico de Distribuição Sayr Studio"
        panel.nameFieldStringValue = "sayr-studio-\(diag.appVersion)-diagnostics.json"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try json.write(to: url, atomically: true, encoding: .utf8)
                whisper("Diagnóstico exportado: \(url.lastPathComponent)")
            } catch {
                whisper("Erro ao salvar diagnóstico: \(error.localizedDescription)")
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

    internal func applyImportedScala(raw: String, filename: String) {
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

}
