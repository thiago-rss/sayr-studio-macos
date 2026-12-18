import SwiftUI
import Foundation

// MARK: - Sayr Studio Original Duotone Iconography System (32 Bespoke Luthier & Modal Icons)

/// 32 ícones autorais duotone da suíte Sayr Studio, desenhados em geometria vetorial nativa SwiftUI
/// com traço estrutural + acento metálico/madrepérola sensível ao tema ativo e ao modo daltônico.
public enum SayrIconKind: String, CaseIterable, Identifiable, Sendable {
    // 1. Portais da Suíte (5)
    case oud
    case fretlab
    case microlab
    case melograph
    case iqa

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
        case .microlab: return .microlab
        case .melograph: return .melograph
        case .iqa: return .iqa
        }
    }

    /// Mapeia SF Symbols legados para ícones autorais Sayr quando aplicável (mantém nil para utilitários de sistema).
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
        self.primary = active ? p.brass : p.ink.opacity(0.84)
        self.accent = active ? p.luthier.sadaf : p.brass.opacity(0.85)
        self.active = active
    }

    public var body: some View {
        Canvas { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height) / 24.0
            ctx.translateBy(x: (canvasSize.width - 24.0 * s) * 0.5, y: (canvasSize.height - 24.0 * s) * 0.5)
            ctx.scaleBy(x: s, y: s)

            let strokeCol = primary
            let accentCol = accent
            let lw: CGFloat = active ? 1.65 : 1.45
            let round = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            let thin = StrokeStyle(lineWidth: 1.05, lineCap: .round, lineJoin: .round)

            switch kind {
            case .oud:
                // Corpo em pera + roseta + braço + cravelhal angulado
                var body = Path()
                body.move(to: CGPoint(x: 11.2, y: 11.2))
                body.addCurve(to: CGPoint(x: 4.5, y: 17.6), control1: CGPoint(x: 6.5, y: 11.5), control2: CGPoint(x: 3.6, y: 14.2))
                body.addCurve(to: CGPoint(x: 12.2, y: 20.8), control1: CGPoint(x: 5.5, y: 20.6), control2: CGPoint(x: 9.2, y: 21.8))
                body.addCurve(to: CGPoint(x: 13.8, y: 13.2), control1: CGPoint(x: 15.2, y: 19.8), control2: CGPoint(x: 15.6, y: 15.6))
                body.closeSubpath()
                ctx.fill(body, with: .color(accentCol.opacity(active ? 0.22 : 0.12)))
                ctx.stroke(body, with: .color(strokeCol), style: round)

                var neck = Path()
                neck.move(to: CGPoint(x: 12.4, y: 12.2))
                neck.addLine(to: CGPoint(x: 17.8, y: 6.8))
                neck.addLine(to: CGPoint(x: 20.8, y: 7.8))
                ctx.stroke(neck, with: .color(strokeCol), style: round)

                let rosette = Path(ellipseIn: CGRect(x: 7.4, y: 14.3, width: 4.0, height: 4.0))
                ctx.fill(rosette, with: .color(accentCol.opacity(0.45)))
                ctx.stroke(rosette, with: .color(accentCol), style: thin)

            case .fretlab:
                // Braço em perspectiva com pestana, trastes e coroa de inlay
                var neck = Path()
                neck.move(to: CGPoint(x: 3.0, y: 7.2))
                neck.addLine(to: CGPoint(x: 21.0, y: 5.5))
                neck.addLine(to: CGPoint(x: 21.0, y: 18.5))
                neck.addLine(to: CGPoint(x: 3.0, y: 16.8))
                neck.closeSubpath()
                ctx.fill(neck, with: .color(accentCol.opacity(0.10)))
                ctx.stroke(neck, with: .color(strokeCol), style: round)

                for fx in [6.2, 10.6, 15.2] as [CGFloat] {
                    var fret = Path()
                    fret.move(to: CGPoint(x: fx, y: 6.4))
                    fret.addLine(to: CGPoint(x: fx, y: 17.6))
                    ctx.stroke(fret, with: .color(strokeCol.opacity(0.7)), style: thin)
                }
                var diamond = Path()
                diamond.move(to: CGPoint(x: 12.9, y: 9.8))
                diamond.addLine(to: CGPoint(x: 14.3, y: 12.0))
                diamond.addLine(to: CGPoint(x: 12.9, y: 14.2))
                diamond.addLine(to: CGPoint(x: 11.5, y: 12.0))
                diamond.closeSubpath()
                ctx.fill(diamond, with: .color(accentCol))

            case .microlab:
                // Prisma hexagonal microtonal + estrela interna de 24 divisões
                let hex = polyPath(cx: 12, cy: 12, r: 9.0, sides: 6, rot: -.pi / 6)
                ctx.fill(hex, with: .color(accentCol.opacity(0.12)))
                ctx.stroke(hex, with: .color(strokeCol), style: round)
                let inner = polyPath(cx: 12, cy: 12, r: 4.5, sides: 6, rot: 0)
                ctx.stroke(inner, with: .color(accentCol), style: thin)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.4, y: 10.4, width: 3.2, height: 3.2)), with: .color(accentCol))

            case .melograph:
                // Grade de referência + contorno melódico contínuo com ponto de pitch
                for y in [7.0, 12.0, 17.0] as [CGFloat] {
                    var g = Path()
                    g.move(to: CGPoint(x: 3.0, y: y))
                    g.addLine(to: CGPoint(x: 21.0, y: y))
                    ctx.stroke(g, with: .color(strokeCol.opacity(0.28)), style: StrokeStyle(lineWidth: 0.9, dash: [2.2, 2.2]))
                }
                var wave = Path()
                wave.move(to: CGPoint(x: 3.0, y: 15.8))
                wave.addCurve(to: CGPoint(x: 11.5, y: 8.4), control1: CGPoint(x: 6.2, y: 15.8), control2: CGPoint(x: 8.2, y: 7.4))
                wave.addCurve(to: CGPoint(x: 21.0, y: 11.0), control1: CGPoint(x: 14.8, y: 9.4), control2: CGPoint(x: 17.5, y: 15.2))
                ctx.stroke(wave, with: .color(strokeCol), style: round)
                ctx.fill(Path(ellipseIn: CGRect(x: 9.7, y: 6.6, width: 3.6, height: 3.6)), with: .color(accentCol))

            case .iqa:
                // Roda rítmica orbital com marcadores Dum (topo/baixo) e Tak (laterais)
                let ring = Path(ellipseIn: CGRect(x: 4.0, y: 4.0, width: 16.0, height: 16.0))
                ctx.stroke(ring, with: .color(strokeCol.opacity(0.65)), style: round)
                var hand = Path()
                hand.move(to: CGPoint(x: 12, y: 12))
                hand.addLine(to: CGPoint(x: 17.2, y: 6.8))
                ctx.stroke(hand, with: .color(accentCol), style: round)
                for (pt, isDum) in [(CGPoint(x: 12, y: 4), true), (CGPoint(x: 20, y: 12), false), (CGPoint(x: 12, y: 20), true), (CGPoint(x: 4, y: 12), false)] {
                    let r: CGFloat = isDum ? 2.4 : 1.8
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)), with: .color(isDum ? accentCol : strokeCol))
                }

            case .tuningPeg:
                // Cravelha de luteria com eixo e borboleta esculpida
                var shaft = Path()
                shaft.move(to: CGPoint(x: 4.0, y: 19.5))
                shaft.addLine(to: CGPoint(x: 15.5, y: 8.0))
                ctx.stroke(shaft, with: .color(strokeCol), style: round)
                let head = Path(roundedRect: CGRect(x: 13.5, y: 3.8, width: 6.6, height: 6.6), cornerRadius: 2.2)
                ctx.fill(head, with: .color(accentCol.opacity(0.32)))
                ctx.stroke(head, with: .color(accentCol), style: round)
                ctx.fill(Path(ellipseIn: CGRect(x: 8.8, y: 12.2, width: 2.6, height: 2.6)), with: .color(accentCol))

            case .maqamCrescent:
                // Arco modal / crescente com estrela de grau dominante
                var arc = Path()
                arc.addArc(center: CGPoint(x: 11.5, y: 12.2), radius: 7.4, startAngle: .degrees(35), endAngle: .degrees(305), clockwise: false)
                ctx.stroke(arc, with: .color(strokeCol), style: round)
                let star = starPath(cx: 16.5, cy: 11.8, points: 4, outerR: 4.2, innerR: 1.5)
                ctx.fill(star, with: .color(accentCol))

            case .fingerboardMirror:
                // Espelho com guias contínua (Tom), tracejada (Meio-Tom) e pontilhada (Quarto de Tom)
                let box = Path(roundedRect: CGRect(x: 3.2, y: 5.5, width: 17.6, height: 13.0), cornerRadius: 2.5)
                ctx.stroke(box, with: .color(strokeCol), style: round)
                var l1 = Path(); l1.move(to: CGPoint(x: 8.0, y: 6.0)); l1.addLine(to: CGPoint(x: 8.0, y: 18.0))
                ctx.stroke(l1, with: .color(accentCol), style: round)
                var l2 = Path(); l2.move(to: CGPoint(x: 12.5, y: 6.0)); l2.addLine(to: CGPoint(x: 12.5, y: 18.0))
                ctx.stroke(l2, with: .color(strokeCol.opacity(0.75)), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2]))
                var l3 = Path(); l3.move(to: CGPoint(x: 16.8, y: 6.0)); l3.addLine(to: CGPoint(x: 16.8, y: 18.0))
                ctx.stroke(l3, with: .color(accentCol.opacity(0.8)), style: StrokeStyle(lineWidth: 1.2, dash: [1.2, 2.5]))

            case .risha:
                // Risha / palheta longa de Oud com detalhe de aderência
                var pick = Path()
                pick.move(to: CGPoint(x: 4.0, y: 19.8))
                pick.addQuadCurve(to: CGPoint(x: 19.6, y: 4.2), control: CGPoint(x: 9.0, y: 10.5))
                pick.addQuadCurve(to: CGPoint(x: 4.0, y: 19.8), control: CGPoint(x: 14.8, y: 14.5))
                ctx.fill(pick, with: .color(accentCol.opacity(0.28)))
                ctx.stroke(pick, with: .color(strokeCol), style: round)
                ctx.fill(Path(ellipseIn: CGRect(x: 14.0, y: 7.4, width: 2.6, height: 2.6)), with: .color(accentCol))

            case .luthierBench:
                // Compasso de luthier (caliper) medindo espessura do tampo
                var comp = Path()
                comp.move(to: CGPoint(x: 12.0, y: 3.5))
                comp.addLine(to: CGPoint(x: 5.2, y: 19.8))
                comp.move(to: CGPoint(x: 12.0, y: 3.5))
                comp.addLine(to: CGPoint(x: 18.8, y: 19.8))
                ctx.stroke(comp, with: .color(strokeCol), style: round)
                var arc = Path()
                arc.addArc(center: CGPoint(x: 12, y: 5.5), radius: 10.2, startAngle: .degrees(55), endAngle: .degrees(125), clockwise: false)
                ctx.stroke(arc, with: .color(accentCol), style: round)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.2, y: 2.6, width: 3.6, height: 3.6)), with: .color(accentCol))

            case .inlayCrown:
                // Coroa de marchetaria com gema central
                var crown = Path()
                crown.move(to: CGPoint(x: 4.0, y: 8.5))
                crown.addQuadCurve(to: CGPoint(x: 20.0, y: 9.8), control: CGPoint(x: 12.0, y: 6.2))
                crown.addLine(to: CGPoint(x: 20.0, y: 14.2))
                crown.addQuadCurve(to: CGPoint(x: 4.0, y: 15.5), control: CGPoint(x: 12.0, y: 17.8))
                crown.closeSubpath()
                ctx.fill(crown, with: .color(accentCol.opacity(0.26)))
                ctx.stroke(crown, with: .color(strokeCol), style: round)
                let star = starPath(cx: 12, cy: 12, points: 4, outerR: 3.2, innerR: 1.2)
                ctx.fill(star, with: .color(accentCol))

            case .staffMicro:
                // Pauta musical com acidente microtonal (meio-bemol / koron)
                for y in [7.5, 11.5, 15.5] as [CGFloat] {
                    var l = Path(); l.move(to: CGPoint(x: 3.0, y: y)); l.addLine(to: CGPoint(x: 21.0, y: y))
                    ctx.stroke(l, with: .color(strokeCol.opacity(0.55)), style: thin)
                }
                let head = Path(ellipseIn: CGRect(x: 11.5, y: 12.8, width: 5.2, height: 3.8))
                ctx.fill(head, with: .color(strokeCol))
                var stem = Path()
                stem.move(to: CGPoint(x: 16.5, y: 14.5)); stem.addLine(to: CGPoint(x: 16.5, y: 5.2))
                ctx.stroke(stem, with: .color(strokeCol), style: round)
                var koron = Path()
                koron.move(to: CGPoint(x: 7.5, y: 6.8)); koron.addLine(to: CGPoint(x: 7.5, y: 16.5))
                koron.move(to: CGPoint(x: 5.2, y: 11.6)); koron.addLine(to: CGPoint(x: 9.8, y: 9.6))
                ctx.stroke(koron, with: .color(accentCol), style: round)

            case .droneTanpura:
                // Ondas concêntricas contínuas de bordão (Drone)
                for r in [3.0, 6.2, 9.2] as [CGFloat] {
                    let c = Path(ellipseIn: CGRect(x: 12 - r, y: 12 - r, width: r * 2, height: r * 2))
                    ctx.stroke(c, with: .color(r == 3.0 ? accentCol : strokeCol.opacity(r == 6.2 ? 0.72 : 0.40)), style: round)
                }
                ctx.fill(Path(ellipseIn: CGRect(x: 10.6, y: 10.6, width: 2.8, height: 2.8)), with: .color(accentCol))

            case .handFingering:
                // Indicador de posição de mão e âncora do polegar
                var arch = Path()
                arch.move(to: CGPoint(x: 4.5, y: 16.5))
                arch.addQuadCurve(to: CGPoint(x: 19.5, y: 16.5), control: CGPoint(x: 12.0, y: 4.2))
                ctx.stroke(arch, with: .color(strokeCol), style: round)
                for (idx, x) in [6.5, 10.2, 13.8, 17.5].enumerated() {
                    let y: CGFloat = idx == 1 || idx == 2 ? 9.5 : 12.5
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 1.6, y: y - 1.6, width: 3.2, height: 3.2)), with: .color(idx == 0 ? accentCol : strokeCol))
                }
                let thumb = Path(roundedRect: CGRect(x: 9.2, y: 17.2, width: 5.6, height: 3.0), cornerRadius: 1.5)
                ctx.fill(thumb, with: .color(accentCol))

            case .polarAstrolabe:
                let outer = Path(ellipseIn: CGRect(x: 3.5, y: 3.5, width: 17.0, height: 17.0))
                ctx.stroke(outer, with: .color(strokeCol), style: round)
                let star = starPath(cx: 12, cy: 12, points: 8, outerR: 6.5, innerR: 2.6)
                ctx.fill(star, with: .color(accentCol.opacity(0.28)))
                ctx.stroke(star, with: .color(accentCol), style: thin)

            case .harmonicSeries:
                let heights: [CGFloat] = [14, 11, 8.5, 6.5, 4.8]
                for (idx, h) in heights.enumerated() {
                    let x = 4.2 + CGFloat(idx) * 3.6
                    let rect = CGRect(x: x, y: 19.5 - h, width: 2.2, height: h)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 1.0), with: .color(idx == 0 ? accentCol : strokeCol.opacity(0.82)))
                }

            case .tonnetzLattice:
                let pts = [CGPoint(x: 12, y: 4.5), CGPoint(x: 5.0, y: 16.5), CGPoint(x: 19.0, y: 16.5), CGPoint(x: 12, y: 12.5)]
                var mesh = Path()
                mesh.move(to: pts[0]); mesh.addLine(to: pts[1]); mesh.addLine(to: pts[2]); mesh.closeSubpath()
                mesh.move(to: pts[0]); mesh.addLine(to: pts[3]); mesh.move(to: pts[1]); mesh.addLine(to: pts[3]); mesh.move(to: pts[2]); mesh.addLine(to: pts[3])
                ctx.stroke(mesh, with: .color(strokeCol.opacity(0.82)), style: thin)
                for (idx, pt) in pts.enumerated() {
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 2.1, y: pt.y - 2.1, width: 4.2, height: 4.2)), with: .color(idx == 3 ? accentCol : strokeCol))
                }

            case .roughnessCurve:
                var curve = Path()
                curve.move(to: CGPoint(x: 3.0, y: 17.5))
                curve.addCurve(to: CGPoint(x: 8.5, y: 6.5), control1: CGPoint(x: 5.0, y: 17.0), control2: CGPoint(x: 6.2, y: 6.5))
                curve.addCurve(to: CGPoint(x: 14.5, y: 16.5), control1: CGPoint(x: 10.8, y: 6.5), control2: CGPoint(x: 12.2, y: 16.5))
                curve.addCurve(to: CGPoint(x: 21.0, y: 10.5), control1: CGPoint(x: 16.8, y: 16.5), control2: CGPoint(x: 18.5, y: 10.5))
                ctx.stroke(curve, with: .color(strokeCol), style: round)
                ctx.fill(Path(ellipseIn: CGRect(x: 12.7, y: 14.7, width: 3.6, height: 3.6)), with: .color(accentCol))

            case .chordMatrix:
                for r in 0..<3 {
                    for c in 0..<3 {
                        let rect = CGRect(x: 4.2 + CGFloat(c) * 5.6, y: 4.2 + CGFloat(r) * 5.6, width: 4.0, height: 4.0)
                        let lit = (r == c)
                        ctx.fill(Path(roundedRect: rect, cornerRadius: 1.0), with: .color(lit ? accentCol : strokeCol.opacity(0.32)))
                    }
                }

            case .modulationRadar:
                let c1 = Path(ellipseIn: CGRect(x: 4.0, y: 4.0, width: 16.0, height: 16.0))
                ctx.stroke(c1, with: .color(strokeCol.opacity(0.7)), style: thin)
                var needle = Path()
                needle.move(to: CGPoint(x: 12, y: 5.2)); needle.addLine(to: CGPoint(x: 15.2, y: 12)); needle.addLine(to: CGPoint(x: 12, y: 18.8)); needle.addLine(to: CGPoint(x: 8.8, y: 12)); needle.closeSubpath()
                ctx.fill(needle, with: .color(accentCol.opacity(0.35)))
                ctx.stroke(needle, with: .color(accentCol), style: round)

            case .studyCompass:
                var book = Path()
                book.move(to: CGPoint(x: 12, y: 6.5))
                book.addQuadCurve(to: CGPoint(x: 3.5, y: 5.8), control: CGPoint(x: 7.8, y: 4.8))
                book.addLine(to: CGPoint(x: 3.5, y: 18.0))
                book.addQuadCurve(to: CGPoint(x: 12, y: 19.2), control: CGPoint(x: 7.8, y: 17.0))
                book.addQuadCurve(to: CGPoint(x: 20.5, y: 18.0), control: CGPoint(x: 16.2, y: 17.0))
                book.addLine(to: CGPoint(x: 20.5, y: 5.8))
                book.addQuadCurve(to: CGPoint(x: 12, y: 6.5), control: CGPoint(x: 16.2, y: 4.8))
                ctx.stroke(book, with: .color(strokeCol), style: round)
                var spine = Path(); spine.move(to: CGPoint(x: 12, y: 6.5)); spine.addLine(to: CGPoint(x: 12, y: 19.0))
                ctx.stroke(spine, with: .color(accentCol), style: round)

            case .earTrainer:
                var arc1 = Path(); arc1.addArc(center: CGPoint(x: 9.0, y: 12.0), radius: 5.0, startAngle: .degrees(-55), endAngle: .degrees(55), clockwise: false)
                var arc2 = Path(); arc2.addArc(center: CGPoint(x: 9.0, y: 12.0), radius: 8.6, startAngle: .degrees(-55), endAngle: .degrees(55), clockwise: false)
                ctx.stroke(arc1, with: .color(accentCol), style: round)
                ctx.stroke(arc2, with: .color(strokeCol.opacity(0.75)), style: round)
                ctx.fill(Path(ellipseIn: CGRect(x: 6.2, y: 9.8, width: 4.4, height: 4.4)), with: .color(strokeCol))

            case .onsetPulse:
                let bar = Path(roundedRect: CGRect(x: 3.0, y: 9.5, width: 18.0, height: 5.0), cornerRadius: 2.5)
                ctx.stroke(bar, with: .color(strokeCol.opacity(0.65)), style: round)
                var mid = Path(); mid.move(to: CGPoint(x: 12, y: 5.2)); mid.addLine(to: CGPoint(x: 12, y: 18.8))
                ctx.stroke(mid, with: .color(accentCol), style: round)
                ctx.fill(Path(ellipseIn: CGRect(x: 10.0, y: 10.0, width: 4.0, height: 4.0)), with: .color(accentCol))

            case .setlistScroll:
                for (idx, y) in [6.5, 12.0, 17.5].enumerated() {
                    ctx.fill(Path(ellipseIn: CGRect(x: 4.0, y: y - 1.5, width: 3.0, height: 3.0)), with: .color(idx == 0 ? accentCol : strokeCol))
                    var l = Path(); l.move(to: CGPoint(x: 9.2, y: y)); l.addLine(to: CGPoint(x: 20.0, y: y))
                    ctx.stroke(l, with: .color(strokeCol), style: round)
                }

            case .splitMirror:
                let outer = Path(roundedRect: CGRect(x: 3.2, y: 4.5, width: 17.6, height: 15.0), cornerRadius: 2.8)
                ctx.stroke(outer, with: .color(strokeCol), style: round)
                var div = Path(); div.move(to: CGPoint(x: 12, y: 4.5)); div.addLine(to: CGPoint(x: 12, y: 19.5))
                ctx.stroke(div, with: .color(accentCol), style: round)

            case .mixerFaders:
                for (x, knobY) in [(6.5, 9.0), (12.0, 15.0), (17.5, 11.0)] as [(CGFloat, CGFloat)] {
                    var rail = Path(); rail.move(to: CGPoint(x: x, y: 4.5)); rail.addLine(to: CGPoint(x: x, y: 19.5))
                    ctx.stroke(rail, with: .color(strokeCol.opacity(0.65)), style: round)
                    let knob = Path(roundedRect: CGRect(x: x - 2.0, y: knobY - 1.6, width: 4.0, height: 3.2), cornerRadius: 1.0)
                    ctx.fill(knob, with: .color(accentCol))
                }

            case .looperRings:
                for r in [4.0, 7.6] as [CGFloat] {
                    var arc = Path()
                    arc.addArc(center: CGPoint(x: 12, y: 12), radius: r, startAngle: .degrees(-60), endAngle: .degrees(240), clockwise: false)
                    ctx.stroke(arc, with: .color(r == 4.0 ? accentCol : strokeCol), style: round)
                }

            case .sayrVault:
                let oct = polyPath(cx: 12, cy: 12, r: 8.6, sides: 8, rot: .pi / 8)
                ctx.fill(oct, with: .color(accentCol.opacity(0.14)))
                ctx.stroke(oct, with: .color(strokeCol), style: round)
                let star = starPath(cx: 12, cy: 12, points: 4, outerR: 4.4, innerR: 1.8)
                ctx.fill(star, with: .color(accentCol))

            case .colorblindPrism:
                var eye = Path()
                eye.move(to: CGPoint(x: 3.0, y: 12.0))
                eye.addQuadCurve(to: CGPoint(x: 21.0, y: 12.0), control: CGPoint(x: 12.0, y: 4.5))
                eye.addQuadCurve(to: CGPoint(x: 3.0, y: 12.0), control: CGPoint(x: 12.0, y: 19.5))
                ctx.stroke(eye, with: .color(strokeCol), style: round)
                let iris = Path(ellipseIn: CGRect(x: 9.2, y: 9.2, width: 5.6, height: 5.6))
                ctx.fill(iris, with: .color(accentCol.opacity(0.38)))
                ctx.stroke(iris, with: .color(accentCol), style: round)

            case .leftHandFlip:
                var l1 = Path(); l1.move(to: CGPoint(x: 4.5, y: 9.0)); l1.addLine(to: CGPoint(x: 19.5, y: 9.0))
                l1.move(to: CGPoint(x: 16.0, y: 5.8)); l1.addLine(to: CGPoint(x: 19.5, y: 9.0)); l1.addLine(to: CGPoint(x: 16.0, y: 12.2))
                var l2 = Path(); l2.move(to: CGPoint(x: 19.5, y: 15.0)); l2.addLine(to: CGPoint(x: 4.5, y: 15.0))
                l2.move(to: CGPoint(x: 8.0, y: 11.8)); l2.addLine(to: CGPoint(x: 4.5, y: 15.0)); l2.addLine(to: CGPoint(x: 8.0, y: 18.2))
                ctx.stroke(l1, with: .color(accentCol), style: round)
                ctx.stroke(l2, with: .color(strokeCol), style: round)

            case .zenAperture:
                var enso = Path()
                enso.addArc(center: CGPoint(x: 12, y: 12), radius: 8.0, startAngle: .degrees(25), endAngle: .degrees(330), clockwise: false)
                ctx.stroke(enso, with: .color(strokeCol), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: 10.6, y: 10.6, width: 2.8, height: 2.8)), with: .color(accentCol))

            case .settingsGear:
                let rosette = starPath(cx: 12, cy: 12, points: 8, outerR: 8.8, innerR: 6.2)
                ctx.fill(rosette, with: .color(accentCol.opacity(0.16)))
                ctx.stroke(rosette, with: .color(strokeCol), style: round)
                let center = Path(ellipseIn: CGRect(x: 9.0, y: 9.0, width: 6.0, height: 6.0))
                ctx.stroke(center, with: .color(accentCol), style: round)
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

    private func starPath(cx: CGFloat, cy: CGFloat, points: Int, outerR: CGFloat, innerR: CGFloat) -> Path {
        var p = Path()
        for k in 0..<(points * 2) {
            let a = Double(k) * .pi / Double(points) - .pi * 0.5
            let r = (k % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}
