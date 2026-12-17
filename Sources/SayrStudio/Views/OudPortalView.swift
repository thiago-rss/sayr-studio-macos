import SwiftUI

struct OudPortalView: View {
    @ObservedObject var state: StudioState

    private let positions = 18

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam
        let courses = state.currentOudTuning.courses

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL I · BRAÇO FRETLESS 24-TET · \(maqam.ajnas.uppercased())")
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
                let w = max(320, geo.size.width)
                let h = max(210, geo.size.height)
                let padL: CGFloat = 52
                let padR: CGFloat = 20
                let padV: CGFloat = 26
                let neckW = w - padL - padR
                let neckH = h - padV * 2
                let rowStep = neckH / CGFloat(max(1, courses.count - 1))
                let colStep = neckW / CGFloat(positions)

                Canvas { ctx, size in
                    let boardRect = CGRect(x: padL - 10, y: padV - 14, width: neckW + 20, height: neckH + 28)
                    let boardPath = Path(roundedRect: boardRect, cornerRadius: 14)
                    ctx.fill(boardPath, with: .linearGradient(
                        Gradient(colors: [p.panel.opacity(0.95), p.ground.opacity(0.95)]),
                        startPoint: CGPoint(x: 0, y: 0),
                        endPoint: CGPoint(x: size.width, y: size.height)
                    ))
                    ctx.stroke(boardPath, with: .color(p.brass.opacity(0.35)), lineWidth: 1)

                    for s in 0...positions {
                        let x = padL + CGFloat(s) * colStep
                        let isWhole = s % 2 == 0
                        var guide = Path()
                        guide.move(to: CGPoint(x: x, y: padV - 8))
                        guide.addLine(to: CGPoint(x: x, y: padV + neckH + 8))
                        ctx.stroke(
                            guide,
                            with: .color(isWhole ? p.brass.opacity(s == 0 ? 0.65 : 0.16) : p.micro.opacity(0.09)),
                            style: StrokeStyle(lineWidth: s == 0 ? 2.5 : 1, dash: isWhole ? [] : [3, 4])
                        )
                    }

                    for (cIdx, course) in courses.enumerated() {
                        let y = padV + CGFloat(cIdx) * rowStep
                        var line = Path()
                        line.move(to: CGPoint(x: padL - 4, y: y))
                        line.addLine(to: CGPoint(x: padL + neckW + 4, y: y))
                        ctx.stroke(line, with: .color(p.ink.opacity(0.38)), lineWidth: 1.0 + CGFloat(cIdx) * 0.35)

                        ctx.draw(
                            Text(course.name)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass),
                            at: CGPoint(x: 22, y: y)
                        )

                        for s in 0...positions {
                            let q = course.openQ + s
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            guard maqam.contains(quarterToneFromRoot: rel) else { continue }

                            let x = padL + CGFloat(s) * colStep
                            let isRoot = rel == 0
                            let isMicro = rel % 2 != 0
                            let isPlucked = state.oudLastPluckedCourse == cIdx && state.oudLastPluckedStep == s
                            let radius: CGFloat = isPlucked ? 13.5 : (isRoot ? 11.5 : (isMicro ? 10.0 : 8.8))

                            let orbRect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                            let orbPath = Path(ellipseIn: orbRect)
                            let fill: Color = isRoot ? p.brass : (isMicro ? p.micro : p.elevated)
                            ctx.fill(orbPath, with: .color(fill))
                            ctx.stroke(
                                orbPath,
                                with: .color(isPlucked ? Color.white : (isRoot ? p.ink : p.brass.opacity(0.75))),
                                lineWidth: isPlucked ? 2.2 : 1.2
                            )

                            let label = MicrotonalTheory.pitchClassLabel(forQuarterTone: q)
                            ctx.draw(
                                Text(label)
                                    .font(.system(size: isRoot ? 9.5 : 8.5, weight: .bold))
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
                            let cIdx = max(0, min(courses.count - 1, Int(round((loc.y - padV) / rowStep))))
                            let sIdx = max(0, min(positions, Int(round((loc.x - padL) / colStep))))
                            let q = courses[cIdx].openQ + sIdx
                            state.oudLastPluckedCourse = cIdx
                            state.oudLastPluckedStep = sIdx
                            state.playNote(quarterTone: q)
                        }
                )
            }
            .frame(minHeight: 220)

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
        .padding(18)
    }

    private func legendDot(color: Color, text: String, ink: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 9, height: 9)
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.7))
            Text(text).font(.system(size: 11)).foregroundStyle(ink)
        }
    }
}
