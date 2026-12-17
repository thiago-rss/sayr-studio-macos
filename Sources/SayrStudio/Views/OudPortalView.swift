import SwiftUI

struct OudPortalView: View {
    @ObservedObject var state: StudioState

    private let positions = 18 // 0 (open) .. 17 quarter-tones (~4.5 whole tones along fretless neck)

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL I · BRAÇO FRETLESS 24-TET")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Text("Oud Visualizer · Maqam \(maqam.name) (\(maqam.arabicName))")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Text(maqam.character)
                    .font(.system(size: 12))
                    .foregroundStyle(p.muted)
                    .lineLimit(1)
            }

            GeometryReader { geo in
                let w = max(320, geo.size.width)
                let h = max(210, geo.size.height)
                let padL: CGFloat = 52
                let padR: CGFloat = 20
                let padV: CGFloat = 26
                let neckW = w - padL - padR
                let neckH = h - padV * 2
                let courses = MicrotonalTheory.oudCourses
                let rowStep = neckH / CGFloat(max(1, courses.count - 1))
                let colStep = neckW / CGFloat(positions)

                ZStack {
                    // Fretless ebony fingerboard with subtle brass inlays
                    Canvas { ctx, size in
                        let boardRect = CGRect(x: padL - 10, y: padV - 14, width: neckW + 20, height: neckH + 28)
                        let boardPath = Path(roundedRect: boardRect, cornerRadius: 14)
                        ctx.fill(boardPath, with: .linearGradient(
                            Gradient(colors: [p.panel.opacity(0.95), p.ground.opacity(0.95)]),
                            startPoint: CGPoint(x: 0, y: 0),
                            endPoint: CGPoint(x: size.width, y: size.height)
                        ))
                        ctx.stroke(boardPath, with: .color(p.brass.opacity(0.35)), lineWidth: 1)

                        // Subtle quarter-tone reference guides (ghost frets for fretless orientation)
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

                        // 6 Courses (strings)
                        for (cIdx, course) in courses.enumerated() {
                            let y = padV + CGFloat(cIdx) * rowStep
                            var line = Path()
                            line.move(to: CGPoint(x: padL - 4, y: y))
                            line.addLine(to: CGPoint(x: padL + neckW + 4, y: y))
                            let thickness = 1.0 + CGFloat(cIdx) * 0.35
                            ctx.stroke(line, with: .color(p.ink.opacity(0.38)), lineWidth: thickness)

                            // Course open tuning label
                            ctx.draw(
                                Text(course.name)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.brass),
                                at: CGPoint(x: 22, y: y)
                            )

                            // Scale degree orbs along the course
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
            }
            .frame(minHeight: 220)

            HStack(spacing: 14) {
                legendDot(color: p.brass, text: "Tônica (\(state.currentRoot.label))", ink: p.muted)
                legendDot(color: p.micro, text: "Quarto de Tom (-50¢)", ink: p.muted)
                legendDot(color: p.elevated, text: "Grau do Maqam", ink: p.muted)
                Spacer()
                Text("Clique em qualquer posição do braço para tocar em 24-TET")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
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
