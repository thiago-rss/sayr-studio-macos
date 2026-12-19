import SwiftUI
import AppKit
import UniformTypeIdentifiers

private enum IqaStageFocusMode: String, CaseIterable {
    case wheel
    case matrix
}

private enum IqaDeckTab: String, CaseIterable, Identifiable {
    case catalog
    case arranger
    case mixer
    case proExtensions
    case practice
    case custom
    case looper
    case export

    var id: String { rawValue }

    var label: String {
        switch self {
        case .catalog: return "Catálogo (\(MicrotonalTheory.iqaPatterns.count))"
        case .arranger: return "Arranjador"
        case .mixer: return "Mixer & Kits"
        case .proExtensions: return "Percussão Pro"
        case .practice: return "Treino"
        case .custom: return "Construtor"
        case .looper: return "Looper 4x"
        case .export: return "MIDI & Stems"
        }
    }

    var icon: String {
        switch self {
        case .catalog: return "circle.dashed.inset.filled"
        case .arranger: return "arrow.triangle.branch"
        case .mixer: return "slider.horizontal.3"
        case .proExtensions: return "waveform.badge.magnifyingglass"
        case .practice: return "waveform.path.ecg"
        case .custom: return "hammer"
        case .looper: return "repeat.circle"
        case .export: return "square.and.arrow.up"
        }
    }
}

private final class IqaPortalUIState: ObservableObject {
    @Published var stageMode: IqaStageFocusMode = .wheel
    @Published var deckOpen: Bool = false
    @Published var deckTab: IqaDeckTab = .catalog
    @Published var wheelSculptOverride: String = "auto"
    @Published var deepTimbrePopoverOpen: Bool = false
    @Published var showRhythmicStaff: Bool = true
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
            .padding(.horizontal, 20)
            .padding(.top, 4)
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
                        stageModePill("Pauta", icon: "music.note.list", active: ui.showRhythmicStaff, palette: p) {
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.86)) { ui.showRhythmicStaff.toggle() }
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
                    .popover(isPresented: $ui.deepTimbrePopoverOpen, arrowEdge: .top) {
                        deepTimbreLibraryPopover(palette: p)
                    }

                    Text("\(iqa.name) · \(iqa.meterLabel) · \(iqa.region) — \(iqa.notePt)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)

                    if ui.showRhythmicStaff {
                        rhythmicStaffView(beats: state.activeIqaBeats, iqa: iqa, palette: p)
                            .padding(.horizontal, 24)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // 4. Dock Contextual Flutuante (Alinhado ao Oud Visualizer & FretLab)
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

        // 1. Halo radial + Geometria e Animação Temática Exclusiva por Tema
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
        drawThemeSpecificWheelArt(
            ctx: &ctx,
            cx: cx,
            cy: cy,
            rMain: rMain,
            palette: p,
            now: now,
            hitAge: hitAge,
            fillActive: fillActive,
            isRunning: state.transportRunning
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

            // Pads Dedicados DrumLab (Vozes C++20 Kick / Snare / Hi-Hat) + Seletor de Motor
            HStack(spacing: 10) {
                drumPadCard(key: "K", title: "KICK", sub: "Bumbo DrumLab", color: p.luthier.rootGem, palette: p) {
                    state.audio.triggerDrumLabKick(velocity: 0.96)
                }
                drumPadCard(key: "S", title: "SNARE", sub: "Caixa DrumLab", color: p.micro, palette: p) {
                    state.audio.triggerDrumLabSnare(velocity: 0.92)
                }
                drumPadCard(key: "H", title: "HI-HAT", sub: "Chimbal DrumLab", color: p.accentBlue, palette: p) {
                    state.audio.triggerDrumLabHat(velocity: 0.86)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text("MOTOR ATIVO")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    HStack(spacing: 4) {
                        ForEach(IqaDrumMixMode.allCases) { mode in
                            let active = state.iqaDrumMixMode == mode
                            Button {
                                state.setIqaDrumMixMode(mode)
                            } label: {
                                Text(mode.label)
                                    .font(.system(size: 9.5, weight: active ? .bold : .semibold))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.brass : p.elevated.opacity(0.75)))
                                    .foregroundStyle(active ? p.ground : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(p.elevated.opacity(0.60)))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line.opacity(0.42), lineWidth: 0.9))
            }

            // Grade Matricial 3×N interativa com Estilização Temática 1:1 para os 16 temas
            let cellRadius: CGFloat = {
                switch p.id {
                case "chiaroscuro", "kufic_linen", "levant_marble", "cordoba_stone": return 3
                case "damascus_oud", "andalus_sand", "isfahan_lapis", "samarqand_teal": return 9
                case "bosphorus_day", "nile_papyrus", "fez_ivory", "tezhip_parchment": return 7
                default: return 5
                }
            }()
            VStack(spacing: 8) {
                HStack {
                    Text("MATRIZ DRUMLAB · \(p.name.uppercased())")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)
                    Spacer()
                    Text("\(iqa.meterLabel) · \(state.iqaDrumMixMode.label.uppercased())")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
                .padding(.bottom, 2)

                ForEach(rows, id: \.label) { row in
                    HStack(spacing: 6) {
                        Text(row.label)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(row.color)
                            .frame(width: 44, alignment: .leading)
                        ForEach(Array(beats.enumerated()), id: \.offset) { idx, beat in
                            let isHit = (beat == row.kind)
                            let isNow = (state.transportRunning && state.currentIqaStep == idx)
                            let isDownbeat = (idx == 0)
                            Button {
                                state.activeIqaBeats[idx] = isHit ? .rest : row.kind
                                if !isHit { state.audio.triggerDrum(row.kind, velocity: 0.90) }
                            } label: {
                                RoundedRectangle(cornerRadius: cellRadius)
                                    .fill(isHit ? row.color.opacity(isNow ? 1.0 : 0.82) : p.elevated.opacity(isNow ? 0.92 : (isDownbeat ? 0.62 : 0.40)))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: cellRadius)
                                            .stroke(isNow ? p.brass : (isHit ? row.color : (isDownbeat ? p.brass.opacity(0.45) : p.line.opacity(0.38))), lineWidth: isNow ? 2.0 : (isDownbeat ? 1.2 : 0.8))
                                    )
                                    .shadow(color: isNow ? row.color.opacity(0.55) : .clear, radius: 6)
                                    .frame(height: 36)
                                    .overlay(
                                        VStack(spacing: 1) {
                                            Text("\(idx + 1)")
                                                .font(.system(size: 9.5, weight: isDownbeat ? .bold : .semibold, design: .monospaced))
                                                .foregroundStyle(isHit ? Color.white : (isDownbeat ? p.brass : p.muted.opacity(0.75)))
                                            if isHit {
                                                Circle()
                                                    .fill(Color.white.opacity(0.85))
                                                    .frame(width: 3.5, height: 3.5)
                                            }
                                        }
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: cellRadius + 10)
                    .fill(
                        LinearGradient(
                            colors: [p.panel.opacity(p.isLight ? 0.88 : 0.72), p.elevated.opacity(p.isLight ? 0.72 : 0.56)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cellRadius + 10)
                    .stroke(p.brass.opacity(0.42), lineWidth: 1.1)
            )
            .shadow(color: p.brass.opacity(p.isLight ? 0.10 : 0.16), radius: 14, y: 4)
        }
        .padding(.horizontal, 24)
        .frame(minHeight: 330)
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
        VStack(spacing: 10) {
            // Pílula Flutuante Contextual (Espelho visual do Dock de Oud & FretLab)
            HStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(IqaDeckTab.allCases) { tab in
                            let active = ui.deckTab == tab && ui.deckOpen
                            Button {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                    if ui.deckTab == tab && ui.deckOpen {
                                        ui.deckOpen = false
                                    } else {
                                        ui.deckTab = tab
                                        ui.deckOpen = true
                                    }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: tab.icon)
                                        .font(.system(size: 10.5, weight: .semibold))
                                    Text(tab.label)
                                        .font(.system(size: 11, weight: active ? .bold : .medium))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(active ? p.brass.opacity(0.22) : Color.clear))
                                .overlay(Capsule().stroke(active ? p.brass.opacity(0.55) : Color.clear, lineWidth: 0.9))
                                .foregroundStyle(active ? p.brass : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().frame(height: 16).overlay(p.line.opacity(0.45))

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.deckOpen.toggle() }
                } label: {
                    HStack(spacing: 4) {
                        Text("\(state.currentIqa.name) · \(state.bpm)")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                        Image(systemName: ui.deckOpen ? "chevron.down" : "chevron.up")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.elevated.opacity(0.75)))
                    .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.62 : 0.48, shadowRadius: 14)

            if ui.deckOpen {
                Group {
                    switch ui.deckTab {
                    case .catalog:
                        SayrRhythmCatalogBrowser(state: state, showABControls: true, maxListHeight: 220)
                            .padding(14)
                    case .arranger:
                        arrangerDeckPane(palette: p)
                    case .mixer:
                        mixerAndFeelDeckPane(palette: p)
                    case .proExtensions:
                        SayrIqaProExtensionsPanel(state: state)
                            .padding(14)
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
                .sayrSmokeGlass(palette: p, cornerRadius: arch.cardRadius, material: .hudWindow, tintOpacity: p.isLight ? 0.60 : 0.46, shadowRadius: 12)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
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

            Button {
                state.exportCompleteMixAndStemsWav24Panel()
            } label: {
                Label("Mix Master + Stems 24-bit", systemImage: "waveform.badge.plus")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.accentBlue.opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.accentBlue.opacity(0.55), lineWidth: 1))
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)

            Button {
                state.exportStudioSessionMidiPanel()
            } label: {
                Label("Sessão MIDI (SMF-1)", systemImage: "music.note.list")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.micro.opacity(0.20)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.micro.opacity(0.55), lineWidth: 1))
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
        case 2: // Seletor Rápido Temático de Timbres Percussivos (16 Kits) + Popover Aprofundado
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
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(PercussionKitCategory.allCases) { cat in
                            VStack(alignment: .leading, spacing: 5) {
                                Text(cat.label.uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.brass.opacity(0.92))
                                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 5) {
                                    ForEach(PercussionKitProfile.kits(in: cat)) { kit in
                                        let active = state.percussionKit == kit
                                        Button {
                                            state.percussionKit = kit
                                            state.persistPrefs()
                                            if cat == .drumLab {
                                                state.audio.triggerDrumLabKick(velocity: 0.85)
                                            } else {
                                                state.audio.triggerDrum(.dum, velocity: 0.85)
                                            }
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
                        }
                    }
                }
                .frame(maxHeight: 230)

                Divider().overlay(p.line.opacity(0.45))

                HStack(spacing: 8) {
                    Text("MOTOR")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(IqaDrumMixMode.allCases) { mode in
                            let active = state.iqaDrumMixMode == mode
                            Button {
                                state.setIqaDrumMixMode(mode)
                            } label: {
                                Text(mode.label)
                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.brass : p.panel.opacity(0.7)))
                                    .foregroundStyle(active ? p.ground : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Button {
                    capsule.close()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                        ui.deepTimbrePopoverOpen = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 11, weight: .bold))
                        Text("Abrir Biblioteca Aprofundada de Timbres")
                            .font(.system(size: 10.5, weight: .bold))
                        Spacer()
                        Image(systemName: "rectangle.portrait.on.rectangle.portrait")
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
            .frame(width: 400)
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

    // MARK: - Geometria e Animação Temática da Roda 360°

    private func drawThemeSpecificWheelArt(
        ctx: inout GraphicsContext,
        cx: CGFloat,
        cy: CGFloat,
        rMain: CGFloat,
        palette p: SayrPalette,
        now: TimeInterval,
        hitAge: TimeInterval,
        fillActive: Bool,
        isRunning: Bool
    ) {
        let pulse: CGFloat = hitAge < 0.25 ? CGFloat(1.0 - hitAge / 0.25) : 0.0
        let spinBase: Double = isRunning ? (now * 0.38) : (now * 0.09)
        let id = p.id

        switch id {
        case "damascus_oud", "baghdad_cedar", "andalus_sand":
            // Astrolábio & Roseta de Oud: estrela octogonal Rub el Hizb contrarrotativa + 16 ponteiros
            for layer in 0..<2 {
                let angleOffset = (layer == 0 ? spinBase * 0.45 : -spinBase * 0.30 + .pi / 4.0)
                let rStar: CGFloat = (layer == 0 ? 116 : 104) + pulse * 5
                var square = Path()
                for corner in 0..<4 {
                    let a = angleOffset + Double(corner) * .pi / 2.0
                    let pt = CGPoint(x: cx + CGFloat(cos(a)) * rStar, y: cy + CGFloat(sin(a)) * rStar)
                    if corner == 0 { square.move(to: pt) } else { square.addLine(to: pt) }
                }
                square.closeSubpath()
                ctx.stroke(square, with: .color(p.brass.opacity(layer == 0 ? 0.42 : 0.28)), lineWidth: 1.3)
            }
            for tick in 0..<16 {
                let a = Double(tick) * (.pi / 8.0) + spinBase * 0.14
                let inner: CGFloat = (tick % 2 == 0) ? 166 : 173
                var seg = Path()
                seg.move(to: CGPoint(x: cx + CGFloat(cos(a)) * inner, y: cy + CGFloat(sin(a)) * inner))
                seg.addLine(to: CGPoint(x: cx + CGFloat(cos(a)) * 181, y: cy + CGFloat(sin(a)) * 181))
                ctx.stroke(seg, with: .color(p.brass.opacity(0.32 + Double(pulse) * 0.28)), lineWidth: tick % 2 == 0 ? 1.6 : 0.85)
            }

        case "isfahan_lapis", "samarqand_teal":
            // Azulejaria Girih Persa-Timúrida: decágono estrelado rotativo + 10 pétalas turquesa/lápis
            let rot = spinBase * 0.32
            var star = Path()
            for i in 0..<20 {
                let a = rot + Double(i) * (.pi / 10.0)
                let r: CGFloat = (i % 2 == 0 ? 124 : 92) + pulse * 5
                let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.stroke(star, with: .color(p.accentBlue.opacity(0.42 + Double(pulse) * 0.22)), lineWidth: 1.4)
            for petal in 0..<10 {
                let a = -rot * 0.7 + Double(petal) * (.pi / 5.0)
                let px = cx + CGFloat(cos(a)) * 158
                let py = cy + CGFloat(sin(a)) * 158
                ctx.stroke(Path(ellipseIn: CGRect(x: px - 6, y: py - 6, width: 12, height: 12)), with: .color(p.brass.opacity(0.36)), lineWidth: 1.0)
            }

        case "cairo_night", "aleppo_obsidian", "istanbul_ebony":
            // Radar Noturno / Obsidiana: ondas expansivas concêntricas + 3 satélites orbitais
            let wavePhase = (now * (isRunning ? 1.15 : 0.35)).truncatingRemainder(dividingBy: 1.0)
            let waveR = 46 + CGFloat(wavePhase) * 136
            ctx.stroke(
                Path(ellipseIn: CGRect(x: cx - waveR, y: cy - waveR, width: waveR * 2, height: waveR * 2)),
                with: .color(p.micro.opacity((1.0 - wavePhase) * 0.52)),
                lineWidth: 1.8
            )
            for orb in 0..<3 {
                let a = spinBase * (1.25 + Double(orb) * 0.45) + Double(orb) * 2.1
                let rOrb: CGFloat = 156 + CGFloat(orb) * 7
                let ox = cx + CGFloat(cos(a)) * rOrb
                let oy = cy + CGFloat(sin(a)) * rOrb
                ctx.fill(Path(ellipseIn: CGRect(x: ox - 3.5, y: oy - 3.5, width: 7, height: 7)), with: .color(p.accentBlue.opacity(0.75)))
            }

        case "chiaroscuro", "kufic_linen", "cordoba_stone", "levant_marble":
            // Arquitetura Kúfica & Chiaroscuro: compasso ortogonal de precisão + arcos contrarrotativos
            let rot = spinBase * 0.60
            for k in 0..<4 {
                let a = rot + Double(k) * .pi / 2.0
                var spoke = Path()
                spoke.move(to: CGPoint(x: cx + CGFloat(cos(a)) * 42, y: cy + CGFloat(sin(a)) * 42))
                spoke.addLine(to: CGPoint(x: cx + CGFloat(cos(a)) * 176, y: cy + CGFloat(sin(a)) * 176))
                ctx.stroke(spoke, with: .color(p.ink.opacity(0.16 + Double(pulse) * 0.14)), lineWidth: 1.1)
            }
            var arc1 = Path()
            arc1.addArc(center: CGPoint(x: cx, y: cy), radius: 162 + pulse * 6, startAngle: .radians(rot), endAngle: .radians(rot + .pi * 0.72), clockwise: false)
            ctx.stroke(arc1, with: .color(p.brass.opacity(0.60)), lineWidth: 3.0)
            var arc2 = Path()
            arc2.addArc(center: CGPoint(x: cx, y: cy), radius: 110 - pulse * 4, startAngle: .radians(-rot * 1.4), endAngle: .radians(-rot * 1.4 + .pi * 0.58), clockwise: false)
            ctx.stroke(arc2, with: .color(p.micro.opacity(0.48)), lineWidth: 2.2)

        case "bosphorus_day", "nile_papyrus":
            // Ondas do Bósforo e Nilo: anel senoidal fluido em torno da roda + anéis de correnteza
            var waveRing = Path()
            let steps = 72
            for i in 0...steps {
                let t = Double(i) / Double(steps) * .pi * 2.0
                let amp: CGFloat = 5.5 + pulse * 4.5
                let r = 160 + CGFloat(sin(t * 8.0 + now * (isRunning ? 4.2 : 1.4))) * amp
                let pt = CGPoint(x: cx + CGFloat(cos(t)) * r, y: cy + CGFloat(sin(t)) * r)
                if i == 0 { waveRing.move(to: pt) } else { waveRing.addLine(to: pt) }
            }
            waveRing.closeSubpath()
            ctx.stroke(waveRing, with: .color(p.accentBlue.opacity(0.44)), lineWidth: 1.6)
            let breathe = CGFloat(sin(now * (isRunning ? 2.6 : 1.0))) * 3.5
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - (96 + breathe), y: cy - (96 + breathe), width: (96 + breathe) * 2, height: (96 + breathe) * 2)), with: .color(p.brass.opacity(0.26)), style: StrokeStyle(lineWidth: 1.0, dash: [4, 4]))

        default:
            // fez_ivory, tezhip_parchment e manuscritos iluminados: medalhão Shamsa de 12 lóbulos pulsantes
            let rot = spinBase * 0.25
            var shamsa = Path()
            for i in 0..<24 {
                let a = rot + Double(i) * (.pi / 12.0)
                let r: CGFloat = (i % 2 == 0 ? 172 : 154) + pulse * 5
                let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
                if i == 0 { shamsa.move(to: pt) } else { shamsa.addLine(to: pt) }
            }
            shamsa.closeSubpath()
            ctx.stroke(shamsa, with: .color(p.brass.opacity(0.42 + Double(fillActive ? 0.22 : 0.0))), lineWidth: 1.4)
            let breathe = CGFloat(sin(now * (isRunning ? 2.4 : 0.9))) * 3.0 + pulse * 4.0
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - (102 + breathe), y: cy - (102 + breathe), width: (102 + breathe) * 2, height: (102 + breathe) * 2)), with: .color(p.micro.opacity(0.24)), style: StrokeStyle(lineWidth: 1.0, dash: [6, 4]))
        }
    }

    // MARK: - Pauta Rítmica v2 (Beaming, Anel 2 Polirrítmico & Exportação PDF/MusicXML)

    private func rhythmicStaffView(beats: [IqaBeatKind], iqa: IqaPattern, palette p: SayrPalette) -> some View {
        let polyCount: Int = { switch state.iqaPolyrhythmLayer { case 1, 2: return max(2, beats.count / 2); case 3: return 3; default: return 0 } }()
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Label("Pauta Rítmica · \(iqa.meterLabel)", systemImage: "music.note.list")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                if polyCount > 0 {
                    Text("ANEL 2: \(polyCount)x")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(p.accentBlue.opacity(0.20)))
                        .foregroundStyle(p.accentBlue)
                }
                Spacer()
                Text("TAK (sup) · KA (meio) · DUM (inf)")
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
                Button {
                    exportRhythmicStaffMusicXML(beats: beats, iqa: iqa)
                } label: {
                    Label("XML", systemImage: "doc.text")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.elevated))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                Button {
                    exportRhythmicStaffPDF(beats: beats, iqa: iqa)
                } label: {
                    Label("PDF", systemImage: "arrow.down.doc")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.brass.opacity(0.22)))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
            }

            ZStack(alignment: .leading) {
                // 3 linhas horizontais da pauta percussiva (+ linha superior de polirritmia se ativa)
                VStack(spacing: 14) {
                    if polyCount > 0 {
                        Rectangle().fill(p.accentBlue.opacity(0.38)).frame(height: 0.8)
                    }
                    Rectangle().fill(p.line.opacity(0.55)).frame(height: 0.9)
                    Rectangle().fill(p.line.opacity(0.55)).frame(height: 0.9)
                    Rectangle().fill(p.line.opacity(0.55)).frame(height: 0.9)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)

                HStack(spacing: 0) {
                    // Clave percussiva || + fórmula de compasso
                    HStack(spacing: 6) {
                        HStack(spacing: 2.5) {
                            RoundedRectangle(cornerRadius: 1).fill(p.ink.opacity(0.85)).frame(width: 2.5, height: 22)
                            RoundedRectangle(cornerRadius: 1).fill(p.ink.opacity(0.85)).frame(width: 2.5, height: 22)
                        }
                        Text(iqa.meterLabel)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                    }
                    .padding(.leading, 12)
                    .padding(.trailing, 10)

                    ForEach(Array(beats.enumerated()), id: \.offset) { idx, beat in
                        let isNow = state.transportRunning && state.currentIqaStep == idx
                        let groupSize = (beats.count % 4 == 0) ? 4 : 2
                        let inBeamGroup = (beat != .rest)
                        let hasNextInBeam = inBeamGroup && ((idx + 1) % groupSize != 0) && (idx + 1 < beats.count) && (beats[idx + 1] != .rest)
                        let isPolyHit = polyCount > 0 && ((idx * polyCount) % max(1, beats.count) < polyCount)
                        HStack(spacing: 0) {
                            if idx > 0 && idx % groupSize == 0 {
                                Rectangle()
                                    .fill(p.line.opacity(0.65))
                                    .frame(width: 1, height: polyCount > 0 ? 48 : 36)
                            }
                            Button {
                                state.cycleIqaBeat(at: idx)
                            } label: {
                                VStack(spacing: 2) {
                                    if polyCount > 0 {
                                        Image(systemName: isPolyHit ? "diamond.fill" : "circle")
                                            .font(.system(size: isPolyHit ? 6.5 : 4.5))
                                            .foregroundStyle(isPolyHit ? p.accentBlue : p.muted.opacity(0.35))
                                            .frame(height: 11)
                                    }
                                    ZStack {
                                        if isNow {
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(p.brass.opacity(0.22))
                                                .frame(width: 26, height: 42)
                                        }
                                        // Barra horizontal de ligadura (Beaming) no topo das hastes
                                        if hasNextInBeam {
                                            Rectangle()
                                                .fill(p.ink.opacity(0.70))
                                                .frame(height: 2.2)
                                                .offset(x: 12, y: -17)
                                        }
                                        switch beat {
                                        case .dum:
                                            ZStack {
                                                Rectangle().fill(p.ink.opacity(0.65)).frame(width: 1.2, height: 26).offset(x: 4.5, y: -4)
                                                Circle().fill(p.luthier.rootGem).frame(width: 10, height: 10).offset(y: 10)
                                            }
                                            .frame(height: 38)
                                        case .tak:
                                            ZStack {
                                                Rectangle().fill(p.ink.opacity(0.65)).frame(width: 1.2, height: 14).offset(x: 4.0, y: -11)
                                                Rectangle()
                                                    .fill(p.micro)
                                                    .frame(width: 8.5, height: 8.5)
                                                    .rotationEffect(.degrees(45))
                                                    .offset(y: -4)
                                            }
                                            .frame(height: 38)
                                        case .ka:
                                            ZStack {
                                                Rectangle().fill(p.ink.opacity(0.65)).frame(width: 1.2, height: 19).offset(x: 4.0, y: -8)
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(p.brass)
                                                    .offset(y: 2)
                                            }
                                            .frame(height: 38)
                                        case .rest:
                                            Text("𝄾")
                                                .font(.system(size: 13, weight: .medium))
                                                .foregroundStyle(p.muted.opacity(0.65))
                                                .frame(height: 38)
                                        }
                                    }
                                    Text("\(idx + 1)")
                                        .font(.system(size: 8.5, weight: isNow ? .bold : .medium, design: .monospaced))
                                        .foregroundStyle(isNow ? p.brass : p.muted.opacity(0.75))
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 6)
                .padding(.trailing, 10)
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.78 : 0.56)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line.opacity(0.45), lineWidth: 0.9))
        }
    }

    private func exportRhythmicStaffMusicXML(beats: [IqaBeatKind], iqa: IqaPattern) {
        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <score-partwise version="3.1">
          <work><work-title>\(iqa.name) (\(iqa.meterLabel)) — Sayr Iqa' Studio</work-title></work>
          <part-list><score-part id="P1"><part-name>Percussão Iqa'</part-name></score-part></part-list>
          <part id="P1">
            <measure number="1">
              <attributes>
                <divisions>2</divisions>
                <time><beats>\(max(1, beats.count))</beats><beat-type>8</beat-type></time>
                <clef><sign>percussion</sign><line>2</line></clef>
              </attributes>
        """
        for beat in beats {
            switch beat {
            case .dum:
                xml += "      <note><unpitched><display-step>F</display-step><display-octave>4</display-octave></unpitched><duration>1</duration><type>eighth</type><lyric><text>Dum</text></lyric></note>\n"
            case .tak:
                xml += "      <note><unpitched><display-step>E</display-step><display-octave>5</display-octave></unpitched><duration>1</duration><type>eighth</type><notehead>diamond</notehead><lyric><text>Tak</text></lyric></note>\n"
            case .ka:
                xml += "      <note><unpitched><display-step>B</display-step><display-octave>4</display-octave></unpitched><duration>1</duration><type>eighth</type><notehead>x</notehead><lyric><text>Ka</text></lyric></note>\n"
            case .rest:
                xml += "      <note><rest/><duration>1</duration><type>eighth</type></note>\n"
            }
        }
        xml += "    </measure>\n  </part>\n</score-partwise>\n"
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Sayr-Iqa-\(iqa.id).musicxml"
        panel.allowedContentTypes = [.xml]
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            state.whisper("Pauta rítmica exportada: \(url.lastPathComponent)")
        }
    }

    private func exportRhythmicStaffPDF(beats: [IqaBeatKind], iqa: IqaPattern) {
        let pageRect = CGRect(x: 0, y: 0, width: 792, height: 320)
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let pdfCtx = CGContext(consumer: consumer, mediaBox: nil, nil) else { return }
        var box = pageRect
        pdfCtx.beginPage(mediaBox: &box)
        let nsCtx = NSGraphicsContext(cgContext: pdfCtx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        let titleAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 18), .foregroundColor: NSColor.black]
        let subAttrs: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedSystemFont(ofSize: 11, weight: .medium), .foregroundColor: NSColor.darkGray]
        NSString(string: "Sayr Iqa' Studio — \(iqa.name) (\(iqa.meterLabel))").draw(at: CGPoint(x: 42, y: 268), withAttributes: titleAttrs)
        NSString(string: "\(iqa.region) · \(state.bpm) BPM · \(state.percussionKit.label)").draw(at: CGPoint(x: 42, y: 248), withAttributes: subAttrs)
        pdfCtx.setStrokeColor(NSColor.darkGray.cgColor)
        pdfCtx.setLineWidth(1.0)
        for l in 0..<3 {
            let y = CGFloat(130 + l * 22)
            pdfCtx.move(to: CGPoint(x: 42, y: y))
            pdfCtx.addLine(to: CGPoint(x: 750, y: y))
            pdfCtx.strokePath()
        }
        let count = max(1, beats.count)
        let stepW = CGFloat(660) / CGFloat(count)
        for (idx, beat) in beats.enumerated() {
            let x = 76 + CGFloat(idx) * stepW
            let label: String
            let y: CGFloat
            switch beat {
            case .dum: label = "D"; y = 130
            case .tak: label = "T"; y = 174
            case .ka: label = "K"; y = 152
            case .rest: label = "·"; y = 152
            }
            if beat != .rest {
                pdfCtx.setFillColor(beat == .dum ? NSColor.systemRed.cgColor : (beat == .tak ? NSColor.systemIndigo.cgColor : NSColor.systemOrange.cgColor))
                pdfCtx.fillEllipse(in: CGRect(x: x - 6, y: y - 6, width: 12, height: 12))
                pdfCtx.move(to: CGPoint(x: x + 6, y: y))
                pdfCtx.addLine(to: CGPoint(x: x + 6, y: 204))
                pdfCtx.strokePath()
            }
            NSString(string: "\(idx + 1):\(label)").draw(at: CGPoint(x: x - 10, y: 98), withAttributes: subAttrs)
        }
        NSGraphicsContext.restoreGraphicsState()
        pdfCtx.endPage()
        pdfCtx.closePDF()
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Sayr-Iqa-\(iqa.id).pdf"
        panel.allowedContentTypes = [.pdf]
        if panel.runModal() == .OK, let url = panel.url {
            try? (data as Data).write(to: url, options: .atomic)
            state.whisper("Partitura PDF salva: \(url.lastPathComponent)")
        }
    }

    // MARK: - Popover Aprofundado da Biblioteca de Timbres Percussivos & DrumLab

    private func deepTimbreLibraryPopover(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("BIBLIOTECA DE TIMBRES PERCUSSIVOS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text("16 kits temáticos + motor híbrido DrumLab C++20")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                Button("Fechar") { ui.deepTimbrePopoverOpen = false }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(p.elevated))
                    .foregroundStyle(p.ink)
            }

            // Motor Ativo + Audição Rápida
            HStack(spacing: 8) {
                ForEach(IqaDrumMixMode.allCases) { mode in
                    let active = state.iqaDrumMixMode == mode
                    Button {
                        state.setIqaDrumMixMode(mode)
                    } label: {
                        Text(mode.label)
                            .font(.system(size: 10.5, weight: active ? .bold : .medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 7).fill(active ? p.brass : p.elevated))
                            .foregroundStyle(active ? p.ground : p.ink)
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(PercussionKitCategory.allCases) { cat in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(cat.label.uppercased())
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                                ForEach(PercussionKitProfile.kits(in: cat)) { kit in
                                    let active = state.percussionKit == kit
                                    Button {
                                        state.percussionKit = kit
                                        state.persistPrefs()
                                        if cat == .drumLab {
                                            state.audio.triggerDrumLabKick(velocity: 0.88)
                                        } else {
                                            state.audio.triggerDrum(.dum, velocity: 0.88)
                                        }
                                    } label: {
                                        HStack {
                                            Text(kit.label)
                                                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                                .lineLimit(1)
                                            Spacer()
                                            if active {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.system(size: 10.5))
                                            }
                                        }
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(active ? p.brass : p.elevated.opacity(0.8), in: RoundedRectangle(cornerRadius: 7))
                                        .foregroundStyle(active ? p.ground : p.ink)
                                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? p.brass : p.line.opacity(0.45), lineWidth: 0.9))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: 240)

            Divider().overlay(p.line.opacity(0.45))

            // Controles de Mixagem DrumLab (Kick / Snare / Hi-Hat / Ganho)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("MIXAGEM DRUMLAB (VOZES DEDICADAS)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Spacer()
                    Button("Kick") { state.audio.triggerDrumLabKick(velocity: 0.92) }.buttonStyle(.bordered).controlSize(.mini)
                    Button("Snare") { state.audio.triggerDrumLabSnare(velocity: 0.90) }.buttonStyle(.bordered).controlSize(.mini)
                    Button("Hat") { state.audio.triggerDrumLabHat(velocity: 0.85) }.buttonStyle(.bordered).controlSize(.mini)
                }
                HStack(spacing: 10) {
                    Text("Geral").font(.system(size: 10)).foregroundStyle(p.muted).frame(width: 38, alignment: .leading)
                    Slider(value: $state.drumLabGain, in: 0...1).tint(p.brass)
                    Text("\(Int(state.drumLabGain * 100))%").font(.system(size: 10, design: .monospaced)).foregroundStyle(p.muted).frame(width: 34)
                }
                HStack(spacing: 10) {
                    Text("Kick").font(.system(size: 10)).foregroundStyle(p.muted).frame(width: 38, alignment: .leading)
                    Slider(value: $state.drumLabKickGain, in: 0...1).tint(p.luthier.rootGem)
                    Text("Snare").font(.system(size: 10)).foregroundStyle(p.muted).frame(width: 38, alignment: .leading)
                    Slider(value: $state.drumLabSnareGain, in: 0...1).tint(p.micro)
                }
                HStack(spacing: 10) {
                    Text("Hat").font(.system(size: 10)).foregroundStyle(p.muted).frame(width: 38, alignment: .leading)
                    Slider(value: $state.drumLabHatGain, in: 0...1).tint(p.accentBlue)
                }
            }
        }
        .padding(16)
        .frame(width: 440)
        .background(p.panel)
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

                Button {
                    state.exportCompleteMixAndStemsWav24Panel()
                } label: {
                    Label("Mix + Stems 24-bit", systemImage: "waveform.badge.plus")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.accentBlue.opacity(0.20)))
                        .overlay(Capsule().stroke(p.accentBlue.opacity(0.55), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.exportStudioSessionMidiPanel()
                } label: {
                    Label("Sessão MIDI", systemImage: "music.note.list")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.micro.opacity(0.20)))
                        .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("Exportar sessão completa multi-pista (Iqa' + Looper 24-TET) em SMF Format 1")

                if let sessionURL = state.makeDraggableSessionMidiURL() {
                    Label("Sessão → DAW", systemImage: "hand.draw")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.50), lineWidth: 0.8))
                        .foregroundStyle(p.brass)
                        .draggable(sessionURL)
                        .help("Arraste para sua DAW (Logic, Ableton, Reaper) para importar a sessão completa SMF-1")
                }

                Button("Limpar Tudo") { looper.clearAll() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
            }

            VStack(spacing: 6) {
                ForEach(Array(looper.tracks.enumerated()), id: \.element.id) { idx, track in
                    HStack(spacing: 7) {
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
                            Text("\(track.events.count) notas · \(track.cycleMultiplier)× · \(track.roleBadge)")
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

                        Button("\(track.cycleMultiplier)×") { looper.cycleTrackLength(trackId: track.id) }
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .frame(width: 26, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(track.cycleMultiplier > 1 ? p.accentBlue.opacity(0.24) : p.elevated))
                            .foregroundStyle(track.cycleMultiplier > 1 ? p.accentBlue : p.muted)
                            .buttonStyle(.plain)
                            .help("Alternar duração da pista entre 1×, 2× e 4× ciclos de Iqa'")

                        Button {
                            state.seedLooperModalOstinato(trackId: track.id)
                        } label: {
                            Image(systemName: "wand.and.stars").font(.system(size: 10)).foregroundStyle(p.brass)
                        }
                        .frame(width: 22, height: 22)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.brass.opacity(0.16)))
                        .buttonStyle(.plain)
                        .help("Gerar ostinato modal 24-TET sincronizado ao Maqam e Iqa' ativos")

                        Button("-8") { looper.transposeTrack(trackId: track.id, deltaQ: -24) }
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                            .foregroundStyle(p.muted)
                            .buttonStyle(.plain)
                            .help("Transpor pista 1 oitava abaixo")

                        Button("+8") { looper.transposeTrack(trackId: track.id, deltaQ: 24) }
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .frame(width: 22, height: 22)
                            .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                            .foregroundStyle(p.muted)
                            .buttonStyle(.plain)
                            .help("Transpor pista 1 oitava acima")

                        Button {
                            looper.undoLastOverdub(trackId: track.id)
                        } label: {
                            Image(systemName: "arrow.uturn.backward").font(.system(size: 10))
                                .foregroundStyle(looper.canUndo(trackId: track.id) ? p.ink : p.muted.opacity(0.35))
                        }
                        .frame(width: 22, height: 22)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                        .disabled(!looper.canUndo(trackId: track.id))
                        .buttonStyle(.plain)
                        .help("Desfazer último overdub ou edição nesta pista")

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
                            .frame(width: 60)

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
