import SwiftUI

struct MusicalStaffView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let maqam = state.currentMaqam
        let baseQ = 120 + state.rootQ
        let scaleNotes: [(offset: Int, absQ: Int)] = (maqam.steps24 + [24]).map { ($0, baseQ + $0) }

        VStack(alignment: .leading, spacing: 10) {
            // Top bar: Jins structure + Intiqal (Modulation) quick buttons
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PENTAGRAMA 24-TET · \(maqam.ajnas.uppercased())")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                    Text("Clique em qualquer nota da pauta para ouvir e iluminar no braço · Temperamento: \(state.temperament.name)")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                HStack(spacing: 6) {
                    Text("INTIQAL:")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.micro)
                    ForEach(intiqalTargets(for: maqam.id), id: \.id) { target in
                        Button("→ \(target.label)") {
                            state.modulateTo(target.id)
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 14 : arch.controlRadius).fill(p.micro.opacity(0.16)))
                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 14 : arch.controlRadius).stroke(p.micro.opacity(0.48), lineWidth: 1))
                        .foregroundStyle(p.ink)
                        .buttonStyle(.plain)
                    }
                }
            }

            // Interactive 5-line Staff Canvas
            GeometryReader { geo in
                Canvas { ctx, size in
                    let padL: CGFloat = 60
                    let padR: CGFloat = 24
                    let lineSpacing: CGFloat = 11.5
                    let midLineY = size.height * 0.46 // B4 line
                    let topStaffY = midLineY - 2 * lineSpacing // F5
                    let botStaffY = midLineY + 2 * lineSpacing // E4

                    // Staff lines (E4, G4, B4, D5, F5)
                    for i in 0..<5 {
                        let y = topStaffY + CGFloat(i) * lineSpacing
                        var line = Path()
                        line.move(to: CGPoint(x: 16, y: y))
                        line.addLine(to: CGPoint(x: size.width - padR, y: y))
                        ctx.stroke(line, with: .color(p.ink.opacity(0.28)), lineWidth: 1.0)
                    }

                    // Double barlines at start & end
                    var startBar = Path()
                    startBar.move(to: CGPoint(x: 16, y: topStaffY))
                    startBar.addLine(to: CGPoint(x: 16, y: botStaffY))
                    ctx.stroke(startBar, with: .color(p.ink.opacity(0.55)), lineWidth: 1.8)

                    var endBar = Path()
                    endBar.move(to: CGPoint(x: size.width - padR, y: topStaffY))
                    endBar.addLine(to: CGPoint(x: size.width - padR, y: botStaffY))
                    ctx.stroke(endBar, with: .color(p.ink.opacity(0.75)), lineWidth: 2.6)

                    // Treble Clef Glyph
                    ctx.draw(
                        Text("𝄞")
                            .font(.system(size: 52))
                            .foregroundStyle(p.brass.opacity(0.90)),
                        at: CGPoint(x: 36, y: midLineY - 3)
                    )

                    let usableW = max(120, size.width - padL - padR - 20)
                    let stepX = usableW / CGFloat(max(1, scaleNotes.count - 1))

                    for (idx, item) in scaleNotes.enumerated() {
                        let nx = padL + 16 + CGFloat(idx) * stepX
                        let (diatonicStep, accidental) = staffPosition(forQuarterTone: item.absQ)
                        // E4 is diatonic step 28 (C4 = 26, D4 = 27, E4 = 28)
                        let stepsAboveE4 = CGFloat(diatonicStep - 28)
                        let ny = botStaffY - stepsAboveE4 * (lineSpacing * 0.5)

                        let isRoot = (item.offset == 0 || item.offset == 24)
                        let isGhammaz = (item.offset == 14)
                        let isMicro = (item.offset % 2 != 0)
                        let isPlaying = (state.activeStaffPitchQ == item.absQ)

                        // Ledger lines below E4 (C4 = 26, A3 = 24) or above F5 (A5 = 38)
                        if diatonicStep <= 26 {
                            for lStep in stride(from: 26, through: diatonicStep, by: -2) {
                                let ly = botStaffY - CGFloat(lStep - 28) * (lineSpacing * 0.5)
                                var led = Path()
                                led.move(to: CGPoint(x: nx - 12, y: ly))
                                led.addLine(to: CGPoint(x: nx + 12, y: ly))
                                ctx.stroke(led, with: .color(p.ink.opacity(0.45)), lineWidth: 1.1)
                            }
                        } else if diatonicStep >= 38 {
                            for lStep in stride(from: 38, through: diatonicStep, by: 2) {
                                let ly = botStaffY - CGFloat(lStep - 28) * (lineSpacing * 0.5)
                                var led = Path()
                                led.move(to: CGPoint(x: nx - 12, y: ly))
                                led.addLine(to: CGPoint(x: nx + 12, y: ly))
                                ctx.stroke(led, with: .color(p.ink.opacity(0.45)), lineWidth: 1.1)
                            }
                        }

                        // Playing halo
                        if isPlaying {
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: nx - 14, y: ny - 14, width: 28, height: 28)),
                                with: .color(p.brass.opacity(0.32))
                            )
                        }

                        // Accidental glyph (Arabic half-flat 'd' / half-sharp '‡' / flat '♭' / sharp '♯')
                        if !accidental.isEmpty {
                            ctx.draw(
                                Text(accidental)
                                    .font(.system(size: accidental == "d" || accidental == "‡" ? 13 : 14, weight: .bold, design: .serif))
                                    .foregroundStyle(isMicro ? p.luthier.microGem : p.ink),
                                at: CGPoint(x: nx - 14, y: ny - 1)
                            )
                        }

                        // Notehead
                        let headColor: Color = isRoot ? p.luthier.rootGem : (isMicro ? p.luthier.microGem : (isGhammaz ? p.luthier.ghammazGem : p.ink))
                        let headRect = CGRect(x: nx - 6.8, y: ny - 4.8, width: 13.6, height: 9.6)
                        ctx.fill(Path(ellipseIn: headRect), with: .color(headColor))
                        if isPlaying {
                            ctx.stroke(Path(ellipseIn: headRect.insetBy(dx: -1.5, dy: -1.5)), with: .color(p.brass), lineWidth: 2.0)
                        }

                        // Note stem
                        let stemUp = diatonicStep < 32
                        var stem = Path()
                        if stemUp {
                            stem.move(to: CGPoint(x: nx + 6.2, y: ny))
                            stem.addLine(to: CGPoint(x: nx + 6.2, y: ny - 26))
                        } else {
                            stem.move(to: CGPoint(x: nx - 6.2, y: ny))
                            stem.addLine(to: CGPoint(x: nx - 6.2, y: ny + 26))
                        }
                        ctx.stroke(stem, with: .color(headColor.opacity(0.85)), lineWidth: 1.3)

                        // Note label & cents below staff
                        let noteLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: item.absQ)
                        ctx.draw(
                            Text(noteLbl)
                                .font(.system(size: 10, weight: isRoot ? .bold : .semibold, design: .monospaced))
                                .foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)),
                            at: CGPoint(x: nx, y: botStaffY + 22)
                        )
                        ctx.draw(
                            Text("\(item.offset * 50)¢")
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundStyle(p.muted),
                            at: CGPoint(x: nx, y: botStaffY + 34)
                        )
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { val in
                            let padL: CGFloat = 60
                            let padR: CGFloat = 24
                            let usableW = max(120, geo.size.width - padL - padR - 20)
                            let stepX = usableW / CGFloat(max(1, scaleNotes.count - 1))
                            let rawIdx = Int(round((val.location.x - (padL + 16)) / max(1, stepX)))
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
            .frame(height: 126)
            .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.elevated.opacity(0.82)))
            .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(p.line, lineWidth: 1))
        }
    }

    private func staffPosition(forQuarterTone q: Int) -> (diatonicStep: Int, accidental: String) {
        let octave = (q / 24) - 1
        let pc = ((q % 24) + 24) % 24
        // Map 24-TET pitch class to (diatonic index 0..6 for C..B, accidental string)
        let table: [(Int, String)] = [
            (0, ""),   // 0: C
            (0, "‡"),  // 1: C+
            (0, "♯"),  // 2: C#
            (1, "d"),  // 3: D- (half-flat)
            (1, ""),   // 4: D
            (1, "‡"),  // 5: D+
            (2, "♭"),  // 6: Eb
            (2, "d"),  // 7: E- (Sikah half-flat)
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
            (6, "d"),  // 21: B- (Awj half-flat)
            (6, ""),   // 22: B
            (6, "‡")   // 23: B+
        ]
        let (dIdx, acc) = table[pc]
        return (octave * 7 + dIdx, acc)
    }

    private func intiqalTargets(for maqamId: String) -> [(id: String, label: String)] {
        switch maqamId {
        case "rast": return [("suznak", "Suznak"), ("nairuz", "Nairuz"), ("mahur", "Mahur")]
        case "bayati": return [("bayati_shuri", "Bayati Shuri"), ("hijaz", "Hijaz"), ("saba", "Saba")]
        case "hijaz": return [("hijaz_kar", "Hijaz Kar"), ("nahawand", "Nahawand"), ("rast", "Rast")]
        case "nahawand": return [("nikriz", "Nikriz"), ("nawa_athar", "Nawa Athar"), ("kurd", "Kurd")]
        default: return [("rast", "Rast"), ("bayati", "Bayati"), ("hijaz", "Hijaz")]
        }
    }
}
