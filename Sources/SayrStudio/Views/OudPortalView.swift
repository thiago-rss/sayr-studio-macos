import SwiftUI

private struct OudHoverNoteInfo {
    let note: String
    let hz: Double
    let cents: Double
    let role: String
    let courseLabel: String
    let stepQ: Int
}

private final class OudPortalUIState: ObservableObject {
    @Published var hoverInfo: OudHoverNoteInfo? = nil
    @Published var hoverPoint: CGPoint = .zero
    var dragOriginY: CGFloat? = nil
    var lastVibratoBucket: Int = 0
    var workbenchDragStartH: CGFloat? = nil
}

struct OudPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = OudPortalUIState()

    private let maxQuarterSteps = 24

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let maqam = state.currentMaqam
        let tuning = state.currentOudTuning

        VStack(spacing: 6) {
            // Editorial Atelier Header + On-Stage Luthier Controls
            HStack(alignment: .center, spacing: 7) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("Maqam \(maqam.name)")
                            .font(.system(size: 18.5, weight: .semibold, design: arch.headingDesign))
                            .tracking(arch.titleTracking)
                            .foregroundStyle(p.ink)
                        Text(maqam.arabicName)
                            .font(.system(size: 16.5, weight: .regular))
                            .foregroundStyle(p.brass)
                    }
                    Text("\(maqam.ajnas) · \(state.temperament.name)")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                // Label Mode Segmented Pill (Notas / Graus / Cents / Intervalos)
                HStack(spacing: 2) {
                    ForEach(NeckLabelMode.allCases) { mode in
                        let sel = state.neckLabelMode == mode
                        Button(mode.label) {
                            state.neckLabelMode = mode
                            state.persistPrefs()
                        }
                        .font(.system(size: 10, weight: sel ? .bold : .medium))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(sel ? p.brass : Color.clear))
                        .foregroundStyle(sel ? p.ground : p.muted)
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line, lineWidth: 1))

                // Intiqal Modulation Overlay Toggle + Target Picker
                Button {
                    state.showIntiqalOverlay.toggle()
                    state.persistPrefs()
                } label: {
                    Label("Intiqal", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.showIntiqalOverlay ? p.statusOk.opacity(0.22) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.showIntiqalOverlay ? p.statusOk : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("Sobreposição visual de modulação (Intiqal)")

                if state.showIntiqalOverlay {
                    Picker("Destino Intiqal", selection: $state.intiqalTargetMaqamId) {
                        ForEach(state.allMaqamat) { m in
                            Text("→ \(m.name)").tag(m.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 114)
                }

                // Left-Hand Fingering Map Toggle
                Button {
                    state.showOudFingering.toggle()
                    state.persistPrefs()
                } label: {
                    Image(systemName: "hand.point.up.left")
                        .font(.system(size: 11))
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.showOudFingering ? p.brass.opacity(0.22) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.showOudFingering ? p.brass : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("Mostrar/ocultar dedilhado da mão esquerda (0–4)")

                Button {
                    state.showNeckGuides.toggle()
                } label: {
                    Image(systemName: "ruler")
                        .font(.system(size: 11))
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.showNeckGuides ? p.brass.opacity(0.20) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.showNeckGuides ? p.brass : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("Mostrar/ocultar guias 24-TET")

                Button {
                    state.leftHandedMode.toggle()
                    state.persistPrefs()
                } label: {
                    Image(systemName: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                        .font(.system(size: 11))
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.leftHandedMode ? p.micro.opacity(0.24) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.leftHandedMode ? p.micro : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
                .help("Espelhar braço (Modo Canhoto)")

                Button {
                    state.playSayrPreview()
                } label: {
                    Label("Ouvir Jins", systemImage: "waveform")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).fill(p.brass.opacity(0.18)))
                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).stroke(p.brass.opacity(0.55), lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Picker("Afinação", selection: $state.oudTuningId) {
                    ForEach(MicrotonalTheory.oudTunings) { t in
                        Text(t.name).tag(t.id)
                    }
                }
                .labelsHidden()
                .frame(width: 138)
                .onChange(of: state.oudTuningId) { _, _ in state.persistPrefs() }

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.workbenchOpen.toggle()
                    }
                } label: {
                    Label(state.workbenchOpen ? "Bancada" : "Abrir Bancada", systemImage: "rectangle.bottomthird.inset.filled")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.workbenchOpen ? p.accentBlue.opacity(0.22) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.workbenchOpen ? p.accentBlue : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            // Recessed Museum Instrument Stage Well (1:1 Web Instrumentarium)
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    Ellipse()
                        .fill(
                            RadialGradient(
                                colors: [p.stageSpot, p.stageSpot.opacity(0.22), Color.clear],
                                center: .center,
                                startRadius: 20,
                                endRadius: max(geo.size.width, geo.size.height) * 0.56
                            )
                        )
                        .frame(width: geo.size.width * 0.96, height: geo.size.height * 0.92)
                        .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                        .allowsHitTesting(false)

                    TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                        let now = timeline.date.timeIntervalSinceReferenceDate
                        Canvas { ctx, size in
                            if state.leftHandedMode {
                                ctx.translateBy(x: size.width, y: 0)
                                ctx.scaleBy(x: -1, y: 1)
                            }
                            drawFullOud(
                                ctx: &ctx,
                                size: size,
                                now: now,
                                palette: p,
                                maqam: maqam,
                                tuning: tuning
                            )
                        }
                        .shadow(color: p.stageShadow, radius: 22, y: 12)
                        .contentShape(Rectangle())
                        .onContinuousHover { phase in
                            switch phase {
                            case .active(let loc):
                                ui.hoverPoint = loc
                                let pt = state.leftHandedMode ? CGPoint(x: geo.size.width - loc.x, y: loc.y) : loc
                                ui.hoverInfo = computeHoverInfo(at: pt, in: geo.size, tuning: tuning, maqam: maqam)
                            case .ended:
                                ui.hoverInfo = nil
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { val in
                                    if ui.dragOriginY == nil {
                                        ui.dragOriginY = val.location.y
                                        ui.lastVibratoBucket = 0
                                    }
                                    let dy = (ui.dragOriginY ?? val.location.y) - val.location.y
                                    let extraCents = max(-45.0, min(45.0, Double(dy) * 1.1))
                                    let pt = state.leftHandedMode ? CGPoint(x: geo.size.width - val.location.x, y: val.location.y) : val.location
                                    handleInteractiveTouch(at: pt, in: geo.size, tuning: tuning, isDrag: true, extraCents: extraCents)
                                }
                                .onEnded { val in
                                    ui.dragOriginY = nil
                                    ui.lastVibratoBucket = 0
                                    let pt = state.leftHandedMode ? CGPoint(x: geo.size.width - val.location.x, y: val.location.y) : val.location
                                    handleInteractiveTouch(at: pt, in: geo.size, tuning: tuning, isDrag: false, extraCents: 0.0)
                                }
                        )
                    }

                    // Hover Tooltip Pill
                    if let info = ui.hoverInfo {
                        HStack(spacing: 8) {
                            Text(info.note)
                                .font(.system(size: 12, weight: .bold, design: .serif))
                                .foregroundStyle(p.brass)
                            Text(String(format: "%.1f Hz", info.hz))
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.ink)
                            Text(String(format: "+%.0f¢", info.cents))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(p.micro)
                            Text(info.role)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(p.muted)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.elevated.opacity(0.96)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 1))
                        .shadow(color: p.stageShadow, radius: 8, y: 4)
                        .position(
                            x: min(max(130, ui.hoverPoint.x), max(130, geo.size.width - 130)),
                            y: max(22, ui.hoverPoint.y - 28)
                        )
                        .allowsHitTesting(false)
                    }
                }
            }
            .sayrStageWell(palette: p, arch: arch)
            .padding(.horizontal, 12)

            // Compact Marquetry Legend Strip
            HStack(spacing: 11) {
                legendBadge(shape: .octagon, color: p.luthier.rootGem, label: "Qarar", palette: p)
                legendBadge(shape: .circle, color: p.luthier.ghammazGem, label: "Ghammaz", palette: p)
                legendBadge(shape: .star, color: p.luthier.microGem, label: "-50¢", palette: p)
                legendBadge(shape: .ring, color: p.luthier.sadaf, label: "Escala", palette: p)
                if state.showIntiqalOverlay {
                    legendBadge(shape: .circle, color: p.statusOk, label: "Pivô Intiqal", palette: p)
                    legendBadge(shape: .ring, color: p.accentBlue, label: "Destino (\(state.intiqalTargetMaqam.name))", palette: p)
                }
                if !state.highlightedChordSteps.isEmpty {
                    legendBadge(shape: .diamond, color: p.accentBlue, label: "Acorde", palette: p)
                }
                Spacer()
                Text("Arraste horizontal (Zahfa) ou vertical (Vibrato ±45¢) · Teclado A–L")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, state.workbenchOpen ? 0 : 8)

            // Resizable Workbench Drag Handle + Dock
            if state.workbenchOpen {
                workbenchResizeHandle(palette: p)
                StudioWorkbenchView(state: state, instrumentKind: .oud)
            }
        }
    }

    private func workbenchResizeHandle(palette p: SayrPalette) -> some View {
        ZStack {
            Rectangle()
                .fill(Color.clear)
                .frame(height: 10)
            Capsule()
                .fill(p.brass.opacity(0.45))
                .frame(width: 44, height: 3)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { val in
                    if ui.workbenchDragStartH == nil {
                        ui.workbenchDragStartH = state.workbenchHeight
                    }
                    let proposed = (ui.workbenchDragStartH ?? state.workbenchHeight) - val.translation.height
                    state.workbenchHeight = min(440, max(175, proposed))
                }
                .onEnded { _ in
                    ui.workbenchDragStartH = nil
                    state.persistPrefs()
                }
        )
        .help("Arraste para redimensionar a Bancada")
    }

    // MARK: - Geometry Helpers

    private struct OudLayout {
        let pegLeft: CGFloat
        let nutX: CGFloat
        let neckEndX: CGFloat
        let bridgeX: CGFloat
        let bodyRight: CGFloat
        let centerY: CGFloat
        let nutHalfH: CGFloat
        let neckEndHalfH: CGFloat
        let bodyHalfH: CGFloat
        let rosetteCenter: CGPoint
        let rosetteR: CGFloat
        let stringScaleLen: CGFloat

        func xForQuarterStep(_ q: Double) -> CGFloat {
            if q <= 0 { return nutX }
            let ratio = 1.0 - pow(2.0, -q / 24.0)
            return nutX + CGFloat(ratio) * stringScaleLen
        }

        func halfHeightAt(x: CGFloat) -> CGFloat {
            let t = max(0, min(1, (x - nutX) / max(1, neckEndX - nutX)))
            return nutHalfH + (neckEndHalfH - nutHalfH) * t
        }

        func stringY(courseIdx: Int, totalCourses: Int, atX x: CGFloat) -> CGFloat {
            let hh = halfHeightAt(x: x) * 0.80
            let frac = totalCourses > 1 ? CGFloat(courseIdx) / CGFloat(totalCourses - 1) : 0.5
            return centerY - hh + frac * (hh * 2.0)
        }
    }

    private func computeLayout(size: CGSize) -> OudLayout {
        let w = max(560, size.width)
        let h = max(210, size.height)
        let padX: CGFloat = 18
        let pegLeft = padX
        let nutX = padX + w * 0.13
        let bridgeX = w - padX - w * 0.085
        let stringScaleLen = bridgeX - nutX
        let neckEndX = nutX + stringScaleLen * 0.525
        let bodyRight = w - padX
        let centerY = h * 0.52
        let nutHalfH = min(h * 0.175, 56)
        let neckEndHalfH = min(h * 0.245, 82)
        let bodyHalfH = min(h * 0.465, 185)
        let rosetteX = neckEndX + (bridgeX - neckEndX) * 0.42
        let rosetteR = min(bodyHalfH * 0.34, 52)

        return OudLayout(
            pegLeft: pegLeft, nutX: nutX, neckEndX: neckEndX, bridgeX: bridgeX, bodyRight: bodyRight,
            centerY: centerY, nutHalfH: nutHalfH, neckEndHalfH: neckEndHalfH, bodyHalfH: bodyHalfH,
            rosetteCenter: CGPoint(x: rosetteX, y: centerY), rosetteR: rosetteR, stringScaleLen: stringScaleLen
        )
    }

    private func computeHoverInfo(at pt: CGPoint, in size: CGSize, tuning: InstrumentTuning, maqam: MaqamDefinition) -> OudHoverNoteInfo? {
        let L = computeLayout(size: size)
        guard pt.x >= L.nutX - 18 && pt.x <= L.neckEndX + 12 else { return nil }
        let courses = tuning.openQuarterTones.count
        guard courses > 0 else { return nil }

        let clampedX = max(L.nutX, min(L.bridgeX, pt.x))
        var bestCourse = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in 0..<courses {
            let sy = L.stringY(courseIdx: c, totalCourses: courses, atX: clampedX)
            let d = abs(pt.y - sy)
            if d < bestDist {
                bestDist = d
                bestCourse = c
            }
        }
        guard bestDist < 22 else { return nil }

        var bestQ = 0
        var bestXDist = abs(pt.x - (L.nutX - 6))
        for q in 0...maxQuarterSteps {
            let qx = L.xForQuarterStep(Double(q))
            let d = abs(pt.x - qx)
            if d < bestXDist {
                bestXDist = d
                bestQ = q
            }
        }
        guard bestXDist < 22 else { return nil }

        let absQ = tuning.openQuarterTones[bestCourse] + bestQ
        let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(absQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
        let cents = Double(relQ * 50) + state.temperament.centsOffset(forRelativeQ: relQ)
        let inScale = maqam.contains(quarterToneFromRoot: relQ)
        let inTarget = state.showIntiqalOverlay && state.intiqalTargetMaqam.contains(quarterToneFromRoot: relQ)
        let role: String
        if relQ == 0 { role = "Qarar" }
        else if relQ == 14 || relQ == 10 { role = "Ghammaz" }
        else if inScale && inTarget { role = "Pivô Intiqal" }
        else if !inScale && inTarget { role = "Destino Intiqal" }
        else if relQ % 2 != 0 { role = "Quarto de Tom" }
        else if inScale { role = "Escala" }
        else { role = "Cromática" }

        return OudHoverNoteInfo(
            note: MicrotonalTheory.noteLabel(forQuarterTone: absQ),
            hz: hz,
            cents: cents,
            role: role,
            courseLabel: MicrotonalTheory.noteLabel(forQuarterTone: tuning.openQuarterTones[bestCourse]),
            stepQ: bestQ
        )
    }

    private func handleInteractiveTouch(at pt: CGPoint, in size: CGSize, tuning: InstrumentTuning, isDrag: Bool, extraCents: Double) {
        let L = computeLayout(size: size)
        let courses = tuning.openQuarterTones.count
        guard courses > 0 else { return }

        let clampedX = max(L.nutX, min(L.bridgeX, pt.x))
        var bestCourse = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in 0..<courses {
            let sy = L.stringY(courseIdx: c, totalCourses: courses, atX: clampedX)
            let d = abs(pt.y - sy)
            if d < bestDist {
                bestDist = d
                bestCourse = c
            }
        }
        guard bestDist < 42 else { return }

        var bestQ = 0
        var bestXDist = abs(pt.x - (L.nutX - 10))
        for q in 0...maxQuarterSteps {
            let qx = L.xForQuarterStep(Double(q))
            let d = abs(pt.x - qx)
            if d < bestXDist {
                bestXDist = d
                bestQ = q
            }
        }

        let vibBucket = Int(round(extraCents / 15.0))
        if isDrag && bestCourse == state.oudLastPluckedCourse && bestQ == state.oudLastPluckedStep {
            if abs(vibBucket - ui.lastVibratoBucket) >= 1 && abs(extraCents) >= 12.0 {
                ui.lastVibratoBucket = vibBucket
                let pitchQ = tuning.openQuarterTones[bestCourse] + bestQ
                state.triggerOudPluck(courseIndex: bestCourse, stepQ: bestQ, quarterTone: pitchQ, extraCents: extraCents)
            }
            return
        }

        ui.lastVibratoBucket = vibBucket
        let pitchQ = tuning.openQuarterTones[bestCourse] + bestQ
        state.triggerOudPluck(courseIndex: bestCourse, stepQ: bestQ, quarterTone: pitchQ, extraCents: isDrag ? extraCents : 0.0)
    }

    private func fingerIndex(forStepQ q: Int) -> Int {
        if q == 0 { return 0 }
        if q <= 4 { return 1 }
        if q <= 7 { return 2 }
        if q <= 10 { return 3 }
        if q <= 14 { return 4 }
        // Higher position fingering
        let shifted = q - 10
        if shifted <= 4 { return 1 }
        if shifted <= 7 { return 2 }
        if shifted <= 10 { return 3 }
        return 4
    }

    // MARK: - Full Alta Luthieria Digital Renderer

    private func drawFullOud(
        ctx: inout GraphicsContext,
        size: CGSize,
        now: TimeInterval,
        palette p: SayrPalette,
        maqam: MaqamDefinition,
        tuning: InstrumentTuning
    ) {
        let L = computeLayout(size: size)
        let luth = p.luthier
        let courses = tuning.openQuarterTones.count
        let hasLiveResonance = state.droneEnabled || state.transportRunning || state.oudVibrations.contains { now - $0.startedAt < 2.2 }

        drawSoundboard(ctx: &ctx, L: L, luth: luth)

        let rotAngle = hasLiveResonance ? (now * 0.14).truncatingRemainder(dividingBy: .pi * 2) : 0.0
        let breathe = hasLiveResonance ? CGFloat(1.0 + 0.022 * sin(now * 2.6)) : 1.0
        drawShamsiyyaRosette(ctx: &ctx, center: L.rosetteCenter, radius: L.rosetteR * breathe, rotation: rotAngle, luth: luth)

        let satR = L.rosetteR * 0.36
        let satX = L.neckEndX + (L.rosetteCenter.x - L.neckEndX) * 0.56
        drawShamsiyyaRosette(ctx: &ctx, center: CGPoint(x: satX, y: L.centerY - L.bodyHalfH * 0.44), radius: satR, rotation: -rotAngle * 1.4, luth: luth)
        drawShamsiyyaRosette(ctx: &ctx, center: CGPoint(x: satX, y: L.centerY + L.bodyHalfH * 0.44), radius: satR, rotation: -rotAngle * 1.4, luth: luth)

        drawRaqmaAndBridge(ctx: &ctx, L: L, luth: luth)
        drawPegboxAndPegs(ctx: &ctx, L: L, courses: courses, luth: luth)
        drawEbonyNeck(ctx: &ctx, L: L, luth: luth)
        if state.showNeckGuides {
            drawNeckGuidesAndStars(ctx: &ctx, L: L, luth: luth, palette: p)
        }
        drawVibratingDoubleCourses(ctx: &ctx, L: L, now: now, tuning: tuning, luth: luth, palette: p)
        drawMarquetryInlays(ctx: &ctx, L: L, now: now, maqam: maqam, tuning: tuning, luth: luth, palette: p)

        if state.micListening, let live = state.pitchHistory.last {
            drawLivePitchBead(ctx: &ctx, L: L, sample: live, tuning: tuning, palette: p)
        }
    }

    private func drawLivePitchBead(ctx: inout GraphicsContext, L: OudLayout, sample: PitchSample, tuning: InstrumentTuning, palette p: SayrPalette) {
        let courses = tuning.openQuarterTones.count
        for c in 0..<courses {
            let rel = sample.quarterTone - Double(tuning.openQuarterTones[c])
            if rel >= 0 && rel <= Double(maxQuarterSteps) {
                let x = L.xForQuarterStep(rel)
                let y = L.stringY(courseIdx: c, totalCourses: courses, atX: x)
                let pt = CGPoint(x: x, y: y)
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 13, y: pt.y - 13, width: 26, height: 26)), with: .color(p.statusOk.opacity(0.32)))
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 6, y: pt.y - 6, width: 12, height: 12)), with: .color(p.statusOk))
                ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - 6, y: pt.y - 6, width: 12, height: 12)), with: .color(Color.white), lineWidth: 1.8)
                break
            }
        }
    }

    private func drawSoundboard(ctx: inout GraphicsContext, L: OudLayout, luth: LuthierColors) {
        var bodyPath = Path()
        let leftX = L.neckEndX - 10
        let rightX = L.bodyRight
        let topY = L.centerY - L.bodyHalfH
        let botY = L.centerY + L.bodyHalfH

        bodyPath.move(to: CGPoint(x: leftX, y: L.centerY - L.neckEndHalfH))
        bodyPath.addCurve(to: CGPoint(x: rightX - (rightX - leftX) * 0.16, y: topY), control1: CGPoint(x: leftX + (rightX - leftX) * 0.22, y: L.centerY - L.bodyHalfH * 0.86), control2: CGPoint(x: leftX + (rightX - leftX) * 0.56, y: topY - 4))
        bodyPath.addCurve(to: CGPoint(x: rightX, y: L.centerY), control1: CGPoint(x: rightX - 6, y: topY + L.bodyHalfH * 0.24), control2: CGPoint(x: rightX, y: L.centerY - L.bodyHalfH * 0.44))
        bodyPath.addCurve(to: CGPoint(x: rightX - (rightX - leftX) * 0.16, y: botY), control1: CGPoint(x: rightX, y: L.centerY + L.bodyHalfH * 0.44), control2: CGPoint(x: rightX - 6, y: botY - L.bodyHalfH * 0.24))
        bodyPath.addCurve(to: CGPoint(x: leftX, y: L.centerY + L.neckEndHalfH), control1: CGPoint(x: leftX + (rightX - leftX) * 0.56, y: botY + 4), control2: CGPoint(x: leftX + (rightX - leftX) * 0.22, y: L.centerY + L.bodyHalfH * 0.86))
        bodyPath.closeSubpath()

        ctx.fill(bodyPath, with: .radialGradient(Gradient(colors: [luth.soundboard, luth.soundboard.opacity(0.92), luth.soundboardEdge]), center: CGPoint(x: L.rosetteCenter.x - 18, y: L.centerY - L.bodyHalfH * 0.18), startRadius: 16, endRadius: L.bodyHalfH * 1.45))

        ctx.drawLayer { layer in
            layer.clip(to: bodyPath)
            for i in 0..<26 {
                let gy = topY + (CGFloat(i) / 25.0) * (L.bodyHalfH * 2)
                var line = Path()
                line.move(to: CGPoint(x: leftX, y: gy))
                line.addLine(to: CGPoint(x: rightX, y: gy))
                layer.stroke(line, with: .color(luth.soundboardEdge.opacity(i % 3 == 0 ? 0.18 : 0.08)), lineWidth: 0.9)
            }
        }
        ctx.stroke(bodyPath, with: .color(luth.ebonyDark.opacity(0.9)), lineWidth: 4.0)
        ctx.stroke(bodyPath, with: .color(luth.inlayStripe.opacity(0.65)), lineWidth: 1.1)
    }

    private func drawShamsiyyaRosette(ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, rotation: Double, luth: LuthierColors) {
        let holeRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.fill(Path(ellipseIn: holeRect), with: .radialGradient(Gradient(colors: [Color.black.opacity(0.94), luth.ebonyDark]), center: center, startRadius: 2, endRadius: radius))
        let outerRect = holeRect.insetBy(dx: -4.5, dy: -4.5)
        ctx.stroke(Path(ellipseIn: outerRect), with: .color(luth.ebonyDark), lineWidth: 5.0)
        ctx.stroke(Path(ellipseIn: outerRect.insetBy(dx: 1.2, dy: 1.2)), with: .color(luth.rosetteRing.opacity(0.92)), lineWidth: 1.5)
        ctx.stroke(Path(ellipseIn: holeRect), with: .color(luth.sadaf.opacity(0.65)), lineWidth: 1.0)

        var starPath = Path()
        for i in 0..<12 {
            let a1 = rotation + Double(i) * (2.0 * .pi / 12.0)
            let a2 = rotation + Double(i + 5) * (2.0 * .pi / 12.0)
            starPath.move(to: CGPoint(x: center.x + CGFloat(cos(a1)) * radius * 0.88, y: center.y + CGFloat(sin(a1)) * radius * 0.88))
            starPath.addLine(to: CGPoint(x: center.x + CGFloat(cos(a2)) * radius * 0.88, y: center.y + CGFloat(sin(a2)) * radius * 0.88))
        }
        ctx.stroke(starPath, with: .color(luth.rosetteRing.opacity(0.75)), lineWidth: 1.05)

        let innerR = radius * 0.42
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)), with: .color(luth.sadaf.opacity(0.72)), lineWidth: 1.1)
    }

    private func drawRaqmaAndBridge(ctx: inout GraphicsContext, L: OudLayout, luth: LuthierColors) {
        let raqX = L.rosetteCenter.x + L.rosetteR + 10
        let raqW = max(22, (L.bridgeX - raqX) * 0.62)
        let raqH = L.neckEndHalfH * 1.48
        let raqPath = Path(roundedRect: CGRect(x: raqX, y: L.centerY - raqH * 0.5, width: raqW, height: raqH), cornerRadius: 10)
        ctx.fill(raqPath, with: .color(luth.raqma.opacity(0.88)))
        ctx.stroke(raqPath, with: .color(luth.rosetteRing.opacity(0.45)), lineWidth: 1.0)

        let bridgeW: CGFloat = 18
        let bridgeH = L.neckEndHalfH * 1.72
        let bridgeRect = CGRect(x: L.bridgeX - bridgeW * 0.5, y: L.centerY - bridgeH * 0.5, width: bridgeW, height: bridgeH)
        let bridgePath = Path(roundedRect: bridgeRect, cornerRadius: 5)
        ctx.fill(bridgePath, with: .linearGradient(Gradient(colors: [luth.ebonyLight, luth.ebonyDark]), startPoint: CGPoint(x: bridgeRect.minX, y: bridgeRect.minY), endPoint: CGPoint(x: bridgeRect.maxX, y: bridgeRect.maxY)))
        ctx.stroke(bridgePath, with: .color(luth.rosetteRing.opacity(0.65)), lineWidth: 1.0)
        ctx.fill(Path(roundedRect: CGRect(x: L.bridgeX - 2.2, y: L.centerY - bridgeH * 0.44, width: 3.0, height: bridgeH * 0.88), cornerRadius: 1.5), with: .color(luth.inlayStripe.opacity(0.9)))
    }

    private func drawPegboxAndPegs(ctx: inout GraphicsContext, L: OudLayout, courses: Int, luth: LuthierColors) {
        let pegW = L.nutX - L.pegLeft
        var box = Path()
        box.move(to: CGPoint(x: L.nutX, y: L.centerY - L.nutHalfH))
        box.addLine(to: CGPoint(x: L.pegLeft + 10, y: L.centerY - L.nutHalfH * 0.68))
        box.addQuadCurve(to: CGPoint(x: L.pegLeft + 10, y: L.centerY + L.nutHalfH * 0.68), control: CGPoint(x: L.pegLeft - 4, y: L.centerY))
        box.addLine(to: CGPoint(x: L.nutX, y: L.centerY + L.nutHalfH))
        box.closeSubpath()
        ctx.fill(box, with: .linearGradient(Gradient(colors: [luth.ebonyLight, luth.ebonyDark]), startPoint: CGPoint(x: L.pegLeft, y: L.centerY - L.nutHalfH), endPoint: CGPoint(x: L.pegLeft, y: L.centerY + L.nutHalfH)))
        ctx.stroke(box, with: .color(luth.rosetteRing.opacity(0.55)), lineWidth: 1.2)

        let pegsPerSide = max(5, courses)
        for i in 0..<pegsPerSide {
            let frac = CGFloat(i + 1) / CGFloat(pegsPerSide + 1)
            let px = L.pegLeft + 14 + frac * (pegW - 22)
            for side in [-1.0, 1.0] as [CGFloat] {
                let edgeY = L.centerY + side * (L.nutHalfH * (0.72 + frac * 0.24))
                let knobY = edgeY + side * 13
                var stem = Path()
                stem.move(to: CGPoint(x: px, y: edgeY))
                stem.addLine(to: CGPoint(x: px, y: knobY))
                ctx.stroke(stem, with: .color(luth.pegWoodDark), lineWidth: 3.2)
                ctx.fill(Path(roundedRect: CGRect(x: px - 2.4, y: edgeY + side * 2.5 - 1.4, width: 4.8, height: 2.8), cornerRadius: 1), with: .color(luth.pegCollar))
                let headRect = CGRect(x: px - 4.8, y: knobY - 3.8, width: 9.6, height: 7.6)
                ctx.fill(Path(ellipseIn: headRect), with: .linearGradient(Gradient(colors: [luth.pegWoodLight, luth.pegWoodDark]), startPoint: CGPoint(x: headRect.minX, y: headRect.minY), endPoint: CGPoint(x: headRect.maxX, y: headRect.maxY)))
            }
        }
    }

    private func drawEbonyNeck(ctx: inout GraphicsContext, L: OudLayout, luth: LuthierColors) {
        var neck = Path()
        neck.move(to: CGPoint(x: L.nutX, y: L.centerY - L.nutHalfH))
        neck.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY - L.neckEndHalfH))
        neck.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY + L.neckEndHalfH))
        neck.addLine(to: CGPoint(x: L.nutX, y: L.centerY + L.nutHalfH))
        neck.closeSubpath()
        ctx.fill(neck, with: .linearGradient(Gradient(colors: [luth.ebonyDark, luth.ebonyLight, luth.ebony, luth.ebonyDark]), startPoint: CGPoint(x: L.nutX, y: L.centerY - L.neckEndHalfH), endPoint: CGPoint(x: L.nutX, y: L.centerY + L.neckEndHalfH)))

        var topEdge = Path()
        topEdge.move(to: CGPoint(x: L.nutX, y: L.centerY - L.nutHalfH))
        topEdge.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY - L.neckEndHalfH))
        ctx.stroke(topEdge, with: .color(luth.inlayStripe.opacity(0.75)), lineWidth: 2.0)

        var botEdge = Path()
        botEdge.move(to: CGPoint(x: L.nutX, y: L.centerY + L.nutHalfH))
        botEdge.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY + L.neckEndHalfH))
        ctx.stroke(botEdge, with: .color(luth.inlayStripe.opacity(0.75)), lineWidth: 2.0)

        let nutRect = CGRect(x: L.nutX - 4.5, y: L.centerY - L.nutHalfH - 1, width: 7.5, height: L.nutHalfH * 2 + 2)
        ctx.fill(Path(roundedRect: nutRect, cornerRadius: 2.5), with: .linearGradient(Gradient(colors: [luth.inlayStripe, luth.sadaf.opacity(0.85)]), startPoint: CGPoint(x: nutRect.minX, y: nutRect.minY), endPoint: CGPoint(x: nutRect.maxX, y: nutRect.maxY)))
    }

    private func drawNeckGuidesAndStars(ctx: inout GraphicsContext, L: OudLayout, luth: LuthierColors, palette p: SayrPalette) {
        let starSemitones: Set<Int> = [4, 10, 14, 20, 24]
        for q in 1...maxQuarterSteps {
            let x = L.xForQuarterStep(Double(q))
            let hh = L.halfHeightAt(x: x)
            var line = Path()
            line.move(to: CGPoint(x: x, y: L.centerY - hh + 2))
            line.addLine(to: CGPoint(x: x, y: L.centerY + hh - 2))
            if q % 2 == 0 {
                ctx.stroke(line, with: .color(luth.rosetteRing.opacity(q == 24 ? 0.55 : 0.24)), lineWidth: q == 24 ? 1.5 : 0.9)
            } else {
                ctx.stroke(line, with: .color(p.micro.opacity(0.18)), style: StrokeStyle(lineWidth: 0.7, dash: [3, 4]))
            }
            if starSemitones.contains(q) {
                ctx.fill(octagramPath(center: CGPoint(x: x, y: L.centerY - hh - 8), outerR: 4.2, innerR: 1.9), with: .color(luth.sadaf.opacity(0.92)))
            }
        }
    }

    private func drawVibratingDoubleCourses(
        ctx: inout GraphicsContext,
        L: OudLayout,
        now: TimeInterval,
        tuning: InstrumentTuning,
        luth: LuthierColors,
        palette p: SayrPalette
    ) {
        let courses = tuning.openQuarterTones.count
        for c in 0..<courses {
            let isBass = c >= courses - 2
            let baseColor = isBass ? luth.bassString : luth.trebleString
            let thickness: CGFloat = isBass ? 1.65 : 1.15
            let pairGap: CGFloat = isBass ? 2.8 : 2.1
            let vib = state.oudVibrations.first { $0.stringIndex == c && (now - $0.startedAt) < 2.5 }

            for sub in [-0.5, 0.5] as [CGFloat] {
                let yNut = L.stringY(courseIdx: c, totalCourses: courses, atX: L.nutX) + sub * pairGap
                let yBridge = L.stringY(courseIdx: c, totalCourses: courses, atX: L.bridgeX) + sub * pairGap

                if let v = vib {
                    let dt = now - v.startedAt
                    let decay = exp(-dt * 2.35)
                    let xStart = L.xForQuarterStep(Double(v.stepIndex))
                    let yStart = L.stringY(courseIdx: c, totalCourses: courses, atX: xStart) + sub * pairGap

                    if xStart > L.nutX + 1 {
                        var staticSeg = Path()
                        staticSeg.move(to: CGPoint(x: L.nutX, y: yNut))
                        staticSeg.addLine(to: CGPoint(x: xStart, y: yStart))
                        ctx.stroke(staticSeg, with: .color(baseColor.opacity(0.78)), lineWidth: thickness)
                    }

                    let visualFreq = 26.0 + Double(courses - c) * 5.0
                    let maxAmp: CGFloat = (isBass ? 6.5 : 4.6) * CGFloat(decay * v.amplitude)
                    let phase = sin(2.0 * .pi * visualFreq * dt + Double(sub) * 0.45)

                    var wavePath = Path()
                    for s in 0...32 {
                        let u = CGFloat(s) / 32.0
                        let px = xStart + (L.bridgeX - xStart) * u
                        let baseY = yStart + (yBridge - yStart) * u
                        let dy = CGFloat(sin(.pi * Double(u)) * phase) * maxAmp
                        let pt = CGPoint(x: px, y: baseY + dy)
                        if s == 0 { wavePath.move(to: pt) } else { wavePath.addLine(to: pt) }
                    }
                    ctx.stroke(wavePath, with: .color(p.brass.opacity(0.45 * decay)), lineWidth: thickness + 4.2)
                    ctx.stroke(wavePath, with: .color(baseColor), lineWidth: thickness + 0.35)
                } else {
                    var shadowPath = Path()
                    shadowPath.move(to: CGPoint(x: L.nutX, y: yNut + 2.0))
                    shadowPath.addLine(to: CGPoint(x: L.bridgeX, y: yBridge + 2.0))
                    ctx.stroke(shadowPath, with: .color(Color.black.opacity(0.32)), lineWidth: thickness)

                    var restPath = Path()
                    restPath.move(to: CGPoint(x: L.nutX, y: yNut))
                    restPath.addLine(to: CGPoint(x: L.bridgeX, y: yBridge))
                    ctx.stroke(restPath, with: .color(baseColor.opacity(0.86)), lineWidth: thickness)
                }
            }
        }
    }

    private func drawMarquetryInlays(
        ctx: inout GraphicsContext,
        L: OudLayout,
        now: TimeInterval,
        maqam: MaqamDefinition,
        tuning: InstrumentTuning,
        luth: LuthierColors,
        palette p: SayrPalette
    ) {
        let courses = tuning.openQuarterTones.count
        let scaleSteps = Set(maqam.steps24)
        let targetSteps = state.showIntiqalOverlay ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
        let ghammazRel = maqam.steps24.contains(14) ? 14 : (maqam.steps24.contains(10) ? 10 : -1)

        for c in 0..<courses {
            let openQ = tuning.openQuarterTones[c]
            let openLabel = MicrotonalTheory.noteLabel(forQuarterTone: openQ)
            let labelPt = CGPoint(x: L.nutX - 18, y: L.stringY(courseIdx: c, totalCourses: courses, atX: L.nutX))
            drawUnflippedText(ctx: &ctx, text: openLabel, font: .system(size: 10, weight: .bold, design: .monospaced), color: luth.sadaf, at: labelPt)

            for q in 0...maxQuarterSteps {
                let absQ = openQ + q
                let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                let inCurrent = scaleSteps.contains(relQ)
                let inTarget = targetSteps.contains(relQ)
                guard inCurrent || inTarget else { continue }

                let pcQ = ((absQ % 24) + 24) % 24
                let x = q == 0 ? (L.nutX - 1.5) : L.xForQuarterStep(Double(q))
                let y = L.stringY(courseIdx: c, totalCourses: courses, atX: max(L.nutX, x))
                let center = CGPoint(x: x, y: y)

                // Target-only Intiqal Ghost Gem
                if !inCurrent && inTarget {
                    let r: CGFloat = 7.2
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.24)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.92)), style: StrokeStyle(lineWidth: 1.4, dash: [3, 2]))
                    drawUnflippedText(ctx: &ctx, text: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ), font: .system(size: 6.8, weight: .bold, design: .monospaced), color: p.accentBlue, at: center)
                    continue
                }

                let isRoot = (relQ == 0)
                let isGhammaz = (relQ == ghammazRel)
                let isMicro = (relQ % 2 != 0)
                let isPivot = state.showIntiqalOverlay && inCurrent && inTarget
                let isSympathetic = (state.oudLastPluckedPitchClassQ == pcQ)
                let isChordTone = state.highlightedChordSteps.contains(relQ)

                if let vib = state.oudVibrations.first(where: { $0.stringIndex == c && $0.stepIndex == q }) {
                    let dt = now - vib.startedAt
                    if dt < 0.85 {
                        let t = CGFloat(dt / 0.85)
                        let r1 = 10 + t * 28
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)), with: .color((isMicro ? p.micro : p.brass).opacity(Double(1.0 - t) * 0.78)), lineWidth: 2.0)
                    }
                }

                // Intiqal Pivot Halo (shared between current & destination Maqam)
                if isPivot {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 12.2, y: center.y - 12.2, width: 24.4, height: 24.4)), with: .color(p.statusOk.opacity(0.85)), lineWidth: 1.6)
                }

                if isChordTone {
                    let dr: CGFloat = 13.5
                    var diamond = Path()
                    diamond.move(to: CGPoint(x: center.x, y: center.y - dr))
                    diamond.addLine(to: CGPoint(x: center.x + dr, y: center.y))
                    diamond.addLine(to: CGPoint(x: center.x, y: center.y + dr))
                    diamond.addLine(to: CGPoint(x: center.x - dr, y: center.y))
                    diamond.closeSubpath()
                    ctx.stroke(diamond, with: .color(p.accentBlue), lineWidth: 2.0)
                }

                if isSympathetic {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 13, y: center.y - 13, width: 26, height: 26)), with: .color(p.brass.opacity(0.62)), lineWidth: 1.5)
                }

                if isRoot {
                    let r: CGFloat = 9.8
                    ctx.fill(octagonPath(center: center, radius: r + 1.8), with: .color(luth.ebonyDark))
                    let gem = octagonPath(center: center, radius: r)
                    ctx.fill(gem, with: .linearGradient(Gradient(colors: [luth.rootGem, luth.rootGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                    ctx.stroke(gem, with: .color(luth.rosetteRing), lineWidth: 1.4)
                    for angle in [0.0, .pi / 2, .pi, 3 * .pi / 2] {
                        let px = center.x + CGFloat(cos(angle)) * (r + 1.0)
                        let py = center.y + CGFloat(sin(angle)) * (r + 1.0)
                        ctx.fill(Path(ellipseIn: CGRect(x: px - 1.5, y: py - 1.5, width: 3.0, height: 3.0)), with: .color(luth.sadaf))
                    }
                } else if isMicro {
                    let r: CGFloat = 10.4
                    let star = octagramPath(center: center, outerR: r, innerR: r * 0.66)
                    ctx.fill(star, with: .linearGradient(Gradient(colors: [luth.microGem, luth.microGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                    ctx.stroke(star, with: .color(luth.sadaf.opacity(0.88)), lineWidth: 1.1)
                } else if isGhammaz {
                    let r: CGFloat = 9.2
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .linearGradient(Gradient(colors: [luth.ghammazGem, luth.ghammazGemDark]), startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(luth.rosetteRing), lineWidth: 1.5)
                    ctx.stroke(Path(ellipseIn: rect.insetBy(dx: 2.2, dy: 2.2)), with: .color(luth.sadaf.opacity(0.6)), lineWidth: 0.7)
                } else {
                    let r: CGFloat = 7.5
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(luth.ebonyDark.opacity(0.92)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(luth.sadaf.opacity(0.92)), style: q == 0 ? StrokeStyle(lineWidth: 1.6, dash: [3, 2]) : StrokeStyle(lineWidth: 1.6))
                }

                let lbl = formattedMarkerLabel(absQ: absQ, relQ: relQ, maqam: maqam)
                drawUnflippedText(ctx: &ctx, text: lbl, font: .system(size: state.neckLabelMode == .cents ? 6.5 : 7.6, weight: .bold, design: .monospaced), color: Color(hex: 0xFFFDF8), at: center)

                // Left-Hand Fingering Badge (0..4)
                if state.showOudFingering {
                    let f = fingerIndex(forStepQ: q)
                    let badgeCenter = CGPoint(x: center.x + 8.5, y: center.y - 8.0)
                    let badgeRect = CGRect(x: badgeCenter.x - 4.8, y: badgeCenter.y - 4.8, width: 9.6, height: 9.6)
                    ctx.fill(Path(ellipseIn: badgeRect), with: .color(p.brass))
                    drawUnflippedText(ctx: &ctx, text: "\(f)", font: .system(size: 6.5, weight: .heavy, design: .monospaced), color: p.ground, at: badgeCenter)
                }
            }
        }
    }

    private func formattedMarkerLabel(absQ: Int, relQ: Int, maqam: MaqamDefinition) -> String {
        switch state.neckLabelMode {
        case .notes:
            return MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
        case .degrees:
            if let idx = maqam.degreeIndex(forRelativeQ: relQ) {
                return "\(idx + 1)" + (relQ % 2 != 0 ? "-" : "")
            }
            return "•"
        case .cents:
            return "\(relQ * 50)"
        case .intervals:
            return MicrotonalTheory.intervalShortLabel(forRelativeQ: relQ)
        }
    }

    private func drawUnflippedText(ctx: inout GraphicsContext, text: String, font: Font, color: Color, at pt: CGPoint) {
        if state.leftHandedMode {
            ctx.drawLayer { layer in
                layer.translateBy(x: pt.x, y: pt.y)
                layer.scaleBy(x: -1, y: 1)
                layer.draw(Text(text).font(font).foregroundStyle(color), at: .zero)
            }
        } else {
            ctx.draw(Text(text).font(font).foregroundStyle(color), at: pt)
        }
    }

    private func octagonPath(center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        for i in 0..<8 {
            let angle = (Double(i) * .pi / 4.0) + (.pi / 8.0)
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func octagramPath(center: CGPoint, outerR: CGFloat, innerR: CGFloat) -> Path {
        var path = Path()
        for i in 0..<16 {
            let angle = Double(i) * (.pi / 8.0)
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private enum LegendShape { case octagon, circle, star, ring, diamond }

    private func legendBadge(shape: LegendShape, color: Color, label: String, palette p: SayrPalette) -> some View {
        HStack(spacing: 4) {
            Group {
                switch shape {
                case .octagon: RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 8.5, height: 8.5).rotationEffect(.degrees(22.5))
                case .circle: Circle().fill(color).frame(width: 8.5, height: 8.5)
                case .star: Image(systemName: "star.fill").font(.system(size: 8.5)).foregroundStyle(color)
                case .ring: Circle().stroke(color, lineWidth: 1.6).frame(width: 8.5, height: 8.5)
                case .diamond: Rectangle().stroke(color, lineWidth: 1.6).frame(width: 8, height: 8).rotationEffect(.degrees(45))
                }
            }
            Text(label).font(.system(size: 10, weight: .medium)).foregroundStyle(p.muted)
        }
    }
}
