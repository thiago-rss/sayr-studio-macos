import SwiftUI

struct OudPortalView: View {
    @ObservedObject var state: StudioState

    private let maxQuarterTones = 20 // 0 (open) .. 20 quarter-tones along tapered fretless neck

    /// Realistic acoustic string length position (logarithmic 24-TET ratio)
    private func acousticX(step: Int, nutX: CGFloat, scaleLength: CGFloat) -> CGFloat {
        let ratio = 1.0 - pow(2.0, -Double(step) / 24.0)
        // Normalize so step 20 reaches the end of the fingerboard cleanly
        let maxRatio = 1.0 - pow(2.0, -Double(maxQuarterTones) / 24.0)
        return nutX + (CGFloat(ratio / maxRatio) * scaleLength)
    }

    private func nearestStep(forX x: CGFloat, nutX: CGFloat, scaleLength: CGFloat) -> Int {
        var best = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for s in 0...maxQuarterTones {
            let sx = acousticX(step: s, nutX: nutX, scaleLength: scaleLength)
            let d = abs(sx - x)
            if d < bestDist {
                bestDist = d
                best = s
            }
        }
        return best
    }

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam
        let courses = state.currentOudTuning.courses

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL I · INSTRUMENTO COMPLETO 24-TET · \(maqam.ajnas.uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(p.brass)
                    Text("Oud Visualizer · Maqam \(maqam.name) (\(maqam.arabicName))")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Picker("Afinação", selection: $state.oudTuningId) {
                    ForEach(MicrotonalTheory.oudTunings) { tun in
                        Text(tun.name).tag(tun.id)
                    }
                }
                .labelsHidden()
                .frame(width: 175)
                .onChange(of: state.oudTuningId) { _, _ in state.persistPrefs() }
            }

            GeometryReader { geo in
                let w = max(420, geo.size.width)
                let h = max(250, geo.size.height)
                let cy = h * 0.50

                // Proportions of the complete horizontal Oud (Pegbox -> Nut -> Tapered Neck -> Pear Body -> Bridge)
                let pegboxL = w * 0.03
                let nutX = w * 0.145
                let neckEndX = w * 0.60
                let scaleLen = neckEndX - nutX
                let bodyCenterX = w * 0.77
                let bodyRx = w * 0.215
                let bodyRy = min(h * 0.45, bodyRx * 0.84)
                let bridgeX = bodyCenterX + bodyRx * 0.44

                let nutHalfH = min(bodyRy * 0.27, 46)
                let bodyJoinHalfH = min(bodyRy * 0.37, 66)
                let bridgeHalfH = min(bodyRy * 0.39, 70)

                Canvas { ctx, size in
                    // 1. Ambient Luthier Halo behind the instrument
                    let haloRect = CGRect(x: bodyCenterX - bodyRx * 1.15, y: cy - bodyRy * 1.1, width: bodyRx * 2.3, height: bodyRy * 2.2)
                    ctx.fill(
                        Path(ellipseIn: haloRect),
                        with: .radialGradient(
                            Gradient(colors: [p.brass.opacity(0.14), Color.clear]),
                            center: CGPoint(x: bodyCenterX, y: cy),
                            startRadius: 10,
                            endRadius: bodyRx * 1.15
                        )
                    )

                    // 2. Full Pear-Shaped Spruce Soundboard (Wajh / Bowl)
                    var bodyPath = Path()
                    let joinX = neckEndX - 18
                    bodyPath.move(to: CGPoint(x: joinX, y: cy - bodyJoinHalfH * 0.92))
                    bodyPath.addCurve(
                        to: CGPoint(x: bodyCenterX + bodyRx, y: cy),
                        control1: CGPoint(x: bodyCenterX - bodyRx * 0.25, y: cy - bodyRy * 1.12),
                        control2: CGPoint(x: bodyCenterX + bodyRx * 0.98, y: cy - bodyRy * 0.96)
                    )
                    bodyPath.addCurve(
                        to: CGPoint(x: joinX, y: cy + bodyJoinHalfH * 0.92),
                        control1: CGPoint(x: bodyCenterX + bodyRx * 0.98, y: cy + bodyRy * 0.96),
                        control2: CGPoint(x: bodyCenterX - bodyRx * 0.25, y: cy + bodyRy * 1.12)
                    )
                    bodyPath.closeSubpath()

                    let spruceLight = Color(red: 0.78, green: 0.62, blue: 0.41)
                    let spruceMid = Color(red: 0.56, green: 0.39, blue: 0.22)
                    let spruceDark = Color(red: 0.28, green: 0.17, blue: 0.09)
                    ctx.fill(bodyPath, with: .radialGradient(
                        Gradient(colors: [spruceLight.opacity(0.92), spruceMid.opacity(0.95), spruceDark.opacity(0.98)]),
                        center: CGPoint(x: bodyCenterX - bodyRx * 0.12, y: cy - bodyRy * 0.18),
                        startRadius: 12,
                        endRadius: bodyRx * 1.15
                    ))
                    // Outer purfling binding in brass + ebony
                    ctx.stroke(bodyPath, with: .color(Color(red: 0.12, green: 0.08, blue: 0.05)), lineWidth: 5)
                    ctx.stroke(bodyPath, with: .color(p.brass.opacity(0.75)), lineWidth: 1.4)

                    // Subtle vertical spruce wood-grain lines clipped to body
                    ctx.drawLayer { layer in
                        layer.clip(to: bodyPath)
                        for i in -12...12 {
                            let gy = cy + CGFloat(i) * (bodyRy / 10.0)
                            var grain = Path()
                            grain.move(to: CGPoint(x: joinX, y: gy))
                            grain.addLine(to: CGPoint(x: bodyCenterX + bodyRx, y: gy))
                            layer.stroke(grain, with: .color(Color.black.opacity(0.06)), lineWidth: 0.8)
                        }
                    }

                    // 3. Pickguard (Raqma) in dark rosewood between rosette and bridge
                    let raqmaRect = CGRect(
                        x: bodyCenterX + bodyRx * 0.08,
                        y: cy - bodyRy * 0.42,
                        width: bodyRx * 0.26,
                        height: bodyRy * 0.84
                    )
                    let raqmaPath = Path(roundedRect: raqmaRect, cornerRadius: 14)
                    ctx.fill(raqmaPath, with: .color(Color(red: 0.16, green: 0.09, blue: 0.06).opacity(0.82)))
                    ctx.stroke(raqmaPath, with: .color(p.brass.opacity(0.45)), lineWidth: 1)

                    // 4. Three Ornate Geometric Rosettes (Shamsiyat)
                    let mainRosetteCenter = CGPoint(x: bodyCenterX - bodyRx * 0.14, y: cy)
                    let mainRosetteR = min(bodyRy * 0.34, 48)
                    drawShamsiyaRosette(ctx: &ctx, center: mainRosetteCenter, radius: mainRosetteR, brass: p.brass)

                    let smallR = mainRosetteR * 0.44
                    drawShamsiyaRosette(
                        ctx: &ctx,
                        center: CGPoint(x: bodyCenterX + bodyRx * 0.04, y: cy - bodyRy * 0.56),
                        radius: smallR,
                        brass: p.brass
                    )
                    drawShamsiyaRosette(
                        ctx: &ctx,
                        center: CGPoint(x: bodyCenterX + bodyRx * 0.04, y: cy + bodyRy * 0.56),
                        radius: smallR,
                        brass: p.brass
                    )

                    // 5. Sculpted Wooden Bridge (Faras) with decorative mustache wings
                    let bridgeW: CGFloat = 15
                    let bridgeRect = CGRect(x: bridgeX - bridgeW / 2, y: cy - bridgeHalfH - 8, width: bridgeW, height: (bridgeHalfH + 8) * 2)
                    let bridgePath = Path(roundedRect: bridgeRect, cornerRadius: 5)
                    ctx.fill(bridgePath, with: .color(Color(red: 0.14, green: 0.08, blue: 0.05)))
                    ctx.stroke(bridgePath, with: .color(p.brass.opacity(0.75)), lineWidth: 1.2)
                    // Bone saddle inlay
                    var saddle = Path()
                    saddle.move(to: CGPoint(x: bridgeX - 2.5, y: cy - bridgeHalfH - 2))
                    saddle.addLine(to: CGPoint(x: bridgeX - 2.5, y: cy + bridgeHalfH + 2))
                    ctx.stroke(saddle, with: .color(Color(red: 0.94, green: 0.90, blue: 0.80)), lineWidth: 2)

                    // 6. Angled Pegbox (Banjak) & 11 Carved Tuning Pegs (Mafatih)
                    var pegbox = Path()
                    pegbox.move(to: CGPoint(x: pegboxL, y: cy - nutHalfH * 0.52))
                    pegbox.addLine(to: CGPoint(x: nutX, y: cy - nutHalfH * 0.98))
                    pegbox.addLine(to: CGPoint(x: nutX, y: cy + nutHalfH * 0.98))
                    pegbox.addLine(to: CGPoint(x: pegboxL, y: cy + nutHalfH * 0.52))
                    pegbox.closeSubpath()
                    ctx.fill(pegbox, with: .linearGradient(
                        Gradient(colors: [Color(red: 0.22, green: 0.13, blue: 0.08), Color(red: 0.12, green: 0.07, blue: 0.04)]),
                        startPoint: CGPoint(x: pegboxL, y: cy - nutHalfH),
                        endPoint: CGPoint(x: nutX, y: cy + nutHalfH)
                    ))
                    ctx.stroke(pegbox, with: .color(p.brass.opacity(0.55)), lineWidth: 1.1)

                    // Draw 6 top & 5 bottom tuning pegs
                    for i in 0..<6 {
                        let frac = CGFloat(i + 1) / 7.0
                        let px = pegboxL + (nutX - pegboxL) * frac
                        let topEdge = cy - nutHalfH * (0.52 + 0.46 * frac)
                        let botEdge = cy + nutHalfH * (0.52 + 0.46 * frac)
                        drawPeg(ctx: &ctx, x: px, y: topEdge - 11, brass: p.brass)
                        if i < 5 {
                            drawPeg(ctx: &ctx, x: px, y: botEdge + 11, brass: p.brass)
                        }
                    }

                    // 7. Tapered Fretless Ebony Fingerboard (Zand)
                    var neckPath = Path()
                    neckPath.move(to: CGPoint(x: nutX, y: cy - nutHalfH))
                    neckPath.addLine(to: CGPoint(x: neckEndX, y: cy - bodyJoinHalfH))
                    neckPath.addLine(to: CGPoint(x: neckEndX, y: cy + bodyJoinHalfH))
                    neckPath.addLine(to: CGPoint(x: nutX, y: cy + nutHalfH))
                    neckPath.closeSubpath()

                    ctx.fill(neckPath, with: .linearGradient(
                        Gradient(colors: [Color(red: 0.14, green: 0.11, blue: 0.09), Color(red: 0.08, green: 0.06, blue: 0.05), Color(red: 0.13, green: 0.10, blue: 0.08)]),
                        startPoint: CGPoint(x: nutX, y: cy - bodyJoinHalfH),
                        endPoint: CGPoint(x: nutX, y: cy + bodyJoinHalfH)
                    ))
                    ctx.stroke(neckPath, with: .color(p.brass.opacity(0.65)), lineWidth: 1.4)

                    // Bone Nut (Anf)
                    var nutLine = Path()
                    nutLine.move(to: CGPoint(x: nutX, y: cy - nutHalfH))
                    nutLine.addLine(to: CGPoint(x: nutX, y: cy + nutHalfH))
                    ctx.stroke(nutLine, with: .color(Color(red: 0.95, green: 0.91, blue: 0.82)), lineWidth: 3.5)

                    // Subtle acoustic quarter-tone reference guides along the ebony neck
                    for s in 1...maxQuarterTones {
                        let x = acousticX(step: s, nutX: nutX, scaleLength: scaleLen)
                        let t = (x - nutX) / scaleLen
                        let halfH = nutHalfH + (bodyJoinHalfH - nutHalfH) * t
                        let isWhole = s % 2 == 0
                        var guide = Path()
                        guide.move(to: CGPoint(x: x, y: cy - halfH + 2))
                        guide.addLine(to: CGPoint(x: x, y: cy + halfH - 2))
                        ctx.stroke(
                            guide,
                            with: .color(isWhole ? p.brass.opacity(0.18) : p.micro.opacity(0.10)),
                            style: StrokeStyle(lineWidth: 0.9, dash: isWhole ? [] : [2, 3])
                        )
                    }

                    // 8. Six Double-Course Strings from Pegbox -> Nut -> Neck -> Bridge
                    let count = courses.count
                    for (cIdx, course) in courses.enumerated() {
                        let norm = CGFloat(cIdx) / CGFloat(max(1, count - 1)) // 0 = top (C4), 1 = bottom (C2)
                        let yNut = (cy - nutHalfH + 9) + norm * ((nutHalfH - 9) * 2)
                        let yBridge = (cy - bridgeHalfH + 6) + norm * ((bridgeHalfH - 6) * 2)
                        let yPeg = (cy - nutHalfH * 0.45) + norm * (nutHalfH * 0.90)

                        let isPluckedCourse = state.oudLastPluckedCourse == cIdx
                        let isBass = cIdx >= 4
                        let strColor = isPluckedCourse
                            ? p.brass
                            : (isBass ? Color(red: 0.82, green: 0.68, blue: 0.46).opacity(0.72) : Color(red: 0.92, green: 0.89, blue: 0.83).opacity(0.68))

                        // Double-course pair (courses 0..4 are paired, course 5 is single bass)
                        let offsets: [CGFloat] = cIdx == 5 ? [0] : [-1.4, 1.4]
                        for dy in offsets {
                            var sPath = Path()
                            sPath.move(to: CGPoint(x: pegboxL + 10, y: yPeg + dy * 0.5))
                            sPath.addLine(to: CGPoint(x: nutX, y: yNut + dy))
                            sPath.addLine(to: CGPoint(x: bridgeX, y: yBridge + dy))
                            ctx.stroke(sPath, with: .color(strColor), lineWidth: 0.85 + CGFloat(cIdx) * 0.16)
                        }

                        // Course tuning label to the left of the nut
                        ctx.draw(
                            Text(course.name)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass),
                            at: CGPoint(x: nutX - 18, y: yNut)
                        )

                        // 9. 3-Tier Maqam Note Orbs along the acoustic fingerboard
                        for s in 0...maxQuarterTones {
                            let q = course.openQ + s
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            guard maqam.contains(quarterToneFromRoot: rel) else { continue }

                            let x = acousticX(step: s, nutX: nutX, scaleLength: scaleLen)
                            let tFull = (x - nutX) / (bridgeX - nutX)
                            let y = yNut + (yBridge - yNut) * tFull

                            let isRoot = rel == 0
                            let isMicro = rel % 2 != 0
                            let isPlucked = state.oudLastPluckedCourse == cIdx && state.oudLastPluckedStep == s
                            let radius: CGFloat = isPlucked ? 12.5 : (isRoot ? 10.5 : (isMicro ? 9.2 : 8.0))

                            if isPlucked || isRoot {
                                let glowR = radius + 4.5
                                let glow = Path(ellipseIn: CGRect(x: x - glowR, y: y - glowR, width: glowR * 2, height: glowR * 2))
                                ctx.fill(glow, with: .color((isPlucked ? Color.white : p.brass).opacity(0.24)))
                            }

                            let orb = Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
                            let fill: Color = isRoot ? p.brass : (isMicro ? p.micro : p.elevated)
                            ctx.fill(orb, with: .color(fill))
                            ctx.stroke(orb, with: .color(isPlucked ? Color.white : (isRoot ? p.ink : p.brass.opacity(0.78))), lineWidth: isPlucked ? 2.0 : 1.1)

                            let label = MicrotonalTheory.pitchClassLabel(forQuarterTone: q)
                            ctx.draw(
                                Text(label)
                                    .font(.system(size: isRoot ? 9.0 : 7.8, weight: .bold))
                                    .foregroundStyle(isRoot || isMicro ? p.ground : p.ink),
                                at: CGPoint(x: x, y: y)
                            )
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { value in
                            let loc = value.location
                            let tFull = max(0, min(1, (loc.x - nutX) / max(1, bridgeX - nutX)))
                            let topY = (cy - nutHalfH + 9) + ((cy - bridgeHalfH + 6) - (cy - nutHalfH + 9)) * tFull
                            let botY = (cy + nutHalfH - 9) + ((cy + bridgeHalfH - 6) - (cy + nutHalfH - 9)) * tFull
                            let normY = (loc.y - topY) / max(1, botY - topY)
                            let cIdx = max(0, min(courses.count - 1, Int(round(normY * CGFloat(courses.count - 1)))))
                            let sIdx = loc.x <= nutX + 6 ? 0 : nearestStep(forX: loc.x, nutX: nutX, scaleLength: scaleLen)
                            let q = courses[cIdx].openQ + sIdx
                            state.oudLastPluckedCourse = cIdx
                            state.oudLastPluckedStep = sIdx
                            state.playNote(quarterTone: q)
                        }
                )
            }
            .frame(minHeight: 260)

            HStack(spacing: 14) {
                legendDot(color: p.brass, text: "Tônica (\(state.currentRoot.label))", ink: p.muted)
                legendDot(color: p.micro, text: "Quarto de Tom (-50¢)", ink: p.muted)
                legendDot(color: p.elevated, text: "Grau do Maqam", ink: p.muted)
                Spacer()
                Text(maqam.character)
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
                    .lineLimit(1)
            }
        }
        .padding(16)
    }

    private func drawPeg(ctx: inout GraphicsContext, x: CGFloat, y: CGFloat, brass: Color) {
        let knob = Path(ellipseIn: CGRect(x: x - 4.5, y: y - 4.5, width: 9, height: 9))
        ctx.fill(knob, with: .color(Color(red: 0.14, green: 0.09, blue: 0.06)))
        ctx.stroke(knob, with: .color(brass.opacity(0.65)), lineWidth: 1)
    }

    private func drawShamsiyaRosette(ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, brass: Color) {
        let hole = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.fill(hole, with: .radialGradient(
            Gradient(colors: [Color(red: 0.05, green: 0.03, blue: 0.02), Color(red: 0.14, green: 0.08, blue: 0.05)]),
            center: center,
            startRadius: 2,
            endRadius: radius
        ))
        ctx.stroke(hole, with: .color(brass.opacity(0.85)), lineWidth: 1.6)

        // Concentric filigree rings
        let r2 = radius * 0.78
        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r2, y: center.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(brass.opacity(0.55)), lineWidth: 0.9)

        // 12-point Islamic geometric star lattice
        let spokes = 12
        var star = Path()
        for i in 0..<spokes {
            let a1 = Double(i) * (2.0 * Double.pi / Double(spokes))
            let a2 = Double((i + 5) % spokes) * (2.0 * Double.pi / Double(spokes))
            star.move(to: CGPoint(x: center.x + cos(a1) * r2, y: center.y + sin(a1) * r2))
            star.addLine(to: CGPoint(x: center.x + cos(a2) * r2, y: center.y + sin(a2) * r2))
        }
        ctx.stroke(star, with: .color(brass.opacity(0.62)), lineWidth: 0.85)

        let coreR = radius * 0.22
        let core = Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2))
        ctx.fill(core, with: .color(brass.opacity(0.32)))
        ctx.stroke(core, with: .color(brass.opacity(0.85)), lineWidth: 0.9)
    }

    private func legendDot(color: Color, text: String, ink: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 9, height: 9)
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.7))
            Text(text).font(.system(size: 11)).foregroundStyle(ink)
        }
    }
}
