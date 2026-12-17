import SwiftUI

struct MusicalStaffView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let entity = state.activeEntity
        let baseQ = (entity.mode == .chord || entity.mode == .cadence ? 108 : 120) + state.rootQ
        let scaleNotes: [(offset: Int, absQ: Int)] = entity.orderedIntervalsQ.map { ($0, baseQ + $0) }

        VStack(alignment: .leading, spacing: 6) {
            // Compact single-row header (no overflow, contemporary Portuguese, 5-entity aware)
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Text("PAUTA 24-TET")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)
                    Text("· \(entity.shortName) · \(state.temperament.name)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }

                Spacer(minLength: 6)

                if entity.mode == .maqam {
                    HStack(spacing: 5) {
                        Text("MODULAR:")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.micro)
                        ForEach(modulationTargets(for: state.currentMaqam.id), id: \.id) { target in
                            Button("→ \(target.label)") {
                                state.modulateTo(target.id)
                            }
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 12 : arch.controlRadius).fill(p.micro.opacity(0.16)))
                            .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 12 : arch.controlRadius).stroke(p.micro.opacity(0.45), lineWidth: 1))
                            .foregroundStyle(p.ink)
                            .buttonStyle(.plain)
                        }
                    }
                } else if let bridgeId = entity.bridgeMaqamId, let bridgeLabel = entity.bridgeText {
                    Button {
                        state.entityMode = .maqam
                        state.modulateTo(bridgeId)
                    } label: {
                        Text("Ponte → \(bridgeLabel)")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 12 : arch.controlRadius).fill(p.accentBlue.opacity(0.16)))
                            .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 12 : arch.controlRadius).stroke(p.accentBlue.opacity(0.45), lineWidth: 1))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Compact Interactive 5-line Staff Canvas (self-contained, zero bleed)
            GeometryReader { geo in
                Canvas { ctx, size in
                    let padL: CGFloat = 54
                    let padR: CGFloat = 20
                    let lineSpacing: CGFloat = 8.4
                    let midLineY = size.height * 0.40 // B4 line
                    let topStaffY = midLineY - 2 * lineSpacing // F5
                    let botStaffY = midLineY + 2 * lineSpacing // E4

                    // Staff lines (E4, G4, B4, D5, F5)
                    for i in 0..<5 {
                        let y = topStaffY + CGFloat(i) * lineSpacing
                        var line = Path()
                        line.move(to: CGPoint(x: 14, y: y))
                        line.addLine(to: CGPoint(x: size.width - padR, y: y))
                        ctx.stroke(line, with: .color(p.ink.opacity(0.28)), lineWidth: 0.9)
                    }

                    // Start & end barlines
                    var startBar = Path()
                    startBar.move(to: CGPoint(x: 14, y: topStaffY))
                    startBar.addLine(to: CGPoint(x: 14, y: botStaffY))
                    ctx.stroke(startBar, with: .color(p.ink.opacity(0.52)), lineWidth: 1.5)

                    var endBar = Path()
                    endBar.move(to: CGPoint(x: size.width - padR, y: topStaffY))
                    endBar.addLine(to: CGPoint(x: size.width - padR, y: botStaffY))
                    ctx.stroke(endBar, with: .color(p.ink.opacity(0.72)), lineWidth: 2.2)

                    // Treble Clef Glyph
                    ctx.draw(
                        Text("𝄞")
                            .font(.system(size: 39))
                            .foregroundStyle(p.brass.opacity(0.90)),
                        at: CGPoint(x: 31, y: midLineY - 2)
                    )

                    let usableW = max(100, size.width - padL - padR - 16)
                    let stepX = usableW / CGFloat(max(1, scaleNotes.count - 1))

                    for (idx, item) in scaleNotes.enumerated() {
                        let nx = scaleNotes.count == 1 ? (padL + usableW * 0.5) : (padL + 12 + CGFloat(idx) * stepX)
                        let (diatonicStep, accidental) = staffPosition(forQuarterTone: item.absQ)
                        let stepsAboveE4 = CGFloat(diatonicStep - 28)
                        let ny = botStaffY - stepsAboveE4 * (lineSpacing * 0.5)

                        let relMod = ((item.offset % 24) + 24) % 24
                        let isRoot = (relMod == entity.activeRootOffsetQ || item.offset == 0 || item.offset == 24)
                        let isGhammaz = (relMod == entity.ghammazQ && !isRoot)
                        let isMicro = (item.offset % 2 != 0)
                        let isPlaying = (state.activeStaffPitchQ == item.absQ)

                        // Ledger lines below E4 or above F5
                        if diatonicStep <= 26 {
                            for lStep in stride(from: 26, through: diatonicStep, by: -2) {
                                let ly = botStaffY - CGFloat(lStep - 28) * (lineSpacing * 0.5)
                                var led = Path()
                                led.move(to: CGPoint(x: nx - 10, y: ly))
                                led.addLine(to: CGPoint(x: nx + 10, y: ly))
                                ctx.stroke(led, with: .color(p.ink.opacity(0.42)), lineWidth: 1.0)
                            }
                        } else if diatonicStep >= 38 {
                            for lStep in stride(from: 38, through: diatonicStep, by: 2) {
                                let ly = botStaffY - CGFloat(lStep - 28) * (lineSpacing * 0.5)
                                var led = Path()
                                led.move(to: CGPoint(x: nx - 10, y: ly))
                                led.addLine(to: CGPoint(x: nx + 10, y: ly))
                                ctx.stroke(led, with: .color(p.ink.opacity(0.42)), lineWidth: 1.0)
                            }
                        }

                        if isPlaying {
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: nx - 11, y: ny - 11, width: 22, height: 22)),
                                with: .color(p.brass.opacity(0.32))
                            )
                        }

                        if !accidental.isEmpty {
                            ctx.draw(
                                Text(accidental)
                                    .font(.system(size: accidental == "d" || accidental == "‡" ? 11 : 12, weight: .bold, design: .serif))
                                    .foregroundStyle(isMicro ? p.luthier.microGem : p.ink),
                                at: CGPoint(x: nx - 11.5, y: ny - 0.5)
                            )
                        }

                        let headColor: Color = isRoot ? p.luthier.rootGem : (isMicro ? p.luthier.microGem : (isGhammaz ? p.luthier.ghammazGem : p.ink))
                        let headRect = CGRect(x: nx - 5.4, y: ny - 3.8, width: 10.8, height: 7.6)
                        ctx.fill(Path(ellipseIn: headRect), with: .color(headColor))
                        if isPlaying {
                            ctx.stroke(Path(ellipseIn: headRect.insetBy(dx: -1.4, dy: -1.4)), with: .color(p.brass), lineWidth: 1.8)
                        }

                        let stemUp = diatonicStep < 32
                        var stem = Path()
                        if stemUp {
                            stem.move(to: CGPoint(x: nx + 4.9, y: ny))
                            stem.addLine(to: CGPoint(x: nx + 4.9, y: ny - 20))
                        } else {
                            stem.move(to: CGPoint(x: nx - 4.9, y: ny))
                            stem.addLine(to: CGPoint(x: nx - 4.9, y: ny + 20))
                        }
                        ctx.stroke(stem, with: .color(headColor.opacity(0.85)), lineWidth: 1.1)

                        let noteLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: item.absQ)
                        ctx.draw(
                            Text(noteLbl)
                                .font(.system(size: 9.5, weight: isRoot ? .bold : .semibold, design: .monospaced))
                                .foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)),
                            at: CGPoint(x: nx, y: botStaffY + 15)
                        )
                        ctx.draw(
                            Text("\(item.offset * 50)¢")
                                .font(.system(size: 8.0, design: .monospaced))
                                .foregroundStyle(p.muted),
                            at: CGPoint(x: nx, y: botStaffY + 25.5)
                        )
                    }
                }
                .clipped()
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { val in
                            let padL: CGFloat = 54
                            let padR: CGFloat = 20
                            let usableW = max(100, geo.size.width - padL - padR - 16)
                            let stepX = usableW / CGFloat(max(1, scaleNotes.count - 1))
                            let rawIdx = Int(round((val.location.x - (padL + 12)) / max(1, stepX)))
                            let idx = max(0, min(scaleNotes.count - 1, rawIdx))
                            let targetQ = scaleNotes[idx].absQ
                            state.activeStaffPitchQ = targetQ
                            state.playNote(quarterTone: targetQ, velocity: 0.88)
                            let pc = ((targetQ % 24) + 24) % 24
                            state.oudLastPluckedPitchClassQ = pc
                            state.fretLastPluckedPitchClass = (pc / 2) % 12
                        }
                )
            }
            .frame(height: 92)
            .background(RoundedRectangle(cornerRadius: max(6, arch.cardRadius * 0.7)).fill(p.elevated.opacity(0.82)))
            .overlay(RoundedRectangle(cornerRadius: max(6, arch.cardRadius * 0.7)).stroke(p.line, lineWidth: 1))
        }
        .clipped()
    }

    private func staffPosition(forQuarterTone q: Int) -> (diatonicStep: Int, accidental: String) {
        let octave = (q / 24) - 1
        let pc = ((q % 24) + 24) % 24
        let table: [(Int, String)] = [
            (0, ""),   // 0: C
            (0, "‡"),  // 1: C+
            (0, "♯"),  // 2: C#
            (1, "d"),  // 3: D-
            (1, ""),   // 4: D
            (1, "‡"),  // 5: D+
            (2, "♭"),  // 6: Eb
            (2, "d"),  // 7: E-
            (2, ""),   // 8: E
            (2, "‡"),  // 9: E+
            (3, ""),   // 10: F
            (3, "‡"),  // 11: F+
            (3, "♯"),  // 12: F#
            (4, "d"),  // 13: G-
            (4, ""),   // 14: G
            (4, "‡"),  // 15: G+
            (5, "♭"),  // 16: Ab
            (5, "d"),  // 17: A-
            (5, ""),   // 18: A
            (5, "‡"),  // 19: A+
            (6, "♭"),  // 20: Bb
            (6, "d"),  // 21: B-
            (6, ""),   // 22: B
            (6, "‡")   // 23: B+
        ]
        let (dIdx, acc) = table[pc]
        return (octave * 7 + dIdx, acc)
    }

    private func modulationTargets(for maqamId: String) -> [(id: String, label: String)] {
        switch maqamId {
        case "rast": return [("suznak", "Suznak"), ("nairuz", "Nairuz"), ("mahur", "Mahur")]
        case "bayati": return [("bayati_shuri", "Bayati Shuri"), ("hijaz", "Hijaz"), ("saba", "Saba")]
        case "hijaz": return [("hijaz_kar", "Hijaz Kar"), ("nahawand", "Nahawand"), ("rast", "Rast")]
        case "nahawand": return [("nikriz", "Nikriz"), ("nawa_athar", "Nawa Athar"), ("kurd", "Kurd")]
        default: return [("rast", "Rast"), ("bayati", "Bayati"), ("hijaz", "Hijaz")]
        }
    }
}
