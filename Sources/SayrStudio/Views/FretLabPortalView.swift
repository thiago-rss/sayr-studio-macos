import SwiftUI

struct FretLabPortalView: View {
    @ObservedObject var state: StudioState

    private let fretCount = 15

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam
        let strings = MicrotonalTheory.guitarStrings

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL II · ESCALA TRASTEJADA & LUTHIERIA")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Text("Sayr FretLab · \(maqam.name) em \(state.currentRoot.label) (A4 = \(String(format: "%.1f", state.a4Hz)) Hz)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Text("6 Cordas · 15 Trastes")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(p.muted)
            }

            GeometryReader { geo in
                let w = max(320, geo.size.width)
                let h = max(210, geo.size.height)
                let padL: CGFloat = 50
                let padR: CGFloat = 18
                let padT: CGFloat = 24
                let padB: CGFloat = 32
                let boardW = w - padL - padR
                let boardH = h - padT - padB
                let fretW = boardW / CGFloat(fretCount + 1)
                let rowH = boardH / CGFloat(max(1, strings.count - 1))

                Canvas { ctx, _ in
                    let boardRect = CGRect(x: padL, y: padT - 10, width: boardW, height: boardH + 20)
                    let boardPath = Path(roundedRect: boardRect, cornerRadius: 12)
                    ctx.fill(boardPath, with: .color(p.panel.opacity(0.92)))
                    ctx.stroke(boardPath, with: .color(p.brass.opacity(0.32)), lineWidth: 1)

                    // Fret wires & inlay markers
                    let markers: Set<Int> = [3, 5, 7, 9, 12, 15]
                    for f in 0...fretCount {
                        let x = padL + CGFloat(f) * fretW
                        var wire = Path()
                        wire.move(to: CGPoint(x: x, y: padT - 10))
                        wire.addLine(to: CGPoint(x: x, y: padT + boardH + 10))
                        ctx.stroke(wire, with: .color(f == 1 ? p.brass.opacity(0.85) : p.ink.opacity(0.22)), lineWidth: f == 1 ? 3 : 1.2)

                        if markers.contains(f) {
                            let mx = padL + (CGFloat(f) + 0.5) * fretW
                            ctx.draw(
                                Text("\(f)")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.brass.opacity(0.8)),
                                at: CGPoint(x: mx, y: padT + boardH + 20)
                            )
                        }
                    }

                    // Strings + scale notes
                    for (sIdx, str) in strings.enumerated() {
                        let y = padT + CGFloat(sIdx) * rowH
                        var line = Path()
                        line.move(to: CGPoint(x: padL, y: y))
                        line.addLine(to: CGPoint(x: padL + boardW, y: y))
                        ctx.stroke(line, with: .color(p.ink.opacity(0.38)), lineWidth: 1.0 + CGFloat(sIdx) * 0.32)

                        ctx.draw(
                            Text(str.name)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass),
                            at: CGPoint(x: 22, y: y)
                        )

                        for f in 0...fretCount {
                            // Standard semitone frets = 2 quarter-tones each
                            let q = str.openQ + f * 2
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            // Highlight exact 12-TET degrees OR nearest quarter-tone proximity
                            let exact = maqam.contains(quarterToneFromRoot: rel)
                            let nearMicro = !exact && (maqam.contains(quarterToneFromRoot: rel - 1) || maqam.contains(quarterToneFromRoot: rel + 1))
                            guard exact || nearMicro else { continue }

                            let cx = padL + (CGFloat(f) + 0.5) * fretW
                            let isRoot = rel == 0
                            let isHit = state.fretLastPluckedString == sIdx && state.fretLastPluckedFret == f
                            let r: CGFloat = isHit ? 12.5 : (isRoot ? 11 : (nearMicro ? 8.5 : 9.5))
                            let orb = Path(ellipseIn: CGRect(x: cx - r, y: y - r, width: r * 2, height: r * 2))

                            if exact {
                                ctx.fill(orb, with: .color(isRoot ? p.brass : p.elevated))
                                ctx.stroke(orb, with: .color(isHit ? Color.white : p.brass.opacity(0.8)), lineWidth: isHit ? 2 : 1.2)
                            } else {
                                ctx.fill(orb, with: .color(p.micro.opacity(0.28)))
                                ctx.stroke(orb, with: .color(p.micro), style: StrokeStyle(lineWidth: 1.2, dash: [2, 2]))
                            }

                            let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: q)
                            ctx.draw(
                                Text(lbl)
                                    .font(.system(size: 8.5, weight: .bold))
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
                            let sIdx = max(0, min(strings.count - 1, Int(round((value.location.y - padT) / rowH))))
                            let fIdx = max(0, min(fretCount, Int(floor((value.location.x - padL) / fretW))))
                            let q = strings[sIdx].openQ + fIdx * 2
                            state.fretLastPluckedString = sIdx
                            state.fretLastPluckedFret = fIdx
                            state.playNote(quarterTone: q)
                        }
                )
            }
            .frame(minHeight: 220)

            HStack {
                Text("Círculos tracejados em violeta indicam proximidade de quarto de tom (bend microtonal de +50¢).")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
                Spacer()
            }
        }
        .padding(18)
    }
}
