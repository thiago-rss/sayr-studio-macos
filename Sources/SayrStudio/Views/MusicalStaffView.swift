import SwiftUI

private enum StaffClefMode: String, CaseIterable, Identifiable {
    case treble
    case bass

    var id: String { rawValue }
    var label: String { self == .treble ? "Sol (𝄞)" : "Fá (𝄢)" }
}

private final class StaffUIState: ObservableObject {
    @Published var clef: StaffClefMode = .treble
}

/// Pauta Musical Interativa 24-TET — Smoke & Mirrors (1:1 Web `staff-canvas` + `atelier-organic.css`)
/// Sem moldura interna opaca: folha única em vidro fumê translúcido (`cornerRadius: 22`)
/// com acidentes microtonais reais (Koron ♭½, Sori ♯½), claves de Sol/Fá e reprodução direta.
struct MusicalStaffView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = StaffUIState()

    private let trebleBottomStep = 30 // E4 = 4*7 + 2
    private let bassBottomStep = 18   // G2 = 2*7 + 4

    var body: some View {
        let p = state.palette
        let entity = state.activeEntity
        let notes = buildStaffNotes(entity: entity)
        let hairline = p.ink.opacity(p.isLight ? 0.11 : 0.13)
        let veilTop = p.isLight ? Color.white.opacity(0.60) : p.panel.opacity(0.46)
        let veilBot = p.isLight ? p.panel.opacity(0.48) : p.ground.opacity(0.36)

        VStack(spacing: 6) {
            // Cabeçalho minimalista integrado à folha de vidro fumê
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "music.quarternote.3")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.brass)
                    Text("Pauta Interativa 24-TET")
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(p.ink)
                    Text("· \(entity.title) (\(state.currentRoot.label))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                // Seletor de Clave em pílula translúcida
                HStack(spacing: 2) {
                    ForEach(StaffClefMode.allCases) { clef in
                        let active = ui.clef == clef
                        Button {
                            ui.clef = clef
                        } label: {
                            Text(clef.label)
                                .font(.system(size: 10, weight: active ? .semibold : .medium))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.20 : 0.24) : Color.clear))
                                .foregroundStyle(active ? p.brass : p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                .overlay(Capsule().stroke(hairline, lineWidth: 0.8))

                // Botão Ouvir Escala
                Button {
                    state.playSayrPreview()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text("Ouvir")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4.5)
                    .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.18 : 0.22)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.48), lineWidth: 0.8))
                    .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
            }

            // Canvas da Pauta aberto diretamente sobre o vidro fumê (zero caixa interna)
            GeometryReader { geo in
                let w = max(320, geo.size.width)
                let h = max(84, geo.size.height)

                Canvas { ctx, size in
                    drawStaff(ctx: &ctx, size: size, notes: notes, palette: p)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { val in
                            handleStaffTap(at: val.location, size: CGSize(width: w, height: h), notes: notes)
                        }
                )
            }
            .frame(height: 92)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(LinearGradient(colors: [veilTop, veilBot], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(hairline, lineWidth: 0.9)
        )
        .shadow(color: Color.black.opacity(p.isLight ? 0.06 : 0.24), radius: 14, y: 6)
    }

    private struct StaffNoteItem: Identifiable {
        let id: Int
        let absQ: Int
        let relQ: Int
        let diatonicStep: Int
        let accidental: String
        let label: String
        let degree: String
        let isRoot: Bool
        let isMicro: Bool
    }

    /// Converte um passo absoluto 24-TET (C4 = 120, 24 passos por oitava) em grau diatônico e acidente
    private func staffSpelling(forQuarterTone absQ: Int) -> (diatonicStep: Int, accidental: String) {
        let qFromC0 = absQ - 24 // C4 = 120 -> 96 -> oitava 4
        let oct = Int(floor(Double(qFromC0) / 24.0))
        let pc = ((qFromC0 % 24) + 24) % 24

        // Mapeamento 24-TET -> (grau diatônico 0..6, acidente)
        let map: [(Int, String)] = [
            (0, ""),    // 0  C
            (0, "♯½"),  // 1  C+
            (1, "♭"),   // 2  Db
            (1, "♭½"),  // 3  D-
            (1, ""),    // 4  D
            (1, "♯½"),  // 5  D+
            (2, "♭"),   // 6  Eb
            (2, "♭½"),  // 7  E-
            (2, ""),    // 8  E
            (2, "♯½"),  // 9  E+
            (3, ""),    // 10 F
            (3, "♯½"),  // 11 F+
            (3, "♯"),   // 12 F#
            (4, "♭½"),  // 13 G-
            (4, ""),    // 14 G
            (4, "♯½"),  // 15 G+
            (5, "♭"),   // 16 Ab
            (5, "♭½"),  // 17 A-
            (5, ""),    // 18 A
            (5, "♯½"),  // 19 A+
            (6, "♭"),   // 20 Bb
            (6, "♭½"),  // 21 B-
            (6, ""),    // 22 B
            (6, "♯½")   // 23 B+
        ]
        let entry = map[pc]
        return (oct * 7 + entry.0, entry.1)
    }

    private func buildStaffNotes(entity: ActiveEntitySnapshot) -> [StaffNoteItem] {
        let baseOctaveQ = ui.clef == .treble ? 120 : 96
        var seq = entity.steps24
        if entity.mode == .maqam || entity.mode == .scale {
            if !seq.contains(24) { seq.append(24) }
        }
        return seq.enumerated().map { idx, relQ in
            let absQ = baseOctaveQ + state.rootQ + relQ
            let spelling = staffSpelling(forQuarterTone: absQ)
            let isRoot = (relQ % 24 == entity.activeRootOffsetQ % 24)
            let isMicro = (relQ % 2 != 0)
            let deg = entity.degreeLabel(forRelativeQ: relQ % 24) ?? "\(idx + 1)"
            return StaffNoteItem(
                id: idx,
                absQ: absQ,
                relQ: relQ,
                diatonicStep: spelling.diatonicStep,
                accidental: spelling.accidental,
                label: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ),
                degree: relQ == 24 ? "8" : deg,
                isRoot: isRoot,
                isMicro: isMicro
            )
        }
    }

    private func drawStaff(ctx: inout GraphicsContext, size: CGSize, notes: [StaffNoteItem], palette p: SayrPalette) {
        let leftPad: CGFloat = 18
        let rightPad: CGFloat = 18
        let lineSpacing: CGFloat = 9.5
        let bottomLineY = size.height * 0.68
        let bottomStep = ui.clef == .treble ? trebleBottomStep : bassBottomStep

        // 5 linhas da pauta
        for i in 0..<5 {
            let y = bottomLineY - CGFloat(i) * lineSpacing
            var line = Path()
            line.move(to: CGPoint(x: leftPad, y: y))
            line.addLine(to: CGPoint(x: size.width - rightPad, y: y))
            ctx.stroke(line, with: .color(p.ink.opacity(p.isLight ? 0.30 : 0.34)), lineWidth: 0.95)
        }

        // Clave
        let clefSymbol = ui.clef == .treble ? "𝄞" : "𝄢"
        let clefY = ui.clef == .treble ? (bottomLineY - lineSpacing * 1.9) : (bottomLineY - lineSpacing * 2.5)
        ctx.draw(
            Text(clefSymbol)
                .font(.system(size: ui.clef == .treble ? 38 : 28, weight: .regular, design: .serif))
                .foregroundStyle(p.brass.opacity(0.92)),
            at: CGPoint(x: leftPad + 16, y: clefY)
        )

        guard !notes.isEmpty else { return }
        let startX = leftPad + 54
        let usableW = max(120, size.width - startX - rightPad - 12)
        let stepX = notes.count > 1 ? usableW / CGFloat(notes.count - 1) : 0

        for (idx, item) in notes.enumerated() {
            let x = notes.count > 1 ? (startX + CGFloat(idx) * stepX) : (startX + usableW * 0.5)
            let stepsAboveBottom = item.diatonicStep - bottomStep
            let y = bottomLineY - CGFloat(stepsAboveBottom) * (lineSpacing * 0.5)

            // Linhas suplementares inferiores
            if stepsAboveBottom < 0 {
                var s = -2
                while s >= stepsAboveBottom {
                    let ly = bottomLineY - CGFloat(s) * (lineSpacing * 0.5)
                    var ledger = Path()
                    ledger.move(to: CGPoint(x: x - 11, y: ly))
                    ledger.addLine(to: CGPoint(x: x + 11, y: ly))
                    ctx.stroke(ledger, with: .color(p.ink.opacity(0.48)), lineWidth: 1.0)
                    s -= 2
                }
            }
            // Linhas suplementares superiores
            if stepsAboveBottom > 8 {
                var s = 10
                while s <= stepsAboveBottom {
                    let ly = bottomLineY - CGFloat(s) * (lineSpacing * 0.5)
                    var ledger = Path()
                    ledger.move(to: CGPoint(x: x - 11, y: ly))
                    ledger.addLine(to: CGPoint(x: x + 11, y: ly))
                    ctx.stroke(ledger, with: .color(p.ink.opacity(0.48)), lineWidth: 1.0)
                    s += 2
                }
            }

            // Acidente (♯, ♭, ♭½, ♯½)
            if !item.accidental.isEmpty {
                ctx.draw(
                    Text(item.accidental)
                        .font(.system(size: item.isMicro ? 11.5 : 13, weight: .bold, design: .serif))
                        .foregroundStyle(item.isMicro ? p.micro : p.ink.opacity(0.90)),
                    at: CGPoint(x: x - 15, y: y)
                )
            }

            // Cabeça da nota inclinada
            let noteColor = item.isRoot ? p.luthier.rootGem : (item.isMicro ? p.luthier.microGem : p.ink)
            let headRect = CGRect(x: x - 6.2, y: y - 4.4, width: 12.4, height: 8.8)
            var head = Path(ellipseIn: headRect)
            let tr = CGAffineTransform(translationX: x, y: y)
                .rotated(by: -0.24)
                .translatedBy(x: -x, y: -y)
            head = head.applying(tr)
            ctx.fill(head, with: .color(noteColor))

            if item.isRoot {
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: x - 9, y: y - 7, width: 18, height: 14)),
                    with: .color(p.brass.opacity(0.82)),
                    lineWidth: 1.15
                )
            }

            // Haste
            let stemUp = stepsAboveBottom < 4
            var stem = Path()
            if stemUp {
                stem.move(to: CGPoint(x: x + 5.5, y: y))
                stem.addLine(to: CGPoint(x: x + 5.5, y: y - 24))
            } else {
                stem.move(to: CGPoint(x: x - 5.5, y: y))
                stem.addLine(to: CGPoint(x: x - 5.5, y: y + 24))
            }
            ctx.stroke(stem, with: .color(noteColor.opacity(0.84)), lineWidth: 1.15)

            // Rótulo da nota abaixo da pauta
            ctx.draw(
                Text(item.label)
                    .font(.system(size: 9.5, weight: item.isRoot ? .bold : .semibold, design: .monospaced))
                    .foregroundStyle(item.isRoot ? p.brass : (item.isMicro ? p.micro : p.muted)),
                at: CGPoint(x: x, y: size.height - 9)
            )
        }
    }

    private func handleStaffTap(at pt: CGPoint, size: CGSize, notes: [StaffNoteItem]) {
        guard !notes.isEmpty else { return }
        let startX: CGFloat = 72
        let usableW = max(120, size.width - startX - 30)
        let stepX = notes.count > 1 ? usableW / CGFloat(notes.count - 1) : 0

        var bestIdx = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for idx in notes.indices {
            let x = notes.count > 1 ? (startX + CGFloat(idx) * stepX) : (startX + usableW * 0.5)
            let d = abs(pt.x - x)
            if d < bestDist { bestDist = d; bestIdx = idx }
        }
        if bestDist < 42 {
            state.playNote(quarterTone: notes[bestIdx].absQ)
        }
    }
}
