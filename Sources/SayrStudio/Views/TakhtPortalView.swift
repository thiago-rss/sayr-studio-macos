import SwiftUI
import AppKit

// MARK: - Sayr Ensemble UI State (StateObject)

@MainActor
final class TakhtUIState: ObservableObject {
    @Published var selectedPresetId: String = TakhtArrangementPreset.builtInPresets[0].id
    @Published var bars: [TakhtBarIntiqal] = TakhtArrangementPreset.builtInPresets[0].bars
    @Published var tracks: [TakhtTrack] = TakhtArrangementPreset.builtInPresets[0].tracks
    @Published var isPlaying: Bool = false
    @Published var currentStep: Int = -1
    @Published var showNoteNames: Bool = true
    @Published var selectedBarIndex: Int = 0
    @Published var voiceHitTimestamps: [String: TimeInterval] = [:]
    nonisolated(unsafe) var timer: Timer? = nil

    deinit {
        timer?.invalidate()
    }

    var activePreset: TakhtArrangementPreset {
        TakhtArrangementPreset.builtInPresets.first { $0.id == selectedPresetId }
            ?? TakhtArrangementPreset.builtInPresets[0]
    }

    func loadPreset(_ preset: TakhtArrangementPreset) {
        stop()
        selectedPresetId = preset.id
        bars = preset.bars
        tracks = preset.tracks
        selectedBarIndex = 0
        voiceHitTimestamps.removeAll()
    }

    func clearAllTracks() {
        for idx in tracks.indices {
            tracks[idx].stepDegrees = Array(repeating: nil, count: 32)
        }
    }

    func clearTrack(at index: Int) {
        guard tracks.indices.contains(index) else { return }
        tracks[index].stepDegrees = Array(repeating: nil, count: 32)
    }

    func registerVoiceHit(trackId: String) {
        voiceHitTimestamps[trackId] = Date().timeIntervalSinceReferenceDate
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isPlaying = false
        currentStep = -1
    }
}

// MARK: - Sayr Ensemble Portal View (Sculptural Atelier Chamber Arranger)

public struct TakhtPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = TakhtUIState()
    @StateObject private var capsule = SayrCapsuleController()

    private let quickModulations: [(id: String, name: String)] = [
        ("bayati", "Bayati"),
        ("rast", "Rast"),
        ("hijaz", "Hijaz"),
        ("nahawand", "Nahawand"),
        ("kurd", "Kurd"),
        ("saba", "Saba"),
        ("sikah", "Sikah"),
        ("ajam", "Ajam")
    ]

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        let arch = state.architecture
        let activeBarIdx = ui.currentStep >= 0 ? min(ui.bars.count - 1, ui.currentStep / 4) : ui.selectedBarIndex
        let currentBarLabel = ui.bars.indices.contains(activeBarIdx) ? ui.bars[activeBarIdx].label : "Modal"
        let activeVoiceCount = ui.tracks.filter { !$0.muted }.count

        VStack(spacing: 8) {
            // Central 4-Segment Floating Command Capsule (1:1 Atelier Parity)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(
                        id: 0,
                        icon: "music.note.house",
                        kicker: SayrStrings.t("capsule.ensemble.arrangement", lang: state.appLanguage),
                        value: ui.activePreset.title,
                        popoverWidth: 500,
                        popoverMaxHeight: 460
                    ),
                    SayrCommandSegment(
                        id: 1,
                        icon: "arrow.triangle.branch",
                        kicker: SayrStrings.t("capsule.ensemble.modulation", lang: state.appLanguage),
                        value: "C\(activeBarIdx + 1) · \(currentBarLabel)",
                        popoverWidth: 580,
                        popoverMaxHeight: 480
                    ),
                    SayrCommandSegment(
                        id: 2,
                        icon: "slider.horizontal.3",
                        kicker: SayrStrings.t("capsule.ensemble.voices", lang: state.appLanguage),
                        value: "\(activeVoiceCount)/\(ui.tracks.count) Vozes Ativas",
                        popoverWidth: 540,
                        popoverMaxHeight: 480
                    ),
                    SayrCommandSegment(
                        id: 3,
                        icon: "metronome",
                        kicker: SayrStrings.t("capsule.ensemble.tempo", lang: state.appLanguage),
                        value: "\(state.bpm) BPM · \(ui.showNoteNames ? "Notas" : "Graus")",
                        popoverWidth: 440,
                        popoverMaxHeight: 420
                    )
                ],
                controller: capsule
            ) { idx in
                ensemblePopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .zIndex(60)

            // Main Open-Air Chamber Stage + Harmonic Rail + 5-Voice Sculptural Matrix
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 10) {
                    // 1. Sculptural Chamber Resonance Stage (Metal Dream-Matter + 5 Live Acoustic Voices)
                    chamberResonanceStage(palette: p, arch: arch)
                        .padding(.horizontal, 14)

                    // 2. Centered Single-Row Stage Action Pill Strip
                    ensembleStageToolbar(palette: p, arch: arch)
                        .padding(.horizontal, 14)

                    // 3. 8-Bar Harmonic Modulation Rail (Compassos C1–C8)
                    modulationBarRail(palette: p, arch: arch)
                        .padding(.horizontal, 14)

                    // 4. 5-Voice Sculptural Step Matrix (32 Steps = 8 Bars × 4 Beats)
                    ensembleTrackMatrix(palette: p, arch: arch)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 18)
                }
            }
        }
        .onDisappear {
            ui.stop()
        }
    }

    // MARK: - 4-Segment Command Capsule Popovers

    @ViewBuilder
    private func ensemblePopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Arranjo & Repertório
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Arranjos de Câmara Curados", palette: p) {
                    VStack(spacing: 6) {
                        ForEach(TakhtArrangementPreset.builtInPresets) { preset in
                            let isSelected = ui.selectedPresetId == preset.id
                            Button {
                                ui.loadPreset(preset)
                                state.bpm = preset.bpm
                                state.whisper("Sayr Ensemble: \(preset.title)")
                                capsule.close()
                            } label: {
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(isSelected ? p.brass : p.muted.opacity(0.35))
                                        .frame(width: 8, height: 8)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(preset.title)
                                            .font(.system(size: 11.5, weight: isSelected ? .bold : .semibold))
                                            .foregroundStyle(isSelected ? p.brass : p.ink)
                                        Text(preset.subtitle)
                                            .font(.system(size: 10))
                                            .foregroundStyle(p.muted)
                                            .lineLimit(2)
                                    }
                                    Spacer()
                                    Text("\(preset.bpm) BPM")
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelected ? p.brass.opacity(p.isLight ? 0.14 : 0.18) : p.control.opacity(0.55))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isSelected ? p.brass.opacity(0.55) : p.line.opacity(0.35), lineWidth: 0.9)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                SayrPopoverField("Ações Rápidas da Grade", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Restaurar Preset", isActive: false, palette: p) {
                            ui.loadPreset(ui.activePreset)
                            state.whisper("Arranjo restaurado: \(ui.activePreset.title)")
                        }
                        SayrPopoverChip("Limpar Todas as Vozes", isActive: false, palette: p, accent: p.micro) {
                            ui.clearAllTracks()
                            state.whisper("Grade limpa — clique nas células para compor")
                        }
                    }
                }
            }

        case 1: // Modulação por Compasso
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Compasso Selecionado (C1–C8)", palette: p) {
                    HStack(spacing: 5) {
                        ForEach(ui.bars.indices, id: \.self) { idx in
                            let sel = idx == ui.selectedBarIndex
                            SayrPopoverChip("C\(idx + 1)", isActive: sel, palette: p) {
                                ui.selectedBarIndex = idx
                            }
                        }
                    }
                }

                if ui.bars.indices.contains(ui.selectedBarIndex) {
                    let bar = ui.bars[ui.selectedBarIndex]
                    HStack(spacing: 12) {
                        SayrPopoverField("Modo / Maqam (C\(ui.selectedBarIndex + 1))", palette: p) {
                            Picker("Modo", selection: Binding(
                                get: { bar.maqamId },
                                set: { newId in
                                    ui.bars[ui.selectedBarIndex].maqamId = newId
                                    let mName = state.allMaqamat.first(where: { $0.id == newId })?.name ?? newId.capitalized
                                    let rName = MicrotonalTheory.pitchClassLabel(forQuarterTone: ui.bars[ui.selectedBarIndex].rootQ)
                                    ui.bars[ui.selectedBarIndex].label = "\(mName) \(rName)"
                                }
                            )) {
                                ForEach(state.allMaqamat) { m in
                                    Text(m.name).tag(m.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        SayrPopoverField("Tônica (C\(ui.selectedBarIndex + 1))", palette: p) {
                            Picker("Tônica", selection: Binding(
                                get: { bar.rootQ },
                                set: { newRoot in
                                    ui.bars[ui.selectedBarIndex].rootQ = newRoot
                                    let mName = state.allMaqamat.first(where: { $0.id == ui.bars[ui.selectedBarIndex].maqamId })?.name ?? "Modal"
                                    let rName = MicrotonalTheory.pitchClassLabel(forQuarterTone: newRoot)
                                    ui.bars[ui.selectedBarIndex].label = "\(mName) \(rName)"
                                }
                            )) {
                                ForEach(MicrotonalTheory.roots) { root in
                                    Text(root.label).tag(root.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }

                SayrPopoverField("Sincronizar com o Estúdio Atual", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Aplicar \(state.currentMaqam.name) \(state.currentRoot.label) a C\(ui.selectedBarIndex + 1)", isActive: false, palette: p) {
                            guard ui.bars.indices.contains(ui.selectedBarIndex) else { return }
                            ui.bars[ui.selectedBarIndex].maqamId = state.currentMaqam.id
                            ui.bars[ui.selectedBarIndex].rootQ = state.rootQ
                            ui.bars[ui.selectedBarIndex].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                        }
                        SayrPopoverChip("Aplicar a Todos os 8 Compassos", isActive: false, palette: p, accent: p.accentBlue) {
                            for idx in ui.bars.indices {
                                ui.bars[idx].maqamId = state.currentMaqam.id
                                ui.bars[idx].rootQ = state.rootQ
                                ui.bars[idx].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                            }
                            state.whisper("8 compassos alinhados em \(state.currentMaqam.name) \(state.currentRoot.label)")
                        }
                    }
                }
            }

        case 2: // Vozes & Timbres
            VStack(alignment: .leading, spacing: 10) {
                SayrPopoverField("Instrumentação das 5 Vozes", palette: p) {
                    VStack(spacing: 7) {
                        ForEach(ui.tracks.indices, id: \.self) { idx in
                            let tr = ui.tracks[idx]
                            let accent = voiceAccentColor(for: tr.role, palette: p)
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(accent)
                                    .frame(width: 8, height: 8)
                                Text(tr.role.shortName)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(p.ink)
                                    .frame(width: 72, alignment: .leading)

                                if tr.role == .iqa {
                                    Text("Darbuka / Riqq (Ciclo)")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(p.muted)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                } else {
                                    Picker("Timbre", selection: Binding(
                                        get: { ui.tracks[idx].timbre },
                                        set: { ui.tracks[idx].timbre = $0 }
                                    )) {
                                        ForEach(AcousticTimbre.allCases) { timbre in
                                            Text(timbre.name).tag(timbre)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }

                                Slider(value: $ui.tracks[idx].volume, in: 0.0...1.0)
                                    .controlSize(.mini)
                                    .tint(accent)
                                    .frame(width: 84)
                            }
                        }
                    }
                }
            }

        default: // Andamento & Exportação
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverField("Andamento do Ensemble (\(state.bpm) BPM)", palette: p) {
                    Slider(
                        value: Binding(
                            get: { Double(state.bpm) },
                            set: {
                                state.bpm = Int($0.rounded())
                                if ui.isPlaying { restartPlaybackTimer() }
                            }
                        ),
                        in: 48...180,
                        step: 1
                    )
                    .tint(p.brass)
                }

                SayrPopoverField("Exibição das Células", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Nomes das Notas (C, D, E♭)", isActive: ui.showNoteNames, palette: p) {
                            ui.showNoteNames = true
                        }
                        SayrPopoverChip("Graus da Escala (1–7)", isActive: !ui.showNoteNames, palette: p) {
                            ui.showNoteNames = false
                        }
                    }
                }

                SayrPopoverField("Exportação & Estúdio", palette: p) {
                    HStack(spacing: 8) {
                        SayrPopoverChip("Exportar MusicXML 4.0", isActive: false, palette: p) {
                            capsule.close()
                            exportEnsembleMusicXML()
                        }
                        SayrPopoverChip("Abrir Mixer DSP", isActive: state.mixerSheetOpen, palette: p, accent: p.accentBlue) {
                            capsule.close()
                            state.mixerSheetOpen = true
                        }
                    }
                }
            }
        }
    }

    // MARK: - 1. Sculptural Chamber Resonance Stage (Open-Air Atelier Canvas)

    private func chamberResonanceStage(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let activeBarIdx = ui.currentStep >= 0 ? min(ui.bars.count - 1, ui.currentStep / 4) : ui.selectedBarIndex
        let activeBar = ui.bars.indices.contains(activeBarIdx) ? ui.bars[activeBarIdx] : nil
        let stageEnergy = min(1.0, max(Double(state.telemetry.rmsLevel) * 2.2, ui.isPlaying ? 0.34 : 0.08))

        return GeometryReader { geo in
            ZStack {
                // Ambient Metal Dream-Matter / Harmonic Field Backdrop
                if SayrMetalRuntime.shared.isHarmonicFieldAvailable {
                    SayrDreamFieldMetalView(
                        atmosphere: state.soundBodyAtmosphere,
                        nodalOverlay: state.showHarmonicNodesOverlay,
                        normalizedFocus: CGPoint(x: 0.5, y: 0.54),
                        energy: stageEnergy,
                        palette: p
                    )
                    .allowsHitTesting(false)
                } else if SayrMetalRuntime.shared.isDreamMatterAvailable {
                    SayrDreamMatterMetalView(
                        normalizedFocus: CGPoint(x: 0.5, y: 0.54),
                        energy: stageEnergy,
                        palette: p
                    )
                    .allowsHitTesting(false)
                } else {
                    Ellipse()
                        .fill(
                            RadialGradient(
                                colors: [p.stageSpot, p.stageSpot.opacity(0.18), Color.clear],
                                center: .center,
                                startRadius: 16,
                                endRadius: max(geo.size.width, geo.size.height) * 0.55
                            )
                        )
                        .allowsHitTesting(false)
                }

                // 60fps Sculptural Chamber Arc & Voice Resonance Filaments
                TimelineView(.animation(minimumInterval: ui.isPlaying ? (1.0 / 60.0) : (1.0 / 15.0))) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        drawChamberStageCanvas(ctx: &ctx, size: size, now: now, palette: p)
                    }
                    .drawingGroup()
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        handleStageTap(at: location, in: geo.size)
                    }
                }

                // Top-left poetic atelier title & current modulation badge
                VStack {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SAYR ENSEMBLE")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .tracking(2.0)
                                .foregroundStyle(p.brass)
                            Text(ui.activePreset.title)
                                .font(.system(size: 13.5, weight: .semibold, design: .serif))
                                .foregroundStyle(p.ink)
                        }

                        Spacer()

                        if let bar = activeBar {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(ui.isPlaying ? p.statusOk : p.brass.opacity(0.72))
                                    .frame(width: 6.5, height: 6.5)
                                Text("Compasso \(activeBarIdx + 1)/8 · \(bar.label)")
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.ink)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .sayrSmokeGlass(
                                palette: p,
                                cornerRadius: 999,
                                material: .hudWindow,
                                tintOpacity: p.isLight ? 0.66 : 0.52,
                                borderAccent: p.brass.opacity(0.42),
                                shadowRadius: 8
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 11)
                    Spacer()
                }
                .allowsHitTesting(false)
            }
        }
        .frame(height: 126)
        .clipped()
        .sayrStageWell(palette: p, arch: arch)
    }

    private func chamberVoicePositions(in size: CGSize) -> [CGPoint] {
        let cx = size.width * 0.5
        let cy = size.height * 0.72
        let rx = min(size.width * 0.36, 320.0)
        let ry = min(size.height * 0.40, 44.0)
        let angles: [Double] = [-0.82 * .pi, -0.66 * .pi, -0.50 * .pi, -0.34 * .pi, -0.18 * .pi]
        return angles.map { ang in
            CGPoint(x: cx + CGFloat(cos(ang)) * rx, y: cy + CGFloat(sin(ang)) * ry)
        }
    }

    private func drawChamberStageCanvas(ctx: inout GraphicsContext, size: CGSize, now: TimeInterval, palette p: SayrPalette) {
        let focal = CGPoint(x: size.width * 0.5, y: size.height * 0.78)
        let positions = chamberVoicePositions(in: size)
        let hasSolo = ui.tracks.contains(where: { $0.solo })

        // Subtle sculptural chamber arc connecting the 5 acoustic stations
        if positions.count >= 2 {
            var arcPath = Path()
            arcPath.move(to: positions[0])
            for i in 1..<positions.count {
                arcPath.addLine(to: positions[i])
            }
            ctx.stroke(
                arcPath,
                with: .color(p.brass.opacity(p.isLight ? 0.22 : 0.28)),
                style: StrokeStyle(lineWidth: 1.0, dash: [4, 4])
            )
        }

        // Central resonance focal ring + 32-step subtle progress arc
        let coreR: CGFloat = 18.0
        let stepFrac = ui.currentStep >= 0 ? CGFloat(ui.currentStep + 1) / 32.0 : 0.0
        ctx.fill(
            Path(ellipseIn: CGRect(x: focal.x - coreR * 1.9, y: focal.y - coreR * 1.9, width: coreR * 3.8, height: coreR * 3.8)),
            with: .radialGradient(
                Gradient(colors: [p.brass.opacity(ui.isPlaying ? 0.28 : 0.14), Color.clear]),
                center: focal,
                startRadius: 2,
                endRadius: coreR * 1.9
            )
        )
        ctx.stroke(
            Path(ellipseIn: CGRect(x: focal.x - coreR, y: focal.y - coreR, width: coreR * 2, height: coreR * 2)),
            with: .color(p.line.opacity(0.55)),
            lineWidth: 1.2
        )
        if stepFrac > 0 {
            var prog = Path()
            prog.addArc(
                center: focal,
                radius: coreR,
                startAngle: .degrees(-90),
                endAngle: .degrees(-90 + Double(stepFrac) * 360.0),
                clockwise: false
            )
            ctx.stroke(prog, with: .color(p.brass), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        }
        let stepTxt = ui.currentStep >= 0 ? "\(ui.currentStep + 1)" : "24"
        ctx.draw(
            Text(stepTxt)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(p.brass),
            at: focal
        )

        // Draw 5 voice medallions & live acoustic filaments
        for (idx, tr) in ui.tracks.enumerated() where idx < positions.count {
            let pt = positions[idx]
            let accent = voiceAccentColor(for: tr.role, palette: p)
            let isAudible = !tr.muted && (!hasSolo || tr.solo)
            let lastHit = ui.voiceHitTimestamps[tr.id] ?? 0
            let dt = now - lastHit
            let hitEnergy = (dt >= 0 && dt < 0.75) ? max(0.0, 1.0 - dt / 0.75) : 0.0

            // Luminous filament connecting voice medallion to chamber focal point
            var filament = Path()
            filament.move(to: pt)
            let mid = CGPoint(x: (pt.x + focal.x) * 0.5, y: min(pt.y, focal.y) + 12)
            filament.addQuadCurve(to: focal, control: mid)
            ctx.stroke(
                filament,
                with: .color(accent.opacity(isAudible ? (0.16 + hitEnergy * 0.62) : 0.06)),
                lineWidth: isAudible ? (1.1 + CGFloat(hitEnergy) * 2.0) : 0.8
            )

            // Expanding ripple ring when voice triggers
            if hitEnergy > 0.02 && isAudible {
                let rWave = 14.0 + CGFloat(1.0 - hitEnergy) * 24.0
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: pt.x - rWave, y: pt.y - rWave, width: rWave * 2, height: rWave * 2)),
                    with: .color(accent.opacity(hitEnergy * 0.78)),
                    lineWidth: 1.8
                )
            }

            // Medallion jewel
            let nodeR: CGFloat = 13.5 + CGFloat(hitEnergy) * 2.5
            let nodeRect = CGRect(x: pt.x - nodeR, y: pt.y - nodeR, width: nodeR * 2, height: nodeR * 2)
            ctx.fill(
                Path(ellipseIn: nodeRect),
                with: .radialGradient(
                    Gradient(colors: [
                        isAudible ? accent.opacity(0.92) : p.control.opacity(0.75),
                        isAudible ? accent.opacity(0.42) : p.ground.opacity(0.85)
                    ]),
                    center: CGPoint(x: pt.x - 3, y: pt.y - 3),
                    startRadius: 1,
                    endRadius: nodeR * 1.2
                )
            )
            ctx.stroke(
                Path(ellipseIn: nodeRect),
                with: .color(isAudible ? p.luthier.rosetteRing.opacity(0.88) : p.line.opacity(0.45)),
                lineWidth: tr.solo ? 2.2 : 1.3
            )

            // Role initial inside jewel + full name beneath
            let initial = String(tr.role.shortName.prefix(1)).uppercased()
            ctx.draw(
                Text(initial)
                    .font(.system(size: 10.5, weight: .bold, design: .serif))
                    .foregroundStyle(isAudible ? Color(hex: 0xFFFDF8) : p.muted),
                at: pt
            )
            ctx.draw(
                Text(tr.role.shortName)
                    .font(.system(size: 9.5, weight: isAudible ? .semibold : .regular))
                    .foregroundStyle(isAudible ? p.ink.opacity(0.90) : p.muted.opacity(0.55)),
                at: CGPoint(x: pt.x, y: pt.y + nodeR + 10.5)
            )
        }
    }

    private func handleStageTap(at location: CGPoint, in size: CGSize) {
        let positions = chamberVoicePositions(in: size)
        for (idx, pt) in positions.enumerated() where idx < ui.tracks.count {
            if hypot(location.x - pt.x, location.y - pt.y) <= 22.0 {
                // Audition the voice's first active note (or root) and register visual ripple
                let tr = ui.tracks[idx]
                let step = tr.stepDegrees.firstIndex(where: { $0 != nil }) ?? 0
                if tr.stepDegrees[step] != nil {
                    triggerTrackStep(track: tr, stepIndex: step)
                } else {
                    var previewTrack = tr
                    previewTrack.stepDegrees[0] = 0
                    triggerTrackStep(track: previewTrack, stepIndex: 0)
                }
                return
            }
        }
    }

    // MARK: - 2. Centered Single-Row Stage Action Toolbar

    private func ensembleStageToolbar(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let strip = HStack(spacing: 7) {
            Button {
                togglePlayback()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: ui.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text(ui.isPlaying ? "Parar Ensemble" : "Tocar Ensemble")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(p.ground)
                .padding(.horizontal, 13)
                .padding(.vertical, 5.5)
                .background(Capsule().fill(ui.isPlaying ? p.micro : p.statusOk))
            }
            .buttonStyle(.plain)

            Divider().frame(height: 16).overlay(p.line)

            SayrStageToolbarPill(
                title: ui.showNoteNames ? "Notas" : "Graus",
                icon: "music.note",
                isActive: ui.showNoteNames,
                palette: p,
                arch: arch
            ) {
                ui.showNoteNames.toggle()
            }

            // Compact BPM Stepper
            HStack(spacing: 4) {
                Button {
                    state.bpm = max(48, state.bpm - 4)
                    if ui.isPlaying { restartPlaybackTimer() }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.brass)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(p.control))
                }
                .buttonStyle(.plain)

                Text("\(state.bpm) BPM")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.ink)
                    .frame(minWidth: 54)

                Button {
                    state.bpm = min(180, state.bpm + 4)
                    if ui.isPlaying { restartPlaybackTimer() }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.brass)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(p.control))
                }
                .buttonStyle(.plain)
            }

            Divider().frame(height: 16).overlay(p.line)

            SayrStageToolbarPill(
                title: "MusicXML",
                icon: "square.and.arrow.up",
                isActive: false,
                accent: p.accentBlue,
                palette: p,
                arch: arch
            ) {
                exportEnsembleMusicXML()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.58 : 0.46,
            shadowRadius: 10
        )

        return ViewThatFits(in: .horizontal) {
            strip.frame(maxWidth: .infinity, alignment: .center)
            ScrollView(.horizontal, showsIndicators: false) {
                strip.padding(.horizontal, 8)
            }
        }
    }

    // MARK: - 3. 8-Bar Harmonic Modulation Rail (Compassos C1–C8)

    private func modulationBarRail(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let activeBar = ui.currentStep >= 0 ? (ui.currentStep / 4) : -1
        return HStack(spacing: 7) {
            VStack(alignment: .leading, spacing: 2) {
                Text("MODULAÇÃO")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)
                Text("8 Compassos · 24-TET")
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
            }
            .frame(width: 176, alignment: .leading)

            ForEach(ui.bars.indices, id: \.self) { barIdx in
                let bar = ui.bars[barIdx]
                let isCurrent = (barIdx == activeBar)
                let isSelected = (barIdx == ui.selectedBarIndex)
                Menu {
                    ForEach(quickModulations, id: \.id) { mod in
                        Button("\(mod.name) em \(MicrotonalTheory.pitchClassLabel(forQuarterTone: bar.rootQ))") {
                            ui.bars[barIdx].maqamId = mod.id
                            ui.bars[barIdx].label = "\(mod.name) \(MicrotonalTheory.pitchClassLabel(forQuarterTone: bar.rootQ))"
                            ui.selectedBarIndex = barIdx
                        }
                    }
                    Divider()
                    Button("Usar Modo Atual (\(state.currentMaqam.name) \(state.currentRoot.label))") {
                        ui.bars[barIdx].maqamId = state.currentMaqam.id
                        ui.bars[barIdx].rootQ = state.rootQ
                        ui.bars[barIdx].label = "\(state.currentMaqam.name) \(state.currentRoot.label)"
                        ui.selectedBarIndex = barIdx
                    }
                } label: {
                    VStack(spacing: 2.5) {
                        HStack(spacing: 4) {
                            Text("C\(barIdx + 1)")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(isCurrent ? p.ground : p.brass)
                            if isCurrent {
                                Circle()
                                    .fill(p.ground)
                                    .frame(width: 4.5, height: 4.5)
                            }
                        }
                        Text(bar.label)
                            .font(.system(size: 9.8, weight: .semibold))
                            .foregroundStyle(isCurrent ? p.ground : p.ink)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6.5)
                    .padding(.horizontal, 4)
                    .background(
                        RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                            .fill(isCurrent ? p.brass : p.ink.opacity(p.isLight ? 0.045 : 0.065))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: arch.controlRadius, style: .continuous)
                            .stroke(
                                isCurrent ? p.brass : (isSelected ? p.brass.opacity(0.45) : p.line.opacity(0.28)),
                                lineWidth: isCurrent ? 1.2 : 0.85
                            )
                    )
                }
                .menuStyle(.borderlessButton)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: arch.cardRadius,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.64 : 0.48
        )
    }

    // MARK: - 4. 5-Voice Sculptural Step Matrix (32 Steps = 8 Bars × 4 Beats)

    private func ensembleTrackMatrix(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let hasSolo = ui.tracks.contains(where: { $0.solo })
        return VStack(spacing: 8) {
            ForEach(ui.tracks.indices, id: \.self) { tIdx in
                let track = ui.tracks[tIdx]
                let accent = voiceAccentColor(for: track.role, palette: p)
                let isAudible = !track.muted && (!hasSolo || track.solo)

                HStack(spacing: 10) {
                    // Sculptural Voice Header & Mixer
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(isAudible ? accent : p.muted.opacity(0.35))
                                .frame(width: 8, height: 8)
                            Text(track.role.shortName)
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(isAudible ? p.ink : p.muted)
                            Spacer(minLength: 2)

                            Button("M") {
                                ui.tracks[tIdx].muted.toggle()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(track.muted ? p.ground : p.muted)
                            .frame(width: 21, height: 18)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.muted ? p.micro : p.control))

                            Button("S") {
                                ui.tracks[tIdx].solo.toggle()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(track.solo ? p.ground : p.muted)
                            .frame(width: 21, height: 18)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.solo ? p.brass : p.control))

                            Button {
                                ui.clearTrack(at: tIdx)
                            } label: {
                                Image(systemName: "eraser")
                                    .font(.system(size: 9))
                                    .foregroundStyle(p.muted.opacity(0.75))
                                    .frame(width: 18, height: 18)
                            }
                            .buttonStyle(.plain)
                            .help("Limpar trilha \(track.role.shortName)")
                        }

                        HStack(spacing: 6) {
                            Text(track.role == .iqa ? "Darbuka / Riqq" : track.timbre.shortName)
                                .font(.system(size: 9.2, weight: .medium))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                            Slider(value: $ui.tracks[tIdx].volume, in: 0.0...1.0)
                                .controlSize(.mini)
                                .tint(accent)
                        }
                    }
                    .frame(width: 176)

                    // 8 Bar Chambers × 4 Beats = 32 Sculpted Cabochon Cells
                    HStack(spacing: 5) {
                        ForEach(0..<8, id: \.self) { barIdx in
                            let isBarEven = (barIdx % 2 == 0)
                            HStack(spacing: 2.5) {
                                ForEach(0..<4, id: \.self) { beat in
                                    let stepIdx = barIdx * 4 + beat
                                    let deg = stepIdx < track.stepDegrees.count ? track.stepDegrees[stepIdx] : nil
                                    let isPlayhead = (stepIdx == ui.currentStep)
                                    let cellInfo = cellDisplay(track: track, barIdx: barIdx, degree: deg, palette: p, accent: accent)

                                    Button {
                                        cycleCell(trackIndex: tIdx, stepIndex: stepIdx)
                                    } label: {
                                        Text(cellInfo.label)
                                            .font(.system(size: deg != nil ? 9.4 : 9.0, weight: deg != nil ? .bold : .regular, design: .monospaced))
                                            .foregroundStyle(isPlayhead ? p.ground : cellInfo.fg)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.72)
                                            .frame(maxWidth: .infinity, minHeight: 36)
                                            .background(
                                                RoundedRectangle(cornerRadius: min(7, arch.controlRadius), style: .continuous)
                                                    .fill(
                                                        isPlayhead
                                                            ? accent
                                                            : (deg != nil
                                                                ? cellInfo.bg.opacity(isAudible ? 0.24 : 0.08)
                                                                : p.ink.opacity(isBarEven ? (p.isLight ? 0.045 : 0.055) : (p.isLight ? 0.025 : 0.030)))
                                                    )
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: min(7, arch.controlRadius), style: .continuous)
                                                    .stroke(
                                                        isPlayhead
                                                            ? p.luthier.rosetteRing
                                                            : (deg != nil ? cellInfo.border.opacity(isAudible ? 0.72 : 0.22) : Color.clear),
                                                        lineWidth: isPlayhead ? 1.3 : (cellInfo.isRoot ? 1.2 : 0.85)
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(2.5)
                            .background(
                                RoundedRectangle(cornerRadius: min(9, arch.controlRadius + 1), style: .continuous)
                                    .fill(p.ink.opacity(isBarEven ? 0.018 : 0.0))
                            )
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .sayrSmokeGlass(
                    palette: p,
                    cornerRadius: arch.cardRadius,
                    material: .hudWindow,
                    tintOpacity: p.isLight ? 0.62 : 0.48,
                    borderAccent: track.solo ? p.brass.opacity(0.55) : nil
                )
            }
        }
    }

    // MARK: - Voice Palette & Cell Resolution Helpers

    private func voiceAccentColor(for role: TakhtTrackRole, palette p: SayrPalette) -> Color {
        switch role {
        case .oud: return p.brass
        case .ney: return p.micro
        case .bass: return p.statusOk
        case .bowed: return p.accentBlue
        case .iqa: return p.luthier.ghammazGem
        }
    }

    private func cellDisplay(
        track: TakhtTrack,
        barIdx: Int,
        degree: Int?,
        palette p: SayrPalette,
        accent: Color
    ) -> (label: String, fg: Color, bg: Color, border: Color, isRoot: Bool) {
        guard let d = degree else {
            return ("·", p.muted.opacity(0.38), .clear, .clear, false)
        }
        if track.role == .iqa {
            switch d {
            case 0: return ("D", p.brass, p.brass, p.luthier.rosetteRing, true)
            case 1: return ("T", p.luthier.sadaf, p.luthier.sadaf, p.luthier.sadaf, false)
            default: return ("K", p.micro, p.micro, p.micro, false)
            }
        }
        let bar = ui.bars.indices.contains(barIdx) ? ui.bars[barIdx] : ui.bars[0]
        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let relQ = steps[d % steps.count]
        let isRoot = (relQ == 0)
        let isMicro = (relQ % 2 != 0)
        let absQ = track.role.defaultOctaveBaseQ + bar.rootQ + relQ
        let label = ui.showNoteNames
            ? MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
            : "\(d + 1)"
        let fg: Color = isRoot ? p.luthier.rootGem : (isMicro ? p.micro : accent)
        let bg: Color = isRoot ? p.luthier.rootGem : (isMicro ? p.micro : accent)
        let border: Color = isRoot ? p.luthier.rosetteRing : (isMicro ? p.micro : accent)
        return (label, fg, bg, border, isRoot)
    }

    // MARK: - Playback, Editing & MusicXML 4.0 Export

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
        playStep(0)
        restartPlaybackTimer()
    }

    private func restartPlaybackTimer() {
        ui.timer?.invalidate()
        let stepSec = (60.0 / Double(max(40, state.bpm))) * 0.5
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

    private func playStep(_ step: Int) {
        ui.currentStep = step
        let hasSolo = ui.tracks.contains(where: { $0.solo })
        for track in ui.tracks {
            if track.muted { continue }
            if hasSolo && !track.solo { continue }
            triggerTrackStep(track: track, stepIndex: step)
        }
    }

    private func triggerTrackStep(track: TakhtTrack, stepIndex: Int) {
        guard stepIndex < track.stepDegrees.count, let deg = track.stepDegrees[stepIndex] else { return }
        let barIdx = min(ui.bars.count - 1, max(0, stepIndex / 4))
        let bar = ui.bars[barIdx]
        ui.registerVoiceHit(trackId: track.id)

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

    private func exportEnsembleMusicXML() {
        var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        xml += "<score-partwise version=\"4.0\">\n  <work><work-title>Sayr Ensemble — \(ui.activePreset.title)</work-title></work>\n  <part-list>\n"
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
        panel.nameFieldStringValue = "sayr-ensemble-\(ui.selectedPresetId).musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            state.writeTextWithFeedback(xml, to: url, successMessage: "Arranjo Sayr Ensemble salvo: \(url.lastPathComponent)")
        }
    }
}
