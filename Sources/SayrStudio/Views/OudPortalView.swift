import SwiftUI

struct OudPortalView: View {
    @ObservedObject var state: StudioState

    private let maxQuarterSteps = 24 // 12 semitones = 24 quarter-tones along the neck

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let maqam = state.currentMaqam
        let tuning = state.currentOudTuning

        VStack(spacing: 10) {
            // Editorial Atelier Header
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("Maqam \(maqam.name)")
                            .font(.system(size: 19, weight: .semibold, design: .serif))
                            .tracking(arch.titleTracking)
                            .foregroundStyle(p.ink)
                        Text(maqam.arabicName)
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(p.brass)
                    }
                    Text("\(maqam.ajnas) · \(maqam.character)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    state.playSayrPreview()
                } label: {
                    Label("Ouvir Jins", systemImage: "waveform")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).fill(p.brass.opacity(0.16)))
                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).stroke(p.brass.opacity(0.55), lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.studyDrawerOpen = true
                } label: {
                    Label("Dossiês", systemImage: "book.closed")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).fill(p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 20 : arch.controlRadius).stroke(p.lineStrong, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Picker("Afinação", selection: $state.oudTuningId) {
                    ForEach(MicrotonalTheory.oudTunings) { t in
                        Text(t.name).tag(t.id)
                    }
                }
                .labelsHidden()
                .frame(width: 150)
                .onChange(of: state.oudTuningId) { _, _ in state.persistPrefs() }
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)

            // Floating Spotlight Stage (Zero heavy boxed border — Atelier Organic philosophy)
            GeometryReader { geo in
                ZStack {
                    // Radial Spotlight Halo
                    Ellipse()
                        .fill(
                            RadialGradient(
                                colors: [p.stageSpot, p.stageSpot.opacity(0.25), Color.clear],
                                center: .center,
                                startRadius: 20,
                                endRadius: max(geo.size.width, geo.size.height) * 0.56
                            )
                        )
                        .frame(width: geo.size.width * 0.95, height: geo.size.height * 0.92)
                        .allowsHitTesting(false)

                    TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                        let now = timeline.date.timeIntervalSinceReferenceDate
                        Canvas { ctx, size in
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
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onEnded { val in
                                    handleTap(at: val.location, in: geo.size, tuning: tuning)
                                }
                        )
                    }
                }
            }
            .padding(.horizontal, 12)

            // Marquetry Legend & Scale Degree Strip
            HStack(spacing: 14) {
                legendBadge(shape: .octagon, color: p.luthier.rootGem, label: "Qarar (Tônica)", palette: p)
                legendBadge(shape: .circle, color: p.luthier.ghammazGem, label: "Ghammaz (5ª)", palette: p)
                legendBadge(shape: .star, color: p.luthier.microGem, label: "Quarto de Tom (-50¢)", palette: p)
                legendBadge(shape: .ring, color: p.luthier.sadaf, label: "Graus do Maqam", palette: p)
                Spacer()
                Text("Clique no braço 24-TET ou nas cordas soltas · Física ativa a 60fps")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
        }
    }

    // MARK: - Geometry Helpers (Logarithmic 24-TET Luthier Scale)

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

        func xForQuarterStep(_ q: Int) -> CGFloat {
            if q <= 0 { return nutX }
            let ratio = 1.0 - pow(2.0, -Double(q) / 24.0)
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
        let h = max(260, size.height)
        let padX: CGFloat = 20
        let pegLeft = padX
        let nutX = padX + w * 0.135
        let bridgeX = w - padX - w * 0.085
        let stringScaleLen = bridgeX - nutX
        // Neck meets body around 14 quarter-tones (~33.5% of scale length, extending visual markers up to 24q)
        let neckEndX = nutX + stringScaleLen * 0.525
        let bodyRight = w - padX
        let centerY = h * 0.52
        let nutHalfH = min(h * 0.155, 58)
        let neckEndHalfH = min(h * 0.225, 86)
        let bodyHalfH = min(h * 0.455, 195)
        let rosetteX = neckEndX + (bridgeX - neckEndX) * 0.42
        let rosetteR = min(bodyHalfH * 0.34, 56)

        return OudLayout(
            pegLeft: pegLeft,
            nutX: nutX,
            neckEndX: neckEndX,
            bridgeX: bridgeX,
            bodyRight: bodyRight,
            centerY: centerY,
            nutHalfH: nutHalfH,
            neckEndHalfH: neckEndHalfH,
            bodyHalfH: bodyHalfH,
            rosetteCenter: CGPoint(x: rosetteX, y: centerY),
            rosetteR: rosetteR,
            stringScaleLen: stringScaleLen
        )
    }

    private func handleTap(at pt: CGPoint, in size: CGSize, tuning: InstrumentTuning) {
        let layout = computeLayout(size: size)
        let courses = tuning.openQuarterTones.count
        guard courses > 0 else { return }

        // Find nearest course
        let clampedX = max(layout.nutX, min(layout.bridgeX, pt.x))
        var bestCourse = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in 0..<courses {
            let sy = layout.stringY(courseIdx: c, totalCourses: courses, atX: clampedX)
            let d = abs(pt.y - sy)
            if d < bestDist {
                bestDist = d
                bestCourse = c
            }
        }
        guard bestDist < 42 else { return }

        // Find nearest 24-TET step (0 = open nut, 1...24 along neck)
        var bestQ = 0
        var bestXDist = abs(pt.x - (layout.nutX - 10))
        for q in 0...maxQuarterSteps {
            let qx = layout.xForQuarterStep(q)
            let d = abs(pt.x - qx)
            if d < bestXDist {
                bestXDist = d
                bestQ = q
            }
        }

        let pitchQ = tuning.openQuarterTones[bestCourse] + bestQ
        state.triggerOudPluck(courseIndex: bestCourse, stepQ: bestQ, quarterTone: pitchQ)
    }

    // MARK: - Full Alta Luthieria Digital Canvas Renderer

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

        // 1. Pear-Shaped Soundboard (Qas'a) with wood grain & purfling
        drawSoundboard(ctx: &ctx, L: L, luth: luth, palette: p)

        // 2. Animated Shamsiyya Rosettes (Main + 2 Satellites)
        let rotAngle = hasLiveResonance ? (now * 0.14).truncatingRemainder(dividingBy: .pi * 2) : 0.0
        let breathe = hasLiveResonance ? CGFloat(1.0 + 0.022 * sin(now * 2.6)) : 1.0
        drawShamsiyyaRosette(ctx: &ctx, center: L.rosetteCenter, radius: L.rosetteR * breathe, rotation: rotAngle, luth: luth)

        let satR = L.rosetteR * 0.36
        let satX = L.neckEndX + (L.rosetteCenter.x - L.neckEndX) * 0.56
        drawShamsiyyaRosette(ctx: &ctx, center: CGPoint(x: satX, y: L.centerY - L.bodyHalfH * 0.44), radius: satR, rotation: -rotAngle * 1.4, luth: luth)
        drawShamsiyyaRosette(ctx: &ctx, center: CGPoint(x: satX, y: L.centerY + L.bodyHalfH * 0.44), radius: satR, rotation: -rotAngle * 1.4, luth: luth)

        // 3. Raqma (Pickguard) & Faras (Carved Bridge)
        drawRaqmaAndBridge(ctx: &ctx, L: L, luth: luth)

        // 4. Carved Pegbox (Banjak) & Turned Pegs (Mafatih)
        drawPegboxAndPegs(ctx: &ctx, L: L, courses: courses, luth: luth)

        // 5. Tapered Ebony Neck (Zand) + Ivory Binding + Nut (Anf)
        drawEbonyNeck(ctx: &ctx, L: L, luth: luth)

        // 6. 24-TET Acoustic Guides & 8-Point Mother-of-Pearl Position Stars
        drawNeckGuidesAndStars(ctx: &ctx, L: L, luth: luth, palette: p)

        // 7. 60fps Vibrating Double-Course Strings
        drawVibratingDoubleCourses(ctx: &ctx, L: L, now: now, tuning: tuning, luth: luth, palette: p)

        // 8. Mineral-Stone Marquetry Inlays + Pluck Ripples + Octave Resonance
        drawMarquetryInlays(ctx: &ctx, L: L, now: now, maqam: maqam, tuning: tuning, luth: luth, palette: p)
    }

    private func drawSoundboard(ctx: inout GraphicsContext, L: OudLayout, luth: LuthierColors, palette p: SayrPalette) {
        var bodyPath = Path()
        let leftX = L.neckEndX - 10
        let rightX = L.bodyRight
        let topY = L.centerY - L.bodyHalfH
        let botY = L.centerY + L.bodyHalfH

        bodyPath.move(to: CGPoint(x: leftX, y: L.centerY - L.neckEndHalfH))
        bodyPath.addCurve(
            to: CGPoint(x: rightX - (rightX - leftX) * 0.16, y: topY),
            control1: CGPoint(x: leftX + (rightX - leftX) * 0.22, y: L.centerY - L.bodyHalfH * 0.86),
            control2: CGPoint(x: leftX + (rightX - leftX) * 0.56, y: topY - 4)
        )
        bodyPath.addCurve(
            to: CGPoint(x: rightX, y: L.centerY),
            control1: CGPoint(x: rightX - 6, y: topY + L.bodyHalfH * 0.24),
            control2: CGPoint(x: rightX, y: L.centerY - L.bodyHalfH * 0.44)
        )
        bodyPath.addCurve(
            to: CGPoint(x: rightX - (rightX - leftX) * 0.16, y: botY),
            control1: CGPoint(x: rightX, y: L.centerY + L.bodyHalfH * 0.44),
            control2: CGPoint(x: rightX - 6, y: botY - L.bodyHalfH * 0.24)
        )
        bodyPath.addCurve(
            to: CGPoint(x: leftX, y: L.centerY + L.neckEndHalfH),
            control1: CGPoint(x: leftX + (rightX - leftX) * 0.56, y: botY + 4),
            control2: CGPoint(x: leftX + (rightX - leftX) * 0.22, y: L.centerY + L.bodyHalfH * 0.86)
        )
        bodyPath.closeSubpath()

        // Warm spruce/cedar radial shading
        ctx.fill(
            bodyPath,
            with: .radialGradient(
                Gradient(colors: [luth.soundboard, luth.soundboard.opacity(0.92), luth.soundboardEdge]),
                center: CGPoint(x: L.rosetteCenter.x - 18, y: L.centerY - L.bodyHalfH * 0.18),
                startRadius: 16,
                endRadius: L.bodyHalfH * 1.45
            )
        )

        // Subtle horizontal spruce wood grain lines clipped to body
        ctx.drawLayer { layer in
            layer.clip(to: bodyPath)
            let grainCount = 26
            for i in 0..<grainCount {
                let frac = CGFloat(i) / CGFloat(grainCount - 1)
                let gy = topY + frac * (L.bodyHalfH * 2)
                var line = Path()
                line.move(to: CGPoint(x: leftX, y: gy))
                line.addLine(to: CGPoint(x: rightX, y: gy))
                layer.stroke(line, with: .color(luth.soundboardEdge.opacity(i % 3 == 0 ? 0.18 : 0.08)), lineWidth: 0.9)
            }
        }

        // Outer ebony & ivory purfling marquetry border
        ctx.stroke(bodyPath, with: .color(luth.ebonyDark.opacity(0.9)), lineWidth: 4.0)
        ctx.stroke(bodyPath, with: .color(luth.inlayStripe.opacity(0.65)), lineWidth: 1.1)
    }

    private func drawShamsiyyaRosette(ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, rotation: Double, luth: LuthierColors) {
        let holeRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        // Acoustic dark cavity
        ctx.fill(
            Path(ellipseIn: holeRect),
            with: .radialGradient(
                Gradient(colors: [Color.black.opacity(0.94), luth.ebonyDark]),
                center: center,
                startRadius: 2,
                endRadius: radius
            )
        )

        // Outer mother-of-pearl & gold marquetry ring
        let outerRect = holeRect.insetBy(dx: -4.5, dy: -4.5)
        ctx.stroke(Path(ellipseIn: outerRect), with: .color(luth.ebonyDark), lineWidth: 5.0)
        ctx.stroke(Path(ellipseIn: outerRect.insetBy(dx: 1.2, dy: 1.2)), with: .color(luth.rosetteRing.opacity(0.92)), lineWidth: 1.5)
        ctx.stroke(Path(ellipseIn: holeRect), with: .color(luth.sadaf.opacity(0.65)), lineWidth: 1.0)

        // Geometric 12-petal Shamsiyya lattice
        let petals = 12
        var starPath = Path()
        for i in 0..<petals {
            let a1 = rotation + Double(i) * (2.0 * .pi / Double(petals))
            let a2 = rotation + Double(i + 5) * (2.0 * .pi / Double(petals))
            let p1 = CGPoint(x: center.x + CGFloat(cos(a1)) * radius * 0.88, y: center.y + CGFloat(sin(a1)) * radius * 0.88)
            let p2 = CGPoint(x: center.x + CGFloat(cos(a2)) * radius * 0.88, y: center.y + CGFloat(sin(a2)) * radius * 0.88)
            starPath.move(to: p1)
            starPath.addLine(to: p2)
        }
        ctx.stroke(starPath, with: .color(luth.rosetteRing.opacity(0.75)), lineWidth: 1.05)

        // Inner medallion ring
        let innerR = radius * 0.42
        let innerRect = CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)
        ctx.stroke(Path(ellipseIn: innerRect), with: .color(luth.sadaf.opacity(0.72)), lineWidth: 1.1)
    }

    private func drawRaqmaAndBridge(ctx: inout GraphicsContext, L: OudLayout, luth: LuthierColors) {
        // Raqma (pickguard) just to the right of main rosette
        let raqX = L.rosetteCenter.x + L.rosetteR + 10
        let raqW = max(24, (L.bridgeX - raqX) * 0.62)
        let raqH = L.neckEndHalfH * 1.48
        let raqRect = CGRect(x: raqX, y: L.centerY - raqH * 0.5, width: raqW, height: raqH)
        let raqPath = Path(roundedRect: raqRect, cornerRadius: 10)
        ctx.fill(raqPath, with: .color(luth.raqma.opacity(0.88)))
        ctx.stroke(raqPath, with: .color(luth.rosetteRing.opacity(0.45)), lineWidth: 1.0)

        // Faras (Floating Bridge)
        let bridgeW: CGFloat = 18
        let bridgeH = L.neckEndHalfH * 1.72
        let bridgeRect = CGRect(x: L.bridgeX - bridgeW * 0.5, y: L.centerY - bridgeH * 0.5, width: bridgeW, height: bridgeH)
        let bridgePath = Path(roundedRect: bridgeRect, cornerRadius: 5)
        ctx.fill(
            bridgePath,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyLight, luth.ebonyDark]),
                startPoint: CGPoint(x: bridgeRect.minX, y: bridgeRect.minY),
                endPoint: CGPoint(x: bridgeRect.maxX, y: bridgeRect.maxY)
            )
        )
        ctx.stroke(bridgePath, with: .color(luth.rosetteRing.opacity(0.65)), lineWidth: 1.0)

        // Ivory saddle strip
        let saddleRect = CGRect(x: L.bridgeX - 2.2, y: L.centerY - bridgeH * 0.44, width: 3.0, height: bridgeH * 0.88)
        ctx.fill(Path(roundedRect: saddleRect, cornerRadius: 1.5), with: .color(luth.inlayStripe.opacity(0.9)))
    }

    private func drawPegboxAndPegs(ctx: inout GraphicsContext, L: OudLayout, courses: Int, luth: LuthierColors) {
        let pegW = L.nutX - L.pegLeft
        let topNutY = L.centerY - L.nutHalfH
        let botNutY = L.centerY + L.nutHalfH

        var box = Path()
        box.move(to: CGPoint(x: L.nutX, y: topNutY))
        box.addLine(to: CGPoint(x: L.pegLeft + 10, y: L.centerY - L.nutHalfH * 0.68))
        box.addQuadCurve(to: CGPoint(x: L.pegLeft + 10, y: L.centerY + L.nutHalfH * 0.68), control: CGPoint(x: L.pegLeft - 4, y: L.centerY))
        box.addLine(to: CGPoint(x: L.nutX, y: botNutY))
        box.closeSubpath()

        ctx.fill(
            box,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyLight, luth.ebonyDark]),
                startPoint: CGPoint(x: L.pegLeft, y: topNutY),
                endPoint: CGPoint(x: L.pegLeft, y: botNutY)
            )
        )
        ctx.stroke(box, with: .color(luth.rosetteRing.opacity(0.55)), lineWidth: 1.2)

        // Turned wooden pegs along top and bottom of Banjak
        let pegsPerSide = max(5, courses)
        for i in 0..<pegsPerSide {
            let frac = CGFloat(i + 1) / CGFloat(pegsPerSide + 1)
            let px = L.pegLeft + 14 + frac * (pegW - 22)
            for side in [-1.0, 1.0] as [CGFloat] {
                let edgeY = L.centerY + side * (L.nutHalfH * (0.72 + frac * 0.24))
                let knobY = edgeY + side * 14
                var stem = Path()
                stem.move(to: CGPoint(x: px, y: edgeY))
                stem.addLine(to: CGPoint(x: px, y: knobY))
                ctx.stroke(stem, with: .color(luth.pegWoodDark), lineWidth: 3.4)

                // Brass/sadaf collar
                let collarRect = CGRect(x: px - 2.6, y: edgeY + side * 2.5 - 1.5, width: 5.2, height: 3.0)
                ctx.fill(Path(roundedRect: collarRect, cornerRadius: 1), with: .color(luth.pegCollar))

                // Peg head
                let headRect = CGRect(x: px - 5.2, y: knobY - 4.2, width: 10.4, height: 8.4)
                ctx.fill(
                    Path(ellipseIn: headRect),
                    with: .linearGradient(
                        Gradient(colors: [luth.pegWoodLight, luth.pegWoodDark]),
                        startPoint: CGPoint(x: headRect.minX, y: headRect.minY),
                        endPoint: CGPoint(x: headRect.maxX, y: headRect.maxY)
                    )
                )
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

        // Cylindrical 3D Ebony fingerboard sheen
        ctx.fill(
            neck,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyDark, luth.ebonyLight, luth.ebony, luth.ebonyDark]),
                startPoint: CGPoint(x: L.nutX, y: L.centerY - L.neckEndHalfH),
                endPoint: CGPoint(x: L.nutX, y: L.centerY + L.neckEndHalfH)
            )
        )

        // Ivory & brass binding along top and bottom edges of neck
        var topEdge = Path()
        topEdge.move(to: CGPoint(x: L.nutX, y: L.centerY - L.nutHalfH))
        topEdge.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY - L.neckEndHalfH))
        ctx.stroke(topEdge, with: .color(luth.inlayStripe.opacity(0.75)), lineWidth: 2.0)

        var botEdge = Path()
        botEdge.move(to: CGPoint(x: L.nutX, y: L.centerY + L.nutHalfH))
        botEdge.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY + L.neckEndHalfH))
        ctx.stroke(botEdge, with: .color(luth.inlayStripe.opacity(0.75)), lineWidth: 2.0)

        // Ivory Nut (Anf)
        let nutRect = CGRect(x: L.nutX - 4.5, y: L.centerY - L.nutHalfH - 1, width: 7.5, height: L.nutHalfH * 2 + 2)
        ctx.fill(
            Path(roundedRect: nutRect, cornerRadius: 2.5),
            with: .linearGradient(
                Gradient(colors: [luth.inlayStripe, luth.sadaf.opacity(0.85)]),
                startPoint: CGPoint(x: nutRect.minX, y: nutRect.minY),
                endPoint: CGPoint(x: nutRect.maxX, y: nutRect.maxY)
            )
        )
    }

    private func drawNeckGuidesAndStars(ctx: inout GraphicsContext, L: OudLayout, luth: LuthierColors, palette p: SayrPalette) {
        let starSemitones: Set<Int> = [4, 10, 14, 20, 24] // 2, 5, 7, 10, 12 semitones in quarter-tone steps

        for q in 1...maxQuarterSteps {
            let x = L.xForQuarterStep(q)
            let hh = L.halfHeightAt(x: x)
            let isSemitone = (q % 2 == 0)

            var line = Path()
            line.move(to: CGPoint(x: x, y: L.centerY - hh + 2))
            line.addLine(to: CGPoint(x: x, y: L.centerY + hh - 2))

            if isSemitone {
                ctx.stroke(
                    line,
                    with: .color(luth.rosetteRing.opacity(q == 24 ? 0.55 : 0.24)),
                    lineWidth: q == 24 ? 1.5 : 0.9
                )
            } else {
                ctx.stroke(
                    line,
                    with: .color(p.micro.opacity(0.18)),
                    style: StrokeStyle(lineWidth: 0.7, dash: [3, 4])
                )
            }

            // 8-point Mother-of-Pearl position stars on upper binding
            if starSemitones.contains(q) {
                let starCenter = CGPoint(x: x, y: L.centerY - hh - 9)
                let star = octagramPath(center: starCenter, outerR: 4.4, innerR: 2.0)
                ctx.fill(star, with: .color(luth.sadaf.opacity(0.92)))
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

            // Draw both strings of the double course
            for sub in [-0.5, 0.5] as [CGFloat] {
                let yNut = L.stringY(courseIdx: c, totalCourses: courses, atX: L.nutX) + sub * pairGap
                let yBridge = L.stringY(courseIdx: c, totalCourses: courses, atX: L.bridgeX) + sub * pairGap

                if let v = vib {
                    let dt = now - v.startedAt
                    let decay = exp(-dt * 2.35)
                    let xStart = L.xForQuarterStep(v.stepIndex)
                    let yStart = L.stringY(courseIdx: c, totalCourses: courses, atX: xStart) + sub * pairGap

                    // Static segment behind finger (nut -> fretted point)
                    if xStart > L.nutX + 1 {
                        var staticSeg = Path()
                        staticSeg.move(to: CGPoint(x: L.nutX, y: yNut))
                        staticSeg.addLine(to: CGPoint(x: xStart, y: yStart))
                        ctx.stroke(staticSeg, with: .color(baseColor.opacity(0.78)), lineWidth: thickness)
                    }

                    // Active 60fps transverse standing-wave segment (fretted point -> bridge)
                    let segments = 32
                    let visualFreq = 26.0 + Double(courses - c) * 5.0
                    let maxAmp: CGFloat = (isBass ? 6.5 : 4.6) * CGFloat(decay * v.amplitude)
                    let phase = sin(2.0 * .pi * visualFreq * dt + Double(sub) * 0.45)

                    var wavePath = Path()
                    for s in 0...segments {
                        let u = CGFloat(s) / CGFloat(segments)
                        let px = xStart + (L.bridgeX - xStart) * u
                        let baseY = yStart + (yBridge - yStart) * u
                        let env = sin(.pi * Double(u))
                        let dy = CGFloat(env * phase) * maxAmp
                        let pt = CGPoint(x: px, y: baseY + dy)
                        if s == 0 { wavePath.move(to: pt) } else { wavePath.addLine(to: pt) }
                    }

                    // Glowing acoustic energy halo
                    ctx.stroke(wavePath, with: .color(p.brass.opacity(0.45 * decay)), lineWidth: thickness + 4.2)
                    ctx.stroke(wavePath, with: .color(baseColor), lineWidth: thickness + 0.35)
                } else {
                    // Subtle drop shadow + clean resting string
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
        let ghammazRel = maqam.steps24.contains(14) ? 14 : (maqam.steps24.contains(10) ? 10 : -1)

        for c in 0..<courses {
            let openQ = tuning.openQuarterTones[c]
            let openLabel = MicrotonalTheory.noteLabel(forQuarterTone: openQ)

            // Course open-string label at the nut
            let labelPt = CGPoint(x: L.nutX - 18, y: L.stringY(courseIdx: c, totalCourses: courses, atX: L.nutX))
            ctx.draw(
                Text(openLabel)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(luth.sadaf),
                at: labelPt
            )

            for q in 0...maxQuarterSteps {
                let absQ = openQ + q
                let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                guard scaleSteps.contains(relQ) else { continue }

                let pcQ = ((absQ % 24) + 24) % 24
                let x = q == 0 ? (L.nutX - 1.5) : L.xForQuarterStep(q)
                let y = L.stringY(courseIdx: c, totalCourses: courses, atX: max(L.nutX, x))
                let center = CGPoint(x: x, y: y)

                let isRoot = (relQ == 0)
                let isGhammaz = (relQ == ghammazRel)
                let isMicro = (relQ % 2 != 0)
                let isSympathetic = (state.oudLastPluckedPitchClassQ == pcQ)

                // Check active pluck ripple on this exact node
                if let vib = state.oudVibrations.first(where: { $0.stringIndex == c && $0.stepIndex == q }) {
                    let dt = now - vib.startedAt
                    if dt < 0.85 {
                        let t = CGFloat(dt / 0.85)
                        let r1 = 10 + t * 28
                        let r2 = 8 + max(0, t - 0.16) * 24
                        let ringColor = isMicro ? p.micro : p.brass
                        ctx.stroke(
                            Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)),
                            with: .color(ringColor.opacity(Double(1.0 - t) * 0.78)),
                            lineWidth: 2.0
                        )
                        if t > 0.16 {
                            ctx.stroke(
                                Path(ellipseIn: CGRect(x: center.x - r2, y: center.y - r2, width: r2 * 2, height: r2 * 2)),
                                with: .color(luth.sadaf.opacity(Double(1.0 - t) * 0.55)),
                                lineWidth: 1.1
                            )
                        }
                    }
                }

                // Sympathetic Octave/Unison Resonance Halo
                if isSympathetic {
                    let haloR: CGFloat = 13.5
                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .color(p.brass.opacity(0.62)),
                        lineWidth: 1.5
                    )
                }

                // Draw Mineral-Stone Marquetry Jewel (Synced with neckRenderer.js)
                if isRoot {
                    // Qarar: Octagon cut stone + 4 cardinal pearl prongs + gold bezel
                    let r: CGFloat = 10.0
                    let socket = octagonPath(center: center, radius: r + 1.8)
                    ctx.fill(socket, with: .color(luth.ebonyDark))
                    let gem = octagonPath(center: center, radius: r)
                    ctx.fill(
                        gem,
                        with: .linearGradient(
                            Gradient(colors: [luth.rootGem, luth.rootGemDark]),
                            startPoint: CGPoint(x: center.x - r, y: center.y - r),
                            endPoint: CGPoint(x: center.x + r, y: center.y + r)
                        )
                    )
                    ctx.stroke(gem, with: .color(luth.rosetteRing), lineWidth: 1.4)
                    // 4 mother-of-pearl cardinal prongs
                    for angle in [0.0, .pi / 2, .pi, 3 * .pi / 2] {
                        let px = center.x + CGFloat(cos(angle)) * (r + 1.0)
                        let py = center.y + CGFloat(sin(angle)) * (r + 1.0)
                        ctx.fill(Path(ellipseIn: CGRect(x: px - 1.6, y: py - 1.6, width: 3.2, height: 3.2)), with: .color(luth.sadaf))
                    }
                } else if isMicro {
                    // Quarter-Tone: 8-point Rub el Hizb octagram star
                    let r: CGFloat = 10.6
                    let star = octagramPath(center: center, outerR: r, innerR: r * 0.66)
                    ctx.fill(
                        star,
                        with: .linearGradient(
                            Gradient(colors: [luth.microGem, luth.microGemDark]),
                            startPoint: CGPoint(x: center.x - r, y: center.y - r),
                            endPoint: CGPoint(x: center.x + r, y: center.y + r)
                        )
                    )
                    ctx.stroke(star, with: .color(luth.sadaf.opacity(0.88)), lineWidth: 1.1)
                } else if isGhammaz {
                    // Ghammaz: Engraved gold-bezel medallion
                    let r: CGFloat = 9.4
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(
                        Path(ellipseIn: rect),
                        with: .linearGradient(
                            Gradient(colors: [luth.ghammazGem, luth.ghammazGemDark]),
                            startPoint: CGPoint(x: rect.minX, y: rect.minY),
                            endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                        )
                    )
                    ctx.stroke(Path(ellipseIn: rect), with: .color(luth.rosetteRing), lineWidth: 1.5)
                    ctx.stroke(Path(ellipseIn: rect.insetBy(dx: 2.2, dy: 2.2)), with: .color(luth.sadaf.opacity(0.6)), lineWidth: 0.7)
                } else {
                    // Other Scale Degrees: Flush mother-of-pearl / ebony inlaid ring
                    let r: CGFloat = 7.6
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(luth.ebonyDark.opacity(0.92)))
                    ctx.stroke(
                        Path(ellipseIn: rect),
                        with: .color(luth.sadaf.opacity(0.92)),
                        style: q == 0 ? StrokeStyle(lineWidth: 1.6, dash: [3, 2]) : StrokeStyle(lineWidth: 1.6)
                    )
                    ctx.stroke(Path(ellipseIn: rect.insetBy(dx: 2.2, dy: 2.2)), with: .color(luth.rosetteRing.opacity(0.45)), lineWidth: 0.7)
                }

                // Crisp micro-label inside stone
                let noteTxt = MicrotonalTheory.noteLabel(forQuarterTone: absQ)
                    .replacingOccurrences(of: "2", with: "")
                    .replacingOccurrences(of: "3", with: "")
                    .replacingOccurrences(of: "4", with: "")
                    .replacingOccurrences(of: "5", with: "")
                ctx.draw(
                    Text(noteTxt)
                        .font(.system(size: isRoot || isMicro ? 8.2 : 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: 0xFFFDF8)),
                    at: center
                )
            }
        }
    }

    // MARK: - Geometric Paths (Octagon & Rub el Hizb Octagram)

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

    private enum LegendShape { case octagon, circle, star, ring }

    private func legendBadge(shape: LegendShape, color: Color, label: String, palette p: SayrPalette) -> some View {
        HStack(spacing: 5) {
            Group {
                switch shape {
                case .octagon:
                    RoundedRectangle(cornerRadius: 2.5).fill(color).frame(width: 9, height: 9).rotationEffect(.degrees(22.5))
                case .circle:
                    Circle().fill(color).frame(width: 9, height: 9)
                case .star:
                    Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(color)
                case .ring:
                    Circle().stroke(color, lineWidth: 1.8).frame(width: 9, height: 9)
                }
            }
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(p.muted)
        }
    }
}
