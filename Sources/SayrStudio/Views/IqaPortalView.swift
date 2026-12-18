import SwiftUI

private enum IqaStageFocusMode: String, CaseIterable {
    case wheel
    case matrix
}

private enum IqaDeckTab: String, CaseIterable, Identifiable {
    case catalog
    case arranger
    case mixer
    case practice
    case custom
    case looper
    case export

    var id: String { rawValue }

    var label: String {
        switch self {
        case .catalog: return "Catálogo (\(MicrotonalTheory.iqaPatterns.count))"
        case .arranger: return "Arranjador A→B→C"
        case .mixer: return "Mixer & Sotaque"
        case .practice: return "Treino & Onset"
        case .custom: return "Construtor & Setlist"
        case .looper: return "Looper 4x"
        case .export: return "MIDI & Stems"
        }
    }

    var icon: String {
        switch self {
        case .catalog: return "circle.dashed.inset.filled"
        case .arranger: return "arrow.triangle.branch"
        case .mixer: return "slider.horizontal.3"
        case .practice: return "waveform.path.ecg"
        case .custom: return "hammer"
        case .looper: return "repeat.circle"
        case .export: return "square.and.arrow.up"
        }
    }
}

private final class IqaPortalUIState: ObservableObject {
    @Published var stageMode: IqaStageFocusMode = .wheel
    @Published var deckOpen: Bool = true
    @Published var deckTab: IqaDeckTab = .catalog
    @Published var wheelSculptOverride: String = "auto"
}

struct IqaPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = IqaPortalUIState()
    @StateObject private var capsule = SayrCapsuleController()

    private let sculptForms: [(id: String, label: String)] = [
        ("auto", "Automática (Tema)"),
        ("arabesque", "Arabesque"),
        ("iznik", "Iznik (12p)"),
        ("mesopotamia", "Mesopotâmia"),
        ("artdeco", "Art Déco"),
        ("african", "Africana (Hex)"),
        ("egyptian", "Egípcia"),
        ("artnouveau", "Art Nouveau"),
        ("vanguarda", "Vanguarda"),
        ("ukiyoe", "Ukiyo-e"),
        ("bauhaus", "Bauhaus"),
        ("safavid", "Safávida"),
        ("khatam", "Khatam"),
        ("baroque", "Barroca"),
        ("zellij", "Zellij"),
        ("tezhip", "Tezhip (16p)"),
        ("kufic", "Kúfica")
    ]

    private var effectiveSculptForm: String {
        if ui.wheelSculptOverride != "auto" { return ui.wheelSculptOverride }
        let id = state.palette.id.lowercased()
        if id.contains("iznik") { return "iznik" }
        if id.contains("bauhaus") { return "bauhaus" }
        if id.contains("ukiyo") || id.contains("sumi") { return "ukiyoe" }
        if id.contains("deco") { return "artdeco" }
        if id.contains("safav") || id.contains("isfahan") { return "safavid" }
        if id.contains("zellij") || id.contains("cordoba") { return "zellij" }
        if id.contains("cairo") || id.contains("nile") { return "egyptian" }
        return "arabesque"
    }

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let iqa = state.activeSequencerIqa

        VStack(spacing: 10) {
            // 1. Cápsula Flutuante de 4 Segmentos (1:1 Web app-sayr-iqa)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "circle.dashed.inset.filled", kicker: "Ritmo & Estilo", value: "\(iqa.name) · \(iqa.meterLabel)"),
                    SayrCommandSegment(id: 1, icon: "metronome", kicker: "Tempo & Groove", value: "\(state.bpm) BPM · \(state.iqaRegionalFeel.shortLabel) · \(polyShortLabel)"),
                    SayrCommandSegment(id: 2, icon: "dial.medium", kicker: "Timbres & Kits", value: state.percussionKit.shortLabel + (state.drumLabCoupled ? " + DrumLab" : "")),
                    SayrCommandSegment(id: 3, icon: "waveform", kicker: "Drone & Improviso", value: "\(state.currentRoot.label) · \(state.droneEnabled ? "ON" : "OFF")")
                ],
                controller: capsule
            ) { idx in
                iqaPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .zIndex(60)

            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 12) {
                    // 2. Palco Aberto Protagonista (Zero Caixa, Joalheria 360° ou Matriz DrumLab)
                    if ui.stageMode == .wheel {
                        sculpturalWheelStage(palette: p, iqa: iqa)
                    } else {
                        drumLabMatrixStage(palette: p, iqa: iqa)
                    }

                    // 3. Legenda Discreta + Alternância de Modo de Palco (1:1 Web)
                    HStack(spacing: 16) {
                        legendDot(color: p.luthier.rootGem, label: "Dum (Grave)", shape: "oct", palette: p)
                        legendDot(color: p.micro, label: "Tak (Borda)", shape: "circle", palette: p)
                        legendDot(color: p.brass, label: "Ka (Ornamento)", shape: "star", palette: p)
                        legendDot(color: p.muted.opacity(0.6), label: "Es (Respiro)", shape: "ring", palette: p)
                    }
                    .opacity(0.84)

                    HStack(spacing: 8) {
                        Button {
                            state.toggleTransport()
                        } label: {
                            Label(state.transportRunning ? "Pausar" : "Tocar", systemImage: state.transportRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 11, weight: .bold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(state.transportRunning ? p.statusOk : p.brass))
                                .foregroundStyle(p.ground)
                        }
                        .buttonStyle(.plain)

                        stageModePill("Roda 360°", icon: "circle.dashed.inset.filled", active: ui.stageMode == .wheel, palette: p) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) { ui.stageMode = .wheel }
                        }
                        stageModePill("Matriz DrumLab", icon: "square.grid.4x3.fill", active: ui.stageMode == .matrix, palette: p) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) { ui.stageMode = .matrix }
                        }
                        stageModePill("Tap", icon: "hand.tap", active: false, palette: p) {
                            state.tapTempo()
                        }
                        if state.iqaCountInRemaining > 0 {
                            Text("COUNT-IN \(state.iqaCountInRemaining)")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(p.statusDanger.opacity(0.20)))
                                .foregroundStyle(p.statusDanger)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.54 : 0.42, shadowRadius: 10)

                    Text("\(iqa.name) · \(iqa.meterLabel) · \(iqa.region) — \(iqa.notePt)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)

                    SayrIqaProExtensionsPanel(state: state)
                        .padding(.horizontal, 18)

                    // 4. Studio Deck em Vidro Fosco (Recolhível, 5 Compartimentos Limpos)
                    studioDeckSection(palette: p, arch: arch)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 18)
                }
            }
        }
    }

    private var polyShortLabel: String {
        switch state.iqaPolyrhythmLayer {
        case 1: return "Riqq 8ª"
        case 2: return "Riqq Contra"
        case 3: return "3:2 Cruz"
        default: return "Off"
        }
    }

    // MARK: - Palco Aberto: Roda Escultórica 360° (Fiel ao rhythmWheel360View.js)

    private func sculpturalWheelStage(palette p: SayrPalette, iqa: IqaPattern) -> some View {
        let beats = state.activeIqaBeats
        let sculpt = effectiveSculptForm
        let polyCount = state.iqaPolyrhythmLayer == 3 ? 6 : (state.iqaPolyrhythmLayer > 0 ? beats.count : 0)
        let metalAvailable = SayrMetalRuntime.shared.isAvailable
        let fillAnticipation = state.transportRunning && (state.lastIqaWasFill || (state.iqaAutoFill && beats.count >= 4 && state.currentIqaStep >= beats.count - 2 && (state.iqaCycleCounter % 4 == 3 || state.iqaSequencerMode > 0 || state.iqaChainEnabled)))

        return GeometryReader { geo in
            let side = min(geo.size.width - 24, 412)
            let membraneDiameter = side * (104.0 / 400.0)
            ZStack {
                // Soft ambient radial stage spotlight (Zero Box)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [p.brass.opacity(p.isLight ? 0.14 : 0.22), p.stageSpot.opacity(0.20), Color.clear],
                            center: .center,
                            startRadius: 18,
                            endRadius: side * 0.56
                        )
                    )
                    .frame(width: side * 1.12, height: side * 1.12)
                    .allowsHitTesting(false)

                // Fase 2: Metal GPU Reactive Drum-Head Membrane in Center Plate
                if metalAvailable {
                    SayrIqaMembraneMetalView(
                        hitAt: state.lastDrumHitAt,
                        riqqAt: state.lastRiqqHitAt,
                        hitKind: state.lastDrumHitKind,
                        fillActive: fillAnticipation,
                        palette: p
                    )
                    .frame(width: membraneDiameter, height: membraneDiameter)
                    .clipShape(Circle())
                    .allowsHitTesting(false)
                }

                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    let hitAge = now - state.lastDrumHitAt
                    let stepAge = now - state.lastIqaStepAt
                    let riqqAge = now - state.lastRiqqHitAt
                    let stepDuration = 60.0 / Double(max(40, state.bpm)) * 0.5
                    Canvas { ctx, size in
                        let cx = size.width * 0.5
                        let cy = size.height * 0.5
                        let scale = min(size.width, size.height) / 400.0
                        ctx.translateBy(x: cx - 200 * scale, y: cy - 200 * scale)
                        ctx.scaleBy(x: scale, y: scale)

                        drawSculpturalWheel(
                            ctx: &ctx,
                            beats: beats,
                            activeStep: state.transportRunning ? state.currentIqaStep : -1,
                            polyCount: polyCount,
                            sculptForm: sculpt,
                            hitAge: hitAge,
                            stepAge: stepAge,
                            stepDuration: stepDuration,
                            riqqAge: riqqAge,
                            fillActive: fillAnticipation,
                            metalMembraneActive: metalAvailable,
                            countIn: state.iqaCountInRemaining,
                            palette: p,
                            now: now
                        )
                    }
                    .drawingGroup()
                    .frame(width: side, height: side)
                    .contentShape(Circle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { val in
                                let scale = side / 400.0
                                let vx = val.location.x / max(0.01, scale)
                                let vy = val.location.y / max(0.01, scale)
                                handleWheelTap(vx: vx, vy: vy, beats: beats)
                            }
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 416)
    }

    private func handleWheelTap(vx: CGFloat, vy: CGFloat, beats: [IqaBeatKind]) {
        let cx: CGFloat = 200
        let cy: CGFloat = 200
        let distCenter = hypot(vx - cx, vy - cy)
        if distCenter < 54 {
            state.toggleTransport()
            return
        }
        let rMain: CGFloat = 136
        let n = max(1, beats.count)
        for idx in 0..<n {
            let ang = (Double(idx) / Double(n)) * 2.0 * .pi - .pi * 0.5
            let nx = cx + CGFloat(cos(ang)) * rMain
            let ny = cy + CGFloat(sin(ang)) * rMain
            if hypot(vx - nx, vy - ny) <= 28 {
                state.cycleIqaBeat(at: idx)
                return
            }
        }
    }

    private func drawSculpturalWheel(
        ctx: inout GraphicsContext,
        beats: [IqaBeatKind],
        activeStep: Int,
        polyCount: Int,
        sculptForm: String,
        hitAge: TimeInterval,
        stepAge: TimeInterval,
        stepDuration: TimeInterval,
        riqqAge: TimeInterval,
        fillActive: Bool,
        metalMembraneActive: Bool,
        countIn: Int,
        palette p: SayrPalette,
        now: TimeInterval
    ) {
        let cx: CGFloat = 200
        let cy: CGFloat = 200
        let rMain: CGFloat = 136
        let rPoly: CGFloat = 88
        let n = max(1, beats.count)

        // 1. Halo radial + Aro duplo astrolábio (reage ao Auto-Fill nos 2 últimos passos)
        let outerHaloColor = fillActive ? p.brass.opacity(0.28) : p.brass.opacity(0.16)
        ctx.fill(
            Path(ellipseIn: CGRect(x: cx - 192, y: cy - 192, width: 384, height: 384)),
            with: .radialGradient(
                Gradient(colors: [outerHaloColor, p.elevated.opacity(0.24), Color.clear]),
                center: CGPoint(x: cx, y: cy),
                startRadius: 12,
                endRadius: 192
            )
        )
        ctx.stroke(
            Path(ellipseIn: CGRect(x: cx - 184, y: cy - 184, width: 368, height: 368)),
            with: .linearGradient(
                Gradient(colors: [p.brass.opacity(fillActive ? 0.88 : 0.56), p.ink.opacity(0.14), p.brass.opacity(fillActive ? 0.72 : 0.36)]),
                startPoint: CGPoint(x: 16, y: 16),
                endPoint: CGPoint(x: 384, y: 384)
            ),
            lineWidth: fillActive ? 2.6 : 2.0
        )
        ctx.stroke(
            Path(ellipseIn: CGRect(x: cx - 176, y: cy - 176, width: 352, height: 352)),
            with: .color(p.line.opacity(0.45)),
            lineWidth: 1.0
        )

        // 2. Forma Escultórica de Fundo (16 arquiteturas 1:1 Web)
        drawSculpturalBackdrop(ctx: &ctx, form: sculptForm, cx: cx, cy: cy, palette: p)

        // 3. Graduação de bússola 36-ticks no perímetro externo
        for i in 0..<36 {
            let ang = (Double(i) / 36.0) * 2.0 * .pi - .pi * 0.5
            let isCard = (i % 9 == 0)
            let r1: CGFloat = isCard ? 175 : 180
            let r2: CGFloat = 185
            var tick = Path()
            tick.move(to: CGPoint(x: cx + CGFloat(cos(ang)) * r1, y: cy + CGFloat(sin(ang)) * r1))
            tick.addLine(to: CGPoint(x: cx + CGFloat(cos(ang)) * r2, y: cy + CGFloat(sin(ang)) * r2))
            ctx.stroke(tick, with: .color(isCard ? p.brass.opacity(0.75) : p.muted.opacity(0.38)), lineWidth: isCard ? 1.8 : 0.9)
        }

        // 4. Régua circular graduada dos pulsos do ciclo
        for i in 0..<n {
            let ang = (Double(i) / Double(n)) * 2.0 * .pi - .pi * 0.5
            let isMajor = (i == 0 || (n % 2 == 0 && i == n / 2))
            let r1: CGFloat = rMain - (isMajor ? 24 : 14)
            let r2: CGFloat = rMain + (isMajor ? 22 : 15)
            var tPath = Path()
            tPath.move(to: CGPoint(x: cx + CGFloat(cos(ang)) * r1, y: cy + CGFloat(sin(ang)) * r1))
            tPath.addLine(to: CGPoint(x: cx + CGFloat(cos(ang)) * r2, y: cy + CGFloat(sin(ang)) * r2))
            ctx.stroke(tPath, with: .color(isMajor ? p.brass.opacity(0.62) : p.line.opacity(0.45)), lineWidth: isMajor ? 1.8 : 1.0)
        }

        // 5. Trilha rebaixada + órbita principal + shimmer do Riqq
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - rMain, y: cy - rMain, width: rMain * 2, height: rMain * 2)), with: .color(p.ground.opacity(0.55)), lineWidth: 10)
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - rMain, y: cy - rMain, width: rMain * 2, height: rMain * 2)), with: .color(p.brass.opacity(fillActive ? 0.72 : 0.46)), lineWidth: fillActive ? 2.0 : 1.5)

        if polyCount > 0 || riqqAge < 0.45 {
            let riqqBoost = riqqAge < 0.45 ? max(0.0, 1.0 - riqqAge / 0.45) : 0.0
            ctx.stroke(
                Path(ellipseIn: CGRect(x: cx - rPoly, y: cy - rPoly, width: rPoly * 2, height: rPoly * 2)),
                with: .color(p.accentBlue.opacity(0.35 + riqqBoost * 0.55)),
                style: StrokeStyle(lineWidth: 1.3 + CGFloat(riqqBoost) * 1.4, dash: [4, 4])
            )
        }

        // Prato central: aro metálico + fallback caso Metal não esteja disponível
        ctx.stroke(
            Path(ellipseIn: CGRect(x: cx - 58, y: cy - 58, width: 116, height: 116)),
            with: .color(fillActive ? p.brass.opacity(0.88) : p.brass.opacity(0.55)),
            lineWidth: fillActive ? 2.2 : 1.5
        )
        if !metalMembraneActive {
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - 52, y: cy - 52, width: 104, height: 104)),
                with: .radialGradient(
                    Gradient(colors: [p.elevated.opacity(0.96), p.ground.opacity(0.94)]),
                    center: CGPoint(x: cx - 12, y: cy - 14),
                    startRadius: 6,
                    endRadius: 62
                )
            )
        } else {
            ctx.stroke(
                Path(ellipseIn: CGRect(x: cx - 52, y: cy - 52, width: 104, height: 104)),
                with: .color(Color.white.opacity(p.isLight ? 0.30 : 0.16)),
                lineWidth: 1.1
            )
        }

        // 6. Ponteiro orbital contínuo 60fps com cauda luminosa em múltiplas camadas
        if activeStep >= 0 {
            let ang = SayrVisualPhysics.continuousOrbitalAngle(
                activeStep: activeStep,
                totalSteps: n,
                stepAge: stepAge,
                stepDuration: stepDuration
            )
            let trailColor = fillActive ? p.luthier.rootGem : p.brass
            for layerIdx in 0..<5 {
                let span = 0.52 * (1.0 - Double(layerIdx) * 0.17)
                let alpha = 0.055 + Double(layerIdx) * 0.042
                var fan = Path()
                fan.move(to: CGPoint(x: cx + CGFloat(cos(ang - span)) * 54, y: cy + CGFloat(sin(ang - span)) * 54))
                fan.addArc(center: CGPoint(x: cx, y: cy), radius: rMain, startAngle: Angle(radians: ang - span), endAngle: Angle(radians: ang), clockwise: false)
                fan.addLine(to: CGPoint(x: cx + CGFloat(cos(ang)) * 54, y: cy + CGFloat(sin(ang)) * 54))
                fan.addArc(center: CGPoint(x: cx, y: cy), radius: 54, startAngle: Angle(radians: ang), endAngle: Angle(radians: ang - span), clockwise: true)
                fan.closeSubpath()
                ctx.fill(fan, with: .color(trailColor.opacity(alpha)))
            }

            var orbitTrail = Path()
            orbitTrail.addArc(center: CGPoint(x: cx, y: cy), radius: rMain, startAngle: Angle(radians: ang - 0.45), endAngle: Angle(radians: ang), clockwise: false)
            ctx.stroke(orbitTrail, with: .color(trailColor.opacity(0.68)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))

            var hand = Path()
            hand.move(to: CGPoint(x: cx + CGFloat(cos(ang)) * 52, y: cy + CGFloat(sin(ang)) * 52))
            hand.addLine(to: CGPoint(x: cx + CGFloat(cos(ang)) * rMain, y: cy + CGFloat(sin(ang)) * rMain))
            ctx.stroke(hand, with: .color(trailColor.opacity(0.32)), style: StrokeStyle(lineWidth: 6.0, lineCap: .round))
            ctx.stroke(hand, with: .color(trailColor), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))

            let tipX = cx + CGFloat(cos(ang)) * rMain
            let tipY = cy + CGFloat(sin(ang)) * rMain
            ctx.fill(
                Path(ellipseIn: CGRect(x: tipX - 24, y: tipY - 24, width: 48, height: 48)),
                with: .radialGradient(Gradient(colors: [trailColor.opacity(0.45), Color.clear]), center: CGPoint(x: tipX, y: tipY), startRadius: 2, endRadius: 24)
            )
            ctx.fill(Path(ellipseIn: CGRect(x: tipX - 4.2, y: tipY - 4.2, width: 8.4, height: 8.4)), with: .color(Color(hex: 0xFFFDF8)))
        }

        // 7. Nós táteis em 3 camadas com física elástica (spring-damper) e dupla onda de choque
        for idx in 0..<n {
            let kind = beats[idx]
            let ang = (Double(idx) / Double(n)) * 2.0 * .pi - .pi * 0.5
            let x = cx + CGFloat(cos(ang)) * rMain
            let y = cy + CGFloat(sin(ang)) * rMain
            let isAct = (activeStep == idx)
            let isFillTail = fillActive && idx >= n - 2
            let elasticScale: CGFloat = isAct && kind != .rest
                ? SayrVisualPhysics.elasticHitScale(age: hitAge, duration: 0.34, peakBoost: kind == .dum ? 0.28 : 0.22)
                : 1.0

            if isAct && kind != .rest && hitAge < 0.42 {
                let t = CGFloat(max(0, min(1, hitAge / 0.42)))
                let ripColor = kind == .dum ? p.luthier.rootGem : (kind == .tak ? p.micro : p.brass)
                let ripR1 = 18 + t * 28
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: x - ripR1, y: y - ripR1, width: ripR1 * 2, height: ripR1 * 2)),
                    with: .color(ripColor.opacity(Double(1.0 - t) * 0.82)),
                    lineWidth: 2.4 * (1.0 - t * 0.5)
                )
                if t > 0.14 {
                    let t2 = (t - 0.14) / 0.86
                    let ripR2 = 16 + t2 * 19
                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: x - ripR2, y: y - ripR2, width: ripR2 * 2, height: ripR2 * 2)),
                        with: .color(Color(hex: 0xFFFDF8).opacity(Double(1.0 - t2) * 0.45)),
                        lineWidth: 1.2
                    )
                }
            }

            if isFillTail {
                let pulse = 0.5 + 0.5 * sin(now * 14.0)
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: x - 24, y: y - 24, width: 48, height: 48)),
                    with: .color(p.brass.opacity(0.30 + pulse * 0.35)),
                    style: StrokeStyle(lineWidth: 1.4, dash: [3, 3])
                )
            }

            switch kind {
            case .dum:
                let r: CGFloat = (isAct ? 21.5 : 20.0) * elasticScale
                let oct = regularPolygonPath(cx: x, cy: y, r: r, sides: 8, rotDeg: 22.5)
                ctx.fill(oct, with: .linearGradient(Gradient(colors: [p.luthier.rootGem, p.luthier.rootGemDark]), startPoint: CGPoint(x: x - r, y: y - r), endPoint: CGPoint(x: x + r, y: y + r)))
                ctx.stroke(oct, with: .color(isAct ? Color.white : p.brass), lineWidth: isAct ? 2.5 : 1.6)
                ctx.stroke(Path(ellipseIn: CGRect(x: x - r * 0.72, y: y - r * 0.72, width: r * 1.44, height: r * 1.44)), with: .color(Color.white.opacity(0.28)), lineWidth: 1.0)
                ctx.fill(Path(ellipseIn: CGRect(x: x - r * 0.40, y: y - r * 0.44, width: 5.5, height: 5.5)), with: .color(Color.white.opacity(0.48)))
            case .tak:
                let r: CGFloat = (isAct ? 17.6 : 16.2) * elasticScale
                let circ = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                ctx.fill(circ, with: .linearGradient(Gradient(colors: [p.micro, p.micro.opacity(0.76)]), startPoint: CGPoint(x: x - r, y: y - r), endPoint: CGPoint(x: x + r, y: y + r)))
                ctx.stroke(circ, with: .color(isAct ? Color.white : p.luthier.sadaf), lineWidth: isAct ? 2.3 : 1.4)
                ctx.fill(Path(ellipseIn: CGRect(x: x - r * 0.38, y: y - r * 0.44, width: 4.5, height: 4.5)), with: .color(Color.white.opacity(0.48)))
            case .ka:
                let rOut: CGFloat = (isAct ? 17.8 : 15.5) * elasticScale
                let rIn: CGFloat = (isAct ? 9.8 : 8.5) * elasticScale
                let star = starPolygonPath(cx: x, cy: y, rOut: rOut, rIn: rIn, tips: 4, rotDeg: -90)
                ctx.fill(star, with: .color(p.brass.opacity(0.94)))
                ctx.stroke(star, with: .color(isAct ? Color.white : p.ground), lineWidth: 1.4)
            case .rest:
                let r: CGFloat = isAct ? 12.2 : 9.6
                let circ = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                ctx.fill(circ, with: .color(p.elevated.opacity(0.85)))
                ctx.stroke(circ, with: .color(isAct ? p.brass : p.line.opacity(0.75)), lineWidth: 1.3)
            }

            let letter = kind == .dum ? "D" : (kind == .tak ? "T" : (kind == .ka ? "K" : "·"))
            let txtColor: Color = kind == .rest ? p.muted : Color(hex: 0xFFFDF8)
            ctx.draw(Text(letter).font(.system(size: kind == .dum ? 12 : 10.5, weight: .bold, design: .monospaced)).foregroundStyle(txtColor), at: CGPoint(x: x, y: y))
        }

        // 8. Anel 2 Polirrítmico
        if polyCount > 0 {
            let activePoly = activeStep >= 0 ? (activeStep % polyCount) : -1
            for idx in 0..<polyCount {
                let ang = (Double(idx) / Double(polyCount)) * 2.0 * .pi - .pi * 0.5
                let x = cx + CGFloat(cos(ang)) * rPoly
                let y = cy + CGFloat(sin(ang)) * rPoly
                let isAct = (idx == activePoly)
                let r: CGFloat = (isAct ? 9.5 : 6.2) * (isAct ? SayrVisualPhysics.elasticHitScale(age: riqqAge, duration: 0.26, peakBoost: 0.20) : 1.0)
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(isAct ? p.accentBlue : p.accentBlue.opacity(0.65)))
                ctx.stroke(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color.white.opacity(0.65)), lineWidth: 1.0)
            }
        }

        // 9. Mostrador Central Editorial (com badge AUTO-FILL quando ativo)
        let nonRest = beats.filter { $0 != .rest }.count
        let mainText = countIn > 0 ? "COUNT \(countIn)" : (polyCount > 0 ? "\(n):\(polyCount)" : "\(n) / \(nonRest)")
        let subText = fillActive
            ? "✦ AUTO-FILL"
            : (state.iqaChainEnabled ? "CADEIA \(state.iqaChainSlots[state.iqaChainSlotIndex % max(1, state.iqaChainSlots.count)].section.badge)" : sculptForm.uppercased())
        ctx.draw(Text(mainText).font(.system(size: 16, weight: .bold, design: .serif)).foregroundStyle(p.ink), at: CGPoint(x: cx, y: cy - 6))
        ctx.draw(Text(subText).font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundStyle(fillActive ? p.luthier.rootGem : p.brass), at: CGPoint(x: cx, y: cy + 14))
    }

    private func drawSculpturalBackdrop(ctx: inout GraphicsContext, form: String, cx: CGFloat, cy: CGFloat, palette p: SayrPalette) {
        let strokeCol = p.brass.opacity(0.28)
        let softCol = p.ink.opacity(0.10)
        switch form {
        case "iznik":
            ctx.stroke(starPolygonPath(cx: cx, cy: cy, rOut: 174, rIn: 152, tips: 12), with: .color(strokeCol), lineWidth: 1.1)
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - 58, y: cy - 58, width: 116, height: 116)), with: .color(softCol), lineWidth: 1.0)
        case "artdeco":
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 176, sides: 16, rotDeg: -90), with: .color(strokeCol), lineWidth: 1.1)
            ctx.stroke(starPolygonPath(cx: cx, cy: cy, rOut: 164, rIn: 124, tips: 8), with: .color(softCol), lineWidth: 1.0)
        case "african":
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 174, sides: 6, rotDeg: 0), with: .color(strokeCol), lineWidth: 1.1)
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 156, sides: 6, rotDeg: 30), with: .color(softCol), lineWidth: 1.0)
        case "bauhaus":
            ctx.stroke(Path(CGRect(x: 34, y: 34, width: 332, height: 332)), with: .color(strokeCol), lineWidth: 1.2)
            var cross = Path()
            cross.move(to: CGPoint(x: 200, y: 26)); cross.addLine(to: CGPoint(x: 200, y: 374))
            cross.move(to: CGPoint(x: 26, y: 200)); cross.addLine(to: CGPoint(x: 374, y: 200))
            ctx.stroke(cross, with: .color(softCol), lineWidth: 1.0)
        case "zellij":
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 174, sides: 8, rotDeg: -67.5), with: .color(strokeCol), lineWidth: 1.1)
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 162, sides: 8, rotDeg: -90), with: .color(softCol), lineWidth: 1.0)
        case "tezhip":
            ctx.stroke(starPolygonPath(cx: cx, cy: cy, rOut: 176, rIn: 144, tips: 16), with: .color(strokeCol), lineWidth: 1.0)
        case "khatam":
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 174, sides: 3, rotDeg: -90), with: .color(strokeCol), lineWidth: 1.1)
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 174, sides: 3, rotDeg: 90), with: .color(strokeCol), lineWidth: 1.1)
        case "safavid":
            for deg in [0.0, 30.0, 60.0] {
                ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 164, sides: 4, rotDeg: 45 + deg), with: .color(deg == 0 ? strokeCol : softCol), lineWidth: 1.0)
            }
        default: // arabesque
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - 172, y: cy - 172, width: 344, height: 344)), with: .color(strokeCol), style: StrokeStyle(lineWidth: 1.0, dash: [3, 6]))
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 166, sides: 4, rotDeg: 45), with: .color(softCol), lineWidth: 1.0)
            ctx.stroke(regularPolygonPath(cx: cx, cy: cy, r: 166, sides: 4, rotDeg: 0), with: .color(softCol), lineWidth: 1.0)
        }
    }

    private func regularPolygonPath(cx: CGFloat, cy: CGFloat, r: CGFloat, sides: Int, rotDeg: Double = -90) -> Path {
        var path = Path()
        for i in 0..<sides {
            let a = (rotDeg + Double(i) * 360.0 / Double(sides)) * .pi / 180.0
            let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func starPolygonPath(cx: CGFloat, cy: CGFloat, rOut: CGFloat, rIn: CGFloat, tips: Int, rotDeg: Double = -90) -> Path {
        var path = Path()
        for i in 0..<(tips * 2) {
            let r = (i % 2 == 0) ? rOut : rIn
            let a = (rotDeg + Double(i) * 180.0 / Double(tips)) * .pi / 180.0
            let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    // MARK: - Modo Alternativo de Palco: Matriz DrumLab & Pads 1–4 (1:1 Web)

    private func drumLabMatrixStage(palette p: SayrPalette, iqa: IqaPattern) -> some View {
        let beats = state.activeIqaBeats
        let rows: [(label: String, kind: IqaBeatKind, color: Color)] = [
            ("DUM", .dum, p.luthier.rootGem),
            ("TAK", .tak, p.micro),
            ("KA", .ka, p.brass)
        ]

        return VStack(spacing: 14) {
            // 4 Pads Principais (Teclas 1–4) + 3 Pads Estendidos (5: Bendir, 6: Slap, 7: Daf)
            HStack(spacing: 10) {
                drumPadCard(key: "1", title: "DUM", sub: "Grave · Centro", color: p.luthier.rootGem, palette: p) {
                    state.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                    state.lastDrumHitKind = .dum
                    state.audio.triggerDrum(.dum, velocity: 0.96)
                }
                drumPadCard(key: "2", title: "TAK", sub: "Borda · Agudo", color: p.micro, palette: p) {
                    state.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                    state.lastDrumHitKind = .tak
                    state.audio.triggerDrum(.tak, velocity: 0.92)
                }
                drumPadCard(key: "3", title: "KA", sub: "Ornamento", color: p.brass, palette: p) {
                    state.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                    state.lastDrumHitKind = .ka
                    state.audio.triggerDrum(.ka, velocity: 0.86)
                }
                drumPadCard(key: "4", title: "RIQQ", sub: "Platinelas", color: p.accentBlue, palette: p) {
                    state.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                    state.audio.triggerRiqq(velocity: 0.85)
                }
            }

            HStack(spacing: 10) {
                drumPadCard(key: "5", title: "BENDIR", sub: "Snare Frame", color: p.brass, palette: p) {
                    state.triggerBendir()
                }
                drumPadCard(key: "6", title: "SLAP", sub: "Darbuka Seco", color: p.micro, palette: p) {
                    state.triggerDarbukaSlap()
                }
                drumPadCard(key: "7", title: "DAF", sub: "Anéis Metálicos", color: p.statusOk, palette: p) {
                    state.triggerDaf()
                }
            }

            // Grade Matricial 3×N interativa
            VStack(spacing: 8) {
                ForEach(rows, id: \.label) { row in
                    HStack(spacing: 6) {
                        Text(row.label)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(row.color)
                            .frame(width: 44, alignment: .leading)
                        ForEach(Array(beats.enumerated()), id: \.offset) { idx, beat in
                            let isHit = (beat == row.kind)
                            let isNow = (state.transportRunning && state.currentIqaStep == idx)
                            Button {
                                state.activeIqaBeats[idx] = isHit ? .rest : row.kind
                                if !isHit { state.audio.triggerDrum(row.kind, velocity: 0.90) }
                            } label: {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(isHit ? row.color.opacity(isNow ? 1.0 : 0.78) : p.elevated.opacity(isNow ? 0.95 : 0.45))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(isNow ? Color.white : (isHit ? row.color : p.line.opacity(0.4)), lineWidth: isNow ? 1.8 : 0.8)
                                    )
                                    .frame(height: 36)
                                    .overlay(
                                        Text("\(idx + 1)")
                                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(isHit ? Color.white : p.muted.opacity(0.7))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
            .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.56 : 0.42)
        }
        .padding(.horizontal, 24)
        .frame(minHeight: 310)
    }

    private func drumPadCard(key: String, title: String, sub: String, color: Color, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                    Spacer()
                    Text(key)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(color.opacity(0.22)))
                        .foregroundStyle(color)
                }
                Text(sub)
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.elevated.opacity(0.85)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(color.opacity(0.55), lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Studio Deck Recolhível (5 Compartimentos Limpos)

    private func studioDeckSection(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.deckOpen.toggle() }
                } label: {
                    Label(ui.deckOpen ? "Recolher" : "Expandir Deck", systemImage: ui.deckOpen ? "chevron.down" : "chevron.up")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.elevated.opacity(0.8)))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(IqaDeckTab.allCases) { tab in
                            let active = ui.deckTab == tab && ui.deckOpen
                            Button {
                                ui.deckTab = tab
                                if !ui.deckOpen { ui.deckOpen = true }
                            } label: {
                                Label(tab.label, systemImage: tab.icon)
                                    .font(.system(size: 11, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(active ? p.brass.opacity(0.22) : Color.clear))
                                    .overlay(Capsule().stroke(active ? p.brass.opacity(0.55) : p.line.opacity(0.28), lineWidth: 0.9))
                                    .foregroundStyle(active ? p.brass : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)

            if ui.deckOpen {
                Rectangle().fill(p.line.opacity(0.28)).frame(height: 0.8)
                Group {
                    switch ui.deckTab {
                    case .catalog:
                        SayrRhythmCatalogBrowser(state: state, showABControls: true, maxListHeight: 220)
                            .padding(14)
                    case .arranger:
                        arrangerDeckPane(palette: p)
                    case .mixer:
                        mixerAndFeelDeckPane(palette: p)
                    case .practice:
                        IqaPracticeAndLessonsDeckView(state: state)
                            .padding(14)
                    case .custom:
                        IqaCustomBuilderAndSetlistDeckView(state: state)
                            .padding(14)
                    case .looper:
                        MultitrackLooperDeckView(state: state, looper: state.looper)
                            .padding(14)
                    case .export:
                        exportDeckPane(palette: p)
                    }
                }
            }
        }
        .sayrSmokeGlass(palette: p, cornerRadius: arch.cardRadius, material: .hudWindow, tintOpacity: p.isLight ? 0.56 : 0.44, shadowRadius: 12)
    }

    private func arrangerDeckPane(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Toggle("Cadeia Estrutural A→B→C→Break", isOn: $state.iqaChainEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(p.ink)

                Spacer()

                Picker("Count-in", selection: $state.iqaCountInBars) {
                    Text("Count-in: Off").tag(0)
                    Text("1 Compasso").tag(1)
                    Text("2 Compassos").tag(2)
                }
                .pickerStyle(.menu)
                .frame(width: 140)

                Picker("Ornamento", selection: $state.iqaSubdivisionOrnament) {
                    ForEach(IqaSubdivisionOrnament.allCases) { o in
                        Text(o.label).tag(o)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 140)
            }

            HStack(spacing: 8) {
                ForEach(Array(state.iqaChainSlots.enumerated()), id: \.element.id) { idx, slot in
                    let isAct = state.iqaChainEnabled && state.transportRunning && (state.iqaChainSlotIndex % max(1, state.iqaChainSlots.count)) == idx
                    VStack(spacing: 6) {
                        HStack {
                            Text(slot.section.badge)
                                .font(.system(size: 12, weight: .bold, design: .serif))
                                .foregroundStyle(isAct ? p.ground : p.brass)
                            Spacer()
                            Text("×\(slot.repeats)")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(isAct ? p.ground : p.ink)
                        }
                        HStack(spacing: 6) {
                            Button("-") {
                                state.iqaChainSlots[idx].repeats = max(1, state.iqaChainSlots[idx].repeats - 1)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            Button("+") {
                                state.iqaChainSlots[idx].repeats = min(8, state.iqaChainSlots[idx].repeats + 1)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(isAct ? p.brass : p.elevated.opacity(0.75)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(isAct ? p.brass : p.line.opacity(0.45), lineWidth: 1))
                }
            }

            // v37 Loop de Prática Inteligente: Auto-Aceleração Progressiva de BPM + Velocidade de Estudo
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Toggle("Auto-Aceleração de BPM", isOn: $state.iqaBpmRampEnabled)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.ink)

                    if state.iqaBpmRampEnabled {
                        HStack(spacing: 4) {
                            Text("+BPM").font(.system(size: 9.5, weight: .bold)).foregroundStyle(p.muted)
                            ForEach([2, 4, 6, 8], id: \.self) { st in
                                SayrPopoverChip("+\(st)", isActive: state.iqaBpmRampStep == st, palette: p) {
                                    state.iqaBpmRampStep = st
                                }
                            }
                        }
                        HStack(spacing: 4) {
                            Text("a cada").font(.system(size: 9.5, weight: .bold)).foregroundStyle(p.muted)
                            ForEach([1, 2, 4], id: \.self) { cyc in
                                SayrPopoverChip("\(cyc)c", isActive: state.iqaBpmRampEveryCycles == cyc, palette: p, accent: p.accentBlue) {
                                    state.iqaBpmRampEveryCycles = cyc
                                }
                            }
                        }
                        HStack(spacing: 6) {
                            Text("Alvo \(state.iqaBpmRampTarget)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)
                            Slider(value: Binding(get: { Double(state.iqaBpmRampTarget) }, set: { state.iqaBpmRampTarget = Int($0) }), in: 60...220, step: 2)
                                .frame(width: 90)
                                .tint(p.brass)
                        }
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    Text("VELOCIDADE DE ESTUDO (100% AFINAÇÃO)")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(p.muted)
                    ForEach([0.50, 0.65, 0.75, 0.85, 1.00], id: \.self) { spd in
                        SayrPopoverChip("\(Int(round(spd * 100)))%", isActive: abs(state.practiceSpeedFactor - spd) < 0.02, palette: p, accent: p.micro) {
                            state.practiceSpeedFactor = spd
                            state.whisper("Velocidade de Estudo: \(Int(round(spd * 100)))% (afinação preservada)")
                        }
                    }
                    Spacer()
                }
            }
            .padding(10)
            .sayrElevatedGlassCard(palette: p, arch: state.architecture, accent: state.iqaBpmRampEnabled ? p.brass : nil, isHighlighted: state.iqaBpmRampEnabled)
        }
        .padding(14)
    }

    private func mixerAndFeelDeckPane(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SOTAQUE REGIONAL")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Picker("Sotaque", selection: $state.iqaRegionalFeel) {
                        ForEach(IqaRegionalFeel.allCases) { feel in
                            Text(feel.label).tag(feel)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("HUMANIZAÇÃO ORGÂNICA (\(Int(state.rhythmHumanize * 100))%)")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Slider(value: $state.rhythmHumanize, in: 0...1.0, step: 0.05)
                        .tint(p.brass)
                        .frame(width: 130)
                        .onChange(of: state.rhythmHumanize) { _, _ in state.syncAcousticModel() }
                }
                Toggle("Auto-Fill (4 ciclos)", isOn: $state.iqaAutoFill)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.ink)
                VStack(alignment: .leading, spacing: 4) {
                    Text("FORMA ESCULTÓRICA DA RODA (16)")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Picker("Escultura", selection: $ui.wheelSculptOverride) {
                        ForEach(sculptForms, id: \.id) { f in
                            Text(f.label).tag(f.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                Spacer()
            }

            HStack(spacing: 16) {
                drumFader("Dum", value: $state.dumGain, color: p.luthier.rootGem, palette: p)
                drumFader("Tak", value: $state.takGain, color: p.micro, palette: p)
                drumFader("Ka", value: $state.kaGain, color: p.brass, palette: p)
                drumFader("Riqq", value: $state.riqqGain, color: p.accentBlue, palette: p)
            }

            Divider().overlay(p.line.opacity(0.4))

            // Seleção expandida de Kits Percussivos (8) + Bateria DrumLab Acoplada
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("KIT PERCUSSIVO (16 TIMBRES)")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Picker("Kit", selection: Binding(
                            get: { state.percussionKit },
                            set: { state.percussionKit = $0; state.persistPrefs() }
                        )) {
                            ForEach(PercussionKitProfile.allCases) { kit in
                                Text(kit.label).tag(kit)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(width: 220)
                    }

                    Toggle("Bateria DrumLab Acoplada", isOn: Binding(
                        get: { state.drumLabCoupled },
                        set: { state.drumLabCoupled = $0; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(state.drumLabCoupled ? p.accentBlue : p.ink)

                    Spacer()

                    Toggle("Overlay Compacto", isOn: Binding(
                        get: { state.iqaOverlayMode == .compact },
                        set: { state.iqaOverlayMode = $0 ? .compact : .off; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(state.iqaOverlayMode == .compact ? p.brass : p.muted)
                }

                if state.drumLabCoupled {
                    HStack(spacing: 14) {
                        drumFader("DrumLab Master", value: Binding(
                            get: { state.drumLabGain },
                            set: { state.drumLabGain = $0; state.persistPrefs() }
                        ), color: p.accentBlue, palette: p)
                        drumFader("Bumbo (Kick)", value: $state.drumLabKickGain, color: p.luthier.rootGem, palette: p)
                        drumFader("Caixa (Snare)", value: $state.drumLabSnareGain, color: p.brass, palette: p)
                        drumFader("Chimbal (Hat)", value: $state.drumLabHatGain, color: p.micro, palette: p)
                    }
                }
            }
        }
        .padding(14)
    }

    private func drumFader(_ label: String, value: Binding<Double>, color: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.system(size: 11, weight: .bold)).foregroundStyle(color)
                Spacer()
                Text("\(Int(value.wrappedValue * 100))%").font(.system(size: 10, design: .monospaced)).foregroundStyle(p.muted)
            }
            Slider(value: value, in: 0...1.4, step: 0.05)
                .tint(color)
                .onChange(of: value.wrappedValue) { _, _ in state.syncDrumMix() }
        }
    }

    private func exportDeckPane(palette p: SayrPalette) -> some View {
        HStack(spacing: 10) {
            Button {
                state.exportIqaMidiPanel()
            } label: {
                Label("Exportar Groove MIDI (Ch 10)", systemImage: "pianokeys")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.brass))
                    .foregroundStyle(p.ground)
            }
            .buttonStyle(.plain)

            Button {
                state.exportIqaStemsPanel()
            } label: {
                Label("Exportar Stems WAV (Dum/Tak/Ka/Riqq)", systemImage: "waveform.path")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.45), lineWidth: 1))
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)

            Button {
                state.exportMultitrackSessionPanel()
            } label: {
                Label("Sessão 4 Pistas WAV", systemImage: "square.stack.3d.up")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line.opacity(0.5), lineWidth: 1))
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)

            // Drag-and-drop nativo macOS direto para DAW (Logic, Ableton, Reaper)
            if let midiURL = state.makeDraggableIqaMidiURL() {
                Label("Arrastar MIDI → DAW", systemImage: "hand.draw")
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.accentBlue.opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.accentBlue.opacity(0.55), lineWidth: 1))
                    .foregroundStyle(p.accentBlue)
                    .draggable(midiURL)
                    .help("Arraste diretamente para sua DAW para importar o ciclo rítmico em .mid")
            }

            Spacer()
        }
        .padding(14)
    }

    // MARK: - Popovers da Cápsula Superior

    @ViewBuilder
    private func iqaPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0:
            SayrRhythmCatalogBrowser(state: state, showABControls: true, maxListHeight: 200)
        case 1:
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("\(state.bpm) BPM").font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(p.brass)
                    Spacer()
                    Button("Tap Tempo") { state.tapTempo() }.buttonStyle(.bordered).controlSize(.small)
                    Button("Restaurar Base") { state.resetIqaPattern() }.buttonStyle(.bordered).controlSize(.small)
                }
                Slider(value: Binding(get: { Double(state.bpm) }, set: { state.bpm = Int($0); state.rescheduleTransportIfRunning() }), in: 40...220, step: 1)
                    .tint(p.brass)
                HStack(spacing: 12) {
                    SayrPopoverField("Swing (\(Int(state.iqaSwingAmount * 100))%)", palette: p) {
                        Slider(value: $state.iqaSwingAmount, in: 0...0.45, step: 0.05).tint(p.brass)
                    }
                    SayrPopoverField("Sotaque Regional", palette: p) {
                        Picker("Sotaque", selection: $state.iqaRegionalFeel) {
                            ForEach(IqaRegionalFeel.allCases) { f in Text(f.label).tag(f) }
                        }.labelsHidden().pickerStyle(.menu)
                    }
                }
                HStack(spacing: 10) {
                    Toggle("Auto-BPM (alvo \(state.iqaBpmRampTarget))", isOn: $state.iqaBpmRampEnabled)
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .font(.system(size: 10.5, weight: .semibold))
                    Spacer()
                    ForEach([0.50, 0.75, 1.00], id: \.self) { spd in
                        SayrPopoverChip("\(Int(round(spd * 100)))%", isActive: abs(state.practiceSpeedFactor - spd) < 0.02, palette: p, accent: p.micro) {
                            state.practiceSpeedFactor = spd
                        }
                    }
                }
                Divider().overlay(p.line.opacity(0.45))
                // Variações & Polirritmia integradas em Tempo & Groove
                VStack(alignment: .leading, spacing: 8) {
                    Text("VARIAÇÕES & POLIRRITMIA")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Toggle("Modo Ornamentado (Muzakhraf)", isOn: Binding(get: { state.iqaOrnamented }, set: { _ in state.toggleIqaOrnamented() }))
                        .toggleStyle(.switch).controlSize(.small)
                    Toggle("Auto-Fill Orgânico (a cada 4 ciclos)", isOn: $state.iqaAutoFill)
                        .toggleStyle(.switch).controlSize(.small)
                    SayrPopoverField("Polirritmia (Anel 2)", palette: p) {
                        Picker("Poli", selection: $state.iqaPolyrhythmLayer) {
                            Text("Desligada").tag(0)
                            Text("Riqq Colcheias").tag(1)
                            Text("Riqq Contratempo").tag(2)
                            Text("Polirritmia 3:2").tag(3)
                        }.labelsHidden().pickerStyle(.menu)
                    }
                }
            }
        case 2: // Seletor Rápido de Timbres Percussivos (16 Kits) + Link ao Mixer Aprofundado
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("TIMBRES PERCUSSIVOS (16 KITS)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Spacer()
                    Text(state.percussionKit.shortLabel)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                }
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 5) {
                        ForEach(PercussionKitProfile.allCases) { kit in
                            let active = state.percussionKit == kit
                            Button {
                                state.percussionKit = kit
                                state.persistPrefs()
                                state.audio.triggerDrum(.dum, velocity: 0.85)
                            } label: {
                                Text(kit.label)
                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(active ? p.brass : p.panel.opacity(0.65), in: RoundedRectangle(cornerRadius: 6))
                                    .foregroundStyle(active ? p.ground : p.ink)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.brass : p.line, lineWidth: 0.9))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 205)

                Divider().overlay(p.line.opacity(0.45))

                HStack(spacing: 12) {
                    Toggle("Bateria DrumLab", isOn: Binding(
                        get: { state.drumLabCoupled },
                        set: { state.drumLabCoupled = $0; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch).controlSize(.small)
                    Spacer()
                    Toggle("Overlay Compacto", isOn: Binding(
                        get: { state.iqaOverlayMode == .compact },
                        set: { state.iqaOverlayMode = $0 ? .compact : .off; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch).controlSize(.small)
                }

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        ui.deckTab = .mixer
                        ui.deckOpen = true
                    }
                    capsule.close()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 11, weight: .bold))
                        Text("Abrir Seletor Aprofundado (Mixer, Kits & DrumLab)")
                            .font(.system(size: 10.5, weight: .bold))
                        Spacer()
                        Image(systemName: "arrow.down.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(p.brass.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(p.brass)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.brass.opacity(0.55), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .frame(width: 390)
        default:
            VStack(alignment: .leading, spacing: 10) {
                Toggle("Drone Mestre 3:2 (\(state.currentRoot.label))", isOn: Binding(get: { state.droneEnabled }, set: { _ in state.toggleDrone() }))
                    .toggleStyle(.switch).controlSize(.small)
                Toggle("Ensemble Takht (Acompanhamento)", isOn: $state.takhtEnsembleEnabled)
                    .toggleStyle(.switch).controlSize(.small)
                SayrPopoverField("Tônica do Drone", palette: p) {
                    Picker("Tônica", selection: Binding(get: { state.rootQ }, set: { state.rootQ = $0; state.syncDrone() })) {
                        ForEach(MicrotonalTheory.roots) { r in Text(r.label).tag(r.id) }
                    }.labelsHidden().pickerStyle(.menu)
                }
            }
        }
    }

    private func stageModePill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(active ? p.brass.opacity(0.20) : Color.clear))
                .overlay(Capsule().stroke(active ? p.brass.opacity(0.55) : Color.clear, lineWidth: 0.9))
                .foregroundStyle(active ? p.brass : p.muted)
        }
        .buttonStyle(.plain)
    }

    private func legendDot(color: Color, label: String, shape: String, palette p: SayrPalette) -> some View {
        HStack(spacing: 5) {
            if shape == "ring" {
                Circle().stroke(color, lineWidth: 1.4).frame(width: 8.5, height: 8.5)
            } else if shape == "star" {
                Image(systemName: "sparkle").font(.system(size: 9)).foregroundStyle(color)
            } else {
                Circle().fill(color).frame(width: 8.5, height: 8.5)
            }
            Text(label).font(.system(size: 10.5)).foregroundStyle(p.muted)
        }
    }
}

// MARK: - v30.0 Multitrack Looper 4x Deck View (Reusable across Iqa' & Workbench)

struct MultitrackLooperDeckView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var looper: MultitrackLooperEngine

    var body: some View {
        let p = state.palette
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    looper.isLooping.toggle()
                    if looper.isLooping && !state.transportRunning { state.startTransport() }
                } label: {
                    Label(looper.isLooping ? "Looper Ativo" : "Ativar Looper", systemImage: looper.isLooping ? "repeat.circle.fill" : "repeat.circle")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(looper.isLooping ? p.statusOk : p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Toggle("Quantizar ao Compasso 1", isOn: $looper.quantizeToBarStart)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 10.5))

                Spacer()

                Button {
                    state.exportLooperStemsWav24Panel()
                } label: {
                    Label("Stems 24-bit WAV", systemImage: "waveform.and.magnifyingglass")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)

                Button("Limpar Tudo") { looper.clearAll() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
            }

            VStack(spacing: 6) {
                ForEach(Array(looper.tracks.enumerated()), id: \.element.id) { idx, track in
                    HStack(spacing: 8) {
                        Button {
                            looper.toggleArm(trackId: track.id)
                        } label: {
                            Circle()
                                .fill(track.isArmed ? p.statusDanger : p.elevated)
                                .overlay(Circle().stroke(p.statusDanger.opacity(0.75), lineWidth: 1.2))
                                .frame(width: 18, height: 18)
                                .overlay(Text("R").font(.system(size: 8.5, weight: .bold)).foregroundStyle(track.isArmed ? .white : p.statusDanger))
                        }
                        .buttonStyle(.plain)
                        .help("Armar gravação de overdub nesta pista")

                        VStack(alignment: .leading, spacing: 1) {
                            Text(track.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(p.ink)
                            Text("\(track.events.count) notas · \(track.roleBadge)")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundStyle(p.muted)
                        }
                        .frame(width: 155, alignment: .leading)

                        // Mini Waveform Visualizer per track
                        HStack(alignment: .bottom, spacing: 2) {
                            ForEach(Array(track.waveformBins.enumerated()), id: \.offset) { bIdx, amp in
                                let isPlayhead = looper.isLooping && (bIdx == Int(Double(looper.activeStep) / Double(max(1, looper.activeCycleSteps)) * 24.0))
                                RoundedRectangle(cornerRadius: 1.5)
                                    .fill(isPlayhead ? p.brass : (track.isMuted ? p.muted.opacity(0.25) : p.micro.opacity(0.78)))
                                    .frame(width: 4, height: max(3, CGFloat(amp) * 22))
                            }
                        }
                        .frame(height: 24)
                        .padding(.horizontal, 6)
                        .background(RoundedRectangle(cornerRadius: 6).fill(p.ground.opacity(0.45)))

                        Button("M") { looper.toggleMute(trackId: track.id) }
                            .font(.system(size: 9.5, weight: .bold))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.isMuted ? p.statusDanger.opacity(0.25) : p.elevated))
                            .foregroundStyle(track.isMuted ? p.statusDanger : p.muted)
                            .buttonStyle(.plain)

                        Button("S") { looper.toggleSolo(trackId: track.id) }
                            .font(.system(size: 9.5, weight: .bold))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.isSolo ? p.brass.opacity(0.30) : p.elevated))
                            .foregroundStyle(track.isSolo ? p.brass : p.muted)
                            .buttonStyle(.plain)

                        Slider(value: $looper.tracks[idx].volume, in: 0...1.2)
                            .tint(p.brass)
                            .frame(width: 68)

                        Button {
                            looper.clearTrack(trackId: track.id)
                        } label: {
                            Image(systemName: "trash").font(.system(size: 10)).foregroundStyle(p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated.opacity(0.60)))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(track.isArmed ? p.statusDanger.opacity(0.65) : p.line.opacity(0.30), lineWidth: 0.9))
                }
            }
        }
    }
}
