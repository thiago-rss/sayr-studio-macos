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
    @StateObject private var capsule = SayrCapsuleController()

    private let maxQuarterSteps = 24

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let maqam = state.currentMaqam
        let tuning = state.currentOudTuning
        let activeFormId = state.effectiveOudFormId
        let formOption = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(spacing: 8) {
            // Minimalist Editorial Title Strip + Quick Play/Workbench Actions
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Maqam \(maqam.name) · \(state.currentRoot.label)")
                        .font(.system(size: 18, weight: .semibold, design: arch.headingDesign))
                        .tracking(arch.titleTracking)
                        .foregroundStyle(p.ink)
                    Text("\(maqam.ajnas) · \(state.temperament.name) · Forma \(formOption.label)")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    state.playSayrPreview()
                } label: {
                    Label("Ouvir Escala", systemImage: "waveform")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).fill(p.brass.opacity(0.18)))
                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).stroke(p.brass.opacity(0.55), lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.workbenchOpen.toggle()
                    }
                } label: {
                    Label(state.workbenchOpen ? "Bancada" : "Abrir Bancada", systemImage: "rectangle.bottomthird.inset.filled")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.workbenchOpen ? p.accentBlue.opacity(0.22) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.workbenchOpen ? p.accentBlue : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            // Central 4-Selector Floating Command Capsule (Web Parity)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "tuningfork", kicker: "Afinação & Tônica", value: "\(tuning.name) · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: "Escala & Modo", value: state.showIntiqalOverlay ? "\(maqam.name) → \(state.intiqalTargetMaqam.name)" : maqam.name),
                    SayrCommandSegment(id: 2, icon: "sparkles", kicker: "Braço & Forma", value: "\(formOption.label) · \(state.neckLabelMode.label)"),
                    SayrCommandSegment(id: 3, icon: "metronome", kicker: "Ritmo & Som", value: "\(state.currentIqa.name) · \(state.bpm) BPM")
                ],
                controller: capsule
            ) { idx in
                oudPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 16)

            // Recessed Instrument Stage Well with 16 Post-Skeuomorphic Abstract Forms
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
                            drawAbstractOud(
                                ctx: &ctx,
                                size: size,
                                now: now,
                                palette: p,
                                maqam: maqam,
                                tuning: tuning,
                                formId: activeFormId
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
                                    handleInteractiveTouch(at: pt, in: geo.size, tuning: tuning, formId: activeFormId, isDrag: true, extraCents: extraCents)
                                }
                                .onEnded { val in
                                    ui.dragOriginY = nil
                                    ui.lastVibratoBucket = 0
                                    let pt = state.leftHandedMode ? CGPoint(x: geo.size.width - val.location.x, y: val.location.y) : val.location
                                    handleInteractiveTouch(at: pt, in: geo.size, tuning: tuning, formId: activeFormId, isDrag: false, extraCents: 0.0)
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

            // Clean Contemporary Portuguese Legend Strip
            HStack(spacing: 11) {
                legendBadge(shape: .octagon, color: p.luthier.rootGem, label: "Tônica", palette: p)
                legendBadge(shape: .circle, color: p.luthier.ghammazGem, label: "Dominante (5ª)", palette: p)
                legendBadge(shape: .star, color: p.luthier.microGem, label: "Quarto de Tom (-50¢)", palette: p)
                legendBadge(shape: .ring, color: p.luthier.sadaf, label: "Escala", palette: p)
                if state.showIntiqalOverlay {
                    legendBadge(shape: .circle, color: p.statusOk, label: "Nota Pivô", palette: p)
                    legendBadge(shape: .ring, color: p.accentBlue, label: "Destino (\(state.intiqalTargetMaqam.name))", palette: p)
                }
                if !state.highlightedChordSteps.isEmpty {
                    legendBadge(shape: .diamond, color: p.accentBlue, label: "Acorde", palette: p)
                }
                Spacer()
                Text("Arraste horizontal (Glissando) ou vertical (Vibrato ±45¢) · Clique nas tarraxas ou abertura focal")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, state.workbenchOpen ? 0 : 8)

            if state.workbenchOpen {
                workbenchResizeHandle(palette: p)
                StudioWorkbenchView(state: state, instrumentKind: .oud)
            }
        }
    }

    // MARK: - 4-Selector Popover Contents

    @ViewBuilder
    private func oudPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Afinação & Tônica
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Afinação do Oud", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 6)], spacing: 6) {
                        ForEach(MicrotonalTheory.oudTunings) { t in
                            SayrPopoverChip(t.name, isActive: state.oudTuningId == t.id, palette: p) {
                                state.oudTuningId = t.id
                                state.persistPrefs()
                            }
                        }
                    }
                }
                SayrPopoverSection("Nota Tônica", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 6)], spacing: 6) {
                        ForEach(MicrotonalTheory.roots) { r in
                            SayrPopoverChip(r.label, isActive: state.rootQ == r.id, palette: p) {
                                state.rootQ = r.id
                                state.syncDrone()
                            }
                        }
                    }
                }
                HStack(spacing: 16) {
                    SayrPopoverSection("Temperamento", palette: p) {
                        HStack(spacing: 6) {
                            ForEach(TemperamentProfile.allCases) { prof in
                                SayrPopoverChip(prof.name, isActive: state.temperament == prof, palette: p) {
                                    state.selectTemperament(prof)
                                }
                            }
                        }
                    }
                    SayrPopoverSection("Referência A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                        Slider(value: $state.a4Hz, in: 415...446, step: 1)
                            .frame(width: 150)
                            .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                    }
                }
            }

        case 1: // Escala & Modo
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Maqam Ativo", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 6)], spacing: 6) {
                        ForEach(state.allMaqamat) { m in
                            SayrPopoverChip(m.name, isActive: state.maqamId == m.id, palette: p) {
                                state.maqamId = m.id
                                state.clearChordHighlight()
                                state.persistPrefs()
                            }
                        }
                    }
                }
                HStack(spacing: 12) {
                    SayrPopoverChip(
                        state.showIntiqalOverlay ? "Sobreposição de Modulação: Ativa" : "Ativar Sobreposição de Modulação",
                        isActive: state.showIntiqalOverlay,
                        palette: p,
                        accent: p.statusOk
                    ) {
                        state.showIntiqalOverlay.toggle()
                        state.persistPrefs()
                    }
                    if state.showIntiqalOverlay {
                        Picker("Modo Destino", selection: $state.intiqalTargetMaqamId) {
                            ForEach(state.allMaqamat) { m in
                                Text("Destino: \(m.name)").tag(m.id)
                            }
                        }
                        .frame(width: 185)
                    }
                    Spacer()
                    SayrPopoverChip("Ouvir Escala", isActive: false, palette: p) {
                        state.playSayrPreview()
                    }
                }
            }

        case 2: // Braço & Forma (16 Formas Abstratas!)
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Forma Escultural do Instrumento (16 Estilos)", palette: p) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            SayrPopoverChip("Automática (Tema)", isActive: state.artisticFormOverride == "auto", palette: p, accent: p.accentBlue) {
                                state.artisticFormOverride = "auto"
                                state.persistPrefs()
                            }
                            ForEach(SayrArtisticFormCatalog.forms) { form in
                                SayrPopoverChip(form.label, isActive: state.artisticFormOverride == form.id, palette: p) {
                                    state.artisticFormOverride = form.id
                                    state.persistPrefs()
                                }
                            }
                        }
                    }
                }
                HStack(spacing: 16) {
                    SayrPopoverSection("Rótulos no Braço", palette: p) {
                        HStack(spacing: 5) {
                            ForEach(NeckLabelMode.allCases) { mode in
                                SayrPopoverChip(mode.label, isActive: state.neckLabelMode == mode, palette: p) {
                                    state.neckLabelMode = mode
                                    state.persistPrefs()
                                }
                            }
                        }
                    }
                    SayrPopoverSection("Auxílios Visuais", palette: p) {
                        HStack(spacing: 6) {
                            SayrPopoverChip("Dedilhado (0–4)", isActive: state.showOudFingering, palette: p) {
                                state.showOudFingering.toggle()
                                state.persistPrefs()
                            }
                            SayrPopoverChip("Guias 24-TET", isActive: state.showNeckGuides, palette: p) {
                                state.showNeckGuides.toggle()
                            }
                            SayrPopoverChip("Modo Canhoto", isActive: state.leftHandedMode, palette: p, accent: p.micro) {
                                state.leftHandedMode.toggle()
                                state.persistPrefs()
                            }
                        }
                    }
                }
            }

        default: // Ritmo & Som
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Ciclo Rítmico (Iqa')", palette: p) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(MicrotonalTheory.iqaPatterns) { pat in
                                SayrPopoverChip("\(pat.name) (\(pat.meterLabel))", isActive: state.iqaId == pat.id, palette: p) {
                                    state.selectIqa(pat.id)
                                }
                            }
                        }
                    }
                }
                HStack(spacing: 14) {
                    SayrPopoverChip(state.transportRunning ? "Pausar Ritmo" : "Tocar Ritmo", isActive: state.transportRunning, palette: p, accent: p.statusOk) {
                        state.toggleTransport()
                    }
                    SayrPopoverChip(state.droneEnabled ? "Drone 3:2 Ativo" : "Ativar Drone 3:2", isActive: state.droneEnabled, palette: p, accent: p.accentBlue) {
                        state.toggleDrone()
                    }
                    HStack(spacing: 6) {
                        Text("\(state.bpm) BPM")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ink)
                        Slider(value: Binding(get: { Double(state.bpm) }, set: { state.bpm = Int($0); state.rescheduleTransportIfRunning() }), in: 40...220, step: 1)
                            .frame(width: 130)
                    }
                    HStack(spacing: 6) {
                        Text("Posição da Palheta")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                        Slider(value: $state.rishaPosition, in: 0.1...0.9)
                            .frame(width: 100)
                            .onChange(of: state.rishaPosition) { _, _ in state.syncAcousticModel() }
                    }
                }
            }
        }
    }

    private func workbenchResizeHandle(palette p: SayrPalette) -> some View {
        ZStack {
            Rectangle().fill(Color.clear).frame(height: 10)
            Capsule().fill(p.brass.opacity(0.45)).frame(width: 44, height: 3)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { val in
                    if ui.workbenchDragStartH == nil { ui.workbenchDragStartH = state.workbenchHeight }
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
        let bodyHalfH = min(h * 0.455, 178)
        let rosetteX = neckEndX + (bridgeX - neckEndX) * 0.44
        let rosetteR = min(bodyHalfH * 0.36, 52)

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
            if d < bestDist { bestDist = d; bestCourse = c }
        }
        guard bestDist < 22 else { return nil }

        var bestQ = 0
        var bestXDist = abs(pt.x - (L.nutX - 6))
        for q in 0...maxQuarterSteps {
            let qx = L.xForQuarterStep(Double(q))
            let d = abs(pt.x - qx)
            if d < bestXDist { bestXDist = d; bestQ = q }
        }
        guard bestXDist < 22 else { return nil }

        let absQ = tuning.openQuarterTones[bestCourse] + bestQ
        let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(absQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
        let cents = Double(relQ * 50) + state.temperament.centsOffset(forRelativeQ: relQ)
        let inScale = maqam.contains(quarterToneFromRoot: relQ)
        let inTarget = state.showIntiqalOverlay && state.intiqalTargetMaqam.contains(quarterToneFromRoot: relQ)
        let role: String
        if relQ == 0 { role = "Tônica" }
        else if relQ == 14 || relQ == 10 { role = "Dominante (5ª)" }
        else if inScale && inTarget { role = "Nota Pivô" }
        else if !inScale && inTarget { role = "Destino" }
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

    private func handleInteractiveTouch(at pt: CGPoint, in size: CGSize, tuning: InstrumentTuning, formId: String, isDrag: Bool, extraCents: Double) {
        let L = computeLayout(size: size)
        let courses = tuning.openQuarterTones.count
        guard courses > 0 else { return }

        // 1. Clickable Sculptural Tuning Jewels (Open Headstock) -> play open course!
        if !isDrag {
            let headLayout = SayrArtisticFormRenderer.headstockLayout(
                formId: formId,
                nutX: L.nutX,
                headLeftX: L.pegLeft,
                neckTop: L.centerY - L.nutHalfH,
                neckBottom: L.centerY + L.nutHalfH,
                stringCount: courses,
                isLeftHanded: false
            )
            for (idx, nodePt) in headLayout.tuningNodes.enumerated() where idx < courses {
                if hypot(pt.x - nodePt.x, pt.y - nodePt.y) < 16 {
                    state.triggerOudPluck(courseIndex: idx, stepQ: 0, quarterTone: tuning.openQuarterTones[idx])
                    return
                }
            }

            // 2. Clickable Abstract Acoustic Focal Aperture -> play Maqam resonance preview!
            if hypot(pt.x - L.rosetteCenter.x, pt.y - L.rosetteCenter.y) < L.rosetteR * 1.1 {
                state.playSayrPreview()
                return
            }
        }

        let clampedX = max(L.nutX, min(L.bridgeX, pt.x))
        var bestCourse = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in 0..<courses {
            let sy = L.stringY(courseIdx: c, totalCourses: courses, atX: clampedX)
            let d = abs(pt.y - sy)
            if d < bestDist { bestDist = d; bestCourse = c }
        }
        guard bestDist < 42 else { return }

        var bestQ = 0
        var bestXDist = abs(pt.x - (L.nutX - 10))
        for q in 0...maxQuarterSteps {
            let qx = L.xForQuarterStep(Double(q))
            let d = abs(pt.x - qx)
            if d < bestXDist { bestXDist = d; bestQ = q }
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
        let shifted = q - 10
        if shifted <= 4 { return 1 }
        if shifted <= 7 { return 2 }
        if shifted <= 10 { return 3 }
        return 4
    }

    // MARK: - Post-Skeuomorphic Abstract Oud Renderer

    private func drawAbstractOud(
        ctx: inout GraphicsContext,
        size: CGSize,
        now: TimeInterval,
        palette p: SayrPalette,
        maqam: MaqamDefinition,
        tuning: InstrumentTuning,
        formId: String
    ) {
        let L = computeLayout(size: size)
        let luth = p.luthier
        let courses = tuning.openQuarterTones.count

        // Acoustic resonance pulse from active vibrations
        let recentVib = state.oudVibrations.map { max(0.0, 1.0 - (now - $0.startedAt) / 1.4) }.max() ?? 0.0
        let pulseEnergy = state.droneEnabled ? max(recentVib, 0.25 + 0.15 * sin(now * 2.4)) : recentVib

        // 1. 16 Post-Skeuomorphic Floating Negative-Space Soundboard + Acoustic Focal Aperture
        SayrArtisticFormRenderer.drawAbstractInstrumentBody(
            ctx: &ctx,
            formId: formId,
            isGuitar: false,
            palette: p,
            center: L.rosetteCenter,
            radiusX: (L.bodyRight - L.neckEndX) * 0.54,
            radiusY: L.bodyHalfH * 0.92,
            neckJoinX: L.neckEndX,
            neckTop: L.centerY - L.neckEndHalfH,
            neckBottom: L.centerY + L.neckEndHalfH,
            pulseEnergy: pulseEnergy,
            isLeftHanded: false
        )

        // Minimalist sculptural floating bridge bar
        let bridgeH = L.neckEndHalfH * 1.62
        let bridgeRect = CGRect(x: L.bridgeX - 4, y: L.centerY - bridgeH * 0.5, width: 8, height: bridgeH)
        ctx.fill(Path(roundedRect: bridgeRect, cornerRadius: 4), with: .color(luth.ebonyDark.opacity(0.85)))
        ctx.stroke(Path(roundedRect: bridgeRect, cornerRadius: 4), with: .color(p.brass.opacity(0.75)), lineWidth: 1.0)

        // 2. 4 Open Sculptural Headstock Topologies + 6 Clickable Tuning Jewels
        let stringNutYs = (0..<courses).map { L.stringY(courseIdx: $0, totalCourses: courses, atX: L.nutX) }
        _ = SayrArtisticFormRenderer.drawOpenHeadstock(
            ctx: &ctx,
            formId: formId,
            palette: p,
            nutX: L.nutX,
            headLeftX: L.pegLeft,
            neckTop: L.centerY - L.nutHalfH,
            neckBottom: L.centerY + L.nutHalfH,
            stringYs: stringNutYs,
            activeStringIndex: recentVib > 0.15 ? state.oudLastPluckedCourse : -1,
            isLeftHanded: false
        )

        // 3. Precision Fretless Ebony Fingerboard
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
        ctx.stroke(topEdge, with: .color(luth.inlayStripe.opacity(0.75)), lineWidth: 1.8)

        var botEdge = Path()
        botEdge.move(to: CGPoint(x: L.nutX, y: L.centerY + L.nutHalfH))
        botEdge.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY + L.neckEndHalfH))
        ctx.stroke(botEdge, with: .color(luth.inlayStripe.opacity(0.75)), lineWidth: 1.8)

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
                ctx.fill(octagramPath(center: CGPoint(x: x, y: L.centerY - hh - 8), outerR: 4.0, innerR: 1.8), with: .color(luth.sadaf.opacity(0.85)))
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
            drawUnflippedText(ctx: &ctx, text: openLabel, font: .system(size: 10, weight: .bold, design: .monospaced), color: p.brass, at: labelPt)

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
                } else {
                    let r: CGFloat = 7.5
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(luth.ebonyDark.opacity(0.92)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(luth.sadaf.opacity(0.92)), style: q == 0 ? StrokeStyle(lineWidth: 1.6, dash: [3, 2]) : StrokeStyle(lineWidth: 1.6))
                }

                let lbl = formattedMarkerLabel(absQ: absQ, relQ: relQ, maqam: maqam)
                drawUnflippedText(ctx: &ctx, text: lbl, font: .system(size: state.neckLabelMode == .cents ? 6.5 : 7.6, weight: .bold, design: .monospaced), color: Color(hex: 0xFFFDF8), at: center)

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
        case .notes: return MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
        case .degrees:
            if let idx = maqam.degreeIndex(forRelativeQ: relQ) { return "\(idx + 1)" + (relQ % 2 != 0 ? "-" : "") }
            return "•"
        case .cents: return "\(relQ * 50)"
        case .intervals: return MicrotonalTheory.intervalShortLabel(forRelativeQ: relQ)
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
