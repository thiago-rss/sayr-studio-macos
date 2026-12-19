import SwiftUI
import Foundation

// MARK: - Sayr Studio Minimalist System Iconography (32 Clean Thematic Glyphs)

/// 32 ícones temáticos minimalistas desenhados em grade óptica 24×24 (área ativa 20×20)
/// com traço uniforme estilo sistema macOS para leitura imediata em 13–18 pt.
public enum SayrIconKind: String, CaseIterable, Identifiable, Sendable {
    // 1. Portais da Suíte (7)
    case oud
    case fretlab
    case basslab
    case microlab
    case melograph
    case iqa
    case takht

    // 2. Cabeçalho & Luteria (9)
    case tuningPeg
    case maqamCrescent
    case fingerboardMirror
    case risha
    case luthierBench
    case inlayCrown
    case staffMicro
    case droneTanpura
    case handFingering

    // 3. Laboratórios & Pedagogia (10)
    case polarAstrolabe
    case harmonicSeries
    case tonnetzLattice
    case roughnessCurve
    case chordMatrix
    case modulationRadar
    case studyCompass
    case earTrainer
    case onsetPulse
    case setlistScroll

    // 4. Palco, Áudio & Acessibilidade (8)
    case splitMirror
    case mixerFaders
    case looperRings
    case sayrVault
    case colorblindPrism
    case leftHandFlip
    case zenAperture
    case settingsGear

    public var id: String { rawValue }

    public static func forPortal(_ portal: PortalKind) -> SayrIconKind {
        switch portal {
        case .oud: return .oud
        case .fretlab: return .fretlab
        case .basslab: return .basslab
        case .microlab: return .microlab
        case .melograph: return .melograph
        case .iqa: return .iqa
        case .takht: return .takht
        }
    }

    /// Mapeia SF Symbols legados para ícones temáticos minimalistas Sayr.
    public static func fromLegacySymbol(_ symbol: String) -> SayrIconKind? {
        switch symbol {
        case "tuningfork": return .tuningPeg
        case "music.note.list": return .maqamCrescent
        case "ruler": return .fingerboardMirror
        case "wrench.and.screwdriver": return .luthierBench
        case "music.quarternote.3": return .staffMicro
        case "hand.point.up.left": return .handFingering
        case "circle.dashed": return .polarAstrolabe
        case "chart.bar.xaxis": return .harmonicSeries
        case "triangle": return .tonnetzLattice
        case "waveform.path.ecg": return .roughnessCurve
        case "pianokeys": return .chordMatrix
        case "books.vertical", "graduationcap": return .studyCompass
        case "ear": return .earTrainer
        case "list.number": return .setlistScroll
        case "rectangle.split.2x1": return .splitMirror
        case "slider.vertical.3", "slider.horizontal.3": return .mixerFaders
        case "repeat.circle": return .looperRings
        case "archivebox", "tray.full": return .sayrVault
        case "eye", "accessibility": return .colorblindPrism
        case "arrow.left.and.right": return .leftHandFlip
        case "gearshape", "gearshape.fill": return .settingsGear
        case "metronome": return .iqa
        case "waveform": return .melograph
        case "sparkles": return .inlayCrown
        default: return nil
        }
    }
}

public struct SayrIcon: View {
    public let kind: SayrIconKind
    public var size: CGFloat = 15
    public var primary: Color
    public var accent: Color
    public var active: Bool = false

    public init(
        _ kind: SayrIconKind,
        size: CGFloat = 15,
        primary: Color,
        accent: Color,
        active: Bool = false
    ) {
        self.kind = kind
        self.size = size
        self.primary = primary
        self.accent = accent
        self.active = active
    }

    public init(
        _ kind: SayrIconKind,
        size: CGFloat = 15,
        palette p: SayrPalette,
        active: Bool = false
    ) {
        self.kind = kind
        self.size = size
        self.primary = active ? p.brass : p.ink.opacity(0.82)
        self.accent = active ? p.brass : p.ink.opacity(0.82)
        self.active = active
    }

    public var body: some View {
        Canvas { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height) / 24.0
            ctx.translateBy(x: (canvasSize.width - 24.0 * s) * 0.5, y: (canvasSize.height - 24.0 * s) * 0.5)
            ctx.scaleBy(x: s, y: s)

            // Traço uniforme estilo sistema: legível em 13–18 pt sem poluição visual
            let ink = primary
            let lw: CGFloat = active ? 1.85 : 1.65
            let stroke = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)

            switch kind {
            case .oud:
                // Oud: caixa em pera + anel da roseta + braço + mão inclinada + 2 cordas
                var body = Path()
                body.move(to: CGPoint(x: 12.0, y: 11.4))
                body.addCurve(to: CGPoint(x: 4.0, y: 16.8), control1: CGPoint(x: 7.8, y: 10.6), control2: CGPoint(x: 4.0, y: 13.4))
                body.addCurve(to: CGPoint(x: 11.6, y: 20.4), control1: CGPoint(x: 4.0, y: 20.0), control2: CGPoint(x: 8.2, y: 21.4))
                body.addCurve(to: CGPoint(x: 12.0, y: 11.4), control1: CGPoint(x: 14.6, y: 19.4), control2: CGPoint(x: 14.8, y: 14.0))
                ctx.stroke(body, with: .color(ink), style: stroke)

                let rosette = Path(ellipseIn: CGRect(x: 7.4, y: 14.2, width: 3.6, height: 3.6))
                ctx.stroke(rosette, with: .color(ink), style: StrokeStyle(lineWidth: lw * 0.85, lineCap: .round))

                var neck = Path()
                neck.move(to: CGPoint(x: 12.3, y: 11.1))
                neck.addLine(to: CGPoint(x: 17.8, y: 5.6))
                neck.addLine(to: CGPoint(x: 20.5, y: 7.2))
                ctx.stroke(neck, with: .color(ink), style: stroke)

                var strings = Path()
                strings.move(to: CGPoint(x: 10.8, y: 12.8))
                strings.addLine(to: CGPoint(x: 16.4, y: 7.2))
                ctx.stroke(strings, with: .color(ink.opacity(0.6)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))

            case .fretlab:
                // FretLab: braço com trastes, 3 cordas paralelas e 2 marcações de casa
                let neck = Path(roundedRect: CGRect(x: 3.0, y: 6.2, width: 18.0, height: 11.6), cornerRadius: 2.0)
                ctx.stroke(neck, with: .color(ink), style: stroke)

                var frets = Path()
                for x in [7.5, 12.0, 16.5] as [CGFloat] {
                    frets.move(to: CGPoint(x: x, y: 6.2))
                    frets.addLine(to: CGPoint(x: x, y: 17.8))
                }
                ctx.stroke(frets, with: .color(ink), style: StrokeStyle(lineWidth: lw * 0.82, lineCap: .round))

                var strings = Path()
                for y in [9.0, 12.0, 15.0] as [CGFloat] {
                    strings.move(to: CGPoint(x: 3.2, y: y))
                    strings.addLine(to: CGPoint(x: 20.8, y: y))
                }
                ctx.stroke(strings, with: .color(ink.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))

                ctx.fill(Path(ellipseIn: CGRect(x: 8.6, y: 10.9, width: 2.2, height: 2.2)), with: .color(ink))
                ctx.fill(Path(ellipseIn: CGRect(x: 17.6, y: 10.9, width: 2.2, height: 2.2)), with: .color(ink))

            case .microlab:
                // MicroLab: cluster de teclado com tecla elevada de quarto de tom (24-TET)
                let frame = Path(roundedRect: CGRect(x: 3.2, y: 5.5, width: 17.6, height: 13.0), cornerRadius: 2.2)
                ctx.stroke(frame, with: .color(ink), style: stroke)

                var dividers = Path()
                dividers.move(to: CGPoint(x: 9.0, y: 11.8)); dividers.addLine(to: CGPoint(x: 9.0, y: 18.5))
                dividers.move(to: CGPoint(x: 15.0, y: 11.8)); dividers.addLine(to: CGPoint(x: 15.0, y: 18.5))
                ctx.stroke(dividers, with: .color(ink), style: StrokeStyle(lineWidth: lw * 0.85, lineCap: .round))

                let black1 = Path(roundedRect: CGRect(x: 7.4, y: 5.5, width: 3.2, height: 6.4), cornerRadius: 0.8)
                let black2 = Path(roundedRect: CGRect(x: 13.4, y: 5.5, width: 3.2, height: 6.4), cornerRadius: 0.8)
                ctx.fill(black1, with: .color(ink))
                ctx.fill(black2, with: .color(ink))

                // Micro-marcação de quarto de tom no centro inferior
                ctx.fill(Path(ellipseIn: CGRect(x: 10.9, y: 14.0, width: 2.2, height: 2.2)), with: .color(ink))

            case .melograph:
                // Melograph: trilhos de corredor de afinação + contorno melódico contínuo + nó travado
                var rails = Path()
                rails.move(to: CGPoint(x: 3.2, y: 8.0)); rails.addLine(to: CGPoint(x: 20.8, y: 8.0))
                rails.move(to: CGPoint(x: 3.2, y: 16.0)); rails.addLine(to: CGPoint(x: 20.8, y: 16.0))
                ctx.stroke(rails, with: .color(ink.opacity(0.35)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round, dash: [2.0, 2.2]))

                var wave = Path()
                wave.move(to: CGPoint(x: 3.2, y: 15.2))
                wave.addCurve(to: CGPoint(x: 11.5, y: 8.0), control1: CGPoint(x: 6.5, y: 15.2), control2: CGPoint(x: 8.2, y: 8.0))
                wave.addCurve(to: CGPoint(x: 20.8, y: 12.2), control1: CGPoint(x: 15.0, y: 8.0), control2: CGPoint(x: 17.2, y: 14.6))
                ctx.stroke(wave, with: .color(ink), style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.0, y: 6.5, width: 3.0, height: 3.0)), with: .color(ink))

            case .basslab:
                // Sayr BassLab: clave de Fá minimalista com 2 pontos de foco grave
                var clef = Path()
                clef.move(to: CGPoint(x: 6.2, y: 9.2))
                clef.addCurve(to: CGPoint(x: 14.8, y: 8.6), control1: CGPoint(x: 6.2, y: 4.8), control2: CGPoint(x: 14.8, y: 4.4))
                clef.addCurve(to: CGPoint(x: 6.5, y: 19.2), control1: CGPoint(x: 14.8, y: 13.8), control2: CGPoint(x: 10.5, y: 17.5))
                ctx.stroke(clef, with: .color(ink), style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 5.0, y: 8.0, width: 2.8, height: 2.8)), with: .color(ink))
                ctx.fill(Path(ellipseIn: CGRect(x: 17.4, y: 6.8, width: 2.4, height: 2.4)), with: .color(ink))
                ctx.fill(Path(ellipseIn: CGRect(x: 17.4, y: 11.6, width: 2.4, height: 2.4)), with: .color(ink))

            case .iqa:
                // Iqa' Studio: roda rítmica circular com 4 nós cardinais (Dum maior às 12h) + ponteiro orbital
                let ring = Path(ellipseIn: CGRect(x: 4.2, y: 4.2, width: 15.6, height: 15.6))
                ctx.stroke(ring, with: .color(ink), style: stroke)
                var hand = Path()
                hand.move(to: CGPoint(x: 12.0, y: 12.0))
                hand.addLine(to: CGPoint(x: 16.2, y: 8.6))
                ctx.stroke(hand, with: .color(ink), style: stroke)
                // Dum (12h) + Tak/Ka cardinais (3h, 6h, 9h)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.3, y: 2.5, width: 3.4, height: 3.4)), with: .color(ink))
                ctx.fill(Path(ellipseIn: CGRect(x: 18.8, y: 11.0, width: 2.0, height: 2.0)), with: .color(ink))
                ctx.fill(Path(ellipseIn: CGRect(x: 11.0, y: 18.8, width: 2.0, height: 2.0)), with: .color(ink))
                ctx.fill(Path(ellipseIn: CGRect(x: 3.2, y: 11.0, width: 2.0, height: 2.0)), with: .color(ink))

            case .takht:
                // Sayr Takht: 3 trilhas horizontais de arranjo de câmara com marcadores de Intiqal
                for row in 0..<3 {
                    let y = 6.5 + CGFloat(row) * 5.5
                    var trackLine = Path()
                    trackLine.move(to: CGPoint(x: 3.6, y: y))
                    trackLine.addLine(to: CGPoint(x: 20.4, y: y))
                    ctx.stroke(trackLine, with: .color(ink.opacity(0.65)), style: stroke)
                }
                ctx.fill(Path(roundedRect: CGRect(x: 5.5, y: 4.8, width: 5.5, height: 3.4), cornerRadius: 1.5), with: .color(ink))
                ctx.fill(Path(roundedRect: CGRect(x: 11.5, y: 10.3, width: 6.5, height: 3.4), cornerRadius: 1.5), with: .color(ink))
                ctx.fill(Path(roundedRect: CGRect(x: 7.0, y: 15.8, width: 7.5, height: 3.4), cornerRadius: 1.5), with: .color(ink))

            case .tuningPeg:
                // Diapasão / cravelha limpa de 2 traços
                var fork = Path()
                fork.move(to: CGPoint(x: 8.2, y: 4.0))
                fork.addLine(to: CGPoint(x: 8.2, y: 10.2))
                fork.addArc(center: CGPoint(x: 12.0, y: 10.2), radius: 3.8, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
                fork.addLine(to: CGPoint(x: 15.8, y: 4.0))
                fork.move(to: CGPoint(x: 12.0, y: 14.0))
                fork.addLine(to: CGPoint(x: 12.0, y: 20.0))
                ctx.stroke(fork, with: .color(ink), style: stroke)

            case .maqamCrescent:
                // Arco modal (crescente geométrico puro)
                var arc = Path()
                arc.addArc(center: CGPoint(x: 12.5, y: 12.0), radius: 7.5, startAngle: .degrees(40), endAngle: .degrees(320), clockwise: false)
                ctx.stroke(arc, with: .color(ink), style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 15.8, y: 10.5, width: 3.0, height: 3.0)), with: .color(ink))

            case .fingerboardMirror:
                // Espelho com proporção de guias (retângulo + 2 divisões)
                let box = Path(roundedRect: CGRect(x: 3.5, y: 6.0, width: 17.0, height: 12.0), cornerRadius: 2.4)
                ctx.stroke(box, with: .color(ink), style: stroke)
                var guides = Path()
                guides.move(to: CGPoint(x: 9.0, y: 6.0)); guides.addLine(to: CGPoint(x: 9.0, y: 18.0))
                guides.move(to: CGPoint(x: 14.5, y: 6.0)); guides.addLine(to: CGPoint(x: 14.5, y: 18.0))
                ctx.stroke(guides, with: .color(ink.opacity(0.65)), style: stroke)

            case .risha:
                // Palheta minimalista (folha geométrica simples)
                var pick = Path()
                pick.move(to: CGPoint(x: 5.0, y: 19.0))
                pick.addQuadCurve(to: CGPoint(x: 19.0, y: 5.0), control: CGPoint(x: 9.0, y: 9.5))
                pick.addQuadCurve(to: CGPoint(x: 5.0, y: 19.0), control: CGPoint(x: 14.5, y: 15.0))
                ctx.stroke(pick, with: .color(ink), style: stroke)

            case .luthierBench:
                // Compasso de luthier limpo (A-frame + arco)
                var comp = Path()
                comp.move(to: CGPoint(x: 12.0, y: 4.0)); comp.addLine(to: CGPoint(x: 6.0, y: 19.5))
                comp.move(to: CGPoint(x: 12.0, y: 4.0)); comp.addLine(to: CGPoint(x: 18.0, y: 19.5))
                ctx.stroke(comp, with: .color(ink), style: stroke)
                var arc = Path()
                arc.addArc(center: CGPoint(x: 12.0, y: 6.5), radius: 8.5, startAngle: .degrees(58), endAngle: .degrees(122), clockwise: false)
                ctx.stroke(arc, with: .color(ink), style: stroke)

            case .inlayCrown:
                // Losango / diamante de marchetaria limpo
                var diamond = Path()
                diamond.move(to: CGPoint(x: 12.0, y: 4.0))
                diamond.addLine(to: CGPoint(x: 19.5, y: 12.0))
                diamond.addLine(to: CGPoint(x: 12.0, y: 20.0))
                diamond.addLine(to: CGPoint(x: 4.5, y: 12.0))
                diamond.closeSubpath()
                ctx.stroke(diamond, with: .color(ink), style: stroke)

            case .staffMicro:
                // Nota musical com traço microtonal (meio-acidente)
                let head = Path(ellipseIn: CGRect(x: 6.5, y: 14.2, width: 6.2, height: 4.6))
                ctx.stroke(head, with: .color(ink), style: stroke)
                var stem = Path()
                stem.move(to: CGPoint(x: 12.5, y: 16.0)); stem.addLine(to: CGPoint(x: 12.5, y: 5.0))
                stem.addLine(to: CGPoint(x: 17.8, y: 7.2))
                stem.move(to: CGPoint(x: 9.8, y: 9.8)); stem.addLine(to: CGPoint(x: 15.2, y: 8.2))
                ctx.stroke(stem, with: .color(ink), style: stroke)

            case .droneTanpura:
                // Bordão contínuo: 2 círculos concêntricos limpos
                ctx.stroke(Path(ellipseIn: CGRect(x: 4.0, y: 4.0, width: 16.0, height: 16.0)), with: .color(ink), style: stroke)
                ctx.stroke(Path(ellipseIn: CGRect(x: 8.5, y: 8.5, width: 7.0, height: 7.0)), with: .color(ink), style: stroke)

            case .handFingering:
                // Posição de mão: arco de dedilhado + âncora
                var arch = Path()
                arch.move(to: CGPoint(x: 5.0, y: 15.5))
                arch.addQuadCurve(to: CGPoint(x: 19.0, y: 15.5), control: CGPoint(x: 12.0, y: 5.0))
                ctx.stroke(arch, with: .color(ink), style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.4, y: 15.0, width: 3.2, height: 3.2)), with: .color(ink))

            case .polarAstrolabe:
                // Círculo polar com eixo cardinal
                ctx.stroke(Path(ellipseIn: CGRect(x: 4.0, y: 4.0, width: 16.0, height: 16.0)), with: .color(ink), style: stroke)
                var cross = Path()
                cross.move(to: CGPoint(x: 12.0, y: 6.8)); cross.addLine(to: CGPoint(x: 12.0, y: 17.2))
                cross.move(to: CGPoint(x: 6.8, y: 12.0)); cross.addLine(to: CGPoint(x: 17.2, y: 12.0))
                ctx.stroke(cross, with: .color(ink), style: stroke)

            case .harmonicSeries:
                // 4 barras harmônicas limpas (1, 1/2, 1/3, 1/4)
                let heights: [CGFloat] = [14.0, 10.5, 7.5, 5.0]
                var bars = Path()
                for (idx, h) in heights.enumerated() {
                    let x = 5.5 + CGFloat(idx) * 4.3
                    bars.move(to: CGPoint(x: x, y: 19.0))
                    bars.addLine(to: CGPoint(x: x, y: 19.0 - h))
                }
                ctx.stroke(bars, with: .color(ink), style: stroke)

            case .tonnetzLattice:
                // Triângulo harmônico limpo
                let tri = polyPath(cx: 12, cy: 13.0, r: 8.2, sides: 3, rot: -.pi / 2)
                ctx.stroke(tri, with: .color(ink), style: stroke)

            case .roughnessCurve:
                // Curva de consonância / aspereza (1 traço contínuo)
                var curve = Path()
                curve.move(to: CGPoint(x: 3.5, y: 17.0))
                curve.addCurve(to: CGPoint(x: 9.5, y: 7.0), control1: CGPoint(x: 5.5, y: 17.0), control2: CGPoint(x: 7.0, y: 7.0))
                curve.addCurve(to: CGPoint(x: 15.0, y: 16.0), control1: CGPoint(x: 12.0, y: 7.0), control2: CGPoint(x: 12.8, y: 16.0))
                curve.addCurve(to: CGPoint(x: 20.5, y: 11.0), control1: CGPoint(x: 17.2, y: 16.0), control2: CGPoint(x: 18.5, y: 11.0))
                ctx.stroke(curve, with: .color(ink), style: stroke)

            case .chordMatrix:
                // Grade 2×2 limpa (muito mais legível em 14pt que 3×3)
                for r in 0..<2 {
                    for c in 0..<2 {
                        let rect = CGRect(x: 4.5 + CGFloat(c) * 8.5, y: 4.5 + CGFloat(r) * 8.5, width: 6.5, height: 6.5)
                        let p = Path(roundedRect: rect, cornerRadius: 1.6)
                        if r == 0 && c == 0 {
                            ctx.fill(p, with: .color(ink))
                        } else {
                            ctx.stroke(p, with: .color(ink), style: stroke)
                        }
                    }
                }

            case .modulationRadar:
                // Bússola modal limpa: círculo + agulha diagonal
                ctx.stroke(Path(ellipseIn: CGRect(x: 4.0, y: 4.0, width: 16.0, height: 16.0)), with: .color(ink), style: stroke)
                var needle = Path()
                needle.move(to: CGPoint(x: 8.5, y: 15.5))
                needle.addLine(to: CGPoint(x: 15.5, y: 8.5))
                ctx.stroke(needle, with: .color(ink), style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.6, y: 10.6, width: 2.8, height: 2.8)), with: .color(ink))

            case .studyCompass:
                // Livro aberto minimalista
                var book = Path()
                book.move(to: CGPoint(x: 12.0, y: 6.5))
                book.addLine(to: CGPoint(x: 4.0, y: 5.5))
                book.addLine(to: CGPoint(x: 4.0, y: 17.5))
                book.addLine(to: CGPoint(x: 12.0, y: 18.8))
                book.addLine(to: CGPoint(x: 20.0, y: 17.5))
                book.addLine(to: CGPoint(x: 20.0, y: 5.5))
                book.closeSubpath()
                book.move(to: CGPoint(x: 12.0, y: 6.5))
                book.addLine(to: CGPoint(x: 12.0, y: 18.8))
                ctx.stroke(book, with: .color(ink), style: stroke)

            case .earTrainer:
                // Escuta: ponto focal + 2 ondas sonoras limpas
                ctx.fill(Path(ellipseIn: CGRect(x: 5.5, y: 10.2, width: 3.6, height: 3.6)), with: .color(ink))
                var a1 = Path(); a1.addArc(center: CGPoint(x: 8.5, y: 12.0), radius: 5.0, startAngle: .degrees(-50), endAngle: .degrees(50), clockwise: false)
                var a2 = Path(); a2.addArc(center: CGPoint(x: 8.5, y: 12.0), radius: 9.0, startAngle: .degrees(-50), endAngle: .degrees(50), clockwise: false)
                ctx.stroke(a1, with: .color(ink), style: stroke)
                ctx.stroke(a2, with: .color(ink), style: stroke)

            case .onsetPulse:
                // Pulso de ataque: linha horizontal + pico central
                var pulse = Path()
                pulse.move(to: CGPoint(x: 3.5, y: 12.0))
                pulse.addLine(to: CGPoint(x: 9.0, y: 12.0))
                pulse.addLine(to: CGPoint(x: 12.0, y: 5.5))
                pulse.addLine(to: CGPoint(x: 15.0, y: 18.5))
                pulse.addLine(to: CGPoint(x: 17.5, y: 12.0))
                pulse.addLine(to: CGPoint(x: 20.5, y: 12.0))
                ctx.stroke(pulse, with: .color(ink), style: stroke)

            case .setlistScroll:
                // Lista de repertório limpa (3 linhas)
                var lines = Path()
                for y in [7.0, 12.0, 17.0] as [CGFloat] {
                    lines.move(to: CGPoint(x: 5.0, y: y))
                    lines.addLine(to: CGPoint(x: 19.0, y: y))
                }
                ctx.stroke(lines, with: .color(ink), style: stroke)

            case .splitMirror:
                // Tela dividida limpa
                let outer = Path(roundedRect: CGRect(x: 3.5, y: 5.0, width: 17.0, height: 14.0), cornerRadius: 2.5)
                ctx.stroke(outer, with: .color(ink), style: stroke)
                var div = Path(); div.move(to: CGPoint(x: 12.0, y: 5.0)); div.addLine(to: CGPoint(x: 12.0, y: 19.0))
                ctx.stroke(div, with: .color(ink), style: stroke)

            case .mixerFaders:
                // 3 faders limpos
                var faders = Path()
                for (x, knobY) in [(6.5, 9.0), (12.0, 15.0), (17.5, 11.0)] as [(CGFloat, CGFloat)] {
                    faders.move(to: CGPoint(x: x, y: 5.0)); faders.addLine(to: CGPoint(x: x, y: 19.0))
                    faders.move(to: CGPoint(x: x - 2.0, y: knobY)); faders.addLine(to: CGPoint(x: x + 2.0, y: knobY))
                }
                ctx.stroke(faders, with: .color(ink), style: stroke)

            case .looperRings:
                // Loop contínuo limpo (arco aberto + ponta)
                var arc = Path()
                arc.addArc(center: CGPoint(x: 12.0, y: 12.0), radius: 7.2, startAngle: .degrees(-45), endAngle: .degrees(260), clockwise: false)
                ctx.stroke(arc, with: .color(ink), style: stroke)
                var arrow = Path()
                arrow.move(to: CGPoint(x: 14.8, y: 4.5)); arrow.addLine(to: CGPoint(x: 17.5, y: 7.0)); arrow.addLine(to: CGPoint(x: 14.0, y: 8.2))
                ctx.stroke(arrow, with: .color(ink), style: stroke)

            case .sayrVault:
                // Cofre / biblioteca limpa (caixa + fenda)
                let box = Path(roundedRect: CGRect(x: 4.0, y: 5.5, width: 16.0, height: 13.0), cornerRadius: 2.5)
                ctx.stroke(box, with: .color(ink), style: stroke)
                var slot = Path()
                slot.move(to: CGPoint(x: 4.0, y: 10.0)); slot.addLine(to: CGPoint(x: 20.0, y: 10.0))
                slot.move(to: CGPoint(x: 9.8, y: 14.0)); slot.addLine(to: CGPoint(x: 14.2, y: 14.0))
                ctx.stroke(slot, with: .color(ink), style: stroke)

            case .colorblindPrism:
                // Olho de acessibilidade minimalista
                var eye = Path()
                eye.move(to: CGPoint(x: 3.5, y: 12.0))
                eye.addQuadCurve(to: CGPoint(x: 20.5, y: 12.0), control: CGPoint(x: 12.0, y: 5.2))
                eye.addQuadCurve(to: CGPoint(x: 3.5, y: 12.0), control: CGPoint(x: 12.0, y: 18.8))
                ctx.stroke(eye, with: .color(ink), style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.0, y: 10.0, width: 4.0, height: 4.0)), with: .color(ink))

            case .leftHandFlip:
                // Espelhamento canhoto (duas setas opostas limpas)
                var arrows = Path()
                arrows.move(to: CGPoint(x: 5.0, y: 9.0)); arrows.addLine(to: CGPoint(x: 19.0, y: 9.0))
                arrows.move(to: CGPoint(x: 15.8, y: 6.2)); arrows.addLine(to: CGPoint(x: 19.0, y: 9.0)); arrows.addLine(to: CGPoint(x: 15.8, y: 11.8))
                arrows.move(to: CGPoint(x: 19.0, y: 15.0)); arrows.addLine(to: CGPoint(x: 5.0, y: 15.0))
                arrows.move(to: CGPoint(x: 8.2, y: 12.2)); arrows.addLine(to: CGPoint(x: 5.0, y: 15.0)); arrows.addLine(to: CGPoint(x: 8.2, y: 17.8))
                ctx.stroke(arrows, with: .color(ink), style: stroke)

            case .zenAperture:
                // Círculo aberto minimalista (Zen)
                var enso = Path()
                enso.addArc(center: CGPoint(x: 12.0, y: 12.0), radius: 7.5, startAngle: .degrees(30), endAngle: .degrees(325), clockwise: false)
                ctx.stroke(enso, with: .color(ink), style: stroke)

            case .settingsGear:
                // Engrenagem de sistema minimalista (anel + 6 dentes curtos)
                ctx.stroke(Path(ellipseIn: CGRect(x: 8.2, y: 8.2, width: 7.6, height: 7.6)), with: .color(ink), style: stroke)
                var teeth = Path()
                for k in 0..<6 {
                    let a = Double(k) * (.pi / 3.0) - .pi / 2.0
                    let r1: CGFloat = 6.2
                    let r2: CGFloat = 8.8
                    teeth.move(to: CGPoint(x: 12.0 + CGFloat(cos(a)) * r1, y: 12.0 + CGFloat(sin(a)) * r1))
                    teeth.addLine(to: CGPoint(x: 12.0 + CGFloat(cos(a)) * r2, y: 12.0 + CGFloat(sin(a)) * r2))
                }
                ctx.stroke(teeth, with: .color(ink), style: stroke)
            }
        }
        .frame(width: size, height: size)
    }

    private func polyPath(cx: CGFloat, cy: CGFloat, r: CGFloat, sides: Int, rot: Double) -> Path {
        var p = Path()
        for k in 0..<sides {
            let a = Double(k) * (2.0 * .pi / Double(sides)) + rot
            let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}
