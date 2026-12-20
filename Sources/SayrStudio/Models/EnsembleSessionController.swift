import AppKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Sayr Ensemble Session Controller (Shared Persistent State in StudioState)

@MainActor
public final class EnsembleSessionController: ObservableObject {

    // MARK: - Arrangement Document State
    @Published public var selectedPresetId: String = "open_chamber"
    @Published public var chamberTitle: String = "Câmara Livre"
    @Published public var timeSignature: EnsembleTimeSignature = .fourFour
    @Published public var subdivision: EnsembleSubdivision = .quarter
    @Published public var barCount: Int = 8
    @Published public var bars: [TakhtBarIntiqal] = TakhtArrangementPreset.openChamberPreset().bars
    @Published public var tracks: [TakhtTrack] = []

    // MARK: - Transport, Loop Range & Play-Along Rehearsal (Tier 3 #9 & Tier 4 #14)
    @Published public var isPlaying: Bool = false
    @Published public var currentStep: Int = -1
    @Published public var lastStepTimestamp: TimeInterval = 0
    @Published public var selectedBarIndex: Int = 0
    @Published public var voiceHitTimestamps: [String: TimeInterval] = [:]

    @Published public var loopEnabled: Bool = false
    @Published public var loopStartBar: Int = 0
    @Published public var loopEndBar: Int = 7

    @Published public var playAlongEnabled: Bool = false
    @Published public var playAlongMutedTrackId: String? = nil
    @Published public var playAlongSpeed: EnsemblePlayAlongSpeed = .full
    @Published public var countInRemainingSteps: Int = 0

    // MARK: - Bidirectional Recording (Tier 1 #2 & Tier 3 #11)
    @Published public var armedTrackId: String? = nil
    @Published public var recordMode: EnsembleRecordMode = .step
    @Published public var stepRecordCursor: Int = 0

    // MARK: - Polyphony, Articulation & Humanization Brushes (Tier 2 #6, #7 & Tier 4 #16)
    @Published public var polyphonyBrushEnabled: Bool = false
    @Published public var activeArticulation: EnsembleArticulation = .normal
    @Published public var activeDurationSteps: Int = 1
    @Published public var activeVelocity: Double = 0.85
    @Published public var activeCentsOffset: Double = 0.0
    @Published public var globalHumanize: Double = 0.18

    // MARK: - Block Clipboard & Phrase Vault (Tier 3 #9 & Tier 4 #13)
    @Published public var clipboardBarNotes: [[EnsembleNoteEvent]]? = nil
    @Published public var clipboardSourceIsPercussion: Bool = false
    @Published public var phraseVault: [EnsemblePhraseItem] = EnsemblePhraseItem.curatedDefaults

    // MARK: - Undo / Redo Stack (Tier 1 #1)
    @Published public private(set) var canUndo: Bool = false
    @Published public private(set) var canRedo: Bool = false

    private struct Snapshot: Equatable {
        let title: String
        let presetId: String
        let meter: EnsembleTimeSignature
        let sub: EnsembleSubdivision
        let barCount: Int
        let bars: [TakhtBarIntiqal]
        let tracks: [TakhtTrack]
    }

    private var undoStack: [Snapshot] = []
    private var redoStack: [Snapshot] = []
    private let maxUndoDepth = 40
    private let autoSaveKey = "labs.sayraudio.studio.macos.ensemble.autosave.v1"
    private let vaultSaveKey = "labs.sayraudio.studio.macos.ensemble.vault.v1"

    public var hasSyncedInitialStudioScale: Bool = false
    private let clockQueue = DispatchQueue(label: "labs.sayraudio.ensemble.clock", qos: .userInteractive)
    nonisolated(unsafe) private var playbackTimer: DispatchSourceTimer? = nil

    public init() {
        loadPhraseVault()
        loadAutoSave()
    }

    deinit {
        playbackTimer?.cancel()
        playbackTimer = nil
    }

    // MARK: - Computed Metric Helpers

    public var stepsPerBar: Int {
        subdivision.stepsPerBar(for: timeSignature)
    }

    public var totalSteps: Int {
        max(4, barCount * stepsPerBar)
    }

    public var armedTrack: TakhtTrack? {
        guard let id = armedTrackId else { return nil }
        return tracks.first { $0.id == id }
    }

    public var activeStepRange: Range<Int> {
        let spb = stepsPerBar
        if loopEnabled {
            let startB = max(0, min(barCount - 1, loopStartBar))
            let endB = max(startB, min(barCount - 1, loopEndBar))
            return (startB * spb)..<min(totalSteps, (endB + 1) * spb)
        }
        return 0..<totalSteps
    }

    // MARK: - Undo / Redo & Auto-Save (Tier 1 #1)

    private func captureSnapshot() -> Snapshot {
        Snapshot(
            title: chamberTitle,
            presetId: selectedPresetId,
            meter: timeSignature,
            sub: subdivision,
            barCount: barCount,
            bars: bars,
            tracks: tracks
        )
    }

    public func pushUndoSnapshot() {
        let snap = captureSnapshot()
        if undoStack.last == snap { return }
        undoStack.append(snap)
        if undoStack.count > maxUndoDepth {
            undoStack.removeFirst(undoStack.count - maxUndoDepth)
        }
        redoStack.removeAll()
        canUndo = !undoStack.isEmpty
        canRedo = false
    }

    public func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(captureSnapshot())
        applySnapshot(prev)
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
        autoSave()
    }

    public func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(captureSnapshot())
        applySnapshot(next)
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
        autoSave()
    }

    private func applySnapshot(_ s: Snapshot) {
        chamberTitle = s.title
        selectedPresetId = s.presetId
        timeSignature = s.meter
        subdivision = s.sub
        barCount = s.barCount
        bars = s.bars
        tracks = s.tracks
        clampLoopAndSelection()
    }

    public func autoSave(bpm: Int = 96) {
        let doc = makeProjectDocument(bpm: bpm)
        if let data = try? JSONEncoder().encode(doc) {
            UserDefaults.standard.set(data, forKey: autoSaveKey)
        }
        savePhraseVault()
    }

    private func loadAutoSave() {
        guard let data = UserDefaults.standard.data(forKey: autoSaveKey),
              let doc = try? JSONDecoder().decode(EnsembleProjectDocument.self, from: data) else {
            return
        }
        applyProjectDocument(doc)
        hasSyncedInitialStudioScale = true
    }

    private func savePhraseVault() {
        if let data = try? JSONEncoder().encode(phraseVault) {
            UserDefaults.standard.set(data, forKey: vaultSaveKey)
        }
    }

    private func loadPhraseVault() {
        guard let data = UserDefaults.standard.data(forKey: vaultSaveKey),
              let saved = try? JSONDecoder().decode([EnsemblePhraseItem].self, from: data),
              !saved.isEmpty else {
            return
        }
        phraseVault = saved
    }

    public func makeProjectDocument(bpm: Int) -> EnsembleProjectDocument {
        EnsembleProjectDocument(
            title: chamberTitle,
            selectedPresetId: selectedPresetId,
            bpm: bpm,
            timeSignature: timeSignature,
            subdivision: subdivision,
            barCount: barCount,
            loopEnabled: loopEnabled,
            loopStartBar: loopStartBar,
            loopEndBar: loopEndBar,
            globalHumanize: globalHumanize,
            bars: bars,
            tracks: tracks,
            phraseVault: phraseVault
        )
    }

    public func applyProjectDocument(_ doc: EnsembleProjectDocument) {
        stop()
        chamberTitle = doc.title
        selectedPresetId = doc.selectedPresetId
        timeSignature = doc.timeSignature
        subdivision = doc.subdivision
        barCount = max(4, min(16, doc.barCount))
        bars = doc.bars
        tracks = doc.tracks
        loopEnabled = doc.loopEnabled
        loopStartBar = max(0, min(barCount - 1, doc.loopStartBar))
        loopEndBar = max(loopStartBar, min(barCount - 1, doc.loopEndBar))
        globalHumanize = max(0.0, min(1.0, doc.globalHumanize))
        if !doc.phraseVault.isEmpty {
            phraseVault = doc.phraseVault
        }
        ensureMetricConsistency()
        clampLoopAndSelection()
    }

    public func saveProjectPanel(state: StudioState) {
        let panel = NSSavePanel()
        let safeName = chamberTitle
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" }
        panel.nameFieldStringValue = "\(safeName.isEmpty ? "sayr-ensemble" : safeName).sayr"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            let doc = makeProjectDocument(bpm: state.bpm)
            let enc = JSONEncoder()
            enc.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? enc.encode(doc) {
                do {
                    try data.write(to: url, options: .atomic)
                    state.whisper("Projeto salvo: \(url.lastPathComponent)")
                } catch {
                    state.whisper("Erro ao salvar projeto: \(error.localizedDescription)")
                }
            }
        }
    }

    public func openProjectPanel(state: StudioState) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Abrir Projeto Sayr Ensemble (.sayr)"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                let doc = try JSONDecoder().decode(EnsembleProjectDocument.self, from: data)
                pushUndoSnapshot()
                applyProjectDocument(doc)
                state.bpm = max(48, min(180, doc.bpm))
                autoSave(bpm: state.bpm)
                state.whisper("Projeto aberto: \(doc.title)")
            } catch {
                state.whisper("Arquivo .sayr inválido ou corrompido")
            }
        }
    }

    public func importMusicXMLPanel(state: StudioState) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Importar Partitura MusicXML 24-TET (.musicxml / .xml)"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let xmlString = try String(contentsOf: url, encoding: .utf8)
                guard let doc = EnsembleExporter.importMusicXML(
                    xmlString,
                    defaultMaqamId: state.currentMaqam.id,
                    defaultRootQ: state.rootQ,
                    allMaqamat: state.allMaqamat
                ) else {
                    state.whisper("Não foi possível interpretar o arquivo MusicXML")
                    return
                }
                pushUndoSnapshot()
                applyProjectDocument(doc)
                state.bpm = max(48, min(180, doc.bpm))
                autoSave(bpm: state.bpm)
                state.whisper("MusicXML importado: \(doc.title) (\(doc.tracks.count) vozes)")
            } catch {
                state.whisper("Erro ao ler MusicXML: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Initial Sync & Preset Management

    public func syncOpenChamberScale(maqamId: String, maqamName: String, rootQ: Int, rootLabel: String) {
        guard !hasSyncedInitialStudioScale else { return }
        hasSyncedInitialStudioScale = true
        if selectedPresetId == "open_chamber" && tracks.isEmpty {
            let label = "\(maqamName) \(rootLabel)"
            bars = (0..<barCount).map {
                TakhtBarIntiqal(id: $0, maqamId: maqamId, rootQ: rootQ, label: label, section: $0 == 0 ? .a : .none)
            }
        }
    }

    public func loadOpenChamber(maqamId: String, maqamName: String, rootQ: Int, rootLabel: String, bpm: Int = 96) {
        pushUndoSnapshot()
        stop()
        let preset = TakhtArrangementPreset.openChamberPreset(
            maqamId: maqamId,
            maqamName: maqamName,
            rootQ: rootQ,
            rootLabel: rootLabel,
            bpm: bpm,
            barCount: 8
        )
        selectedPresetId = preset.id
        chamberTitle = preset.title
        timeSignature = preset.timeSignature
        subdivision = .quarter
        barCount = preset.bars.count
        bars = preset.bars
        tracks = []
        armedTrackId = nil
        playAlongMutedTrackId = nil
        selectedBarIndex = 0
        loopEnabled = false
        loopStartBar = 0
        loopEndBar = barCount - 1
        voiceHitTimestamps.removeAll()
        autoSave(bpm: bpm)
    }

    public func loadPreset(_ preset: TakhtArrangementPreset, autoPlayWith state: StudioState? = nil) {
        pushUndoSnapshot()
        stop()
        selectedPresetId = preset.id
        chamberTitle = preset.title
        timeSignature = preset.timeSignature
        subdivision = .quarter
        barCount = preset.bars.count
        bars = preset.bars
        tracks = preset.tracks
        armedTrackId = nil
        playAlongMutedTrackId = nil
        selectedBarIndex = 0
        loopEnabled = false
        loopStartBar = 0
        loopEndBar = max(0, barCount - 1)
        voiceHitTimestamps.removeAll()
        ensureMetricConsistency()
        autoSave(bpm: preset.bpm)
        if let state {
            state.bpm = preset.bpm
            playFromStart(state: state)
        }
    }

    // MARK: - Metric Engine Updates (Tier 1 #3)

    public func setMetric(
        timeSignature newMeter: EnsembleTimeSignature? = nil,
        subdivision newSub: EnsembleSubdivision? = nil,
        barCount newBarCount: Int? = nil,
        bpm: Int = 96
    ) {
        pushUndoSnapshot()
        let oldSpb = stepsPerBar
        let oldBars = barCount

        if let m = newMeter { timeSignature = m }
        if let s = newSub { subdivision = s }
        if let b = newBarCount { barCount = max(4, min(16, b)) }

        let newSpb = stepsPerBar
        let newTotal = totalSteps

        // Resize bars array preserving existing modulations
        if bars.count < barCount {
            let template = bars.last ?? TakhtBarIntiqal(id: 0, maqamId: "bayati", rootQ: 4, label: "Bayati D")
            for idx in bars.count..<barCount {
                bars.append(TakhtBarIntiqal(id: idx, maqamId: template.maqamId, rootQ: template.rootQ, label: template.label, section: .none))
            }
        } else if bars.count > barCount {
            bars = Array(bars.prefix(barCount))
        }

        // Remap each track's steps cleanly bar-by-bar so notes stay musically aligned
        for tIdx in tracks.indices {
            var remapped: [[EnsembleNoteEvent]] = Array(repeating: [], count: newTotal)
            let copyBars = min(oldBars, barCount)
            for b in 0..<copyBars {
                for localStep in 0..<oldSpb {
                    let oldGlobal = b * oldSpb + localStep
                    guard oldGlobal < tracks[tIdx].stepNotes.count else { continue }
                    let notes = tracks[tIdx].stepNotes[oldGlobal]
                    guard !notes.isEmpty else { continue }
                    // Proportional placement inside new bar grid
                    let ratio = Double(localStep) / Double(max(1, oldSpb))
                    let newLocal = min(newSpb - 1, Int((ratio * Double(newSpb)).rounded(.down)))
                    let newGlobal = b * newSpb + newLocal
                    if newGlobal < remapped.count && remapped[newGlobal].isEmpty {
                        remapped[newGlobal] = notes
                    }
                }
            }
            tracks[tIdx].stepNotes = remapped
            tracks[tIdx].syncStepDegreesMirror()
        }

        clampLoopAndSelection()
        autoSave(bpm: bpm)
    }

    private func ensureMetricConsistency() {
        let expected = totalSteps
        if bars.count < barCount {
            let tpl = bars.last ?? TakhtBarIntiqal(id: 0, maqamId: "bayati", rootQ: 4, label: "Bayati D")
            for i in bars.count..<barCount {
                bars.append(TakhtBarIntiqal(id: i, maqamId: tpl.maqamId, rootQ: tpl.rootQ, label: tpl.label))
            }
        } else if bars.count > barCount {
            bars = Array(bars.prefix(barCount))
        }
        for idx in tracks.indices {
            if tracks[idx].stepNotes.count != expected {
                tracks[idx].resizeSteps(to: expected)
            }
        }
    }

    private func clampLoopAndSelection() {
        selectedBarIndex = max(0, min(max(0, barCount - 1), selectedBarIndex))
        loopStartBar = max(0, min(max(0, barCount - 1), loopStartBar))
        loopEndBar = max(loopStartBar, min(max(0, barCount - 1), loopEndBar))
        stepRecordCursor = max(0, min(max(0, totalSteps - 1), stepRecordCursor))
    }

    // MARK: - Voice Management, 2D Spatial Drag, Rename & Reorder (Tier 3 #10)

    @discardableResult
    public func addVoice(from template: EnsembleVoiceTemplate, bpm: Int = 96) -> TakhtTrack? {
        guard tracks.count < 8 else { return nil }
        pushUndoSnapshot()
        let panSlots: [Double] = [-0.42, 0.42, 0.0, -0.72, 0.72, -0.20, 0.20, 0.0]
        let pan = panSlots[tracks.count % panSlots.count]
        let newTrack = TakhtTrack.makeTrack(from: template, pan: pan, totalSteps: totalSteps)
        tracks.append(newTrack)
        if selectedPresetId == "open_chamber" {
            chamberTitle = "Câmara Personalizada (\(tracks.count))"
        }
        autoSave(bpm: bpm)
        return newTrack
    }

    public func removeTrack(id: String, bpm: Int = 96) {
        pushUndoSnapshot()
        tracks.removeAll { $0.id == id }
        voiceHitTimestamps.removeValue(forKey: id)
        if armedTrackId == id { armedTrackId = nil }
        if playAlongMutedTrackId == id { playAlongMutedTrackId = nil }
        if tracks.isEmpty {
            stop()
            selectedPresetId = "open_chamber"
            chamberTitle = "Câmara Livre"
        } else if selectedPresetId == "open_chamber" {
            chamberTitle = "Câmara Personalizada (\(tracks.count))"
        }
        autoSave(bpm: bpm)
    }

    public func setTrackSpatialPosition(trackId: String, pan: Double, depth: Double) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        tracks[idx].pan = max(-1.0, min(1.0, pan))
        tracks[idx].depth = max(0.0, min(1.0, depth))
    }

    public func renameTrack(trackId: String, newName: String, bpm: Int = 96) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        pushUndoSnapshot()
        tracks[idx].customName = trimmed
        autoSave(bpm: bpm)
    }

    public func moveTrack(fromIndex: Int, toIndex: Int, bpm: Int = 96) {
        guard tracks.indices.contains(fromIndex),
              tracks.indices.contains(toIndex),
              fromIndex != toIndex else { return }
        pushUndoSnapshot()
        let item = tracks.remove(at: fromIndex)
        tracks.insert(item, at: toIndex)
        autoSave(bpm: bpm)
    }

    public func clearAllTracks(bpm: Int = 96) {
        pushUndoSnapshot()
        for idx in tracks.indices {
            tracks[idx].clearSteps()
        }
        autoSave(bpm: bpm)
    }

    public func clearTrack(at index: Int, bpm: Int = 96) {
        guard tracks.indices.contains(index) else { return }
        pushUndoSnapshot()
        tracks[index].clearSteps()
        autoSave(bpm: bpm)
    }

    // MARK: - Block Editing: Copy / Paste / Duplicate Bar & Transpose (Tier 3 #9)

    public func copyBar(trackIndex: Int, barIndex: Int) {
        guard tracks.indices.contains(trackIndex), barIndex >= 0, barIndex < barCount else { return }
        let spb = stepsPerBar
        let start = barIndex * spb
        let end = min(tracks[trackIndex].stepNotes.count, start + spb)
        guard start < end else { return }
        clipboardBarNotes = Array(tracks[trackIndex].stepNotes[start..<end])
        clipboardSourceIsPercussion = tracks[trackIndex].isPercussion
    }

    public func pasteBar(trackIndex: Int, barIndex: Int, bpm: Int = 96) {
        guard let clip = clipboardBarNotes,
              tracks.indices.contains(trackIndex),
              barIndex >= 0, barIndex < barCount else { return }
        pushUndoSnapshot()
        let spb = stepsPerBar
        let start = barIndex * spb
        for i in 0..<min(spb, clip.count) {
            let target = start + i
            if target < tracks[trackIndex].stepNotes.count {
                // Regenerate UUIDs so pasted events are distinct
                let cloned = clip[i].map {
                    EnsembleNoteEvent(
                        degree: tracks[trackIndex].isPercussion ? min(2, $0.degree) : $0.degree,
                        durationSteps: $0.durationSteps,
                        velocity: $0.velocity,
                        articulation: $0.articulation,
                        centsOffset: $0.centsOffset
                    )
                }
                tracks[trackIndex].setNotes(cloned, at: target)
            }
        }
        autoSave(bpm: bpm)
    }

    public func duplicateBarToNext(trackIndex: Int, barIndex: Int, bpm: Int = 96) {
        guard barIndex + 1 < barCount else { return }
        copyBar(trackIndex: trackIndex, barIndex: barIndex)
        pasteBar(trackIndex: trackIndex, barIndex: barIndex + 1, bpm: bpm)
    }

    public func transposeTrack(trackIndex: Int, deltaDegrees: Int, bpm: Int = 96) {
        guard tracks.indices.contains(trackIndex), !tracks[trackIndex].isPercussion else { return }
        pushUndoSnapshot()
        tracks[trackIndex].transpose(byDegrees: deltaDegrees)
        autoSave(bpm: bpm)
    }

    // MARK: - Direct Iqa' Catalog Import (Tier 2 #8)

    public func importIqaPattern(_ pattern: IqaPattern, intoTrackIndex tIdx: Int, bpm: Int = 96) {
        guard tracks.indices.contains(tIdx), tracks[tIdx].isPercussion, !pattern.beats.isEmpty else { return }
        pushUndoSnapshot()
        let total = totalSteps
        let patCount = pattern.beats.count
        var newNotes: [[EnsembleNoteEvent]] = Array(repeating: [], count: total)
        for s in 0..<total {
            let beatKind = pattern.beats[s % patCount]
            switch beatKind {
            case .dum:
                newNotes[s] = [EnsembleNoteEvent(degree: 0, velocity: 0.94, articulation: (s % stepsPerBar == 0) ? .accent : .normal)]
            case .tak:
                newNotes[s] = [EnsembleNoteEvent(degree: 1, velocity: 0.84)]
            case .ka:
                newNotes[s] = [EnsembleNoteEvent(degree: 2, velocity: 0.68, articulation: .ghost)]
            case .rest:
                newNotes[s] = []
            }
        }
        tracks[tIdx].stepNotes = newNotes
        tracks[tIdx].syncStepDegreesMirror()
        autoSave(bpm: bpm)
    }

    // MARK: - Modal Counterpoint & Bassline Assistant (Tier 3 #12)

    public func applyCounterpoint(
        style: EnsembleCounterpointStyle,
        toTrackIndex tIdx: Int,
        allMaqamat: [MaqamDefinition],
        bpm: Int = 96
    ) {
        guard tracks.indices.contains(tIdx), !tracks[tIdx].isPercussion else { return }
        pushUndoSnapshot()
        let refTrack = tracks.enumerated().first { idx, tr in
            idx != tIdx && !tr.isPercussion && tr.stepDegrees.contains(where: { $0 != nil })
        }?.element
        let generated = EnsembleCounterpointAssistant.generate(
            style: style,
            bars: bars,
            stepsPerBar: stepsPerBar,
            referenceTrack: refTrack,
            allMaqamat: allMaqamat
        )
        tracks[tIdx].stepNotes = generated
        tracks[tIdx].syncStepDegreesMirror()
        autoSave(bpm: bpm)
    }

    // MARK: - Phrase Vault (Tier 4 #13)

    public func saveBarToPhraseVault(trackIndex: Int, barIndex: Int, customName: String? = nil) {
        guard tracks.indices.contains(trackIndex), barIndex >= 0, barIndex < barCount else { return }
        let spb = stepsPerBar
        let start = barIndex * spb
        let end = min(tracks[trackIndex].stepNotes.count, start + spb)
        guard start < end else { return }
        let slice = Array(tracks[trackIndex].stepNotes[start..<end])
        guard slice.contains(where: { !$0.isEmpty }) else { return }
        let tr = tracks[trackIndex]
        let name = customName ?? "\(tr.displayName) · C\(barIndex + 1)"
        let item = EnsemblePhraseItem(name: name, isPercussion: tr.isPercussion, notes: slice)
        phraseVault.insert(item, at: 0)
        if phraseVault.count > 32 { phraseVault.removeLast() }
        savePhraseVault()
    }

    public func stampPhrase(_ phrase: EnsemblePhraseItem, intoTrackIndex tIdx: Int, atBar barIdx: Int, bpm: Int = 96) {
        guard tracks.indices.contains(tIdx), barIdx >= 0, barIdx < barCount else { return }
        pushUndoSnapshot()
        let spb = stepsPerBar
        let start = barIdx * spb
        for i in 0..<min(spb, phrase.notes.count) {
            let target = start + i
            if target < tracks[tIdx].stepNotes.count {
                let cloned = phrase.notes[i].map {
                    EnsembleNoteEvent(
                        degree: tracks[tIdx].isPercussion ? min(2, $0.degree) : $0.degree,
                        durationSteps: $0.durationSteps,
                        velocity: $0.velocity,
                        articulation: $0.articulation,
                        centsOffset: $0.centsOffset
                    )
                }
                tracks[tIdx].setNotes(cloned, at: target)
            }
        }
        autoSave(bpm: bpm)
    }

    public func deletePhrase(id: UUID) {
        phraseVault.removeAll { $0.id == id }
        savePhraseVault()
    }

    // MARK: - Direct Painting & Polyphony Editing (Tier 2 #6 & #7)

    public func paintOrToggleStep(trackIndex tIdx: Int, stepIndex: Int, targetDegree: Int, state: StudioState) {
        guard tracks.indices.contains(tIdx), stepIndex >= 0, stepIndex < totalSteps else { return }
        pushUndoSnapshot()
        if polyphonyBrushEnabled && !tracks[tIdx].isPercussion {
            tracks[tIdx].togglePolyNote(
                at: stepIndex,
                degree: targetDegree,
                durationSteps: activeDurationSteps,
                velocity: activeVelocity,
                articulation: activeArticulation,
                centsOffset: activeCentsOffset
            )
            if tracks[tIdx].notes(at: stepIndex).contains(where: { $0.degree == targetDegree }) {
                triggerTrackStep(track: tracks[tIdx], stepIndex: stepIndex, state: state, applyHumanize: false)
            }
        } else {
            let existing = tracks[tIdx].notes(at: stepIndex)
            if existing.count == 1 && existing[0].degree == targetDegree && existing[0].articulation == activeArticulation {
                tracks[tIdx].setSingleNote(at: stepIndex, degree: nil)
            } else {
                tracks[tIdx].setSingleNote(
                    at: stepIndex,
                    degree: targetDegree,
                    durationSteps: activeDurationSteps,
                    velocity: activeVelocity,
                    articulation: activeArticulation,
                    centsOffset: activeCentsOffset
                )
                triggerTrackStep(track: tracks[tIdx], stepIndex: stepIndex, state: state, applyHumanize: false)
            }
        }
        autoSave(bpm: state.bpm)
    }

    public func cycleCell(trackIndex tIdx: Int, stepIndex: Int, state: StudioState) {
        guard tracks.indices.contains(tIdx), stepIndex >= 0, stepIndex < totalSteps else { return }
        pushUndoSnapshot()
        let current = tracks[tIdx].primaryDegree(at: stepIndex)
        let nextDeg: Int?
        if tracks[tIdx].isPercussion {
            if current == nil { nextDeg = 0 }
            else if current == 0 { nextDeg = 1 }
            else if current == 1 { nextDeg = 2 }
            else { nextDeg = nil }
        } else {
            if let cur = current {
                nextDeg = (cur >= 6) ? nil : (cur + 1)
            } else {
                nextDeg = 0
            }
        }
        tracks[tIdx].setSingleNote(
            at: stepIndex,
            degree: nextDeg,
            durationSteps: activeDurationSteps,
            velocity: activeVelocity,
            articulation: activeArticulation,
            centsOffset: activeCentsOffset
        )
        if nextDeg != nil {
            triggerTrackStep(track: tracks[tIdx], stepIndex: stepIndex, state: state, applyHumanize: false)
        }
        autoSave(bpm: state.bpm)
    }

    // MARK: - Bidirectional Composition (Tier 1 #2 & Tier 3 #11)

    public func toggleArmTrack(id: String) {
        if armedTrackId == id {
            armedTrackId = nil
        } else {
            armedTrackId = id
            stepRecordCursor = selectedBarIndex * stepsPerBar
        }
    }

    /// Captures a 24-TET note played on Oud, FretLab, BassLab, MicroLab, QWERTY, or external MIDI/MPE
    public func captureIncomingNote(
        quarterTone absQ: Int,
        velocity: Double,
        centsDeviation: Double = 0.0,
        state: StudioState
    ) {
        guard let armedId = armedTrackId,
              let tIdx = tracks.firstIndex(where: { $0.id == armedId }),
              !tracks[tIdx].isPercussion else {
            return
        }

        let targetStep: Int
        if recordMode == .live && isPlaying && currentStep >= 0 && countInRemainingSteps == 0 {
            targetStep = currentStep % totalSteps
        } else {
            targetStep = stepRecordCursor % totalSteps
        }

        let barIdx = min(bars.count - 1, max(0, targetStep / stepsPerBar))
        let bar = bars[barIdx]
        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24

        // Find closest scale degree in this bar's maqam + preserve exact microtonal cents offset
        let relQ = ((absQ - bar.rootQ) % 24 + 24) % 24
        var bestDeg = 0
        var bestDeltaQ = 999
        for (degIdx, stepQ) in steps.enumerated() {
            let rawDiff = relQ - stepQ
            let wrappedDiff: Int
            if rawDiff > 12 { wrappedDiff = rawDiff - 24 }
            else if rawDiff < -12 { wrappedDiff = rawDiff + 24 }
            else { wrappedDiff = rawDiff }
            if abs(wrappedDiff) < abs(bestDeltaQ) {
                bestDeltaQ = wrappedDiff
                bestDeg = degIdx
            }
        }
        let residualCents = max(-100.0, min(100.0, Double(bestDeltaQ) * 50.0 + centsDeviation))

        pushUndoSnapshot()
        let event = EnsembleNoteEvent(
            degree: bestDeg,
            durationSteps: activeDurationSteps,
            velocity: max(0.25, min(1.0, velocity)),
            articulation: activeArticulation,
            centsOffset: abs(residualCents) >= 1.5 ? residualCents : 0.0
        )
        if polyphonyBrushEnabled {
            var existing = tracks[tIdx].notes(at: targetStep).filter { $0.degree != bestDeg }
            existing.append(event)
            tracks[tIdx].setNotes(existing, at: targetStep)
        } else {
            tracks[tIdx].setNotes([event], at: targetStep)
        }
        registerVoiceHit(trackId: armedId)

        if recordMode == .step || !isPlaying {
            let range = activeStepRange
            let next = targetStep + 1
            stepRecordCursor = next >= range.upperBound ? range.lowerBound : next
        }
        autoSave(bpm: state.bpm)
    }

    /// Captures a Dum / Tak / Ka percussion stroke from Iqa' Studio or QWERTY 1-4
    public func captureIncomingDrum(kind: IqaBeatKind, velocity: Double, state: StudioState) {
        guard kind != .rest,
              let armedId = armedTrackId,
              let tIdx = tracks.firstIndex(where: { $0.id == armedId }),
              tracks[tIdx].isPercussion else {
            return
        }

        let targetStep: Int
        if recordMode == .live && isPlaying && currentStep >= 0 && countInRemainingSteps == 0 {
            targetStep = currentStep % totalSteps
        } else {
            targetStep = stepRecordCursor % totalSteps
        }

        let deg: Int = (kind == .dum) ? 0 : (kind == .tak ? 1 : 2)
        pushUndoSnapshot()
        tracks[tIdx].setSingleNote(
            at: targetStep,
            degree: deg,
            durationSteps: 1,
            velocity: max(0.25, min(1.0, velocity)),
            articulation: activeArticulation
        )
        registerVoiceHit(trackId: armedId)
        if recordMode == .step || !isPlaying {
            let range = activeStepRange
            let next = targetStep + 1
            stepRecordCursor = next >= range.upperBound ? range.lowerBound : next
        }
        autoSave(bpm: state.bpm)
    }

    /// Projects an Ensemble track & bar into its native suite instrument portal for study, editing, or re-recording
    public func openTrackInNativePortal(trackId: String, barIndex: Int, state: StudioState) {
        guard let tr = tracks.first(where: { $0.id == trackId }) else { return }
        let safeBar = max(0, min(bars.count - 1, barIndex))
        let bar = bars[safeBar]

        // Align studio scale & root to the selected bar
        state.entityMode = .maqam
        state.maqamId = bar.maqamId
        state.rootQ = bar.rootQ

        // Arm this track so anything played in the native instrument can record straight back
        armedTrackId = trackId
        stepRecordCursor = safeBar * stepsPerBar

        if tr.isPercussion {
            if let kit = PercussionKitProfile(rawValue: tr.drumKitRaw) {
                state.percussionKit = kit
            }
            // Project bar strokes into activeIqaBeats
            let spb = stepsPerBar
            let start = safeBar * spb
            var projected: [IqaBeatKind] = []
            for i in 0..<spb {
                if let deg = tr.primaryDegree(at: start + i) {
                    projected.append(deg == 0 ? .dum : (deg == 1 ? .tak : .ka))
                } else {
                    projected.append(.rest)
                }
            }
            if !projected.isEmpty {
                state.activeIqaBeats = projected
            }
            state.enterPortal(.iqa)
            state.whisper("Ensemble → Iqa' Studio (\(tr.displayName) · C\(safeBar + 1) armada p/ gravar)")
            return
        }

        // Project melodic bar (or whole track) into Motif Studio steps for study
        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let stepBeats = subdivision.stepQuarterBeats(for: timeSignature)
        var newMotif: [MotifStep] = []
        let spb = stepsPerBar
        let start = safeBar * spb
        let end = min(tr.stepNotes.count, start + spb * 2)
        for s in start..<end {
            for ev in tr.notes(at: s) {
                let relQ = steps24[ev.degree % steps24.count]
                newMotif.append(MotifStep(offsetQ: relQ, beats: Double(ev.durationSteps) * stepBeats, velocity: ev.velocity))
            }
        }
        if !newMotif.isEmpty {
            state.motifSteps = newMotif
        }

        let targetPortal = tr.nativePortal
        state.enterPortal(targetPortal)
        if state.allowedTimbres(for: targetPortal).contains(tr.timbre) {
            state.acousticTimbre = tr.timbre
            state.syncAcousticModel()
        }
        state.whisper("Ensemble → \(targetPortal.title) (\(tr.displayName) · C\(safeBar + 1) armada p/ gravar)")
    }

    // MARK: - Real-Time Playback with Spatialization, Articulations, Kits, Play-Along & Humanization

    public func registerVoiceHit(trackId: String) {
        voiceHitTimestamps[trackId] = Date().timeIntervalSinceReferenceDate
    }

    public func auditionTrack(_ track: TakhtTrack, state: StudioState) {
        if let firstStep = track.stepNotes.firstIndex(where: { !$0.isEmpty }) {
            triggerTrackStep(track: track, stepIndex: firstStep, state: state, applyHumanize: false)
        } else {
            var preview = track
            preview.setSingleNote(at: 0, degree: 0)
            triggerTrackStep(track: preview, stepIndex: 0, state: state, applyHumanize: false)
        }
    }

    public func playFromStart(state: StudioState) {
        stop()
        guard !tracks.isEmpty else { return }
        if state.transportRunning {
            state.toggleTransport()
        }
        state.audio.ensureStarted()
        isPlaying = true
        let range = activeStepRange
        let needsCountIn = (playAlongEnabled || (armedTrackId != nil && recordMode == .live))
        if needsCountIn {
            countInRemainingSteps = stepsPerBar
            currentStep = range.lowerBound - 1
            lastStepTimestamp = Date().timeIntervalSinceReferenceDate
            triggerCountInClick(remaining: countInRemainingSteps, state: state)
        } else {
            countInRemainingSteps = 0
            currentStep = range.lowerBound
            lastStepTimestamp = Date().timeIntervalSinceReferenceDate
            playStep(currentStep, state: state)
        }
        restartPlaybackTimer(state: state)
    }

    public func togglePlayback(state: StudioState) {
        if isPlaying {
            stop()
            return
        }
        playFromStart(state: state)
    }

    public func restartPlaybackTimer(state: StudioState) {
        playbackTimer?.cancel()
        playbackTimer = nil
        let speedMult = playAlongEnabled ? playAlongSpeed.rawValue : 1.0
        let effectiveBpm = max(32.0, Double(state.bpm) * speedMult)
        let stepQuarterBeats = subdivision.stepQuarterBeats(for: timeSignature)
        let stepSec = max(0.055, (60.0 / effectiveBpm) * stepQuarterBeats)

        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: clockQueue)
        timer.schedule(deadline: .now() + stepSec, repeating: stepSec, leeway: .milliseconds(1))
        timer.setEventHandler { [weak self, weak state] in
            Task { @MainActor [weak self, weak state] in
                guard let self, let state, self.isPlaying else {
                    self?.playbackTimer?.cancel()
                    self?.playbackTimer = nil
                    return
                }
                if self.countInRemainingSteps > 0 {
                    self.countInRemainingSteps -= 1
                    if self.countInRemainingSteps > 0 {
                        self.triggerCountInClick(remaining: self.countInRemainingSteps, state: state)
                        return
                    }
                    let range = self.activeStepRange
                    self.playStep(range.lowerBound, state: state)
                    return
                }
                let range = self.activeStepRange
                let next = self.currentStep + 1
                let wrapped = next >= range.upperBound ? range.lowerBound : next
                self.playStep(wrapped, state: state)
            }
        }
        timer.resume()
        playbackTimer = timer
    }

    public func stop() {
        playbackTimer?.cancel()
        playbackTimer = nil
        isPlaying = false
        currentStep = -1
        countInRemainingSteps = 0
    }

    private func triggerCountInClick(remaining: Int, state: StudioState) {
        let isDownbeat = (remaining == stepsPerBar)
        state.audio.triggerDrum(isDownbeat ? .tak : .ka, velocity: isDownbeat ? 0.86 : 0.58)
    }

    private func playStep(_ step: Int, state: StudioState) {
        currentStep = step
        lastStepTimestamp = Date().timeIntervalSinceReferenceDate
        let spb = max(1, stepsPerBar)
        if state.sayrSyncEnabled && step % spb == 0 {
            let barIdx = min(max(0, bars.count - 1), step / spb)
            let activeBar = bars.indices.contains(barIdx) ? bars[barIdx] : nil
            state.syncBridge.broadcast(SayrSyncPayload(
                senderId: state.syncBridge.peerId,
                bpm: state.bpm,
                maqamId: activeBar?.maqamId ?? state.maqamId,
                rootQ: activeBar?.rootQ ?? state.rootQ,
                iqaId: state.iqaId,
                transportPlaying: true,
                portalKind: PortalKind.takht.rawValue,
                ensembleBarIndex: barIdx,
                ensembleBarCount: barCount,
                ensembleTitle: chamberTitle
            ))
        }
        let hasSolo = tracks.contains(where: { $0.solo })

        for track in tracks {
            if track.muted { continue }
            if hasSolo && !track.solo { continue }
            if playAlongEnabled && playAlongMutedTrackId == track.id { continue }
            triggerTrackStep(track: track, stepIndex: step, state: state, applyHumanize: true)
        }
    }

    public func triggerTrackStep(
        track: TakhtTrack,
        stepIndex: Int,
        state: StudioState,
        applyHumanize: Bool
    ) {
        let events = track.notes(at: stepIndex)
        guard !events.isEmpty else { return }

        let barIdx = min(bars.count - 1, max(0, stepIndex / stepsPerBar))
        let bar = bars[barIdx]

        let effHumanize = applyHumanize ? max(0.0, min(1.0, (globalHumanize + track.humanizeAmount) * 0.5)) : 0.0
        let jitterSec = effHumanize > 0.01
            ? Double.random(in: 0.0...(track.family.organicTimingSpreadSec * effHumanize))
            : 0.0

        let fire: @MainActor () -> Void = { [weak self, weak state] in
            guard let self, let state else { return }
            self.registerVoiceHit(trackId: track.id)

            // Apply per-voice chamber depth (reverb & mic distance) and stereo pan shading
            let effectiveRoom = max(0.06, min(0.85, state.roomAmbience * 0.45 + track.depth * 0.65))
            let effectiveIR = max(0.18, min(0.88, 0.25 + track.depth * 0.55))
            let stereoMic = max(0.0, min(1.0, 0.5 + track.pan * 0.45))
            state.audio.updateStereoStage(micPosition: stereoMic, stereoWidth: max(0.8, 1.0 + abs(track.pan) * 0.45))

            if track.isPercussion {
                let kit = PercussionKitProfile(rawValue: track.drumKitRaw) ?? .egyptianDarbuka
                for ev in events {
                    guard ev.articulation != .tied else { continue }
                    let velJitter = effHumanize > 0.01 ? Double.random(in: (-0.08 * effHumanize)...(0.06 * effHumanize)) : 0.0
                    let vel = max(0.12, min(1.0, track.volume * ev.velocity * ev.articulation.velocityMultiplier + velJitter))
                    let stroke: IqaBeatKind = (ev.degree == 0) ? .dum : (ev.degree == 1 ? .tak : .ka)
                    Self.dispatchPercussionHit(kit: kit, stroke: stroke, velocity: vel, audio: state.audio)
                    if ev.articulation == .tremolo || ev.articulation == .trill {
                        let subVel = vel * 0.65
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.065) {
                            Self.dispatchPercussionHit(kit: kit, stroke: stroke, velocity: subVel, audio: state.audio)
                        }
                    }
                }
                return
            }

            let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
            let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24

            state.audio.updateAcousticModel(
                timbre: track.timbre,
                rishaPosition: 0.46,
                roomAmbience: effectiveRoom,
                irMix: effectiveIR
            )

            for (evIdx, ev) in events.enumerated() {
                guard ev.articulation != .tied else { continue }
                let relQ = steps24[ev.degree % steps24.count]
                let absQ = Double(track.effectiveOctaveBaseQ + bar.rootQ + relQ)
                let baseHz = MicrotonalTheory.frequencyHz(
                    forQuarterTone: absQ,
                    rootQ: bar.rootQ,
                    temperament: state.temperament,
                    a4Hz: state.a4Hz
                )
                let hz = abs(ev.centsOffset) > 0.25 ? baseHz * pow(2.0, ev.centsOffset / 1200.0) : baseHz
                let velJitter = effHumanize > 0.01 ? Double.random(in: (-0.09 * effHumanize)...(0.07 * effHumanize)) : 0.0
                let vel = max(0.14, min(1.0, track.volume * ev.velocity * ev.articulation.velocityMultiplier + velJitter))

                // Apply articulation DSP behavior
                if ev.articulation == .glissando {
                    state.audio.updatePortamento(glideMs: 95.0)
                } else if state.portamentoGlideMs <= 0.1 {
                    state.audio.updatePortamento(glideMs: 0.0)
                }

                // Subtle chord strum spread (6ms) for polyphonic chords
                let strumDelay = Double(evIdx) * 0.006
                if strumDelay > 0.001 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + strumDelay) {
                        state.audio.playPluck(frequencyHz: hz, velocity: vel)
                    }
                } else {
                    state.audio.playPluck(frequencyHz: hz, velocity: vel)
                }

                if ev.articulation == .tremolo {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.075) {
                        state.audio.playPluck(frequencyHz: hz, velocity: vel * 0.62)
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.150) {
                        state.audio.playPluck(frequencyHz: hz, velocity: vel * 0.50)
                    }
                } else if ev.articulation == .trill {
                    let upperDeg = min(steps24.count - 1, (ev.degree + 1) % steps24.count)
                    let upperQ = Double(track.effectiveOctaveBaseQ + bar.rootQ + steps24[upperDeg])
                    let upperHz = MicrotonalTheory.frequencyHz(forQuarterTone: upperQ, rootQ: bar.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.065) {
                        state.audio.playPluck(frequencyHz: upperHz, velocity: vel * 0.72)
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.130) {
                        state.audio.playPluck(frequencyHz: hz, velocity: vel * 0.68)
                    }
                }
            }
        }

        if jitterSec > 0.0015 {
            DispatchQueue.main.asyncAfter(deadline: .now() + jitterSec) {
                Task { @MainActor in fire() }
            }
        } else {
            fire()
        }
    }

    public static func dispatchPercussionHit(
        kit: PercussionKitProfile,
        stroke: IqaBeatKind,
        velocity: Double,
        audio: SayrAudioEngine
    ) {
        let v = max(0.12, min(1.0, velocity))
        switch kit {
        case .egyptianDarbuka:
            audio.triggerDrum(stroke, velocity: v)
        case .turkishDarbuka:
            if stroke == .dum { audio.triggerDrum(.dum, velocity: v * 0.92) }
            else if stroke == .tak { audio.triggerDarbukaSlap(velocity: v * 0.96) }
            else { audio.triggerDrum(.ka, velocity: v * 0.82) }
        case .clayDoholla:
            if stroke == .dum { audio.triggerBendir(velocity: v); audio.triggerDrum(.dum, velocity: v * 0.70) }
            else if stroke == .tak { audio.triggerDaf(velocity: v * 0.84) }
            else { audio.triggerDrum(.ka, velocity: v * 0.55) }
        case .classicRiqq:
            if stroke == .dum { audio.triggerDrum(.dum, velocity: v * 0.80) }
            audio.triggerRiqq(velocity: v * (stroke == .ka ? 0.65 : 0.92))
        case .sufiBendirDaf:
            if stroke == .dum { audio.triggerBendir(velocity: v) }
            else if stroke == .tak { audio.triggerDaf(velocity: v * 0.92) }
            else { audio.triggerDaf(velocity: v * 0.56) }
        case .persianTombak:
            if stroke == .dum { audio.triggerDrum(.dum, velocity: v * 0.96) }
            else if stroke == .tak { audio.triggerDaf(velocity: v * 0.86); audio.triggerDrum(.tak, velocity: v * 0.48) }
            else { audio.triggerDrum(.ka, velocity: v * 0.74) }
        case .tablaBaya:
            if stroke == .dum { audio.triggerBendir(velocity: v * 0.96) }
            else if stroke == .tak { audio.triggerDrumCode(Int32(SAYR_DRUM_TABLA_DAYAN.rawValue), velocity: v * 0.94) }
            else { audio.triggerDrumCode(Int32(SAYR_DRUM_TABLA_DAYAN.rawValue), velocity: v * 0.56) }
        case .mridangam:
            if stroke == .dum { audio.triggerBendir(velocity: v * 0.92); audio.triggerDrumCode(Int32(SAYR_DRUM_SURDO_ZABUMBA.rawValue), velocity: v * 0.36) }
            else if stroke == .tak { audio.triggerDrumCode(Int32(SAYR_DRUM_TABLA_DAYAN.rawValue), velocity: v * 0.95) }
            else { audio.triggerDarbukaSlap(velocity: v * 0.66) }
        case .cajonPalmas:
            if stroke == .dum { audio.triggerDrumCode(Int32(SAYR_DRUM_CAJON_BASS.rawValue), velocity: v * 0.96) }
            else if stroke == .tak { audio.triggerDrumCode(Int32(SAYR_DRUM_CAJON_SNARE.rawValue), velocity: v * 0.92) }
            else { audio.triggerDrumCode(Int32(SAYR_DRUM_CLAP.rawValue), velocity: v * 0.72) }
        case .pandeiroZabumba:
            if stroke == .dum { audio.triggerDrumCode(Int32(SAYR_DRUM_SURDO_ZABUMBA.rawValue), velocity: v * 0.98); audio.triggerRiqq(velocity: v * 0.24) }
            else if stroke == .tak { audio.triggerDarbukaSlap(velocity: v * 0.86); audio.triggerRiqq(velocity: v * 0.54) }
            else { audio.triggerDrumCode(Int32(SAYR_DRUM_SHAKER_CAXIXI.rawValue), velocity: v * 0.78) }
        case .atabaqueAgogo:
            if stroke == .dum { audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_OPEN.rawValue), velocity: v * 0.96); audio.triggerBendir(velocity: v * 0.38) }
            else if stroke == .tak { audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_SLAP.rawValue), velocity: v * 0.94) }
            else { audio.triggerDrumCode(Int32(SAYR_DRUM_AGOGO_BELL.rawValue), velocity: v * 0.80) }
        case .congaClave:
            if stroke == .dum { audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_OPEN.rawValue), velocity: v * 0.96) }
            else if stroke == .tak { audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_SLAP.rawValue), velocity: v * 0.94) }
            else { audio.triggerDrumCode(Int32(SAYR_DRUM_CLAVE_WOOD.rawValue), velocity: v * 0.84) }
        case .drumLabAcoustic:
            if stroke == .dum { audio.triggerDrumLabKick(velocity: v * 0.98) }
            else if stroke == .tak { audio.triggerDrumLabSnare(velocity: v * 0.92) }
            else { audio.triggerDrumLabHat(velocity: v * 0.76) }
        case .drumLabJazzBrush:
            if stroke == .dum { audio.triggerDrumLabKick(velocity: v * 0.68) }
            else if stroke == .tak { audio.triggerDrumCode(Int32(SAYR_DRUM_RIMSHOT.rawValue), velocity: v * 0.76); audio.triggerDrumCode(Int32(SAYR_DRUM_RIDE.rawValue), velocity: v * 0.52) }
            else { audio.triggerDrumCode(Int32(SAYR_DRUM_RIDE.rawValue), velocity: v * 0.70) }
        case .drumLabFunkDry:
            if stroke == .dum { audio.triggerDrumLabKick(velocity: v) }
            else if stroke == .tak { audio.triggerDrumLabSnare(velocity: v * 0.98); audio.triggerDrumCode(Int32(SAYR_DRUM_RIMSHOT.rawValue), velocity: v * 0.36) }
            else { audio.triggerDrumLabHat(velocity: v * 0.74) }
        case .drumLabElectronic:
            if stroke == .dum { audio.triggerDrumCode(Int32(SAYR_DRUM_808_SUB.rawValue), velocity: v); audio.triggerDrumLabKick(velocity: v * 0.55) }
            else if stroke == .tak { audio.triggerDrumCode(Int32(SAYR_DRUM_CLAP.rawValue), velocity: v * 0.92); audio.triggerDrumLabSnare(velocity: v * 0.52) }
            else { audio.triggerDrumCode(Int32(SAYR_DRUM_OPEN_HAT.rawValue), velocity: v * 0.76) }
        }
    }
}

public extension TakhtTrack {
    /// Native suite portal best suited to study/edit this voice
    var nativePortal: PortalKind {
        if isPercussion { return .iqa }
        switch timbre {
        case .oud: return .oud
        case .guitar, .baglama, .tar, .setar, .sarod, .tanbur: return .fretlab
        case .fretlessBass, .electricBass, .acousticBass, .uprightArco: return .basslab
        default: return .microlab
        }
    }
}
