import Combine
import SwiftUI

private final class IqaPortalUI: ObservableObject {
    @Published var stageMode: Int = 0 // 0 = Roda 360°, 1 = Matriz DrumLab
    @Published var deckOpen: Bool = false
    @Published var deckTab: Int = 0 // 0 = Catálogo, 1 = Passos, 2 = Criador, 3 = Mixer, 4 = Treino
    @Published var tapCount: Int = 0
    @Published var tapInWindow: Int = 0
    @Published var sumAbsDeltaMs: Double = 0.0
    @Published var lastTapDeltaMs: Double? = nil
    @Published var lastTapVerdict: String = "Toque no pulso do ciclo"
    @Published var lastTapPulseAt: Double = 0

    func resetTraining() {
        tapCount = 0
        tapInWindow = 0
        sumAbsDeltaMs = 0.0
        lastTapDeltaMs = nil
        lastTapVerdict = "Toque no pulso do ciclo"
    }
}

struct IqaPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var capsule = SayrCapsuleController()
    @StateObject private var ui = IqaPortalUI()

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let iqa = state.activeSequencerIqa
        let beats = state.activeIqaBeats
        let activeFormId = state.effectiveOudFormId
        let formOpt = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(alignment: .leading, spacing: 9) {
            // Compact Top Row: Floating 4-Selector Command Capsule + Stage Switcher + Transport
            HStack(spacing: 10) {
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
                .zIndex(60)

                // Compact Floating Stage Mode Switcher (Native Vibrancy)
                HStack(spacing: 2) {
                    stageModePill("Roda 360°", icon: "circle.dashed.inset.filled", active: ui.stageMode == 0, palette: p) {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.stageMode = 0 }
                    }
                    stageModePill("Matriz", icon: "square.grid.4x3.fill", active: ui.stageMode == 1, palette: p) {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.stageMode = 1 }
                    }
                }
                .padding(3)
                .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.56 : 0.44, shadowRadius: 10)


                Button {
                    state.toggleTransport()
                } label: {
                    Label(state.transportRunning ? "Pausar" : "Tocar", systemImage: state.transportRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6.5)
                        .background(
                            Capsule().fill(
                                LinearGradient(
                                    colors: state.transportRunning
                                        ? [p.micro, p.micro.opacity(0.84)]
                                        : [p.brass, p.brass.opacity(0.84)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .foregroundStyle(state.transportRunning ? Color(hex: 0xFFFDF8) : p.ground)
                        .shadow(color: (state.transportRunning ? p.micro : p.brass).opacity(0.32), radius: 10, y: 4)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .zIndex(60)

            // Open-Air Protagonist Stage (Joalheria 360° Metal GPU or DrumLab Matrix)
            Group {
                if ui.stageMode == 0 {
                    joalheria360WheelStage(iqa: iqa, beats: beats, activeFormId: activeFormId, palette: p, arch: arch)
                } else {
                    drumLabMatrixStage(iqa: iqa, beats: beats, palette: p, arch: arch)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .sayrStageWell(palette: p, arch: arch)
            .padding(.horizontal, 14)
            .zIndex(5)

            // Floating Legend + Interactive Tactile Audition Pads Bar (Native Vibrancy)
            HStack(spacing: 8) {
                auditionPad(title: "Dum", keyHint: "1", kind: .dum, color: p.luthier.rootGem, palette: p)
                auditionPad(title: "Tak", keyHint: "2", kind: .tak, color: p.accentBlue, palette: p)
                auditionPad(title: "Ka", keyHint: "3", kind: .ka, color: p.luthier.microGem, palette: p)
                Button {
                    state.audio.triggerRiqq(velocity: 0.85)
                } label: {
                    HStack(spacing: 5) {
                        Circle().fill(p.brass).frame(width: 6.5, height: 6.5)
                        Text("Pandeiro")
                            .font(.system(size: 11, weight: .semibold))
                        Text("4")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.54 : 0.44, borderAccent: p.brass.opacity(0.55), shadowRadius: 8)
                    .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Spacer()

                if state.iqaCountInRemaining > 0 {
                    Text("COUNT-IN · \(state.iqaCountInRemaining)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.statusDanger.opacity(0.22)))
                        .overlay(Capsule().stroke(p.statusDanger, lineWidth: 0.9))
                        .foregroundStyle(p.statusDanger)
                }

                if state.iqaRegionalFeel != .neutral {
                    Text("FEEL \(state.iqaRegionalFeel.shortLabel.uppercased())")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.60), lineWidth: 0.85))
                        .foregroundStyle(p.brass)
                }

                if state.iqaChainEnabled, !state.iqaChainSlots.isEmpty {
                    let idx = state.iqaChainSlotIndex % state.iqaChainSlots.count
                    let slot = state.iqaChainSlots[idx]
                    let slotColor = slot.section == .brk ? p.statusDanger : (slot.section == .c ? p.accentBlue : (slot.section == .b ? p.micro : p.brass))
                    Text("ARRANJO · \(slot.section.badge.uppercased())")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(slotColor.opacity(0.22)))
                        .overlay(Capsule().stroke(slotColor, lineWidth: 0.85))
                        .foregroundStyle(slotColor)
                } else if state.iqaSequencerMode > 0 || state.iqaSequencerAB {
                    let slotLabel = state.iqaActiveSlot == 2 ? "SEÇÃO C" : (state.iqaActiveSlot == 1 || state.iqaActiveSlotB ? "SEÇÃO B" : "SEÇÃO A")
                    let slotColor = state.iqaActiveSlot == 2 ? p.accentBlue : (state.iqaActiveSlot == 1 || state.iqaActiveSlotB ? p.micro : p.brass)
                    Text(state.iqaAutoFill ? "\(slotLabel) · FILL" : slotLabel)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(slotColor.opacity(0.22)))
                        .overlay(Capsule().stroke(slotColor, lineWidth: 0.85))
                        .foregroundStyle(slotColor)
                }

                HStack(spacing: 11) {
                    legendGem(shape: .octagon, label: "Dum", color: p.luthier.rootGem, palette: p)
                    legendGem(shape: .circle, label: "Tak", color: p.accentBlue, palette: p)
                    legendGem(shape: .star, label: "Ka", color: p.luthier.microGem, palette: p)
                    legendGem(shape: .bead, label: "Es", color: p.muted.opacity(0.55), palette: p)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 5.5)
                .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.52 : 0.40, shadowRadius: 8)
            }
            .padding(.horizontal, 16)

            // Smoke & Mirrors Collapsible Floating Bottom Studio Deck (Native NSVisualEffectView)
            if ui.deckOpen {
                iqaSmokeAndMirrorsDeck(iqa: iqa, beats: beats, palette: p, arch: arch)
                    .frame(height: 196)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                HStack {
                    Spacer()
                    IqaCollapsedPill(state: state, iqa: iqa, beatsCount: beats.count) { tab in
                        ui.deckTab = tab
                        ui.deckOpen = true
                    }
                    Spacer()
                }
                .padding(.bottom, 12)
            }
        }
    }

    // MARK: - Stage Mode 0: Exact Web Joalheria 360° Sculptural Wheel (Metal GPU + Dum Resonance)

    private func joalheria360WheelStage(
        iqa: IqaPattern,
        beats: [IqaBeatKind],
        activeFormId: String,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        GeometryReader { geo in
            let wheelSize = max(230, min(geo.size.width * 0.92, geo.size.height * 0.96))
            HStack {
                Spacer()
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, sz in
                        let scale = min(sz.width, sz.height) / 400.0
                        ctx.translateBy(x: (sz.width - 400.0 * scale) * 0.5, y: (sz.height - 400.0 * scale) * 0.5)
                        ctx.scaleBy(x: scale, y: scale)

                        let center = CGPoint(x: 200, y: 200)
                        let count = max(1, beats.count)
                        let activeIdx = state.transportRunning ? (state.currentIqaStep % count) : -1
                        let dtHit = now - state.lastDrumHitAt
                        let hasRipple = dtHit >= 0 && dtHit < 0.55
                        let rippleT: CGFloat = hasRipple ? CGFloat(dtHit / 0.55) : 0.0
                        let isDumPulse = hasRipple && state.lastDrumHitKind == .dum
                        let dumBreath: CGFloat = isDumPulse ? (1.0 - rippleT) * 3.8 : 0.0

                        // 1. Soft Radial iqaDialGlow Aura (breathes subtly on Dum hits)
                        let glowExtra = dumBreath * 2.5
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: 8 - glowExtra, y: 8 - glowExtra, width: 384 + glowExtra * 2, height: 384 + glowExtra * 2)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    (isDumPulse ? p.luthier.rootGem : p.brass).opacity(p.isLight ? 0.16 : 0.20),
                                    p.stageSpot.opacity(0.24),
                                    Color.clear
                                ]),
                                center: center,
                                startRadius: 36,
                                endRadius: 192 + glowExtra
                            )
                        )

                        // 2. Double Astrolabe Bezel (r = 184 outer gradient, r = 176 dashed inner)
                        let outerBezel = Path(ellipseIn: CGRect(x: 16, y: 16, width: 368, height: 368))
                        ctx.stroke(
                            outerBezel,
                            with: .linearGradient(
                                Gradient(colors: [p.brass.opacity(0.68), p.line.opacity(0.32), p.brass.opacity(0.58)]),
                                startPoint: CGPoint(x: 16, y: 16),
                                endPoint: CGPoint(x: 384, y: 384)
                            ),
                            lineWidth: 1.4
                        )
                        let innerBezel = Path(ellipseIn: CGRect(x: 24, y: 24, width: 352, height: 352))
                        ctx.stroke(
                            innerBezel,
                            with: .color(p.brass.opacity(0.28)),
                            style: StrokeStyle(lineWidth: 0.9, dash: [3, 4])
                        )

                        // 3. Exact 16 Sculptural Geometric Backdrops
                        drawSculpturalWheelBackdrop(ctx: &ctx, formId: activeFormId, center: center, palette: p)

                        // 4. 36-Tick Outer Compass Graduation
                        for tick in 0..<36 {
                            let a = -Double.pi / 2.0 + (Double(tick) / 36.0) * 2.0 * .pi
                            let isCardinal = (tick % 9 == 0)
                            let r0: CGFloat = isCardinal ? 174 : 179
                            let r1: CGFloat = isCardinal ? 186 : 184
                            var tPath = Path()
                            tPath.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * r0, y: center.y + CGFloat(sin(a)) * r0))
                            tPath.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * r1, y: center.y + CGFloat(sin(a)) * r1))
                            ctx.stroke(
                                tPath,
                                with: .color(p.brass.opacity(isCardinal ? 0.72 : 0.30)),
                                lineWidth: isCardinal ? 1.5 : 0.85
                            )
                        }

                        // 5. Per-step radial pulse ticks + orbiting step numerals
                        for idx in 0..<count {
                            let a = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * .pi
                            let isStepNow = activeIdx == idx
                            var st = Path()
                            st.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * 153, y: center.y + CGFloat(sin(a)) * 153))
                            st.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * (isStepNow ? 162 : 159), y: center.y + CGFloat(sin(a)) * (isStepNow ? 162 : 159)))
                            ctx.stroke(
                                st,
                                with: .color(isStepNow ? p.brass : p.muted.opacity(0.38)),
                                lineWidth: isStepNow ? 2.0 : 1.0
                            )
                            let numPt = CGPoint(x: center.x + CGFloat(cos(a)) * 169, y: center.y + CGFloat(sin(a)) * 169)
                            ctx.draw(
                                Text("\(idx + 1)")
                                    .font(.system(size: isStepNow ? 9.5 : 8.0, weight: isStepNow ? .bold : .semibold, design: .monospaced))
                                    .foregroundStyle(isStepNow ? p.brass : p.muted.opacity(0.68)),
                                at: numPt
                            )
                        }

                        // 6. Recessed Orbit Track (r = 136) + Specular Brass Orbit Ring + Dynamic Accent Arcs
                        let orbitRect = CGRect(x: 64, y: 64, width: 272, height: 272)
                        let orbitPath = Path(ellipseIn: orbitRect)
                        ctx.stroke(
                            orbitPath,
                            with: .color(p.isLight ? Color.black.opacity(0.06) : Color.black.opacity(0.34)),
                            lineWidth: 11.5
                        )
                        ctx.stroke(
                            orbitPath,
                            with: .color(p.brass.opacity(0.48)),
                            lineWidth: 1.4
                        )

                        // Dynamic Accent Arcs highlighting Dum & Tak strong-beat sectors along the 360° orbit
                        let stepArcRad = (2.0 * .pi) / Double(count)
                        for (idx, kind) in beats.enumerated() where kind == .dum || kind == .tak {
                            let a0 = -Double.pi / 2.0 + Double(idx) * stepArcRad
                            let a1 = a0 + stepArcRad * 0.78
                            var accentArc = Path()
                            accentArc.addArc(
                                center: center,
                                radius: 136,
                                startAngle: .radians(a0),
                                endAngle: .radians(a1),
                                clockwise: false
                            )
                            let arcCol = kind == .dum ? p.luthier.rootGem : p.accentBlue
                            let isHot = (activeIdx == idx)
                            ctx.stroke(
                                accentArc,
                                with: .color(arcCol.opacity(isHot ? 0.55 : 0.22)),
                                style: StrokeStyle(lineWidth: isHot ? 6.5 : 3.2, lineCap: .round)
                            )
                        }

                        // 7. Optional Dual Inner + Outer Polyrhythm (Riqq) Ring
                        if state.iqaPolyrhythmLayer > 0 {
                            let polyRect = CGRect(x: 112, y: 112, width: 176, height: 176)
                            ctx.stroke(
                                Path(ellipseIn: polyRect),
                                with: .color(p.accentBlue.opacity(0.36)),
                                style: StrokeStyle(lineWidth: 1.1, dash: [4, 4])
                            )
                            for idx in 0..<count {
                                let hasRiqq = (state.iqaPolyrhythmLayer == 1)
                                    || (state.iqaPolyrhythmLayer == 2 && idx % 2 == 1)
                                    || (state.iqaPolyrhythmLayer == 3 && idx % 3 == 0)
                                if hasRiqq {
                                    let a = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * .pi
                                    let isNow = (activeIdx == idx)
                                    // Inner polyrhythm bead
                                    let pt = CGPoint(x: center.x + CGFloat(cos(a)) * 88, y: center.y + CGFloat(sin(a)) * 88)
                                    let rDot: CGFloat = isNow ? 5.6 : 3.4
                                    ctx.fill(
                                        Path(ellipseIn: CGRect(x: pt.x - rDot, y: pt.y - rDot, width: rDot * 2, height: rDot * 2)),
                                        with: .color(isNow ? p.brass : p.accentBlue.opacity(0.74))
                                    )
                                    // Outer specular Riqq jingle tick (r = 148..156)
                                    var jingleTick = Path()
                                    jingleTick.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * 148, y: center.y + CGFloat(sin(a)) * 148))
                                    jingleTick.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * (isNow ? 158 : 153), y: center.y + CGFloat(sin(a)) * (isNow ? 158 : 153)))
                                    ctx.stroke(
                                        jingleTick,
                                        with: .color(isNow ? Color(hex: 0xFFFDF8) : p.brass.opacity(0.68)),
                                        style: StrokeStyle(lineWidth: isNow ? 2.6 : 1.4, lineCap: .round)
                                    )
                                }
                            }
                        }

                        // 8. Continuous 60fps Sweeping Hand + Multi-Layer Luminous Comet Trail
                        if state.transportRunning && activeIdx >= 0 {
                            let stepSec = max(0.08, 60.0 / Double(max(40, state.bpm)) / 2.0)
                            let subFrac = max(0.0, min(0.98, dtHit / stepSec))
                            let contStep = Double(activeIdx) + subFrac
                            let handAngle = -Double.pi / 2.0 + (contStep / Double(count)) * 2.0 * .pi

                            let sweepSpan = 0.52
                            var wedge = Path()
                            wedge.move(to: center)
                            wedge.addArc(
                                center: center,
                                radius: 136,
                                startAngle: .radians(handAngle - sweepSpan),
                                endAngle: .radians(handAngle),
                                clockwise: false
                            )
                            wedge.closeSubpath()
                            ctx.fill(
                                wedge,
                                with: .radialGradient(
                                    Gradient(colors: [p.brass.opacity(0.02), p.brass.opacity(0.28)]),
                                    center: center,
                                    startRadius: 52,
                                    endRadius: 136
                                )
                            )

                            // 3-segment fading luminous comet arc along orbit r = 136
                            for segIdx in 0..<3 {
                                let frac0 = Double(segIdx) / 3.0
                                let frac1 = Double(segIdx + 1) / 3.0
                                var cometArc = Path()
                                cometArc.addArc(
                                    center: center,
                                    radius: 136,
                                    startAngle: .radians(handAngle - sweepSpan * (1.0 - frac0)),
                                    endAngle: .radians(handAngle - sweepSpan * (1.0 - frac1)),
                                    clockwise: false
                                )
                                let alpha = 0.14 + frac1 * 0.62
                                ctx.stroke(
                                    cometArc,
                                    with: .color(p.brass.opacity(alpha * 0.42)),
                                    style: StrokeStyle(lineWidth: 4.0 + CGFloat(frac1) * 5.0, lineCap: .round)
                                )
                                ctx.stroke(
                                    cometArc,
                                    with: .color(Color(hex: 0xFFFDF8).opacity(alpha * 0.75)),
                                    style: StrokeStyle(lineWidth: 1.0 + CGFloat(frac1) * 1.6, lineCap: .round)
                                )
                            }

                            let p0 = CGPoint(x: center.x + CGFloat(cos(handAngle)) * 54, y: center.y + CGFloat(sin(handAngle)) * 54)
                            let p1 = CGPoint(x: center.x + CGFloat(cos(handAngle)) * 136, y: center.y + CGFloat(sin(handAngle)) * 136)
                            var needle = Path()
                            needle.move(to: p0)
                            needle.addLine(to: p1)
                            ctx.stroke(needle, with: .color(p.brass.opacity(0.38)), lineWidth: 6.0)
                            ctx.stroke(needle, with: .color(p.brass), lineWidth: 2.2)

                            ctx.fill(
                                Path(ellipseIn: CGRect(x: p1.x - 18, y: p1.y - 18, width: 36, height: 36)),
                                with: .radialGradient(Gradient(colors: [p.brass.opacity(0.45), Color.clear]), center: p1, startRadius: 2, endRadius: 18)
                            )
                            ctx.fill(Path(ellipseIn: CGRect(x: p1.x - 4.8, y: p1.y - 4.8, width: 9.6, height: 9.6)), with: .color(Color(hex: 0xFFFDF8)))
                        }

                        // 9. 3-Layer Sculptural Tactile Nodes + Stroke-Differentiated Concentric Shockwaves
                        if isDumPulse {
                            // Deep bass acoustic membrane wave expanding from the center hub on Dum
                            let hubWaveR: CGFloat = 58.0 + rippleT * 72.0
                            ctx.stroke(
                                Path(ellipseIn: CGRect(x: center.x - hubWaveR, y: center.y - hubWaveR, width: hubWaveR * 2, height: hubWaveR * 2)),
                                with: .color(p.luthier.rootGem.opacity(Double(1.0 - rippleT) * 0.42)),
                                lineWidth: 2.4 * (1.0 - rippleT * 0.4)
                            )
                        }

                        for (idx, kind) in beats.enumerated() {
                            let a = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * .pi
                            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * 136, y: center.y + CGFloat(sin(a)) * 136)
                            let isActive = (activeIdx == idx)

                            if isActive && hasRipple && kind != .rest {
                                let rc = beatColor(kind, palette: p)
                                let fade = Double(1.0 - rippleT)
                                switch kind {
                                case .dum:
                                    let rr1 = 20.0 + rippleT * 36.0
                                    let rr2 = 15.0 + rippleT * 20.0
                                    ctx.stroke(
                                        Path(ellipseIn: CGRect(x: pt.x - rr1, y: pt.y - rr1, width: rr1 * 2, height: rr1 * 2)),
                                        with: .color(rc.opacity(fade * 0.88)),
                                        lineWidth: 2.8
                                    )
                                    ctx.stroke(
                                        Path(ellipseIn: CGRect(x: pt.x - rr2, y: pt.y - rr2, width: rr2 * 2, height: rr2 * 2)),
                                        with: .color(p.brass.opacity(fade * 0.60)),
                                        lineWidth: 1.4
                                    )
                                case .tak:
                                    let rr1 = 16.0 + rippleT * 28.0
                                    let rr2 = 12.0 + rippleT * 16.0
                                    ctx.stroke(
                                        Path(ellipseIn: CGRect(x: pt.x - rr1, y: pt.y - rr1, width: rr1 * 2, height: rr1 * 2)),
                                        with: .color(rc.opacity(fade * 0.85)),
                                        lineWidth: 1.9
                                    )
                                    ctx.stroke(
                                        Path(ellipseIn: CGRect(x: pt.x - rr2, y: pt.y - rr2, width: rr2 * 2, height: rr2 * 2)),
                                        with: .color(Color(hex: 0xFFFDF8).opacity(fade * 0.58)),
                                        lineWidth: 1.1
                                    )
                                case .ka:
                                    let sr = 16.0 + rippleT * 26.0
                                    let burst = starPath(center: pt, points: 4, outerR: sr, innerR: sr * 0.48, rotation: Double(rippleT) * 0.35)
                                    ctx.stroke(burst, with: .color(rc.opacity(fade * 0.85)), lineWidth: 1.6)
                                case .rest:
                                    break
                                }
                            }

                            drawSculpturalNode(ctx: &ctx, center: pt, kind: kind, isActive: isActive, palette: p)
                        }

                        // 10. Recessed Center Hub Plate with Organic Acoustic Membrane Micro-Pulsation
                        let rimR: CGFloat = 58 + dumBreath * 0.85
                        let hubRim = Path(ellipseIn: CGRect(x: center.x - rimR, y: center.y - rimR, width: rimR * 2, height: rimR * 2))
                        ctx.stroke(hubRim, with: .color((isDumPulse ? p.luthier.rootGem : p.brass).opacity(isDumPulse ? 0.82 : 0.55)), lineWidth: isDumPulse ? 2.0 : 1.3)

                        let plateR: CGFloat = 52 + dumBreath * 0.45
                        let hubPlate = Path(ellipseIn: CGRect(x: center.x - plateR, y: center.y - plateR, width: plateR * 2, height: plateR * 2))
                        ctx.fill(
                            hubPlate,
                            with: .radialGradient(
                                Gradient(colors: [
                                    p.panel.opacity(p.isLight ? 0.94 : 0.92),
                                    p.ground.opacity(p.isLight ? 0.85 : 0.96)
                                ]),
                                center: CGPoint(x: 192, y: 190),
                                startRadius: 4,
                                endRadius: 56
                            )
                        )
                        ctx.stroke(hubPlate, with: .color(p.line.opacity(0.65)), lineWidth: 1.0)

                        if hasRipple {
                            let innerMembraneR: CGFloat = 18.0 + rippleT * 30.0
                            let membraneColor = isDumPulse ? p.luthier.rootGem : p.brass
                            ctx.stroke(
                                Path(ellipseIn: CGRect(x: center.x - innerMembraneR, y: center.y - innerMembraneR, width: innerMembraneR * 2, height: innerMembraneR * 2)),
                                with: .color(membraneColor.opacity(Double(1.0 - rippleT) * 0.32)),
                                lineWidth: 1.1
                            )
                        }

                        ctx.draw(
                            Text("\(state.bpm)")
                                .font(.system(size: 31, weight: .bold, design: arch.headingDesign))
                                .foregroundStyle(p.brass),
                            at: CGPoint(x: center.x, y: center.y - 9)
                        )
                        ctx.draw(
                            Text("BPM · \(iqa.meterLabel)")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted),
                            at: CGPoint(x: center.x, y: center.y + 14)
                        )
                        ctx.draw(
                            Text(state.transportRunning ? "PAUSAR" : "TOCAR")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass.opacity(0.75)),
                            at: CGPoint(x: center.x, y: center.y + 29)
                        )
                    }
                    .drawingGroup()
                    .frame(width: wheelSize, height: wheelSize)
                    .contentShape(Circle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { val in
                                let c = CGPoint(x: wheelSize / 2, y: wheelSize / 2)
                                let dx = val.location.x - c.x
                                let dy = val.location.y - c.y
                                let dist = hypot(dx, dy)
                                if dist <= wheelSize * 0.145 {
                                    state.toggleTransport()
                                    return
                                }
                                guard dist > wheelSize * 0.22 else { return }
                                var angle = atan2(dy, dx) + Double.pi / 2.0
                                if angle < 0 { angle += 2.0 * Double.pi }
                                let idx = Int(round((angle / (2.0 * Double.pi)) * Double(beats.count))) % max(1, beats.count)
                                state.cycleIqaBeat(at: idx)
                            }
                    )
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topLeading) {
                HStack(spacing: 7) {
                    Circle()
                        .fill(state.transportRunning ? p.statusOk : p.brass)
                        .frame(width: 6.5, height: 6.5)
                        .shadow(color: (state.transportRunning ? p.statusOk : p.brass).opacity(0.65), radius: 4)
                    Text(iqa.name)
                        .font(.system(size: 11.5, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(p.ink)
                    Text("· \(iqa.meterLabel) · \(beats.count) passos")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5.5)
                .sayrSmokeGlass(
                    palette: p,
                    cornerRadius: 999,
                    material: .hudWindow,
                    tintOpacity: p.isLight ? 0.56 : 0.44,
                    shadowRadius: 8
                )
                .padding(.top, 12)
                .padding(.leading, 14)
                .allowsHitTesting(false)
            }
        }
    }

    // MARK: - 3-Layer Sculptural Tactile Nodes (DUM / TAK / KA / ES)

    private func drawSculpturalNode(
        ctx: inout GraphicsContext,
        center pt: CGPoint,
        kind: IqaBeatKind,
        isActive: Bool,
        palette p: SayrPalette
    ) {
        let fill = beatColor(kind, palette: p)

        switch kind {
        case .dum:
            let r: CGFloat = isActive ? 22.5 : 19.0
            if isActive {
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r - 6, y: pt.y - r - 6, width: (r + 6) * 2, height: (r + 6) * 2)), with: .color(fill.opacity(0.32)))
            }
            let oct = polygonPath(center: pt, radius: r, sides: 8, rotation: .pi / 8.0)
            ctx.fill(
                oct,
                with: .radialGradient(
                    Gradient(colors: [fill, p.luthier.rootGemDark]),
                    center: CGPoint(x: pt.x - r * 0.25, y: pt.y - r * 0.25),
                    startRadius: 2,
                    endRadius: r * 1.15
                )
            )
            ctx.stroke(oct, with: .color(isActive ? Color(hex: 0xFFFDF8) : p.brass.opacity(0.88)), lineWidth: isActive ? 2.2 : 1.4)
            let innerOct = polygonPath(center: pt, radius: r * 0.72, sides: 8, rotation: .pi / 8.0)
            ctx.stroke(innerOct, with: .color(Color(hex: 0xFFFDF8).opacity(0.30)), lineWidth: 0.8)
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r * 0.42, y: pt.y - r * 0.48, width: 5.5, height: 3.5)), with: .color(Color.white.opacity(0.55)))
            ctx.draw(
                Text("D")
                    .font(.system(size: isActive ? 13 : 11.5, weight: .bold))
                    .foregroundStyle(Color(hex: 0xFFFDF8)),
                at: pt
            )

        case .tak:
            let r: CGFloat = isActive ? 18.5 : 15.5
            if isActive {
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r - 5, y: pt.y - r - 5, width: (r + 5) * 2, height: (r + 5) * 2)), with: .color(fill.opacity(0.32)))
            }
            let circ = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
            ctx.fill(
                circ,
                with: .radialGradient(
                    Gradient(colors: [fill, fill.opacity(0.75)]),
                    center: CGPoint(x: pt.x - r * 0.28, y: pt.y - r * 0.28),
                    startRadius: 1,
                    endRadius: r * 1.2
                )
            )
            ctx.stroke(circ, with: .color(isActive ? Color(hex: 0xFFFDF8) : Color.white.opacity(0.55)), lineWidth: isActive ? 2.0 : 1.2)
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r * 0.40, y: pt.y - r * 0.46, width: 4.5, height: 3.0)), with: .color(Color.white.opacity(0.52)))
            ctx.draw(
                Text("T")
                    .font(.system(size: isActive ? 12 : 10.5, weight: .bold))
                    .foregroundStyle(Color(hex: 0xFFFDF8)),
                at: pt
            )

        case .ka:
            let r: CGFloat = isActive ? 17.5 : 14.5
            if isActive {
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r - 4, y: pt.y - r - 4, width: (r + 4) * 2, height: (r + 4) * 2)), with: .color(fill.opacity(0.32)))
            }
            let star4 = starPath(center: pt, points: 4, outerR: r, innerR: r * 0.56, rotation: 0)
            ctx.fill(star4, with: .color(fill))
            ctx.stroke(star4, with: .color(isActive ? Color(hex: 0xFFFDF8) : Color.white.opacity(0.55)), lineWidth: isActive ? 1.8 : 1.1)
            ctx.draw(
                Text("K")
                    .font(.system(size: isActive ? 10.5 : 9.5, weight: .bold))
                    .foregroundStyle(Color(hex: 0xFFFDF8)),
                at: pt
            )

        case .rest:
            let r: CGFloat = isActive ? 10.5 : 7.2
            let bead = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
            ctx.fill(bead, with: .color(p.panel.opacity(isActive ? 0.92 : 0.72)))
            ctx.stroke(bead, with: .color(isActive ? p.brass : p.lineStrong.opacity(0.75)), lineWidth: isActive ? 1.8 : 1.0)
        }
    }

    // MARK: - All 16 Exact Web Sculptural Wheel Backdrops

    private func drawSculpturalWheelBackdrop(
        ctx: inout GraphicsContext,
        formId: String,
        center c: CGPoint,
        palette p: SayrPalette
    ) {
        let strokePrimary = p.brass.opacity(p.isLight ? 0.24 : 0.22)
        let strokeSecondary = p.accentBlue.opacity(p.isLight ? 0.20 : 0.18)

        switch formId {
        case "iznik":
            ctx.stroke(starPath(center: c, points: 12, outerR: 162, innerR: 112, rotation: 0), with: .color(strokePrimary), lineWidth: 1.0)
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 112, y: c.y - 112, width: 224, height: 224)), with: .color(strokeSecondary), lineWidth: 0.8)

        case "mesopotamia":
            for (r, dy) in [(164.0, 0.0), (144.0, 6.0), (124.0, -6.0), (104.0, 4.0)] {
                let rr = CGFloat(r)
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y + CGFloat(dy) - rr, width: rr * 2, height: rr * 2)), with: .color(strokePrimary), lineWidth: 0.95)
            }

        case "artdeco":
            ctx.stroke(polygonPath(center: c, radius: 166, sides: 16, rotation: 0), with: .color(strokePrimary), lineWidth: 1.0)
            ctx.stroke(starPath(center: c, points: 8, outerR: 158, innerR: 96, rotation: .pi / 8.0), with: .color(strokeSecondary), lineWidth: 1.0)

        case "african":
            ctx.stroke(polygonPath(center: c, radius: 162, sides: 6, rotation: 0), with: .color(strokePrimary), lineWidth: 1.1)
            ctx.stroke(polygonPath(center: c, radius: 162, sides: 6, rotation: .pi / 6.0), with: .color(strokeSecondary), lineWidth: 1.0)

        case "egyptian":
            var eyeH = Path()
            eyeH.move(to: CGPoint(x: c.x - 166, y: c.y))
            eyeH.addQuadCurve(to: CGPoint(x: c.x + 166, y: c.y), control: CGPoint(x: c.x, y: c.y - 122))
            eyeH.addQuadCurve(to: CGPoint(x: c.x - 166, y: c.y), control: CGPoint(x: c.x, y: c.y + 122))
            ctx.stroke(eyeH, with: .color(strokePrimary), lineWidth: 1.1)
            var eyeV = Path()
            eyeV.move(to: CGPoint(x: c.x, y: c.y - 166))
            eyeV.addQuadCurve(to: CGPoint(x: c.x, y: c.y + 166), control: CGPoint(x: c.x + 122, y: c.y))
            eyeV.addQuadCurve(to: CGPoint(x: c.x, y: c.y - 166), control: CGPoint(x: c.x - 122, y: c.y))
            ctx.stroke(eyeV, with: .color(strokeSecondary), lineWidth: 0.9)

        case "artnouveau":
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 164, y: c.y - 102, width: 328, height: 204)), with: .color(strokePrimary), lineWidth: 1.0)
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 102, y: c.y - 164, width: 204, height: 328)), with: .color(strokeSecondary), lineWidth: 1.0)

        case "vanguarda":
            ctx.stroke(starPath(center: c, points: 4, outerR: 168, innerR: 72, rotation: 0), with: .color(strokePrimary), lineWidth: 1.1)
            ctx.stroke(starPath(center: c, points: 4, outerR: 158, innerR: 72, rotation: .pi / 4.0), with: .color(strokeSecondary), lineWidth: 0.9)

        case "ukiyoe":
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 156, y: c.y - 156, width: 312, height: 312)), with: .color(strokePrimary), lineWidth: 1.0)
            var cross = Path()
            cross.move(to: CGPoint(x: c.x - 118, y: c.y - 118))
            cross.addLine(to: CGPoint(x: c.x + 118, y: c.y + 118))
            cross.move(to: CGPoint(x: c.x + 118, y: c.y - 118))
            cross.addLine(to: CGPoint(x: c.x - 118, y: c.y + 118))
            ctx.stroke(cross, with: .color(strokeSecondary), lineWidth: 1.0)

        case "bauhaus":
            ctx.stroke(polygonPath(center: c, radius: 160, sides: 4, rotation: .pi / 4.0), with: .color(strokePrimary), lineWidth: 1.1)
            var axis = Path()
            axis.move(to: CGPoint(x: c.x - 162, y: c.y))
            axis.addLine(to: CGPoint(x: c.x + 162, y: c.y))
            axis.move(to: CGPoint(x: c.x, y: c.y - 162))
            axis.addLine(to: CGPoint(x: c.x, y: c.y + 162))
            ctx.stroke(axis, with: .color(strokeSecondary), lineWidth: 0.9)

        case "safavid":
            for deg in [0.0, 30.0, 60.0] {
                ctx.stroke(polygonPath(center: c, radius: 160, sides: 4, rotation: deg * .pi / 180.0), with: .color(strokePrimary), lineWidth: 0.95)
            }

        case "khatam":
            ctx.stroke(polygonPath(center: c, radius: 162, sides: 3, rotation: -Double.pi / 2.0), with: .color(strokePrimary), lineWidth: 1.05)
            ctx.stroke(polygonPath(center: c, radius: 162, sides: 3, rotation: Double.pi / 2.0), with: .color(strokeSecondary), lineWidth: 1.05)

        case "baroque":
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 158, y: c.y - 158, width: 316, height: 316)), with: .color(strokePrimary), style: StrokeStyle(lineWidth: 1.2, dash: [8, 6]))
            ctx.stroke(starPath(center: c, points: 8, outerR: 158, innerR: 122, rotation: 0), with: .color(strokeSecondary), lineWidth: 0.9)

        case "zellij":
            ctx.stroke(polygonPath(center: c, radius: 164, sides: 8, rotation: 0), with: .color(strokePrimary), lineWidth: 1.0)
            ctx.stroke(polygonPath(center: c, radius: 164, sides: 8, rotation: .pi / 8.0), with: .color(strokeSecondary), lineWidth: 1.0)

        case "tezhip":
            ctx.stroke(starPath(center: c, points: 16, outerR: 166, innerR: 124, rotation: 0), with: .color(strokePrimary), lineWidth: 0.95)

        case "kufic":
            ctx.stroke(polygonPath(center: c, radius: 160, sides: 4, rotation: .pi / 4.0), with: .color(strokePrimary), lineWidth: 1.1)
            ctx.stroke(polygonPath(center: c, radius: 120, sides: 4, rotation: .pi / 4.0), with: .color(strokeSecondary), lineWidth: 1.0)

        default: // arabesque
            ctx.stroke(polygonPath(center: c, radius: 162, sides: 4, rotation: 0), with: .color(strokePrimary), lineWidth: 1.0)
            ctx.stroke(polygonPath(center: c, radius: 162, sides: 4, rotation: .pi / 4.0), with: .color(strokeSecondary), lineWidth: 1.0)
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
            ("Tak", "Agudo · Borda", .tak, p.accentBlue),
            ("Ka", "Ornamento", .ka, p.luthier.microGem),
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
                    HStack(spacing: 6) {
                        Circle()
                            .fill(track.color)
                            .frame(width: 7, height: 7)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(track.label)
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(p.ink)
                            Text(track.subtitle)
                                .font(.system(size: 8.5))
                                .foregroundStyle(p.muted)
                        }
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
                            ZStack {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(
                                        isOn
                                            ? LinearGradient(colors: [track.color, track.color.opacity(0.76)], startPoint: .top, endPoint: .bottom)
                                            : LinearGradient(colors: [isNow ? p.brass.opacity(0.18) : p.panel.opacity(0.46), isNow ? p.brass.opacity(0.08) : p.panel.opacity(0.32)], startPoint: .top, endPoint: .bottom)
                                    )
                                if isOn {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(LinearGradient(colors: [Color.white.opacity(0.22), Color.clear], startPoint: .top, endPoint: .center))
                                    Text(track.kind?.rawValue ?? "R")
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(track.kind == nil ? p.ground : Color(hex: 0xFFFDF8))
                                }
                            }
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(isNow ? p.brass : (isOn ? track.color.opacity(0.92) : p.line.opacity(0.35)), lineWidth: isNow ? 2.1 : 0.85)
                            )
                            .shadow(color: isOn && isNow ? track.color.opacity(0.55) : Color.clear, radius: 7)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.035 : 0.045)))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.line.opacity(0.22), lineWidth: 0.7))
            }

            Spacer(minLength: 0)
        }
        .padding(14)
    }

    // MARK: - Smoke & Mirrors Collapsible Floating Bottom Studio Deck (Native NSVisualEffectView)

    private func iqaSmokeAndMirrorsDeck(
        iqa: IqaPattern,
        beats: [IqaBeatKind],
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let sheetRadius: CGFloat = arch.cardRadius == 0 ? 0 : max(20, min(28, arch.cardRadius + 10))

        return VStack(spacing: 0) {
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    deckTabPill("Catálogo (\(state.filteredIqaPatterns.count))", icon: "list.bullet.rectangle", active: ui.deckTab == 0, palette: p, arch: arch) { ui.deckTab = 0 }
                    deckTabPill("Passos (\(beats.count))", icon: "circle.grid.3x3", active: ui.deckTab == 1, palette: p, arch: arch) { ui.deckTab = 1 }
                    deckTabPill("Criador", icon: "slider.horizontal.below.square.filled.and.square", active: ui.deckTab == 2, palette: p, arch: arch) { ui.deckTab = 2 }
                    deckTabPill("Mixer", icon: "slider.vertical.3", active: ui.deckTab == 3, palette: p, arch: arch) { ui.deckTab = 3 }
                    deckTabPill("Treino", icon: "metronome.fill", active: ui.deckTab == 4, palette: p, arch: arch) { ui.deckTab = 4 }
                }

                Spacer(minLength: 8)

                if ui.deckTab == 0 {
                    Picker("Região", selection: $state.rhythmRegionFilter) {
                        ForEach(MicrotonalTheory.culturalRegions) { reg in
                            Text(reg.label).tag(reg.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 150)
                }

                HStack(spacing: 8) {
                    Rectangle().fill(p.line.opacity(0.38)).frame(width: 1, height: 16)
                    Text("\(iqa.name) · \(state.bpm) BPM")
                        .font(.system(size: 12, weight: .medium, design: .serif).italic())
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.deckOpen = false }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.muted)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(p.ink.opacity(0.06)))
                        .overlay(Circle().stroke(p.line.opacity(0.38), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Recolher painel rítmico")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(p.line.opacity(0.34))
                    .frame(height: 0.8)
                    .padding(.horizontal, 14)
            }

            Group {
                if ui.deckTab == 0 {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 172), spacing: 8)], spacing: 8) {
                            ForEach(state.filteredIqaPatterns) { pat in
                                let isCurrent = state.iqaId == pat.id
                                Button {
                                    state.selectIqa(pat.id)
                                    state.bpm = pat.defaultBpm
                                    state.rescheduleTransportIfRunning()
                                } label: {
                                    VStack(alignment: .leading, spacing: 2.5) {
                                        HStack {
                                            Text(pat.name)
                                                .font(.system(size: 12, weight: .semibold, design: arch.headingDesign))
                                                .foregroundStyle(isCurrent ? p.brass : p.ink)
                                                .lineLimit(1)
                                            Spacer()
                                            Text(pat.meterLabel)
                                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(isCurrent ? p.brass : p.muted)
                                        }
                                        Text(pat.notePt)
                                            .font(.system(size: 9.5))
                                            .foregroundStyle(p.muted)
                                            .lineLimit(1)
                                    }
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7.5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(isCurrent ? p.brass.opacity(0.18) : p.ink.opacity(p.isLight ? 0.04 : 0.06))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(isCurrent ? p.brass.opacity(0.65) : p.line.opacity(0.35), lineWidth: isCurrent ? 1.05 : 0.8)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } else if ui.deckTab == 1 {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("SEQUÊNCIA INTERATIVA DE PASSOS · CLIQUE PARA ALTERNAR DUM / TAK / KA / PAUSA")
                                .font(.system(size: 9.5, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(p.brass)
                            Spacer()
                            Text(iqa.notePt)
                                .font(.system(size: 10.5))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }

                        HStack(spacing: 6) {
                            ForEach(Array(beats.enumerated()), id: \.offset) { idx, kind in
                                let isNow = state.transportRunning && (state.currentIqaStep % max(1, beats.count) == idx)
                                Button {
                                    state.cycleIqaBeat(at: idx)
                                } label: {
                                    VStack(spacing: 2) {
                                        Text("\(idx + 1)")
                                            .font(.system(size: 9, design: .monospaced))
                                            .foregroundStyle(kind == .rest ? p.muted : Color(hex: 0xFFFDF8).opacity(0.80))
                                        Text(kind.rawValue)
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(kind == .rest ? p.muted : Color(hex: 0xFFFDF8))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(beatColor(kind, palette: p).opacity(kind == .rest ? 0.34 : 0.92)))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(isNow ? p.ink : p.line.opacity(0.4), lineWidth: isNow ? 2.0 : 0.8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                } else if ui.deckTab == 2 {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Text("CICLO ATUAL: \(state.activeIqaBeats.count) PASSOS")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)

                            Button { removeLastStep() } label: { Label("− Passo", systemImage: "minus.circle") }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(state.activeIqaBeats.count <= 2)

                            Button { appendRestStep() } label: { Label("+ Passo", systemImage: "plus.circle") }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(state.activeIqaBeats.count >= 16)

                            Button { rotateCycleLeft() } label: { Label("Rotacionar", systemImage: "arrow.triangle.2.circlepath") }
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

                        Text("Clique diretamente nos nós da Roda 360° para alternar entre Dum, Tak, Ka e Pausa, ou toque no centro da roda para iniciar/pausar. Use +Passo / −Passo para montar compassos compostos (5/8, 7/8, 9/8, 10/8, 13/8).")
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.muted)
                            .lineSpacing(2.5)
                        Spacer(minLength: 0)
                    }
                } else if ui.deckTab == 3 {
                    HStack(spacing: 12) {
                        drumSliderCard(label: "Dum (Grave)", value: $state.dumGain, color: p.luthier.rootGem, palette: p, arch: arch)
                        drumSliderCard(label: "Tak (Borda)", value: $state.takGain, color: p.accentBlue, palette: p, arch: arch)
                        drumSliderCard(label: "Ka (Ornamento)", value: $state.kaGain, color: p.luthier.microGem, palette: p, arch: arch)
                        drumSliderCard(label: "Pandeiro (Riqq)", value: $state.riqqGain, color: p.brass, palette: p, arch: arch)
                    }
                } else {
                    rhythmPrecisionTrainerTab(iqa: iqa, palette: p, arch: arch)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: sheetRadius,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.62 : 0.52,
            shadowRadius: 22
        )
    }

    // MARK: - Interactive Rhythmic Precision Trainer (Tab 4)

    private func rhythmPrecisionTrainerTab(iqa: IqaPattern, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let accuracy = ui.tapCount > 0 ? Int(round(Double(ui.tapInWindow) / Double(ui.tapCount) * 100.0)) : 0
        let avgErrMs = ui.tapCount > 0 ? ui.sumAbsDeltaMs / Double(ui.tapCount) : 0.0
        let hist = state.analytics.rhythmSummary(for: iqa.id)
        let delta = ui.lastTapDeltaMs ?? 0.0
        let inWindow = ui.lastTapDeltaMs != nil && abs(delta) <= 35.0

        return HStack(spacing: 14) {
            // Large Tactile Tap Pad
            Button {
                recordRhythmTap()
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(state.transportRunning ? p.ground : p.brass)
                    Text(state.transportRunning ? "BATER NO PULSO" : "INICIAR & TREINAR")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(state.transportRunning ? p.ground : p.ink)
                    Text("\(iqa.name) · \(state.bpm) BPM")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(state.transportRunning ? p.ground.opacity(0.8) : p.muted)
                }
                .frame(width: 196, height: 112)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: state.transportRunning
                                    ? [inWindow ? p.statusOk : p.brass, (inWindow ? p.statusOk : p.brass).opacity(0.82)]
                                    : [p.ink.opacity(p.isLight ? 0.06 : 0.09), p.ink.opacity(p.isLight ? 0.03 : 0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(state.transportRunning ? Color.white.opacity(0.35) : p.brass.opacity(0.55), lineWidth: 1.0)
                )
            }
            .buttonStyle(.plain)

            // Live Timing Feedback & Metrics
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("TREINO DE PRECISÃO RÍTMICA (±35 ms)")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(p.brass)
                    Spacer()
                    if ui.tapCount >= 4 {
                        Button("Salvar Sessão") {
                            state.analytics.recordRhythm(
                                iqaId: iqa.id,
                                iqaName: iqa.name,
                                bpm: state.bpm,
                                accuracyPct: accuracy,
                                avgErrorMs: avgErrMs,
                                tapCount: ui.tapCount
                            )
                            state.whisper("Treino salvo no histórico (\(accuracy)% em \(iqa.name))")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(p.brass)
                        .controlSize(.mini)
                    }
                    if ui.tapCount > 0 {
                        Button("Zerar") {
                            ui.resetTraining()
                        }
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .buttonStyle(.plain)
                    }
                }

                Text(ui.lastTapVerdict)
                    .font(.system(size: 16, weight: .semibold, design: arch.headingDesign))
                    .foregroundStyle(ui.lastTapDeltaMs == nil ? p.ink : (inWindow ? p.statusOk : p.micro))

                HStack(spacing: 10) {
                    trainerMetricPill(
                        label: "DESVIO",
                        value: ui.lastTapDeltaMs != nil ? String(format: "%+.0f ms", delta) : "—",
                        color: ui.lastTapDeltaMs == nil ? p.muted : (inWindow ? p.statusOk : p.micro),
                        palette: p
                    )
                    trainerMetricPill(
                        label: "PRECISÃO",
                        value: ui.tapCount > 0 ? "\(accuracy)%" : "—",
                        color: accuracy >= 75 ? p.statusOk : p.brass,
                        palette: p
                    )
                    trainerMetricPill(
                        label: "TOQUES",
                        value: "\(ui.tapInWindow)/\(ui.tapCount)",
                        color: p.accentBlue,
                        palette: p
                    )
                }

                if hist.sessions > 0 {
                    Text("Histórico (\(iqa.name)): \(hist.sessions) sessões · Erro médio \(String(format: "%.0f ms", hist.avgErrorMs)) · Recorde \(hist.bestAccuracy)%")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func trainerMetricPill(label: String, value: String, color: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 8.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(p.muted)
            Text(value)
                .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(p.ink.opacity(0.10), lineWidth: 0.8))
    }

    private func recordRhythmTap() {
        if !state.transportRunning {
            state.toggleTransport()
            ui.lastTapVerdict = "Ciclo iniciado — acompanhe o pulso!"
            return
        }
        let now = Date().timeIntervalSinceReferenceDate
        state.audio.triggerDrum(.tak)
        let stepSec = max(0.08, 60.0 / Double(max(40, state.bpm)) / 2.0)
        let elapsed = max(0.0, now - state.lastDrumHitAt).truncatingRemainder(dividingBy: stepSec)
        let signedSec = elapsed <= stepSec * 0.5 ? elapsed : (elapsed - stepSec)
        let deltaMs = signedSec * 1000.0

        ui.tapCount += 1
        ui.sumAbsDeltaMs += abs(deltaMs)
        ui.lastTapDeltaMs = deltaMs
        ui.lastTapPulseAt = now
        if abs(deltaMs) <= 35.0 {
            ui.tapInWindow += 1
            ui.lastTapVerdict = "Cravado no pulso! (\(String(format: "%+.0f ms", deltaMs)))"
        } else if deltaMs < 0 {
            ui.lastTapVerdict = "Adiantado (\(String(format: "%.0f ms", deltaMs)))"
        } else {
            ui.lastTapVerdict = "Atrasado (\(String(format: "+%.0f ms", deltaMs)))"
        }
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
        case 0:
            SayrRhythmCatalogBrowser(
                state: state,
                showABControls: true,
                maxListHeight: 196,
                onSelect: { capsule.close() }
            )
        case 1:
            VStack(alignment: .leading, spacing: 10) {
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
                HStack(spacing: 14) {
                    SayrPopoverField("Feel Regional", palette: p) {
                        Picker("Feel Regional", selection: $state.iqaRegionalFeel) {
                            ForEach(IqaRegionalFeel.allCases) { feel in
                                Text(feel.label).tag(feel)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }
                    SayrPopoverField("Ornamento de Subdivisão", palette: p) {
                        Picker("Ornamento", selection: $state.iqaSubdivisionOrnament) {
                            ForEach(IqaSubdivisionOrnament.allCases) { orn in
                                Text(orn.label).tag(orn)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }
                    SayrPopoverField("Count-in", palette: p) {
                        Picker("Count-in", selection: $state.iqaCountInBars) {
                            Text("Off").tag(0)
                            Text("1 comp.").tag(1)
                            Text("2 comp.").tag(2)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                }
            }
        case 2:
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    SayrPopoverField("Densidade Rítmica", palette: p) {
                        Picker("Densidade", selection: Binding(
                            get: { state.iqaOrnamented },
                            set: { val in
                                if val != state.iqaOrnamented { state.toggleIqaOrnamented() }
                            }
                        )) {
                            Text("Base").tag(false)
                            Text("Ornamentado").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                    SayrPopoverField("Sequenciador Multi-Seção", palette: p) {
                        Picker("Sequenciador", selection: Binding(
                            get: { max(state.iqaSequencerMode, state.iqaSequencerAB ? 1 : 0) },
                            set: { mode in
                                state.iqaSequencerMode = mode
                                state.iqaSequencerAB = (mode > 0)
                                if mode == 0 { state.iqaActiveSlot = 0; state.iqaActiveSlotB = false }
                            }
                        )) {
                            Text("Fixo").tag(0)
                            Text("A → B").tag(1)
                            Text("A → B → C").tag(2)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                }
                HStack(spacing: 12) {
                    Toggle("Arranjador A → B → C → Break", isOn: $state.iqaChainEnabled)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    if state.iqaChainEnabled {
                        HStack(spacing: 4) {
                            ForEach(Array(state.iqaChainSlots.enumerated()), id: \.element.id) { idx, slot in
                                let isCur = state.transportRunning && (state.iqaChainSlotIndex % max(1, state.iqaChainSlots.count) == idx)
                                Text("\(slot.section.badge)×\(slot.repeats)")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(isCur ? p.brass.opacity(0.28) : p.ink.opacity(0.07)))
                                    .overlay(Capsule().stroke(isCur ? p.brass : p.ink.opacity(0.12), lineWidth: 0.8))
                                    .foregroundStyle(isCur ? p.brass : p.muted)
                            }
                        }
                    }
                    Spacer()
                }
                HStack(spacing: 14) {
                    if state.iqaSequencerMode == 2 || state.iqaChainEnabled {
                        SayrPopoverField("Seção C (Ponte)", palette: p) {
                            Picker("Seção C", selection: $state.iqaTertiaryId) {
                                ForEach(MicrotonalTheory.iqaPatterns) { pat in
                                    Text(pat.name).tag(pat.id)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }
                    }
                    Toggle("Auto-Fill na virada", isOn: $state.iqaAutoFill)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    SayrPopoverField("Geometria", palette: p) {
                        Picker("Geometria", selection: Binding(
                            get: { state.artisticFormOverride },
                            set: { state.artisticFormOverride = $0; state.persistPrefs() }
                        )) {
                            Text("Automática").tag("auto")
                            ForEach(SayrArtisticFormCatalog.forms) { form in
                                Text(form.label).tag(form.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        default:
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

                Button {
                    capsule.close()
                    state.exportIqaStemsPanel()
                } label: {
                    Label("Stems WAV", systemImage: "waveform.path.ecg")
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

    // MARK: - Geometry & UI Helpers

    private func polygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: Double) -> Path {
        var path = Path()
        for k in 0..<sides {
            let a = Double(k) * (2.0 * .pi / Double(sides)) + rotation
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * radius, y: center.y + CGFloat(sin(a)) * radius)
            if k == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func starPath(center: CGPoint, points: Int, outerR: CGFloat, innerR: CGFloat, rotation: Double) -> Path {
        var path = Path()
        let total = points * 2
        for i in 0..<total {
            let a = rotation + Double(i) * (.pi / Double(points))
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * r, y: center.y + CGFloat(sin(a)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func stageModePill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.22 : 0.20) : Color.clear))
                .overlay(Capsule().stroke(active ? p.brass.opacity(0.60) : Color.clear, lineWidth: 0.8))
                .foregroundStyle(active ? p.ink : p.muted)
        }
        .buttonStyle(.plain)
    }

    private func deckTabPill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, arch: SayrArchitecture, action: @escaping () -> Void) -> some View {
        let pillRadius: CGFloat = arch.controlRadius == 999 ? 999 : max(6, arch.controlRadius)
        return Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                    .foregroundStyle(active ? p.brass : p.muted.opacity(0.85))
                Text(title)
                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: pillRadius, style: .continuous)
                    .fill(active ? p.brass.opacity(p.isLight ? 0.16 : 0.15) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: pillRadius, style: .continuous)
                    .stroke(active ? p.brass.opacity(0.55) : Color.clear, lineWidth: 0.9)
            )
            .foregroundStyle(active ? p.ink : p.muted)
        }
        .buttonStyle(.plain)
    }

    private enum LegendGemShape { case octagon, circle, star, bead }

    private func legendGem(shape: LegendGemShape, label: String, color: Color, palette p: SayrPalette) -> some View {
        HStack(spacing: 4) {
            Group {
                switch shape {
                case .octagon: RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 8, height: 8).rotationEffect(.degrees(22.5))
                case .circle: Circle().fill(color).frame(width: 8, height: 8)
                case .star: Image(systemName: "sparkle").font(.system(size: 8.5)).foregroundStyle(color)
                case .bead: Circle().stroke(color, lineWidth: 1.4).frame(width: 7, height: 7)
                }
            }
            Text(label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(p.muted)
        }
    }

    private func drumSliderCard(label: String, value: Binding<Double>, color: Color, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.ink)
                Spacer()
                Text(String(format: "%.0f%%", value.wrappedValue * 100))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(color)
            }
            Slider(value: value, in: 0...1.5)
                .tint(color)
                .onChange(of: value.wrappedValue) { _, _ in
                    state.syncDrumMix()
                }
        }
        .padding(11)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.line.opacity(0.36), lineWidth: 0.8))
    }

    private func beatColor(_ kind: IqaBeatKind, palette p: SayrPalette) -> Color {
        switch kind {
        case .dum: return p.luthier.rootGem
        case .tak: return p.accentBlue
        case .ka: return p.luthier.microGem
        case .rest: return p.elevated
        }
    }

    private func auditionPad(title: String, keyHint: String, kind: IqaBeatKind, color: Color, palette p: SayrPalette) -> some View {
        let isLiveHit = state.transportRunning && state.lastDrumHitKind == kind
        return Button {
            state.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
            state.lastDrumHitKind = kind
            state.audio.triggerDrum(kind)
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(color)
                    .frame(width: isLiveHit ? 8.0 : 6.5, height: isLiveHit ? 8.0 : 6.5)
                    .shadow(color: isLiveHit ? color.opacity(0.85) : .clear, radius: 5)
                Text(title)
                    .font(.system(size: 11, weight: isLiveHit ? .bold : .semibold))
                Text(keyHint)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .sayrSmokeGlass(
                palette: p,
                cornerRadius: 999,
                material: .hudWindow,
                tintOpacity: isLiveHit ? 0.38 : (p.isLight ? 0.54 : 0.44),
                borderAccent: color.opacity(isLiveHit ? 0.95 : 0.55),
                shadowRadius: isLiveHit ? 12 : 8
            )
            .foregroundStyle(p.ink)
        }
        .buttonStyle(.plain)
    }
}
