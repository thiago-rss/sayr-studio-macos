import SwiftUI

struct FretLabPortalView: View {
    @ObservedObject var state: StudioState

    private let fretCount = 15

    /// Logarithmic guitar fret position (1 - 2^(-f/12))
    private func fretX(_ fret: Int, nutX: CGFloat, boardLen: CGFloat) -> CGFloat {
        let ratio = 1.0 - pow(2.0, -Double(fret) / 12.0)
        let maxRatio = 1.0 - pow(2.0, -Double(fretCount) / 12.0)
        return nutX + CGFloat(ratio / maxRatio) * boardLen
    }

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam
        let strings = state.currentGuitarTuning.courses

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL II · INSTRUMENTO TRASTEJADO COMPLETO & LUTHIERIA")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(p.brass)
                    Text("Sayr FretLab · \(maqam.name) em \(state.currentRoot.label) (A4 = \(String(format: "%.1f", state.a4Hz)) Hz)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Picker("Afinação", selection: $state.guitarTuningId) {
                    ForEach(MicrotonalTheory.guitarTunings) { tun in
                        Text(tun.name).tag(tun.id)
                    }
                }
                .labelsHidden()
                .frame(width: 160)
                .onChange(of: state.guitarTuningId) { _, _ in state.persistPrefs() }
            }

            GeometryReader { geo in
                let w = max(420, geo.size.width)
                let h = max(240, geo.size.height)
                let cy = h * 0.50

                // Complete Guitar geometry: Sculpted Headstock -> Nut -> Tapered Fretboard -> Cutaway Body -> Pickups & Bridge
                let headL = w * 0.025
                let nutX = w * 0.14
                let neckEndX = w * 0.72
                let boardLen = neckEndX - nutX
                let bodyEndX = w * 0.975
                let bridgeX = w * 0.895

                let nutHalfH = min(h * 0.16, 42)
                let endHalfH = min(h * 0.21, 56)
                let bodyHalfH = min(h * 0.44, 155)

                Canvas { ctx, _ in
                    // 1. Sculpted Cutaway Electric/Atelier Guitar Body
                    var body = Path()
                    let bodyJoinX = neckEndX - 24
                    body.move(to: CGPoint(x: bodyJoinX, y: cy - endHalfH))
                    // Upper horn
                    body.addCurve(
                        to: CGPoint(x: bodyJoinX + 36, y: cy - bodyHalfH * 0.86),
                        control1: CGPoint(x: bodyJoinX - 10, y: cy - bodyHalfH * 0.55),
                        control2: CGPoint(x: bodyJoinX + 6, y: cy - bodyHalfH * 0.95)
                    )
                    // Upper bout -> waist -> lower bout
                    body.addCurve(
                        to: CGPoint(x: bodyEndX, y: cy),
                        control1: CGPoint(x: w * 0.86, y: cy - bodyHalfH * 1.06),
                        control2: CGPoint(x: bodyEndX, y: cy - bodyHalfH * 0.78)
                    )
                    body.addCurve(
                        to: CGPoint(x: bodyJoinX + 26, y: cy + bodyHalfH * 0.78),
                        control1: CGPoint(x: bodyEndX, y: cy + bodyHalfH * 0.78),
                        control2: CGPoint(x: w * 0.85, y: cy + bodyHalfH * 1.05)
                    )
                    // Lower cutaway horn
                    body.addCurve(
                        to: CGPoint(x: bodyJoinX, y: cy + endHalfH),
                        control1: CGPoint(x: bodyJoinX + 4, y: cy + bodyHalfH * 0.65),
                        control2: CGPoint(x: bodyJoinX - 6, y: cy + endHalfH * 1.15)
                    )
                    body.closeSubpath()

                    let burstCenter = Color(red: 0.46, green: 0.23, blue: 0.14)
                    let burstEdge = Color(red: 0.13, green: 0.06, blue: 0.05)
                    ctx.fill(body, with: .radialGradient(
                        Gradient(colors: [burstCenter, burstEdge]),
                        center: CGPoint(x: w * 0.83, y: cy),
                        startRadius: 15,
                        endRadius: bodyHalfH * 1.15
                    ))
                    ctx.stroke(body, with: .color(p.brass.opacity(0.65)), lineWidth: 1.6)

                    // 2. Dual Humbucker Pickups + Brass Pole Pieces
                    let neckPickupX = neckEndX + (bridgeX - neckEndX) * 0.28
                    let bridgePickupX = neckEndX + (bridgeX - neckEndX) * 0.68
                    for px in [neckPickupX, bridgePickupX] {
                        let pRect = CGRect(x: px - 13, y: cy - endHalfH - 6, width: 26, height: (endHalfH + 6) * 2)
                        let pPath = Path(roundedRect: pRect, cornerRadius: 5)
                        ctx.fill(pPath, with: .color(Color(red: 0.09, green: 0.08, blue: 0.08)))
                        ctx.stroke(pPath, with: .color(p.brass.opacity(0.65)), lineWidth: 1.2)
                        for sIdx in 0..<6 {
                            let norm = CGFloat(sIdx) / 5.0
                            let py = (cy - endHalfH + 4) + norm * ((endHalfH - 4) * 2)
                            let poleL = Path(ellipseIn: CGRect(x: px - 7, y: py - 2.3, width: 4.6, height: 4.6))
                            let poleR = Path(ellipseIn: CGRect(x: px + 2.4, y: py - 2.3, width: 4.6, height: 4.6))
                            ctx.fill(poleL, with: .color(p.brass.opacity(0.85)))
                            ctx.fill(poleR, with: .color(p.brass.opacity(0.85)))
                        }
                    }

                    // 3. Sculpted Hardtail Bridge + Volume/Tone Brass Knobs
                    let brRect = CGRect(x: bridgeX - 9, y: cy - endHalfH - 8, width: 22, height: (endHalfH + 8) * 2)
                    let brPath = Path(roundedRect: brRect, cornerRadius: 4)
                    ctx.fill(brPath, with: .color(Color(red: 0.20, green: 0.17, blue: 0.14)))
                    ctx.stroke(brPath, with: .color(p.brass.opacity(0.85)), lineWidth: 1.3)

                    for (kIdx, kx) in [bridgePickupX + 8, bridgeX - 2].enumerated() {
                        let ky = cy + endHalfH + 26 + CGFloat(kIdx) * 14
                        let knob = Path(ellipseIn: CGRect(x: kx - 9, y: ky - 9, width: 18, height: 18))
                        ctx.fill(knob, with: .color(Color(red: 0.16, green: 0.13, blue: 0.10)))
                        ctx.stroke(knob, with: .color(p.brass.opacity(0.85)), lineWidth: 1.5)
                    }

                    // 4. Sculpted 3+3 Luthier Headstock & Tuning Machines
                    var head = Path()
                    head.move(to: CGPoint(x: nutX, y: cy - nutHalfH * 0.96))
                    head.addLine(to: CGPoint(x: headL + 10, y: cy - nutHalfH * 1.18))
                    head.addLine(to: CGPoint(x: headL, y: cy))
                    head.addLine(to: CGPoint(x: headL + 10, y: cy + nutHalfH * 1.18))
                    head.addLine(to: CGPoint(x: nutX, y: cy + nutHalfH * 0.96))
                    head.closeSubpath()
                    ctx.fill(head, with: .color(Color(red: 0.13, green: 0.09, blue: 0.07)))
                    ctx.stroke(head, with: .color(p.brass.opacity(0.65)), lineWidth: 1.3)

                    // 3 top + 3 bottom metallic tuning keys
                    for i in 0..<3 {
                        let frac = CGFloat(i + 1) / 4.0
                        let tx = headL + 12 + (nutX - headL - 18) * frac
                        let topKey = Path(roundedRect: CGRect(x: tx - 5, y: cy - nutHalfH * 1.36, width: 10, height: 8), cornerRadius: 3)
                        let botKey = Path(roundedRect: CGRect(x: tx - 5, y: cy + nutHalfH * 1.36 - 8, width: 10, height: 8), cornerRadius: 3)
                        ctx.fill(topKey, with: .color(p.brass.opacity(0.85)))
                        ctx.fill(botKey, with: .color(p.brass.opacity(0.85)))
                    }

                    // 5. Tapered Rosewood/Ebony Fretboard
                    var board = Path()
                    board.move(to: CGPoint(x: nutX, y: cy - nutHalfH))
                    board.addLine(to: CGPoint(x: neckEndX, y: cy - endHalfH))
                    board.addLine(to: CGPoint(x: neckEndX, y: cy + endHalfH))
                    board.addLine(to: CGPoint(x: nutX, y: cy + nutHalfH))
                    board.closeSubpath()
                    ctx.fill(board, with: .linearGradient(
                        Gradient(colors: [Color(red: 0.17, green: 0.11, blue: 0.08), Color(red: 0.10, green: 0.07, blue: 0.05)]),
                        startPoint: CGPoint(x: nutX, y: cy - endHalfH),
                        endPoint: CGPoint(x: nutX, y: cy + endHalfH)
                    ))
                    ctx.stroke(board, with: .color(p.brass.opacity(0.55)), lineWidth: 1.3)

                    // Bone Nut
                    var nut = Path()
                    nut.move(to: CGPoint(x: nutX, y: cy - nutHalfH))
                    nut.addLine(to: CGPoint(x: nutX, y: cy + nutHalfH))
                    ctx.stroke(nut, with: .color(Color(red: 0.95, green: 0.92, blue: 0.85)), lineWidth: 3.5)

                    // 6. Logarithmic Nickel-Silver Frets + Mother-of-Pearl Inlays
                    let singleInlays: Set<Int> = [3, 5, 7, 9, 15]
                    for f in 1...fretCount {
                        let x = fretX(f, nutX: nutX, boardLen: boardLen)
                        let t = (x - nutX) / boardLen
                        let halfH = nutHalfH + (endHalfH - nutHalfH) * t

                        var wire = Path()
                        wire.move(to: CGPoint(x: x, y: cy - halfH))
                        wire.addLine(to: CGPoint(x: x, y: cy + halfH))
                        ctx.stroke(wire, with: .color(Color(red: 0.82, green: 0.83, blue: 0.86).opacity(0.65)), lineWidth: 1.7)

                        let prevX = fretX(f - 1, nutX: nutX, boardLen: boardLen)
                        let midX = (prevX + x) * 0.5
                        if singleInlays.contains(f) {
                            let dot = Path(ellipseIn: CGRect(x: midX - 4.5, y: cy - 4.5, width: 9, height: 9))
                            ctx.fill(dot, with: .color(p.ink.opacity(0.22)))
                        } else if f == 12 {
                            let d1 = Path(ellipseIn: CGRect(x: midX - 4, y: cy - halfH * 0.45 - 4, width: 8, height: 8))
                            let d2 = Path(ellipseIn: CGRect(x: midX - 4, y: cy + halfH * 0.45 - 4, width: 8, height: 8))
                            ctx.fill(d1, with: .color(p.ink.opacity(0.24)))
                            ctx.fill(d2, with: .color(p.ink.opacity(0.24)))
                        }
                        if singleInlays.contains(f) || f == 12 {
                            ctx.draw(
                                Text("\(f)")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.brass.opacity(0.85)),
                                at: CGPoint(x: midX, y: cy + halfH + 14)
                            )
                        }
                    }

                    // 7. Six Strings from Headstock -> Nut -> Bridge + Scale Notes
                    for (sIdx, str) in strings.enumerated() {
                        let norm = CGFloat(sIdx) / CGFloat(max(1, strings.count - 1))
                        let yNut = (cy - nutHalfH + 7) + norm * ((nutHalfH - 7) * 2)
                        let yEnd = (cy - endHalfH + 6) + norm * ((endHalfH - 6) * 2)
                        let yHead = (cy - nutHalfH * 0.72) + norm * (nutHalfH * 1.44)

                        var sPath = Path()
                        sPath.move(to: CGPoint(x: headL + 18, y: yHead))
                        sPath.addLine(to: CGPoint(x: nutX, y: yNut))
                        sPath.addLine(to: CGPoint(x: bridgeX, y: yEnd))
                        let isHitString = state.fretLastPluckedString == sIdx
                        ctx.stroke(
                            sPath,
                            with: .color(isHitString ? p.brass : Color(red: 0.88, green: 0.86, blue: 0.82).opacity(0.62)),
                            lineWidth: 0.9 + CGFloat(sIdx) * 0.28
                        )

                        ctx.draw(
                            Text(str.name)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass),
                            at: CGPoint(x: nutX - 18, y: yNut)
                        )

                        for f in 0...fretCount {
                            let q = str.openQ + f * 2
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            let exact = maqam.contains(quarterToneFromRoot: rel)
                            let nearMicro = !exact && (maqam.contains(quarterToneFromRoot: rel - 1) || maqam.contains(quarterToneFromRoot: rel + 1))
                            guard exact || nearMicro else { continue }

                            let cx: CGFloat = f == 0 ? nutX : (fretX(f - 1, nutX: nutX, boardLen: boardLen) + fretX(f, nutX: nutX, boardLen: boardLen)) * 0.5
                            let t = max(0, min(1, (cx - nutX) / boardLen))
                            let y = yNut + (yEnd - yNut) * t

                            let isRoot = rel == 0
                            let isHit = state.fretLastPluckedString == sIdx && state.fretLastPluckedFret == f
                            let r: CGFloat = isHit ? 11.5 : (isRoot ? 10.2 : (nearMicro ? 7.8 : 8.6))
                            let orb = Path(ellipseIn: CGRect(x: cx - r, y: y - r, width: r * 2, height: r * 2))

                            if exact {
                                ctx.fill(orb, with: .color(isRoot ? p.brass : p.elevated))
                                ctx.stroke(orb, with: .color(isHit ? Color.white : p.brass.opacity(0.8)), lineWidth: isHit ? 2.0 : 1.1)
                            } else {
                                ctx.fill(orb, with: .color(p.micro.opacity(0.28)))
                                ctx.stroke(orb, with: .color(p.micro), style: StrokeStyle(lineWidth: 1.1, dash: [2, 2]))
                            }

                            let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: q)
                            ctx.draw(
                                Text(lbl)
                                    .font(.system(size: 7.8, weight: .bold))
                                    .foregroundStyle(isRoot ? p.ground : p.ink),
                                at: CGPoint(x: cx, y: y)
                            )
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { value in
                            let loc = value.location
                            let t = max(0, min(1, (loc.x - nutX) / max(1, boardLen)))
                            let topY = (cy - nutHalfH + 7) + ((cy - endHalfH + 6) - (cy - nutHalfH + 7)) * t
                            let botY = (cy + nutHalfH - 7) + ((cy + endHalfH - 6) - (cy + nutHalfH - 7)) * t
                            let normY = (loc.y - topY) / max(1, botY - topY)
                            let sIdx = max(0, min(strings.count - 1, Int(round(normY * CGFloat(strings.count - 1)))))

                            var chosenFret = 0
                            if loc.x > nutX + 4 {
                                for f in 1...fretCount {
                                    let fx = fretX(f, nutX: nutX, boardLen: boardLen)
                                    if loc.x <= fx {
                                        chosenFret = f
                                        break
                                    }
                                    chosenFret = f
                                }
                            }
                            let q = strings[sIdx].openQ + chosenFret * 2
                            state.fretLastPluckedString = sIdx
                            state.fretLastPluckedFret = chosenFret
                            state.playNote(quarterTone: q)
                        }
                )
            }
            .frame(minHeight: 260)

            HStack {
                Text("Escala logarítmica real de 15 trastes · Círculos violetas tracejados indicam bend microtonal (+50¢).")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
                Spacer()
            }
        }
        .padding(16)
    }
}
