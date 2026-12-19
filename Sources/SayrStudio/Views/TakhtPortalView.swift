import SwiftUI
import AppKit

// MARK: - Sayr Takht UI State (StateObject)

@MainActor
final class TakhtUIState: ObservableObject {
    @Published var selectedPresetId: String = TakhtArrangementPreset.builtInPresets[0].id
    @Published var bars: [TakhtBarIntiqal] = TakhtArrangementPreset.builtInPresets[0].bars
    @Published var tracks: [TakhtTrack] = TakhtArrangementPreset.builtInPresets[0].tracks
    @Published var isPlaying: Bool = false
    @Published var currentStep: Int = -1
    nonisolated(unsafe) var timer: Timer? = nil

    deinit {
        timer?.invalidate()
    }

    func loadPreset(_ preset: TakhtArrangementPreset) {
        stop()
        selectedPresetId = preset.id
        bars = preset.bars
        tracks = preset.tracks
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isPlaying = false
        currentStep = -1
    }
}

// MARK: - Sayr Takht Portal View (Microtonal Chamber Arranger)

public struct TakhtPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = TakhtUIState()

    private let quickModulations: [(id: String, name: String)] = [
        ("bayati", "Bayati"),
        ("rast", "Rast"),
        ("hijaz", "Hijaz"),
        ("nahawand", "Nahawand"),
        ("kurd", "Kurd"),
        ("saba", "Saba")
    ]

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette

        VStack(spacing: 12) {
            takhtHeader(palette: p)
            intiqalBarRail(palette: p)
            takhtTrackGrid(palette: p)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .onDisappear {
            ui.stop()
        }
    }

    // MARK: - Header

    private func takhtHeader(palette p: SayrPalette) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("SAYR TAKHT · ARRANJADOR DE CÂMARA 24-TET")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Text("5 trilhas microtonais (Oud, Ney, BassLab, Arco, Iqa') com modulação Intiqal por compasso")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            }

            Spacer()

            // Presets
            HStack(spacing: 5) {
                ForEach(TakhtArrangementPreset.builtInPresets) { preset in
                    let active = ui.selectedPresetId == preset.id
                    Button {
                        ui.loadPreset(preset)
                        state.bpm = preset.bpm
                        state.whisper("Takht carregado: \(preset.title)")
                    } label: {
                        Text(preset.title)
                            .font(.system(size: 10, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? p.ground : p.ink.opacity(0.88))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.62 : 0.48)

            // Transport + Export
            HStack(spacing: 6) {
                Button {
                    togglePlayback()
                } label: {
                    Label(ui.isPlaying ? "Parar" : "Tocar Takht", systemImage: ui.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.ground)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(ui.isPlaying ? p.micro : p.statusOk))
                }
                .buttonStyle(.plain)

                Button {
                    exportTakhtMusicXML()
                } label: {
                    Label("MusicXML", systemImage: "square.and.arrow.up")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.ink)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(p.control))
                        .overlay(Capsule().stroke(p.line.opacity(0.35), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 8-Bar Intiqal Modulation Rail

    private func intiqalBarRail(palette p: SayrPalette) -> some View {
        let activeBar = ui.currentStep >= 0 ? (ui.currentStep / 4) : -1
        return HStack(spacing: 6) {
            Text("INTIQAL / COMP.")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 170, alignment: .leading)

            ForEach(ui.bars.indices, id: \.self) { barIdx in
                let bar = ui.bars[barIdx]
                let isCurrent = (barIdx == activeBar)
                Menu {
                    ForEach(quickModulations, id: \.id) { mod in
                        Button("\(mod.name) (em \(MicrotonalTheory.noteLabel(forQuarterTone: bar.rootQ)))") {
                            ui.bars[barIdx].maqamId = mod.id
                            ui.bars[barIdx].label = "\(mod.name) \(MicrotonalTheory.noteLabel(forQuarterTone: bar.rootQ))"
                        }
                    }
                } label: {
                    VStack(spacing: 2) {
                        Text("C\(barIdx + 1)")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(isCurrent ? p.ground : p.brass)
                        Text(bar.label)
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(isCurrent ? p.ground : p.ink)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 9).fill(isCurrent ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(isCurrent ? p.brass : p.line.opacity(0.28), lineWidth: 0.9))
                }
                .menuStyle(.borderlessButton)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.64 : 0.50)
    }

    // MARK: - 5-Track Chamber Mixer & 32-Step Grid

    private func takhtTrackGrid(palette p: SayrPalette) -> some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(ui.tracks.indices, id: \.self) { tIdx in
                    let track = ui.tracks[tIdx]
                    HStack(spacing: 8) {
                        // Track Mixer Header
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 5) {
                                Text(track.role.shortName)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(p.ink)
                                Spacer()
                                Button("M") {
                                    ui.tracks[tIdx].muted.toggle()
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(track.muted ? p.ground : p.muted)
                                .frame(width: 20, height: 18)
                                .background(RoundedRectangle(cornerRadius: 5).fill(track.muted ? p.micro : p.control))

                                Button("S") {
                                    ui.tracks[tIdx].solo.toggle()
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(track.solo ? p.ground : p.muted)
                                .frame(width: 20, height: 18)
                                .background(RoundedRectangle(cornerRadius: 5).fill(track.solo ? p.brass : p.control))
                            }
                            HStack(spacing: 6) {
                                Text(track.role == .iqa ? "Darbuka / Riqq" : track.timbre.shortName)
                                    .font(.system(size: 9))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(1)
                                Slider(value: $ui.tracks[tIdx].volume, in: 0.0...1.0)
                                    .controlSize(.mini)
                                    .tint(p.brass)
                            }
                        }
                        .frame(width: 170)

                        // 32-step grid (8 bars x 4 beats)
                        HStack(spacing: 2.5) {
                            ForEach(0..<32, id: \.self) { stepIdx in
                                let deg = stepIdx < track.stepDegrees.count ? track.stepDegrees[stepIdx] : nil
                                let isPlayhead = (stepIdx == ui.currentStep)
                                let isBarStart = (stepIdx % 4 == 0)
                                Button {
                                    cycleCell(trackIndex: tIdx, stepIndex: stepIdx)
                                } label: {
                                    let cellText: String = {
                                        guard let d = deg else { return "·" }
                                        if track.role == .iqa {
                                            return d == 0 ? "D" : (d == 1 ? "T" : "K")
                                        }
                                        return "\(d + 1)"
                                    }()
                                    Text(cellText)
                                        .font(.system(size: 9, weight: deg != nil ? .bold : .regular, design: .monospaced))
                                        .foregroundStyle(
                                            isPlayhead ? p.ground :
                                                (deg != nil ? (track.role == .bass ? p.statusOk : p.brass) : p.muted.opacity(0.45))
                                        )
                                        .frame(maxWidth: .infinity, minHeight: 34)
                                        .background(
                                            RoundedRectangle(cornerRadius: 5)
                                                .fill(
                                                    isPlayhead ? p.brass :
                                                        (deg != nil ? p.brass.opacity(track.muted ? 0.08 : 0.20) : p.ink.opacity(isBarStart ? 0.06 : 0.03))
                                                )
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 5)
                                                .stroke(isBarStart ? p.brass.opacity(0.28) : Color.clear, lineWidth: 0.7)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .sayrSmokeGlass(palette: p, cornerRadius: 14, material: .hudWindow, tintOpacity: p.isLight ? 0.60 : 0.48)
                }
            }
        }
    }

    // MARK: - Playback & Interaction

    private func cycleCell(trackIndex: Int, stepIndex: Int) {
        guard trackIndex < ui.tracks.count, stepIndex < ui.tracks[trackIndex].stepDegrees.count else { return }
        let current = ui.tracks[trackIndex].stepDegrees[stepIndex]
        if ui.tracks[trackIndex].role == .iqa {
            if current == nil { ui.tracks[trackIndex].stepDegrees[stepIndex] = 0 }
            else if current == 0 { ui.tracks[trackIndex].stepDegrees[stepIndex] = 1 }
            else if current == 1 { ui.tracks[trackIndex].stepDegrees[stepIndex] = 2 }
            else { ui.tracks[trackIndex].stepDegrees[stepIndex] = nil }
        } else {
            if let cur = current {
                ui.tracks[trackIndex].stepDegrees[stepIndex] = (cur >= 6) ? nil : (cur + 1)
            } else {
                ui.tracks[trackIndex].stepDegrees[stepIndex] = 0
            }
        }
        triggerTrackStep(track: ui.tracks[trackIndex], stepIndex: stepIndex)
    }

    private func togglePlayback() {
        if ui.isPlaying {
            ui.stop()
            return
        }
        ui.isPlaying = true
        ui.currentStep = 0
        let stepSec = (60.0 / Double(max(40, state.bpm))) * 0.5 // colcheia / subdivisão rítmica

        func playStep(_ step: Int) {
            ui.currentStep = step
            let hasSolo = ui.tracks.contains(where: { $0.solo })
            for track in ui.tracks {
                if track.muted { continue }
                if hasSolo && !track.solo { continue }
                triggerTrackStep(track: track, stepIndex: step)
            }
        }

        playStep(0)
        ui.timer = Timer.scheduledTimer(withTimeInterval: stepSec, repeats: true) { [weak ui] timer in
            Task { @MainActor in
                guard let ui, ui.isPlaying else {
                    timer.invalidate()
                    return
                }
                let next = (ui.currentStep + 1) % 32
                playStep(next)
            }
        }
    }

    private func triggerTrackStep(track: TakhtTrack, stepIndex: Int) {
        guard stepIndex < track.stepDegrees.count, let deg = track.stepDegrees[stepIndex] else { return }
        let barIdx = min(ui.bars.count - 1, max(0, stepIndex / 4))
        let bar = ui.bars[barIdx]

        if track.role == .iqa {
            let stroke: IqaBeatKind = (deg == 0) ? .dum : (deg == 1 ? .tak : .ka)
            state.audio.triggerDrum(stroke, velocity: track.volume)
            return
        }

        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let relQ = steps[deg % steps.count]
        let absQ = Double(track.role.defaultOctaveBaseQ + bar.rootQ + relQ)
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: absQ, rootQ: bar.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)

        state.audio.updateAcousticModel(timbre: track.timbre, rishaPosition: 0.5, roomAmbience: state.roomAmbience, irMix: 0.45)
        state.audio.playPluck(frequencyHz: hz, velocity: max(0.15, track.volume * 0.92))
    }

    private func exportTakhtMusicXML() {
        var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        xml += "<score-partwise version=\"4.0\">\n  <work><work-title>Sayr Takht Arrangement</work-title></work>\n  <part-list>\n"
        for (idx, tr) in ui.tracks.enumerated() where tr.role != .iqa {
            xml += "    <score-part id=\"P\(idx + 1)\"><part-name>\(tr.role.name)</part-name></score-part>\n"
        }
        xml += "  </part-list>\n"
        for (idx, tr) in ui.tracks.enumerated() where tr.role != .iqa {
            xml += "  <part id=\"P\(idx + 1)\">\n"
            for barIdx in 0..<8 {
                let bar = ui.bars[barIdx]
                let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
                let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
                xml += "    <measure number=\"\(barIdx + 1)\">\n"
                for beat in 0..<4 {
                    let sIdx = barIdx * 4 + beat
                    if let deg = tr.stepDegrees[sIdx] {
                        let absQ = tr.role.defaultOctaveBaseQ + bar.rootQ + steps[deg % steps.count]
                        let semi = absQ / 2
                        let pitchNames = ["C", "C", "D", "D", "E", "F", "F", "G", "G", "A", "A", "B"]
                        let alters: [Double] = [0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0]
                        let pc = ((semi % 12) + 12) % 12
                        let oct = max(1, (semi / 12) - 1)
                        let alterVal = alters[pc] + ((absQ % 2 == 1) ? 0.5 : 0.0)
                        xml += "      <note><pitch><step>\(pitchNames[pc])</step>"
                        if alterVal != 0 { xml += "<alter>\(alterVal)</alter>" }
                        xml += "<octave>\(oct)</octave></pitch><duration>1</duration><type>quarter</type></note>\n"
                    } else {
                        xml += "      <note><rest/><duration>1</duration><type>quarter</type></note>\n"
                    }
                }
                xml += "    </measure>\n"
            }
            xml += "  </part>\n"
        }
        xml += "</score-partwise>\n"

        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-takht-\(ui.selectedPresetId).musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            state.writeTextWithFeedback(xml, to: url, successMessage: "Arranjo Takht MusicXML salvo: \(url.lastPathComponent)")
        }
    }
}
