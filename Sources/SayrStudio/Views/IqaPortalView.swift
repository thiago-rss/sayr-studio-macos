import Combine
import SwiftUI

private final class IqaPortalUI: ObservableObject {
    @Published var stageMode: Int = 0 // 0 = Roda 360°, 1 = Matriz DrumLab
    @Published var deckOpen: Bool = false
    @Published var deckTab: Int = 0 // 0 = Catálogo (19), 1 = Criador de Ciclos, 2 = Mixer por Peça
}

struct IqaPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var capsule = SayrCapsuleController()
    @StateObject private var ui = IqaPortalUI()

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let iqa = (state.iqaSequencerAB && state.iqaActiveSlotB) ? state.secondaryIqa : state.currentIqa
        let beats = state.activeIqaBeats
        let activeFormId = state.effectiveOudFormId
        let formOpt = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(alignment: .leading, spacing: 10) {
            // Compact Editorial Header + Floating Stage Mode & Deck Pills
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text("SAYR IQA' STUDIO · \(iqa.name.uppercased()) (\(beats.count)/\(iqa.meterLabel.split(separator: "/").last ?? "4"))")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(p.brass)
                        if state.iqaSequencerAB {
                            Text(state.iqaActiveSlotB ? "PADRÃO B" : "PADRÃO A")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(state.iqaActiveSlotB ? p.micro : p.brass))
                                .foregroundStyle(state.iqaActiveSlotB ? Color(hex: 0xFFFDF8) : p.ground)
                        }
                    }
                    Text(iqa.notePt.isEmpty ? "Roda rítmica 360° com percussão física, polirritmia e sequenciador A→B" : iqa.notePt)
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                // Floating Pill Stage Mode Switcher (Roda 360° vs Matriz DrumLab)
                HStack(spacing: 2) {
                    stageModePill("Roda 360°", icon: "circle.dashed.inset.filled", active: ui.stageMode == 0, palette: p) {
                        withAnimation(.easeOut(duration: 0.16)) { ui.stageMode = 0 }
                    }
                    stageModePill("Matriz DrumLab", icon: "square.grid.4x3.fill", active: ui.stageMode == 1, palette: p) {
                        withAnimation(.easeOut(duration: 0.16)) { ui.stageMode = 1 }
                    }
                }
                .padding(3)
                .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { ui.deckOpen.toggle() }
                } label: {
                    Label(ui.deckOpen ? "Ocultar Painel" : "Catálogo & Criador", systemImage: "slider.horizontal.below.rectangle")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(ui.deckOpen ? p.brass.opacity(0.22) : p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                        .overlay(Capsule().stroke(ui.deckOpen ? p.brass.opacity(0.75) : p.line.opacity(0.45), lineWidth: 0.8))
                        .foregroundStyle(ui.deckOpen ? p.brass : p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.toggleTransport()
                } label: {
                    Label(state.transportRunning ? "Pausar" : "Iniciar", systemImage: state.transportRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(state.transportRunning ? p.micro : p.brass))
                        .foregroundStyle(state.transportRunning ? Color(hex: 0xFFFDF8) : p.ground)
                }
                .buttonStyle(.plain)
            }

            // Central 4-Selector Floating Command Capsule
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "circle.dashed.inset.filled", kicker: "Ritmo & Ciclo", value: "\(iqa.name) (\(beats.count) passos)"),
                    SayrCommandSegment(id: 1, icon: "metronome", kicker: "Tempo & Groove", value: "\(state.bpm) BPM · \(Int(state.iqaSwingAmount * 100))% balanço"),
                    SayrCommandSegment(id: 2, icon: "sparkles", kicker: "Variações & Forma", value: "\(state.iqaOrnamented ? "Ornamentado" : "Base") · \(formOpt.label)"),
                    SayrCommandSegment(id: 3, icon: "waveform", kicker: "Drone & Exportar", value: state.droneEnabled ? "Drone \(state.currentRoot.label)" : "MIDI & Mixer")
                ],
                controller: capsule
            ) { idx in
                iqaPopoverContent(index: idx, palette: p)
            }
            .zIndex(50)

            // Open-Air Protagonist Stage (Zero Square Box — Wheel floats over radial spotlight)
            Group {
                if ui.stageMode == 0 {
                    rhythmicWheelStage(iqa: iqa, beats: beats, activeFormId: activeFormId, palette: p, arch: arch)
                } else {
                    drumLabMatrixStage(iqa: iqa, beats: beats, palette: p, arch: arch)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .sayrStageWell(palette: p, arch: arch)
            .zIndex(5)

            // Floating Legend + Interactive Audition Pads Bar
            HStack(spacing: 8) {
                auditionPad(title: "Dum (1)", kind: .dum, color: p.luthier.rootGem)
                auditionPad(title: "Tak (2)", kind: .tak, color: p.luthier.microGem)
                auditionPad(title: "Ka (3)", kind: .ka, color: p.accentBlue)
                Button {
                    state.audio.triggerRiqq(velocity: 0.85)
                } label: {
                    Text("Pandeiro (4)")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 10) {
                    legendDot("Dum (Grave)", color: p.luthier.rootGem, palette: p)
                    legendDot("Tak (Borda)", color: p.luthier.microGem, palette: p)
                    legendDot("Ka (Orn.)", color: p.accentBlue, palette: p)
                    legendDot("Es (Pausa)", color: p.muted.opacity(0.55), palette: p)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                .overlay(Capsule().stroke(p.line.opacity(0.42), lineWidth: 0.8))
            }

            // Collapsible Frosted-Glass Bottom Studio Deck (Catálogo 19 + Criador de Ciclos + Mixer)
            if ui.deckOpen {
                iqaBottomDeck(palette: p, arch: arch)
                    .frame(height: 190)
                    .transition(.opacity)
            }
        }
        .padding(16)
    }

    // MARK: - Stage Mode 0: Open-Air 360° Rhythmic Wheel

    private func rhythmicWheelStage(
        iqa: IqaPattern,
        beats: [IqaBeatKind],
        activeFormId: String,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let size = max(200, min(geo.size.width, geo.size.height) * 0.96)
                HStack {
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(RadialGradient(colors: [p.stageSpot, Color.clear], center: .center, startRadius: 10, endRadius: size * 0.62))
                            .frame(width: size * 1.15, height: size * 1.15)
                            .allowsHitTesting(false)

                        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                            let now = timeline.date.timeIntervalSinceReferenceDate
                            Canvas { ctx, sz in
                                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                                let outerR = min(sz.width, sz.height) * 0.42
                                let beadR = outerR * 0.84
                                let skinR = outerR * 0.66
                                let count = max(1, beats.count)
                                let activeIdx = state.transportRunning ? (state.currentIqaStep % count) : -1
                                let activeKind = activeIdx >= 0 ? beats[activeIdx] : .rest

                                let dtHit = now - state.lastDrumHitAt
                                let hasWave = dtHit >= 0 && dtHit < 0.72
                                let pulse: CGFloat = hasWave ? CGFloat(max(0.0, 1.0 - dtHit / 0.72)) : 0.0

                                SayrArtisticFormRenderer.drawAbstractIqaAura(
                                    ctx: &ctx,
                                    formId: activeFormId,
                                    palette: p,
                                    center: center,
                                    radius: outerR,
                                    pulse: pulse
                                )

                                // Sculptural compass ticks around outer bezel (Web wheel-stage parity)
                                for tick in 0..<24 {
                                    let a = -Double.pi / 2.0 + (Double(tick) / 24.0) * 2.0 * Double.pi
                                    let major = tick % 6 == 0
                                    var tPath = Path()
                                    tPath.move(to: CGPoint(x: center.x + cos(a) * (outerR + 2), y: center.y + sin(a) * (outerR + 2)))
                                    tPath.addLine(to: CGPoint(x: center.x + cos(a) * (outerR + (major ? 10 : 5)), y: center.y + sin(a) * (outerR + (major ? 10 : 5))))
                                    ctx.stroke(tPath, with: .color(p.brass.opacity(major ? 0.62 : 0.28)), lineWidth: major ? 1.5 : 0.9)
                                }

                                let bezel = Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
                                ctx.fill(bezel, with: .radialGradient(
                                    Gradient(colors: [p.luthier.ebonyLight, p.luthier.ebonyDark]),
                                    center: center,
                                    startRadius: skinR,
                                    endRadius: outerR
                                ))
                                ctx.stroke(bezel, with: .color(p.luthier.rosetteRing.opacity(0.85)), lineWidth: 2.2)

                                for idx in 0..<count {
                                    let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                                    var spoke = Path()
                                    spoke.move(to: CGPoint(x: center.x + cos(angle) * skinR, y: center.y + sin(angle) * skinR))
                                    spoke.addLine(to: CGPoint(x: center.x + cos(angle) * outerR, y: center.y + sin(angle) * outerR))
                                    ctx.stroke(spoke, with: .color(p.luthier.rosetteRing.opacity(0.22)), lineWidth: 1)

                                    let hasRiqq = (state.iqaPolyrhythmLayer == 1)
                                        || (state.iqaPolyrhythmLayer == 2 && idx % 2 == 1)
                                        || (state.iqaPolyrhythmLayer == 3 && idx % 3 == 0)
                                    if hasRiqq {
                                        let riqqPt = CGPoint(x: center.x + cos(angle) * (skinR * 0.88), y: center.y + sin(angle) * (skinR * 0.88))
                                        let rDot = Path(ellipseIn: CGRect(x: riqqPt.x - 3.5, y: riqqPt.y - 3.5, width: 7, height: 7))
                                        ctx.fill(rDot, with: .color(p.brass.opacity(activeIdx == idx ? 1.0 : 0.55)))
                                    }
                                }

                                let hitColor = beatColor(state.lastDrumHitKind, palette: p)
                                let skin = Path(ellipseIn: CGRect(x: center.x - skinR, y: center.y - skinR, width: skinR * 2, height: skinR * 2))
                                ctx.fill(skin, with: .radialGradient(
                                    Gradient(colors: [p.luthier.soundboard.opacity(p.isLight ? 0.42 : 0.28), p.luthier.ebonyDark.opacity(0.95)]),
                                    center: center,
                                    startRadius: 6,
                                    endRadius: skinR
                                ))
                                ctx.stroke(skin, with: .color(p.luthier.rosetteRing.opacity(0.68)), lineWidth: 1.6)

                                if hasWave {
                                    let t = CGFloat(dtHit / 0.72)
                                    let r1 = skinR * (0.12 + 0.88 * t)
                                    let r2 = skinR * max(0.05, 0.85 * (t - 0.16))
                                    ctx.stroke(
                                        Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)),
                                        with: .color(hitColor.opacity(Double(1.0 - t) * 0.85)),
                                        lineWidth: state.lastDrumHitKind == .dum ? 3.2 : 2.0
                                    )
                                    if t > 0.16 {
                                        ctx.stroke(
                                            Path(ellipseIn: CGRect(x: center.x - r2, y: center.y - r2, width: r2 * 2, height: r2 * 2)),
                                            with: .color(p.luthier.sadaf.opacity(Double(1.0 - t) * 0.55)),
                                            lineWidth: 1.2
                                        )
                                    }
                                }

                                for frac in [0.42, 0.72] {
                                    let rr = skinR * frac
                                    ctx.stroke(
                                        Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                                        with: .color(p.luthier.rosetteRing.opacity(activeKind == .dum ? 0.36 : 0.16)),
                                        style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                                    )
                                }

                                if activeIdx >= 0 {
                                    let angle = -Double.pi / 2.0 + (Double(activeIdx) / Double(count)) * 2.0 * Double.pi
                                    let tipPt = CGPoint(x: center.x + cos(angle) * beadR, y: center.y + sin(angle) * beadR)
                                    var ray = Path()
                                    ray.move(to: center)
                                    ray.addLine(to: tipPt)
                                    ctx.stroke(ray, with: .color(p.brass.opacity(0.35)), lineWidth: 6.0)
                                    ctx.stroke(ray, with: .color(p.brass), lineWidth: 2.6)
                                }

                                for (idx, kind) in beats.enumerated() {
                                    let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                                    let pt = CGPoint(x: center.x + cos(angle) * beadR, y: center.y + sin(angle) * beadR)
                                    let isActive = activeIdx == idx
                                    let r: CGFloat = isActive ? 20 : (kind == .dum ? 16 : (kind == .tak ? 13.5 : (kind == .ka ? 11.5 : 7.5)))
                                    let fill = beatColor(kind, palette: p)

                                    if isActive {
                                        let glow = Path(ellipseIn: CGRect(x: pt.x - r - 6, y: pt.y - r - 6, width: (r + 6) * 2, height: (r + 6) * 2))
                                        ctx.fill(glow, with: .color(fill.opacity(0.36)))
                                    }

                                    let bead = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                                    ctx.fill(bead, with: .color(fill.opacity(kind == .rest ? 0.65 : 1.0)))
                                    ctx.stroke(bead, with: .color(isActive ? Color.white : p.luthier.sadaf.opacity(0.62)), lineWidth: isActive ? 2.4 : 1.2)

                                    if kind != .rest {
                                        ctx.draw(
                                            Text(kind.rawValue)
                                                .font(.system(size: isActive ? 13 : 11, weight: .bold))
                                                .foregroundStyle(Color(hex: 0xFFFDF8)),
                                            at: pt
                                        )
                                    }
                                }

                                ctx.draw(
                                    Text("\(state.bpm)")
                                        .font(.system(size: 30, weight: .bold, design: arch.headingDesign))
                                        .foregroundStyle(p.luthier.rosetteRing),
                                    at: CGPoint(x: center.x, y: center.y - 8)
                                )
                                ctx.draw(
                                    Text("BPM · \(beats.count) PASSOS")
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.luthier.sadaf.opacity(0.85)),
                                    at: CGPoint(x: center.x, y: center.y + 16)
                                )
                            }
                            .frame(width: size, height: size)
                            .shadow(color: p.stageShadow.opacity(0.82), radius: 26, y: 12)
                            .contentShape(Circle())
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onEnded { val in
                                        let center = CGPoint(x: size / 2, y: size / 2)
                                        let dx = val.location.x - center.x
                                        let dy = val.location.y - center.y
                                        let dist = hypot(dx, dy)
                                        guard dist > size * 0.22 else { return }
                                        var angle = atan2(dy, dx) + Double.pi / 2.0
                                        if angle < 0 { angle += 2.0 * Double.pi }
                                        let idx = Int(round((angle / (2.0 * Double.pi)) * Double(beats.count))) % max(1, beats.count)
                                        state.cycleIqaBeat(at: idx)
                                    }
                            )
                        }
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Floating Interactive Step Pills Strip (No heavy box)
            HStack(spacing: 5) {
                ForEach(Array(beats.enumerated()), id: \.offset) { idx, kind in
                    let isNow = state.transportRunning && (state.currentIqaStep % max(1, beats.count) == idx)
                    Button {
                        state.cycleIqaBeat(at: idx)
                    } label: {
                        VStack(spacing: 1) {
                            Text("\(idx + 1)")
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundStyle(kind == .rest ? p.muted : Color(hex: 0xFFFDF8).opacity(0.75))
                            Text(kind.rawValue)
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(kind == .rest ? p.muted : Color(hex: 0xFFFDF8))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(beatColor(kind, palette: p).opacity(kind == .rest ? 0.40 : 0.95)))
                        .overlay(Capsule().stroke(isNow ? p.ink : p.line.opacity(0.4), lineWidth: isNow ? 2 : 0.7))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }

    // MARK: - Stage Mode 1: Open-Air Interactive 4-Track DrumLab Step Matrix

    private func drumLabMatrixStage(
        iqa: IqaPattern,
        beats: [IqaBeatKind],
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let count = max(1, beats.count)
        let activeIdx = state.transportRunning ? (state.currentIqaStep % count) : -1
        let tracks: [(label: String, subtitle: String, kind: IqaBeatKind?, color: Color)] = [
            ("Dum", "Grave · Centro", .dum, p.luthier.rootGem),
            ("Tak", "Agudo · Borda", .tak, p.luthier.microGem),
            ("Ka", "Ornamento", .ka, p.accentBlue),
            ("Pandeiro", "Polirritmia", nil, p.brass)
        ]

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("MATRIZ DRUMLAB · \(iqa.name.uppercased()) · \(beats.count) PASSOS")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.brass)
                Spacer()
                Button("− Passo") { removeLastStep() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .disabled(state.activeIqaBeats.count <= 2)
                Button("+ Passo") { appendRestStep() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .disabled(state.activeIqaBeats.count >= 16)
                Button("Restaurar Padrão") { state.resetIqaPattern() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
            }

            HStack(spacing: 5) {
                Text("PEÇA")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted)
                    .frame(width: 96, alignment: .leading)
                ForEach(0..<count, id: \.self) { idx in
                    Text("\(idx + 1)")
                        .font(.system(size: 9.5, weight: activeIdx == idx ? .bold : .medium, design: .monospaced))
                        .foregroundStyle(activeIdx == idx ? p.brass : p.muted)
                        .frame(maxWidth: .infinity)
                }
            }

            ForEach(Array(tracks.enumerated()), id: \.offset) { _, track in
                HStack(spacing: 5) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(track.label)
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(p.ink)
                        Text(track.subtitle)
                            .font(.system(size: 8.5))
                            .foregroundStyle(p.muted)
                    }
                    .frame(width: 96, alignment: .leading)

                    ForEach(0..<count, id: \.self) { idx in
                        let isNow = activeIdx == idx
                        let isOn: Bool = {
                            if let k = track.kind {
                                return beats[idx] == k
                            }
                            return (state.iqaPolyrhythmLayer == 1)
                                || (state.iqaPolyrhythmLayer == 2 && idx % 2 == 1)
                                || (state.iqaPolyrhythmLayer == 3 && idx % 3 == 0)
                        }()

                        Button {
                            if let k = track.kind {
                                if state.activeIqaBeats[idx] == k {
                                    state.activeIqaBeats[idx] = .rest
                                } else {
                                    state.activeIqaBeats[idx] = k
                                    state.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                                    state.lastDrumHitKind = k
                                    state.audio.triggerDrum(k)
                                }
                            } else {
                                state.iqaPolyrhythmLayer = (state.iqaPolyrhythmLayer + 1) % 4
                                state.audio.triggerRiqq(velocity: 0.78)
                                state.persistPrefs()
                            }
                        } label: {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(isOn ? track.color : p.panel.opacity(0.45))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(isNow ? p.ink : (isOn ? track.color.opacity(0.9) : p.line.opacity(0.4)), lineWidth: isNow ? 2.0 : 0.8)
                                )
                                .overlay {
                                    if isOn {
                                        Text(track.kind?.rawValue ?? "R")
                                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(track.kind == nil ? p.ground : Color(hex: 0xFFFDF8))
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(14)
    }

    // MARK: - Collapsible Frosted-Glass Bottom Studio Deck

    private func iqaBottomDeck(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                deckTabButton("Catálogo (\(state.filteredIqaPatterns.count))", active: ui.deckTab == 0, palette: p) {
                    ui.deckTab = 0
                }
                deckTabButton("Criador de Ciclos", active: ui.deckTab == 1, palette: p) {
                    ui.deckTab = 1
                }
                deckTabButton("Mixer por Peça", active: ui.deckTab == 2, palette: p) {
                    ui.deckTab = 2
                }
                Spacer()
                if ui.deckTab == 0 {
                    Picker("Região", selection: $state.rhythmRegionFilter) {
                        ForEach(MicrotonalTheory.culturalRegions) { reg in
                            Text(reg.label).tag(reg.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 175)
                }
            }

            if ui.deckTab == 0 {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 168), spacing: 8)], spacing: 8) {
                        ForEach(state.filteredIqaPatterns) { pat in
                            let isCurrent = state.iqaId == pat.id
                            Button {
                                state.selectIqa(pat.id)
                                state.bpm = pat.defaultBpm
                                state.rescheduleTransportIfRunning()
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(pat.name)
                                            .font(.system(size: 11.5, weight: .bold))
                                            .foregroundStyle(isCurrent ? p.ground : p.ink)
                                            .lineLimit(1)
                                        Spacer()
                                        Text(pat.meterLabel)
                                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isCurrent ? p.ground.opacity(0.85) : p.brass)
                                    }
                                    Text(pat.notePt)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(isCurrent ? p.ground.opacity(0.85) : p.muted)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 10).fill(isCurrent ? p.brass : p.control.opacity(0.65)))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(isCurrent ? p.brass : p.line.opacity(0.45), lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else if ui.deckTab == 1 {
                // Interactive Cycle Builder (+Passo / −Passo / Rotacionar / Limpar)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text("CICLO ATUAL: \(state.activeIqaBeats.count) PASSOS")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)

                        Button {
                            removeLastStep()
                        } label: {
                            Label("− Passo", systemImage: "minus.circle")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(state.activeIqaBeats.count <= 2)

                        Button {
                            appendRestStep()
                        } label: {
                            Label("+ Passo", systemImage: "plus.circle")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(state.activeIqaBeats.count >= 16)

                        Button {
                            rotateCycleLeft()
                        } label: {
                            Label("Rotacionar", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Spacer()

                        Button("Limpar Passos") {
                            state.activeIqaBeats = Array(repeating: .rest, count: state.activeIqaBeats.count)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button("Restaurar Padrão") {
                            state.resetIqaPattern()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(p.brass)
                        .controlSize(.small)
                    }

                    Text("Clique em qualquer passo na Roda 360° ou na faixa abaixo para alternar entre Dum, Tak, Ka e Pausa. Use +Passo / −Passo para montar compassos ímpares (5/8, 7/8, 9/8, 10/8, 13/8).")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    Spacer(minLength: 0)
                }
            } else {
                HStack(spacing: 12) {
                    drumSliderCard(label: "Dum (Grave)", value: $state.dumGain, color: p.luthier.rootGem, palette: p, arch: arch)
                    drumSliderCard(label: "Tak (Borda)", value: $state.takGain, color: p.luthier.microGem, palette: p, arch: arch)
                    drumSliderCard(label: "Ka (Ornamento)", value: $state.kaGain, color: p.accentBlue, palette: p, arch: arch)
                    drumSliderCard(label: "Pandeiro (Riqq)", value: $state.riqqGain, color: p.brass, palette: p, arch: arch)
                }
            }
        }
        .padding(12)
        .sayrCardSurface(palette: p, arch: arch, highlighted: false, showPurfling: false)
    }

    private func appendRestStep() {
        guard state.activeIqaBeats.count < 16 else { return }
        state.activeIqaBeats.append(.rest)
    }

    private func removeLastStep() {
        guard state.activeIqaBeats.count > 2 else { return }
        state.activeIqaBeats.removeLast()
        if state.currentIqaStep >= state.activeIqaBeats.count {
            state.currentIqaStep = 0
        }
    }

    private func rotateCycleLeft() {
        guard state.activeIqaBeats.count > 1 else { return }
        let first = state.activeIqaBeats.removeFirst()
        state.activeIqaBeats.append(first)
    }

    // MARK: - 4 Floating Popovers

    @ViewBuilder
    private func iqaPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Ritmo & Ciclo
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    SayrPopoverField("Região / Tradição", palette: p) {
                        Picker("Região", selection: $state.rhythmRegionFilter) {
                            ForEach(MicrotonalTheory.culturalRegions) { reg in
                                Text(reg.label).tag(reg.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }
                    SayrPopoverField("Ciclo Principal (Padrão A)", palette: p) {
                        Picker("Ritmo", selection: Binding(
                            get: { state.iqaId },
                            set: { state.selectIqa($0) }
                        )) {
                            ForEach(state.filteredIqaPatterns) { pat in
                                Text("\(pat.name) (\(pat.meterLabel))").tag(pat.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }
                }
                HStack(spacing: 12) {
                    Toggle("Sequenciador A→B", isOn: Binding(
                        get: { state.iqaSequencerAB },
                        set: { val in
                            state.iqaSequencerAB = val
                            if !val { state.iqaActiveSlotB = false }
                        }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    if state.iqaSequencerAB {
                        Picker("Padrão B", selection: $state.iqaSecondaryId) {
                            ForEach(MicrotonalTheory.iqaPatterns) { pat in
                                Text("B: \(pat.name) (\(pat.meterLabel))").tag(pat.id)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 190)
                    }

                    Spacer()

                    Button("Restaurar Padrão") {
                        state.resetIqaPattern()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        case 1: // Tempo & Groove
            HStack(spacing: 14) {
                SayrPopoverField("Andamento (\(state.bpm) BPM)", palette: p) {
                    HStack(spacing: 8) {
                        Slider(value: Binding(get: { Double(state.bpm) }, set: { state.bpm = Int($0); state.rescheduleTransportIfRunning() }), in: 40...220, step: 1)
                            .tint(p.brass)
                        Button("Tap") { state.tapTempo() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
                SayrPopoverField("Balanço / Swing (\(Int(state.iqaSwingAmount * 100))%)", palette: p) {
                    Slider(value: $state.iqaSwingAmount, in: 0...0.30)
                        .tint(p.brass)
                }
                SayrPopoverField("Polirritmia (Pandeiro)", palette: p) {
                    Picker("Polirritmia", selection: Binding(
                        get: { state.iqaPolyrhythmLayer },
                        set: { state.iqaPolyrhythmLayer = $0; state.persistPrefs() }
                    )) {
                        Text("Desligado").tag(0)
                        Text("Colcheias").tag(1)
                        Text("Contratempo").tag(2)
                        Text("Polirritmia 3:2").tag(3)
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }
            }
        case 2: // Variações & Forma
            HStack(spacing: 14) {
                SayrPopoverField("Densidade Rítmica", palette: p) {
                    Picker("Densidade", selection: Binding(
                        get: { state.iqaOrnamented },
                        set: { val in
                            if val != state.iqaOrnamented { state.toggleIqaOrnamented() }
                        }
                    )) {
                        Text("Base (Esqueleto)").tag(false)
                        Text("Ornamentado (Preenchido)").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                SayrPopoverField("Aura Geométrica (16 Estilos)", palette: p) {
                    Picker("Aura", selection: Binding(
                        get: { state.artisticFormOverride },
                        set: { state.artisticFormOverride = $0; state.persistPrefs() }
                    )) {
                        Text("Automática (Tema)").tag("auto")
                        ForEach(SayrArtisticFormCatalog.forms) { form in
                            Text(form.label).tag(form.id)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }
            }
        default: // Drone & Exportar
            HStack(spacing: 14) {
                Toggle("Drone 3:2", isOn: Binding(
                    get: { state.droneEnabled },
                    set: { _ in state.toggleDrone() }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                Picker("Tônica", selection: Binding(
                    get: { state.rootQ },
                    set: { state.rootQ = $0; state.syncDrone() }
                )) {
                    ForEach(MicrotonalTheory.roots) { r in
                        Text("Tônica: \(r.label)").tag(r.id)
                    }
                }
                .labelsHidden()
                .frame(width: 130)

                Spacer()

                Button("Mixer Master") {
                    capsule.close()
                    state.mixerSheetOpen = true
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    capsule.close()
                    state.exportIqaMidiPanel()
                } label: {
                    Label("Exportar MIDI", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.borderedProminent)
                .tint(p.brass)
                .controlSize(.small)
            }
        }
    }

    // MARK: - Helpers

    private func stageModePill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(active ? p.brass : Color.clear))
                .foregroundStyle(active ? p.ground : p.ink)
        }
        .buttonStyle(.plain)
    }

    private func deckTabButton(_ title: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: active ? .bold : .medium))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(Capsule().fill(active ? p.brass : p.control.opacity(0.65)))
                .foregroundStyle(active ? p.ground : p.ink)
        }
        .buttonStyle(.plain)
    }

    private func legendDot(_ label: String, color: Color, palette p: SayrPalette) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(p.muted)
        }
    }

    private func drumSliderCard(label: String, value: Binding<Double>, color: Color, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(p.ink)
                Spacer()
                Text(String(format: "%.0f%%", value.wrappedValue * 100))
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(color)
            }
            Slider(value: value, in: 0...1.5)
                .tint(color)
                .onChange(of: value.wrappedValue) { _, _ in
                    state.syncDrumMix()
                }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.control.opacity(0.65)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line.opacity(0.45), lineWidth: 0.8))
    }

    private func beatColor(_ kind: IqaBeatKind, palette p: SayrPalette) -> Color {
        switch kind {
        case .dum: return p.luthier.rootGem
        case .tak: return p.luthier.microGem
        case .ka: return p.accentBlue
        case .rest: return p.elevated
        }
    }

    private func auditionPad(title: String, kind: IqaBeatKind, color: Color) -> some View {
        Button {
            state.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
            state.lastDrumHitKind = kind
            state.audio.triggerDrum(kind)
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .padding(.horizontal, 13)
                .padding(.vertical, 6)
                .background(Capsule().fill(color))
                .foregroundStyle(Color(hex: 0xFFFDF8))
        }
        .buttonStyle(.plain)
    }
}
