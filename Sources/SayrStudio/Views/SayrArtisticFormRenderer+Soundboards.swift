import SwiftUI

extension SayrArtisticFormRenderer {
    // MARK: - 4. Abstract Dream-Matter Sculptural Soundboards (All 16 Elevated Forms)

    public static func drawArtisticSoundboard(
        ctx: inout GraphicsContext,
        formId: String,
        palette p: SayrPalette,
        body: SculpturalBodyFrame,
        focalRadius: CGFloat,
        pulseEnergy: Double,
        time: Double = 0.0
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let luth = p.luthier
        let farU = body.farU
        let hE = body.neckHalfEnd
        let W = body.maxHalfPerp
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let pt: (CGFloat, CGFloat) -> CGPoint = { body.pt($0, $1) }
        let breath = 0.5 + 0.5 * sin(time * 0.65)
        let slowDrift = sin(time * 0.42)
        let sbGrad = Gradient(colors: [luth.soundboard, luth.soundboard, luth.soundboardEdge])
        let glassBGrad = Gradient(colors: [inlay.opacity(0.38), accent.opacity(0.24), luth.ebony.opacity(0.46)])
        let nebulaWingGrad = Gradient(colors: [
            p.accentBlue.opacity(0.24 + pulseEnergy * 0.14),
            accent.opacity(0.22 + pulseEnergy * 0.12),
            inlay.opacity(0.14),
            Color.clear
        ])

        var primaryD = Path()
        var primaryOpacity: Double = 0.88
        var planes: [(Path, Bool, Color?)] = [] // (path, useSoundboardGrad, strokeColor)
        var etherealWings: [(Path, Color)] = [] // Cantilevered translucent dream-matter fins floating in negative space
        var voidCutouts: [(Path, Color)] = []   // Suspended dark-crystal negative-space voids carved between monoliths
        var energyRibbons: [(Path, Color, Double)] = [] // Luminous hyperbolic tension filaments bridging split fragments
        var lines: [(Path, Color, Double, Bool)] = []
        var extraCircles: [(CGPoint, CGFloat, Color, Double, Bool)] = []
        var constellationNodes: [(CGPoint, CGFloat, Color)] = []

        switch opt.id {
        case "vanguarda":
            // Deconstructed Neoconcrete Origami: 3 levitating folded planes + open spatial channel + tension laser
            primaryD.move(to: pt(-6, -(hE * 0.94)))
            primaryD.addLine(to: pt(farU * 0.62, -(W * 1.18)))
            primaryD.addLine(to: pt(farU * 1.04, -(W * 0.56)))
            primaryD.addLine(to: pt(farU * 0.84, -(W * 0.16)))
            primaryD.addLine(to: pt(18, -(hE * 0.32)))
            primaryD.closeSubpath()
            var p2 = Path()
            p2.move(to: pt(26, W * 0.30)); p2.addLine(to: pt(farU * 1.06, W * 0.08)); p2.addLine(to: pt(farU * 0.88, W * 1.12)); p2.addLine(to: pt(48, W * 0.96)); p2.closeSubpath()
            planes.append((p2, false, accent))
            var p3 = Path()
            p3.move(to: pt(-4, hE * 0.55)); p3.addLine(to: pt(36, W * 0.66)); p3.addLine(to: pt(22, W * 1.08)); p3.addLine(to: pt(-6, hE * 0.96)); p3.closeSubpath()
            planes.append((p3, true, inlay))
            var w1 = Path()
            w1.move(to: pt(52, -(W * 1.24))); w1.addLine(to: pt(farU * 1.10, -(W * 0.90))); w1.addLine(to: pt(farU * 0.78, -(W * 0.36))); w1.addLine(to: pt(34, -(W * 0.72))); w1.closeSubpath()
            etherealWings.append((w1, inlay))
            var voidSlice = Path()
            voidSlice.move(to: pt(44, -(W * 0.24))); voidSlice.addLine(to: pt(farU * 0.84, -(W * 0.08))); voidSlice.addLine(to: pt(farU * 0.74, W * 0.14)); voidSlice.addLine(to: pt(34, W * 0.06)); voidSlice.closeSubpath()
            voidCutouts.append((voidSlice, accent))
            var rib = Path()
            rib.move(to: pt(22, -(W * 1.12))); rib.addCurve(to: pt(farU * 0.92, W * 1.08), control1: pt(farU * 0.42, -(W * 0.20)), control2: pt(farU * 0.62, W * 0.32))
            energyRibbons.append((rib, inlay, 1.45))
            constellationNodes.append((pt(farU * 0.62, -(W * 1.18)), 3.6, accent))
            constellationNodes.append((pt(farU * 0.88, W * 1.12), 3.6, inlay))
            constellationNodes.append((pt(22, W * 1.08), 2.8, accent))

        case "safavid":
            // Levitating Split-Dome Muqarnas: twin detached hyperbolic crescent shells hovering around an open-air void
            primaryD.move(to: pt(-2, -(hE * 0.96)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.38)), control1: pt(24, -(W * 1.24)), control2: pt(92, -(W * 1.20)))
            primaryD.addCurve(to: pt(12, -(hE * 0.48)), control1: pt(86, -(W * 0.68)), control2: pt(36, -(W * 0.72)))
            primaryD.closeSubpath()
            var lowerShell = Path()
            lowerShell.move(to: pt(-2, hE * 0.96))
            lowerShell.addCurve(to: pt(farU * 1.06, W * 0.38), control1: pt(24, W * 1.24), control2: pt(92, W * 1.20))
            lowerShell.addCurve(to: pt(12, hE * 0.48), control1: pt(86, W * 0.68), control2: pt(36, W * 0.72))
            lowerShell.closeSubpath()
            planes.append((lowerShell, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var fin = Path()
                fin.move(to: pt(38, sgn * W * 0.98))
                fin.addCurve(to: pt(farU * 1.10, sgn * W * 0.56), control1: pt(76, sgn * W * 1.30), control2: pt(126, sgn * W * 1.04))
                fin.addCurve(to: pt(38, sgn * W * 0.98), control1: pt(106, sgn * W * 0.82), control2: pt(68, sgn * W * 1.00))
                fin.closeSubpath()
                etherealWings.append((fin, accent))
                var rib = Path()
                rib.move(to: pt(16, sgn * hE * 0.78)); rib.addQuadCurve(to: pt(farU * 1.04, 0), control: pt(farU * 0.62, sgn * W * 0.94))
                energyRibbons.append((rib, inlay, 1.15))
            }
            var muqVoid = Path()
            muqVoid.move(to: pt(farU * 0.44, -(W * 0.32)))
            muqVoid.addQuadCurve(to: pt(farU * 0.96, 0), control: pt(farU * 0.78, -(W * 0.24)))
            muqVoid.addQuadCurve(to: pt(farU * 0.44, W * 0.32), control: pt(farU * 0.78, W * 0.24))
            muqVoid.addQuadCurve(to: pt(farU * 0.44, -(W * 0.32)), control: pt(farU * 0.58, 0))
            muqVoid.closeSubpath()
            voidCutouts.append((muqVoid, inlay))
            constellationNodes.append((pt(farU * 1.06, 0), 4.0, accent))

        case "khatam":
            // Fractured Crystal Monolith: exploded faceted diamond shards in zero-gravity constellation
            primaryD.move(to: pt(-2, -(hE * 0.94)))
            primaryD.addLine(to: pt(36, -(W * 1.12))); primaryD.addLine(to: pt(98, -(W * 0.94))); primaryD.addLine(to: pt(farU * 0.82, -(W * 0.36)))
            primaryD.addLine(to: pt(32, -(W * 0.32))); primaryD.closeSubpath()
            var botCrystal = Path()
            botCrystal.move(to: pt(-2, hE * 0.94))
            botCrystal.addLine(to: pt(36, W * 1.12)); botCrystal.addLine(to: pt(98, W * 0.94)); botCrystal.addLine(to: pt(farU * 0.82, W * 0.36))
            botCrystal.addLine(to: pt(32, W * 0.32)); botCrystal.closeSubpath()
            planes.append((botCrystal, true, accent))
            var tailPrism = Path()
            tailPrism.move(to: pt(farU * 0.76, -(W * 0.48))); tailPrism.addLine(to: pt(farU * 1.12, 0)); tailPrism.addLine(to: pt(farU * 0.76, W * 0.48)); tailPrism.addLine(to: pt(farU * 0.62, 0)); tailPrism.closeSubpath()
            planes.append((tailPrism, false, inlay))
            for sgn: CGFloat in [-1, 1] {
                var shard = Path()
                shard.move(to: pt(48, sgn * W * 1.06)); shard.addLine(to: pt(106, sgn * W * 1.26)); shard.addLine(to: pt(farU * 1.08, sgn * W * 0.74)); shard.addLine(to: pt(86, sgn * W * 0.66)); shard.closeSubpath()
                etherealWings.append((shard, inlay))
                var rib = Path()
                rib.move(to: pt(36, sgn * W * 1.12)); rib.addLine(to: pt(farU * 1.12, 0))
                energyRibbons.append((rib, accent, 1.1))
                constellationNodes.append((pt(106, sgn * W * 1.26), 3.2, inlay))
            }
            constellationNodes.append((pt(farU * 1.12, 0), 3.8, accent))

        case "baroque":
            // Deconstructed Kinetic Volute: uncoiling twin S-scroll ribbons + floating pearlescent acoustic ribs
            primaryD.move(to: pt(-6, -(hE * 0.88)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.68)), control1: pt(26, -(W * 1.18)), control2: pt(86, -(W * 1.24)))
            primaryD.addCurve(to: pt(36, -(W * 0.24)), control1: pt(farU * 0.86, -(W * 0.34)), control2: pt(64, -(W * 0.56)))
            primaryD.addCurve(to: pt(-6, -(hE * 0.34)), control1: pt(18, -(W * 0.22)), control2: pt(4, -(hE * 0.46)))
            primaryD.closeSubpath()
            var botVolute = Path()
            botVolute.move(to: pt(-6, hE * 0.88))
            botVolute.addCurve(to: pt(farU * 1.06, W * 0.68), control1: pt(26, W * 1.18), control2: pt(86, W * 1.24))
            botVolute.addCurve(to: pt(36, W * 0.24), control1: pt(farU * 0.86, W * 0.34), control2: pt(64, W * 0.56))
            botVolute.addCurve(to: pt(-6, hE * 0.34), control1: pt(18, W * 0.22), control2: pt(4, hE * 0.46))
            botVolute.closeSubpath()
            planes.append((botVolute, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var ribWing = Path()
                ribWing.move(to: pt(18, sgn * W * 0.92))
                ribWing.addCurve(to: pt(farU * 1.10, sgn * W * 0.84), control1: pt(66, sgn * W * 1.32), control2: pt(118, sgn * W * 1.18))
                ribWing.addCurve(to: pt(18, sgn * W * 0.92), control1: pt(102, sgn * W * 0.96), control2: pt(56, sgn * W * 1.06))
                ribWing.closeSubpath()
                etherealWings.append((ribWing, accent))
                var scroll = Path()
                scroll.move(to: pt(4, sgn * hE * 0.64))
                scroll.addCurve(to: pt(farU * 1.02, sgn * W * 0.52), control1: pt(52, sgn * W * 0.98), control2: pt(104, sgn * W * 0.24))
                energyRibbons.append((scroll, inlay, 1.35))
            }
            constellationNodes.append((pt(farU * 1.06, -(W * 0.68)), 3.2, accent))
            constellationNodes.append((pt(farU * 1.06, W * 0.68), 3.2, accent))

        case "zellij":
            // Exploded Octagonal Star-Archipelago: floating geometric tile islands joined by golden vector bridges
            primaryD.move(to: pt(0, -(hE * 0.90)))
            primaryD.addLine(to: pt(38, -(W * 1.12))); primaryD.addLine(to: pt(92, -(W * 0.92))); primaryD.addLine(to: pt(68, -(W * 0.34))); primaryD.addLine(to: pt(14, -(W * 0.38)))
            primaryD.closeSubpath()
            var botTile = Path()
            botTile.move(to: pt(0, hE * 0.90))
            botTile.addLine(to: pt(38, W * 1.12)); botTile.addLine(to: pt(92, W * 0.92)); botTile.addLine(to: pt(68, W * 0.34)); botTile.addLine(to: pt(14, W * 0.38))
            botTile.closeSubpath()
            planes.append((botTile, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var island = Path()
                island.move(to: pt(88, sgn * W * 1.04)); island.addLine(to: pt(farU * 1.08, sgn * W * 0.84)); island.addLine(to: pt(farU * 0.96, sgn * W * 0.34)); island.addLine(to: pt(76, sgn * W * 0.56)); island.closeSubpath()
                planes.append((island, false, inlay))
                var outerWing = Path()
                outerWing.move(to: pt(46, sgn * W * 1.22)); outerWing.addLine(to: pt(104, sgn * W * 1.22)); outerWing.addLine(to: pt(88, sgn * W * 0.98)); outerWing.addLine(to: pt(34, sgn * W * 0.98)); outerWing.closeSubpath()
                etherealWings.append((outerWing, accent))
                var bridge = Path()
                bridge.move(to: pt(38, sgn * W * 1.12)); bridge.addLine(to: pt(farU * 1.08, sgn * W * 0.84))
                energyRibbons.append((bridge, accent, 1.15))
                constellationNodes.append((pt(104, sgn * W * 1.22), 3.0, accent))
            }

        case "tezhip":
            // Ethereal Rumi Flame-Wings: sweeping calligraphic leaf-arcs floating completely detached from a sculptural spine
            primaryD.move(to: pt(8, -(W * 0.62)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.88)), control1: pt(48, -(W * 1.26)), control2: pt(108, -(W * 1.18)))
            primaryD.addCurve(to: pt(32, -(W * 0.24)), control1: pt(108, -(W * 0.62)), control2: pt(64, -(W * 0.58)))
            primaryD.closeSubpath()
            var botLeaf = Path()
            botLeaf.move(to: pt(8, W * 0.62))
            botLeaf.addCurve(to: pt(farU * 1.06, W * 0.88), control1: pt(48, W * 1.26), control2: pt(108, W * 1.18))
            botLeaf.addCurve(to: pt(32, W * 0.24), control1: pt(108, W * 0.62), control2: pt(64, W * 0.58))
            botLeaf.closeSubpath()
            planes.append((botLeaf, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var rumi = Path()
                rumi.move(to: pt(24, sgn * W * 0.96))
                rumi.addCurve(to: pt(farU * 1.12, sgn * W * 0.52), control1: pt(72, sgn * W * 1.32), control2: pt(124, sgn * W * 1.02))
                rumi.addCurve(to: pt(24, sgn * W * 0.96), control1: pt(108, sgn * W * 0.72), control2: pt(62, sgn * W * 0.96))
                rumi.closeSubpath()
                etherealWings.append((rumi, accent))
                var vine = Path()
                vine.move(to: pt(2, sgn * hE * 0.72))
                vine.addCurve(to: pt(farU * 1.08, sgn * W * 0.28), control1: pt(64, sgn * W * 1.04), control2: pt(112, sgn * W * 0.62))
                energyRibbons.append((vine, accent, 1.35))
            }
            constellationNodes.append((pt(farU * 1.10, 0), 3.6, inlay))

        case "kufic":
            // Brutalist Floating Monolith Portal: cantilevered orthogonal slabs in architectural zero-gravity with light-slits
            primaryD.move(to: pt(6, -(W * 1.04))); primaryD.addLine(to: pt(farU * 1.04, -(W * 1.04))); primaryD.addLine(to: pt(farU * 1.04, -(W * 0.56)))
            primaryD.addLine(to: pt(38, -(W * 0.56))); primaryD.addLine(to: pt(38, -(W * 0.28))); primaryD.addLine(to: pt(6, -(W * 0.28))); primaryD.closeSubpath()
            var botSlab = Path()
            botSlab.move(to: pt(6, W * 1.04)); botSlab.addLine(to: pt(farU * 1.04, W * 1.04)); botSlab.addLine(to: pt(farU * 1.04, W * 0.56))
            botSlab.addLine(to: pt(38, W * 0.56)); botSlab.addLine(to: pt(38, W * 0.28)); botSlab.addLine(to: pt(6, W * 0.28)); botSlab.closeSubpath()
            planes.append((botSlab, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var lintel = Path()
                lintel.move(to: pt(26, sgn * W * 1.24)); lintel.addLine(to: pt(farU * 1.08, sgn * W * 1.24)); lintel.addLine(to: pt(farU * 1.08, sgn * W * 1.12)); lintel.addLine(to: pt(26, sgn * W * 1.12)); lintel.closeSubpath()
                etherealWings.append((lintel, accent))
                var bar = Path()
                bar.move(to: pt(52, sgn * W * 0.44)); bar.addLine(to: pt(farU * 0.96, sgn * W * 0.44))
                energyRibbons.append((bar, inlay, 1.4))
            }
            var endPillar = Path()
            endPillar.move(to: pt(farU * 0.90, -(W * 0.44))); endPillar.addLine(to: pt(farU * 1.04, -(W * 0.44))); endPillar.addLine(to: pt(farU * 1.04, W * 0.44)); endPillar.addLine(to: pt(farU * 0.90, W * 0.44)); endPillar.closeSubpath()
            planes.append((endPillar, false, inlay))

        case "bauhaus":
            // Constructivist Kinetic Mobile: cantilevered primary triangle + sweeping quarter-arc + floating orbital rings
            primaryD.move(to: pt(12, -(W * 1.10)))
            primaryD.addQuadCurve(to: pt(farU * 1.04, W * 0.06), control: pt(52, -(W * 0.08)))
            primaryD.addLine(to: pt(farU * 1.04, -(W * 1.08))); primaryD.closeSubpath()
            primaryOpacity = 0.82
            var p2 = Path()
            p2.move(to: pt(24, W * 0.36))
            p2.addCurve(to: pt(farU * 1.04, W * 1.06), control1: pt(68, W * 0.18), control2: pt(120, W * 0.44))
            p2.addLine(to: pt(42, W * 1.14))
            p2.addCurve(to: pt(24, W * 0.36), control1: pt(16, W * 0.96), control2: pt(10, W * 0.58))
            p2.closeSubpath()
            planes.append((p2, false, accent))
            var triWing = Path()
            triWing.move(to: pt(6, -(W * 1.24))); triWing.addLine(to: pt(farU * 0.88, -(W * 1.24))); triWing.addLine(to: pt(farU * 0.50, -(W * 0.46))); triWing.closeSubpath()
            etherealWings.append((triWing, inlay))
            var rod = Path()
            rod.move(to: pt(14, -(W * 1.18))); rod.addLine(to: pt(farU * 1.06, W * 1.10))
            energyRibbons.append((rod, accent, 1.8))
            extraCircles.append((pt(54, -(W * 0.62)), 26, accent.opacity(0.80), 1.5, false))
            extraCircles.append((pt(farU * 0.72, W * 0.58), 18, inlay.opacity(0.68), 1.1, true))
            constellationNodes.append((pt(54, -(W * 0.62)), 4.0, accent))

        case "ukiyoe":
            // Abstract Sumi-e Ink Slash & Kintsugi Void: two razor-swept asymmetric islands split by a golden lightning river
            primaryD.move(to: pt(2, -(W * 0.88)))
            primaryD.addCurve(to: pt(farU * 1.08, -(W * 0.68)), control1: pt(44, -(W * 1.28)), control2: pt(108, -(W * 1.10)))
            primaryD.addCurve(to: pt(2, -(W * 0.88)), control1: pt(102, -(W * 0.44)), control2: pt(44, -(W * 0.56)))
            primaryD.closeSubpath()
            var p2 = Path()
            p2.move(to: pt(24, W * 0.96))
            p2.addCurve(to: pt(farU * 1.06, W * 0.52), control1: pt(62, W * 0.44), control2: pt(108, W * 0.28))
            p2.addLine(to: pt(farU * 1.06, W * 1.12))
            p2.addCurve(to: pt(24, W * 0.96), control1: pt(102, W * 1.16), control2: pt(60, W * 1.14))
            p2.closeSubpath()
            planes.append((p2, true, accent))
            var mistFin = Path()
            mistFin.move(to: pt(34, -(W * 0.16)))
            mistFin.addCurve(to: pt(farU * 1.10, W * 0.26), control1: pt(76, -(W * 0.34)), control2: pt(122, 0))
            mistFin.addCurve(to: pt(34, -(W * 0.16)), control1: pt(110, W * 0.22), control2: pt(68, -(W * 0.02)))
            mistFin.closeSubpath()
            etherealWings.append((mistFin, Color(hex: 0xEAB949)))
            var kintsugi = Path()
            kintsugi.move(to: pt(6, -(W * 0.80)))
            kintsugi.addCurve(to: pt(88, W * 0.18), control1: pt(48, -(W * 0.52)), control2: pt(66, -12))
            kintsugi.addQuadCurve(to: pt(farU * 1.06, W * 0.92), control: pt(132, W * 0.56))
            energyRibbons.append((kintsugi, Color(hex: 0xF5C85B), 2.2))

        case "artnouveau":
            // Floating Iridescent Stained-Glass Plumes: asymmetrical whiplash S-ribbons enclosing luminous opal apertures
            primaryD.move(to: pt(-4, -(hE * 0.90)))
            primaryD.addCurve(to: pt(farU * 1.08, -(W * 0.58)), control1: pt(24, -(W * 1.26)), control2: pt(98, -(W * 1.20)))
            primaryD.addCurve(to: pt(28, -(W * 0.16)), control1: pt(114, -(W * 0.12)), control2: pt(68, W * 0.10))
            primaryD.addCurve(to: pt(-4, -(hE * 0.90)), control1: pt(8, -(W * 0.34)), control2: pt(0, -(hE * 0.60)))
            primaryD.closeSubpath()
            var p2 = Path()
            p2.move(to: pt(26, W * 0.58))
            p2.addCurve(to: pt(farU * 1.06, W * 0.78), control1: pt(68, W * 1.20), control2: pt(118, W * 1.12))
            p2.addCurve(to: pt(26, W * 0.58), control1: pt(110, W * 0.78), control2: pt(66, W * 0.68))
            p2.closeSubpath()
            planes.append((p2, false, accent))
            var opalLobe = Path()
            opalLobe.move(to: pt(40, -(W * 1.22)))
            opalLobe.addCurve(to: pt(farU * 1.12, -(W * 0.14)), control1: pt(102, -(W * 1.32)), control2: pt(farU * 1.14, -(W * 0.68)))
            opalLobe.addCurve(to: pt(40, -(W * 1.22)), control1: pt(116, -(W * 0.60)), control2: pt(76, -(W * 0.98)))
            opalLobe.closeSubpath()
            etherealWings.append((opalLobe, inlay))
            var whiplash = Path()
            whiplash.move(to: pt(12, -(W * 0.78)))
            whiplash.addCurve(to: pt(farU * 1.04, W * 0.76), control1: pt(92, -(W * 0.92)), control2: pt(42, W * 0.96))
            energyRibbons.append((whiplash, accent, 1.45))
            constellationNodes.append((pt(farU * 1.08, -(W * 0.58)), 3.2, inlay))
            constellationNodes.append((pt(farU * 1.06, W * 0.78), 3.0, accent))

        case "egyptian":
            // Levitating Winged Solar Horizon: detached falcon-wing monoliths + floating alabaster feather-blades + Usekh arcs
            primaryD.move(to: pt(6, -(hE * 0.80)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.86)), control1: pt(42, -(W * 1.22)), control2: pt(106, -(W * 1.14)))
            primaryD.addLine(to: pt(farU * 1.02, -(W * 0.36)))
            primaryD.addCurve(to: pt(6, -(hE * 0.80)), control1: pt(96, -(W * 0.50)), control2: pt(46, -(W * 0.56)))
            primaryD.closeSubpath()
            var wingB = Path()
            wingB.move(to: pt(6, hE * 0.80))
            wingB.addCurve(to: pt(farU * 1.06, W * 0.86), control1: pt(42, W * 1.22), control2: pt(106, W * 1.14))
            wingB.addLine(to: pt(farU * 1.02, W * 0.36))
            wingB.addCurve(to: pt(6, hE * 0.80), control1: pt(96, W * 0.50), control2: pt(46, W * 0.56))
            wingB.closeSubpath()
            planes.append((wingB, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var feather = Path()
                feather.move(to: pt(30, sgn * W * 1.06))
                feather.addCurve(to: pt(farU * 1.10, sgn * W * 1.08), control1: pt(76, sgn * W * 1.32), control2: pt(120, sgn * W * 1.26))
                feather.addLine(to: pt(farU * 1.02, sgn * W * 0.90))
                feather.addCurve(to: pt(30, sgn * W * 1.06), control1: pt(108, sgn * W * 1.06), control2: pt(68, sgn * W * 1.08))
                feather.closeSubpath()
                etherealWings.append((feather, accent))
                var ray = Path()
                ray.move(to: pt(16, sgn * hE * 0.82))
                ray.addCurve(to: pt(farU * 1.06, sgn * W * 0.62), control1: pt(62, sgn * W * 0.94), control2: pt(108, sgn * W * 0.82))
                energyRibbons.append((ray, accent, 1.15))
            }
            extraCircles.append((pt(body.rosetteU, 0), W * 0.82, accent.opacity(0.42), 1.0, true))

        case "artdeco":
            // Suspended Streamline Turbine Fins: 4 cantilevered aerodynamic louver blades + speedline filaments
            primaryD.move(to: pt(10, -(W * 0.90)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.92)), control1: pt(64, -(W * 1.20)), control2: pt(120, -(W * 1.12)))
            primaryD.addLine(to: pt(farU * 1.00, -(W * 0.52)))
            primaryD.addCurve(to: pt(10, -(W * 0.90)), control1: pt(112, -(W * 0.66)), control2: pt(64, -(W * 0.70)))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(10, W * 0.90))
            pBot.addCurve(to: pt(farU * 1.06, W * 0.92), control1: pt(64, W * 1.20), control2: pt(120, W * 1.12))
            pBot.addLine(to: pt(farU * 1.00, W * 0.52))
            pBot.addCurve(to: pt(10, W * 0.90), control1: pt(112, W * 0.66), control2: pt(64, W * 0.70))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var midBlade = Path()
                midBlade.move(to: pt(34, sgn * W * 0.44))
                midBlade.addLine(to: pt(farU * 1.04, sgn * W * 0.38))
                midBlade.addLine(to: pt(farU * 0.96, sgn * W * 0.18))
                midBlade.addLine(to: pt(44, sgn * W * 0.24))
                midBlade.closeSubpath()
                planes.append((midBlade, false, inlay))
                var outerBlade = Path()
                outerBlade.move(to: pt(38, sgn * W * 1.14)); outerBlade.addLine(to: pt(farU * 1.10, sgn * W * 1.12)); outerBlade.addLine(to: pt(farU * 1.04, sgn * W * 0.98)); outerBlade.addLine(to: pt(52, sgn * W * 1.00)); outerBlade.closeSubpath()
                etherealWings.append((outerBlade, accent))
                var speed = Path()
                speed.move(to: pt(22, sgn * W * 0.50)); speed.addLine(to: pt(farU * 1.12, sgn * W * 0.50))
                energyRibbons.append((speed, accent, 1.15))
            }

        case "african":
            // Sculptural Split Totemic Horns: opposing bold crescent monoliths + floating horn-wings + luminous eye-void
            primaryD.move(to: pt(6, -(W * 0.78)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.72)), control1: pt(48, -(W * 1.24)), control2: pt(110, -(W * 1.14)))
            primaryD.addCurve(to: pt(26, -(W * 0.30)), control1: pt(106, -(W * 0.72)), control2: pt(58, -(W * 0.68)))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(6, W * 0.78))
            pBot.addCurve(to: pt(farU * 1.06, W * 0.72), control1: pt(48, W * 1.24), control2: pt(110, W * 1.14))
            pBot.addCurve(to: pt(26, W * 0.30), control1: pt(106, W * 0.72), control2: pt(58, W * 0.68))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var horn = Path()
                horn.move(to: pt(34, sgn * W * 1.06))
                horn.addCurve(to: pt(farU * 1.10, sgn * W * 0.96), control1: pt(78, sgn * W * 1.32), control2: pt(122, sgn * W * 1.20))
                horn.addCurve(to: pt(34, sgn * W * 1.06), control1: pt(104, sgn * W * 0.96), control2: pt(68, sgn * W * 1.00))
                horn.closeSubpath()
                etherealWings.append((horn, inlay))
                var scar = Path()
                scar.move(to: pt(22, sgn * W * 0.56)); scar.addQuadCurve(to: pt(farU * 0.94, sgn * W * 0.54), control: pt(farU * 0.54, sgn * W * 0.80))
                lines.append((scar, inlay.opacity(0.62), 1.2, true))
            }
            var totemBridge = Path()
            totemBridge.move(to: pt(farU * 0.96, -(W * 0.72))); totemBridge.addQuadCurve(to: pt(farU * 0.96, W * 0.72), control: pt(farU * 1.16, 0))
            energyRibbons.append((totemBridge, accent, 1.4))

        case "iznik":
            // Floating Saz-Leaf Archipelagos: sweeping calligraphic turquoise-and-gold botanical blades in layered depth
            primaryD.move(to: pt(4, -(hE * 0.78)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.44)), control1: pt(42, -(W * 1.24)), control2: pt(112, -(W * 1.14)))
            primaryD.addCurve(to: pt(4, -(hE * 0.78)), control1: pt(106, -(W * 0.60)), control2: pt(52, -(W * 0.50)))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(4, hE * 0.78))
            pBot.addCurve(to: pt(farU * 1.06, W * 0.44), control1: pt(42, W * 1.24), control2: pt(112, W * 1.14))
            pBot.addCurve(to: pt(4, hE * 0.78), control1: pt(106, W * 0.60), control2: pt(52, W * 0.50))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var saz = Path()
                saz.move(to: pt(30, sgn * W * 0.94))
                saz.addCurve(to: pt(farU * 1.12, sgn * W * 0.78), control1: pt(78, sgn * W * 1.32), control2: pt(128, sgn * W * 1.16))
                saz.addCurve(to: pt(30, sgn * W * 0.94), control1: pt(108, sgn * W * 0.80), control2: pt(64, sgn * W * 0.86))
                saz.closeSubpath()
                etherealWings.append((saz, p.accentBlue))
                var vein = Path()
                vein.move(to: pt(14, sgn * W * 0.42)); vein.addCurve(to: pt(farU * 1.08, sgn * W * 0.62), control1: pt(64, sgn * W * 0.96), control2: pt(108, sgn * W * 0.84))
                energyRibbons.append((vein, p.accentBlue, 1.25))
            }

        case "mesopotamia":
            // Levitating Ziggurat Resonance Terraces: 3 stacked cantilevered astronomical terrace-arcs with air-gaps
            primaryD.move(to: pt(14, -(W * 1.02)))
            primaryD.addCurve(to: pt(farU * 1.04, -(W * 0.36)), control1: pt(80, -(W * 1.16)), control2: pt(128, -(W * 0.82)))
            primaryD.addLine(to: pt(farU * 1.00, -(W * 0.14)))
            primaryD.addCurve(to: pt(14, -(W * 0.64)), control1: pt(118, -(W * 0.46)), control2: pt(72, -(W * 0.72)))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(14, W * 1.02))
            pBot.addCurve(to: pt(farU * 1.04, W * 0.36), control1: pt(80, W * 1.16), control2: pt(128, W * 0.82))
            pBot.addLine(to: pt(farU * 1.00, W * 0.14))
            pBot.addCurve(to: pt(14, W * 0.64), control1: pt(118, W * 0.46), control2: pt(72, W * 0.72))
            pBot.closeSubpath()
            planes.append((pBot, true, accent))
            for sgn: CGFloat in [-1, 1] {
                var tier = Path()
                tier.move(to: pt(40, sgn * W * 1.20))
                tier.addCurve(to: pt(farU * 1.08, sgn * W * 0.72), control1: pt(92, sgn * W * 1.28), control2: pt(132, sgn * W * 1.02))
                tier.addLine(to: pt(farU * 1.02, sgn * W * 0.58))
                tier.addCurve(to: pt(40, sgn * W * 1.08), control1: pt(118, sgn * W * 0.90), control2: pt(80, sgn * W * 1.10))
                tier.closeSubpath()
                etherealWings.append((tier, accent))
                constellationNodes.append((pt(farU * 1.08, sgn * W * 0.72), 3.0, inlay))
            }
            var zAxis = Path()
            zAxis.move(to: pt(farU * 0.98, -(W * 0.72))); zAxis.addLine(to: pt(farU * 0.98, W * 0.72))
            energyRibbons.append((zAxis, inlay, 1.15))

        default: // arabesque — Deconstructed Orbital Astrolabe
            primaryD.move(to: pt(4, -(W * 0.96)))
            primaryD.addCurve(to: pt(farU * 1.06, -(W * 0.24)), control1: pt(58, -(W * 1.24)), control2: pt(122, -(W * 0.94)))
            primaryD.addCurve(to: pt(20, -(W * 0.40)), control1: pt(114, -(W * 0.52)), control2: pt(64, -(W * 0.64)))
            primaryD.closeSubpath()
            var pBot = Path()
            pBot.move(to: pt(20, W * 0.96))
            pBot.addCurve(to: pt(farU * 1.06, W * 0.36), control1: pt(70, W * 1.22), control2: pt(124, W * 0.98))
            pBot.addCurve(to: pt(30, W * 0.40), control1: pt(114, W * 0.58), control2: pt(70, W * 0.64))
            pBot.closeSubpath()
            planes.append((pBot, false, accent))
            var orbitalWing = Path()
            orbitalWing.move(to: pt(38, -(W * 1.20)))
            orbitalWing.addCurve(to: pt(farU * 1.10, -(W * 0.60)), control1: pt(92, -(W * 1.32)), control2: pt(136, -(W * 1.06)))
            orbitalWing.addCurve(to: pt(38, -(W * 1.20)), control1: pt(120, -(W * 0.88)), control2: pt(78, -(W * 1.08)))
            orbitalWing.closeSubpath()
            etherealWings.append((orbitalWing, inlay))
            var meridian = Path()
            meridian.move(to: pt(18, -(W * 0.98))); meridian.addCurve(to: pt(farU * 1.02, W * 0.92), control1: pt(body.rosetteU + 22, -(W * 0.36)), control2: pt(body.rosetteU - 18, W * 0.46))
            energyRibbons.append((meridian, accent, 1.3))
            extraCircles.append((pt(body.rosetteU, 0), W * 0.78, accent.opacity(0.54), 1.1, true))
            extraCircles.append((pt(body.rosetteU + 14, -4), W * 1.04, inlay.opacity(0.34), 0.9, false))
            constellationNodes.append((pt(body.rosetteU + W * 0.72, -(W * 0.32)), 3.6, accent))
            constellationNodes.append((pt(body.rosetteU - W * 0.56, W * 0.58), 3.2, inlay))
        }

        // 0. Volumetric dream-matter ambient under-aura radiating behind the floating sculpture
        let portalCenter = pt(body.rosetteU, 0)
        let haloR = max(farU, W) * (1.22 + CGFloat(breath) * 0.05 + CGFloat(pulseEnergy) * 0.16)
        ctx.fill(
            Path(ellipseIn: CGRect(x: portalCenter.x - haloR, y: portalCenter.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    accent.opacity(0.14 + breath * 0.05 + pulseEnergy * 0.18),
                    p.accentBlue.opacity(0.09 + breath * 0.04 + pulseEnergy * 0.12),
                    Color.clear
                ]),
                center: portalCenter,
                startRadius: 10,
                endRadius: haloR
            )
        )

        // 1. Cantilevered translucent dream-matter outer wings (subtle organic levitation in negative space)
        for (wIdx, (wing, rimColor)) in etherealWings.enumerated() {
            let phase = time * 0.52 + Double(wIdx) * 1.85
            let floatDx = CGFloat(cos(phase * 0.72)) * 1.4
            let floatDy = CGFloat(sin(phase)) * 2.2
            let wingShimmer = 0.5 + 0.5 * sin(phase * 1.35)
            ctx.drawLayer { wingLayer in
                wingLayer.translateBy(x: floatDx, y: floatDy)
                wingLayer.drawLayer { wShadow in
                    wShadow.translateBy(x: 2.5, y: 6.5 - floatDy * 0.35)
                    wShadow.fill(wing, with: .color(Color.black.opacity(0.17)))
                }
                wingLayer.fill(wing, with: .linearGradient(nebulaWingGrad, startPoint: pt(0, -W * 1.1), endPoint: pt(farU, W * 1.1)))
                wingLayer.stroke(wing, with: .color(rimColor.opacity(0.62 + wingShimmer * 0.14 + pulseEnergy * 0.24)), lineWidth: 1.1)
                wingLayer.stroke(wing, with: .color(Color.white.opacity(0.22 + wingShimmer * 0.12)), lineWidth: 0.55)
            }
        }

        // 2. Grounded contact shadow beneath primary dream-matter body
        let bodyFloatY = CGFloat(slowDrift) * 0.9
        ctx.drawLayer { shadowLayer in
            shadowLayer.translateBy(x: 2.2, y: 6.0 - bodyFloatY * 0.3)
            shadowLayer.fill(primaryD, with: .color(Color.black.opacity(0.36)))
        }

        // 3. Primary sculptural body in dream-matter nebular silk lacquer + gently flowing harmonic currents
        ctx.drawLayer { primaryLayer in
            primaryLayer.translateBy(x: 0, y: bodyFloatY)
            primaryLayer.fill(primaryD, with: .linearGradient(sbGrad, startPoint: pt(0, -W), endPoint: pt(farU, W)))
            primaryLayer.drawLayer { dreamLayer in
                dreamLayer.clip(to: primaryD)
                let auraR = max(farU, W) * (1.18 + CGFloat(breath) * 0.06)
                dreamLayer.fill(
                    Path(ellipseIn: CGRect(x: portalCenter.x - auraR, y: portalCenter.y - auraR, width: auraR * 2, height: auraR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            accent.opacity(0.25 + breath * 0.06 + pulseEnergy * 0.26),
                            inlay.opacity(0.13 + breath * 0.04 + pulseEnergy * 0.12),
                            p.accentBlue.opacity(0.11),
                            Color.clear
                        ]),
                        center: portalCenter,
                        startRadius: 8,
                        endRadius: auraR
                    )
                )
                // Flowing dream-silk harmonic currents drifting gently over time
                for idx in stride(from: -8, through: 8, by: 2) {
                    let frac = CGFloat(idx) / 9.0
                    let vPos = frac * W * 0.98 + CGFloat(sin(time * 0.48 + Double(idx) * 0.6)) * 1.8
                    let wave = CGFloat(sin(Double(idx) * 0.95 + time * 0.62)) * 12.5
                    var silk = Path()
                    silk.move(to: pt(-8, vPos))
                    silk.addCurve(
                        to: pt(farU + 10, vPos - wave * 0.35),
                        control1: pt(farU * 0.34, vPos + wave),
                        control2: pt(farU * 0.72, vPos - wave * 0.85)
                    )
                    let isLuminous = (idx % 4 == 0)
                    let silkPulse = 0.5 + 0.5 * sin(time * 0.85 + Double(idx) * 0.7)
                    dreamLayer.stroke(
                        silk,
                        with: .color((isLuminous ? inlay : Color.white).opacity(isLuminous ? (0.17 + silkPulse * 0.08 + pulseEnergy * 0.18) : (0.07 + silkPulse * 0.03))),
                        lineWidth: isLuminous ? 1.45 : 0.75
                    )
                }
                // Diagonal pearlescent satin sheen
                dreamLayer.fill(
                    primaryD,
                    with: .linearGradient(
                        Gradient(colors: [Color.white.opacity(0.22 + breath * 0.05), inlay.opacity(0.10), Color.clear, Color.black.opacity(0.22)]),
                        startPoint: pt(0, -W * 1.0),
                        endPoint: pt(farU * 0.95, W * 1.0)
                    )
                )
            }
            primaryLayer.stroke(primaryD, with: .color(accent.opacity((0.88 + breath * 0.08) * primaryOpacity)), lineWidth: 1.55)
            primaryLayer.stroke(primaryD, with: .color(Color.white.opacity(0.26 + breath * 0.08)), lineWidth: 0.7)
        }

        // 4. Floating counter-planes with subtle counter-phase levitation, satin sheen & contact shadow
        for (pIdx, (pl, useSB, strokeColor)) in planes.enumerated() {
            let pPhase = time * 0.46 + Double(pIdx + 1) * 2.15
            let plDy = CGFloat(sin(pPhase)) * 1.45
            let plDx = CGFloat(cos(pPhase * 0.7)) * 0.8
            ctx.drawLayer { plLayer in
                plLayer.translateBy(x: plDx, y: plDy)
                plLayer.drawLayer { plShadow in
                    plShadow.translateBy(x: 1.8, y: 4.5 - plDy * 0.35)
                    plShadow.fill(pl, with: .color(Color.black.opacity(0.25)))
                }
                if useSB {
                    plLayer.fill(pl, with: .linearGradient(sbGrad, startPoint: pt(0, -W), endPoint: pt(farU, W)))
                    plLayer.drawLayer { plGrain in
                        plGrain.clip(to: pl)
                        plGrain.fill(
                            pl,
                            with: .linearGradient(
                                Gradient(colors: [Color.white.opacity(0.18), inlay.opacity(0.06), Color.clear, Color.black.opacity(0.16)]),
                                startPoint: pt(0, -W),
                                endPoint: pt(farU, W)
                            )
                        )
                    }
                } else {
                    plLayer.fill(pl, with: .linearGradient(glassBGrad, startPoint: pt(farU, -W), endPoint: pt(0, W)))
                }
                if let strokeColor {
                    plLayer.stroke(pl, with: .color(strokeColor.opacity(0.82 + breath * 0.10)), lineWidth: 1.2)
                }
            }
        }

        // 4b. Suspended dark-crystal negative-space voids carved between split monoliths
        for (vIdx, (vPath, rimCol)) in voidCutouts.enumerated() {
            let vPulse = 0.5 + 0.5 * sin(time * 0.9 + Double(vIdx) * 1.7)
            ctx.fill(
                vPath,
                with: .radialGradient(
                    Gradient(colors: [Color(hex: 0x050304, alpha: 0.78), luth.ebonyDark.opacity(0.52), Color.clear]),
                    center: portalCenter,
                    startRadius: 2,
                    endRadius: W * 0.9
                )
            )
            ctx.stroke(vPath, with: .color(rimCol.opacity(0.58 + vPulse * 0.18 + pulseEnergy * 0.22)), lineWidth: 1.0)
        }

        // 4c. Glowing hyperbolic tension ribbons bridging split fragments with luminous shimmer
        for (rIdx, (rPath, rCol, rWidth)) in energyRibbons.enumerated() {
            let shimmer = 0.5 + 0.5 * sin(time * 1.25 + Double(rIdx) * 1.9)
            ctx.stroke(
                rPath,
                with: .color(rCol.opacity(0.20 + shimmer * 0.14 + pulseEnergy * 0.28)),
                style: StrokeStyle(lineWidth: rWidth * (3.1 + shimmer * 0.6), lineCap: .round)
            )
            ctx.stroke(
                rPath,
                with: .color(rCol.opacity(0.76 + shimmer * 0.14 + pulseEnergy * 0.12)),
                style: StrokeStyle(lineWidth: rWidth, lineCap: .round)
            )
            ctx.stroke(
                rPath,
                with: .color(Color.white.opacity(0.36 + shimmer * 0.18)),
                style: StrokeStyle(lineWidth: max(0.5, rWidth * 0.4), lineCap: .round)
            )
        }

        // 5. Luminous filigree lines, orbital rings & twinkling suspended star-nodes
        for (lp, lc, lw, dashed) in lines {
            if dashed {
                ctx.stroke(lp, with: .color(lc), style: StrokeStyle(lineWidth: lw, dash: [5, 4]))
            } else {
                ctx.stroke(lp, with: .color(lc), lineWidth: lw)
            }
        }

        for (cIdx, (cc, cr, cs, lw, dashed)) in extraCircles.enumerated() {
            let rScale = 1.0 + CGFloat(sin(time * 0.55 + Double(cIdx) * 1.4)) * 0.015
            let rad = cr * rScale
            let rect = CGRect(x: cc.x - rad, y: cc.y - rad, width: rad * 2, height: rad * 2)
            if dashed {
                ctx.stroke(Path(ellipseIn: rect), with: .color(cs), style: StrokeStyle(lineWidth: lw, dash: [5, 4], dashPhase: CGFloat(time * 6.0)))
            } else {
                ctx.stroke(Path(ellipseIn: rect), with: .color(cs), lineWidth: lw)
            }
        }

        for (nIdx, (nc, nr, ncol)) in constellationNodes.enumerated() {
            let twinkle = 0.5 + 0.5 * sin(time * 1.8 + Double(nIdx) * 2.35)
            let nodeDy = CGFloat(sin(time * 0.68 + Double(nIdx) * 1.9)) * 1.5
            let ptNode = CGPoint(x: nc.x, y: nc.y + nodeDy)
            let glowR = nr * (2.4 + CGFloat(twinkle) * 0.9 + CGFloat(pulseEnergy) * 1.2)
            ctx.fill(
                Path(ellipseIn: CGRect(x: ptNode.x - glowR, y: ptNode.y - glowR, width: glowR * 2, height: glowR * 2)),
                with: .radialGradient(Gradient(colors: [ncol.opacity(0.38 + twinkle * 0.26), Color.clear]), center: ptNode, startRadius: 0.5, endRadius: glowR)
            )
            ctx.fill(
                Path(ellipseIn: CGRect(x: ptNode.x - nr, y: ptNode.y - nr, width: nr * 2, height: nr * 2)),
                with: .color(Color(hex: 0xFFFDF8).opacity(0.84 + twinkle * 0.16))
            )
            ctx.stroke(
                Path(ellipseIn: CGRect(x: ptNode.x - nr, y: ptNode.y - nr, width: nr * 2, height: nr * 2)),
                with: .color(ncol),
                lineWidth: 1.0
            )
        }

        // 6. Render clickable acoustic focal aperture
        drawArtisticAcousticFocal(
            ctx: &ctx,
            formId: opt.id,
            palette: p,
            body: body,
            focalRadius: focalRadius,
            pulseEnergy: pulseEnergy,
            time: time
        )
    }

    // MARK: - 5. Exact Web renderArtisticAcousticFocal

    public static func drawArtisticAcousticFocal(
        ctx: inout GraphicsContext,
        formId: String,
        palette p: SayrPalette,
        body: SculpturalBodyFrame,
        focalRadius R: CGFloat,
        pulseEnergy: Double,
        time: Double = 0.0
    ) {
        let luth = p.luthier
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let fU = body.rosetteU
        let focalPt = body.pt(fU, 0)
        let W = body.maxHalfPerp
        let pt: (CGFloat, CGFloat) -> CGPoint = { body.pt($0, $1) }
        let pulse = CGFloat(min(1.0, max(0.0, pulseEnergy)))
        let cavityGrad = Gradient(colors: [Color(hex: 0x050302, alpha: 0.94), Color(hex: 0x110B08, alpha: 0.88), luth.ebony.opacity(0.72)])

        if pulse > 0.05 {
            let rippleR = R * (1.22 + (1.0 - pulse) * 0.65)
            ctx.stroke(Path(ellipseIn: CGRect(x: focalPt.x - rippleR, y: focalPt.y - rippleR, width: rippleR * 2, height: rippleR * 2)), with: .color(accent.opacity(Double(pulse) * 0.55)), lineWidth: 1.5)
        }

        switch formId {
        case "arabesque":
            let r1 = R * 1.08
            ctx.fill(Path(ellipseIn: CGRect(x: focalPt.x - r1, y: focalPt.y - r1, width: r1 * 2, height: r1 * 2)), with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: r1))
            ctx.stroke(Path(ellipseIn: CGRect(x: focalPt.x - r1, y: focalPt.y - r1, width: r1 * 2, height: r1 * 2)), with: .color(accent), lineWidth: 1.5)
            let ex = body.pt(fU - 6, 7)
            let r2 = R * 0.70
            ctx.stroke(Path(ellipseIn: CGRect(x: ex.x - r2, y: ex.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(inlay.opacity(0.78)), lineWidth: 1.05)
            let st = starPath(center: focalPt, points: 8, outerR: R * 0.90, innerR: R * 0.40)
            ctx.fill(st, with: .color(accent.opacity(0.14)))
            ctx.stroke(st, with: .color(accent), lineWidth: 0.95)

        case "safavid":
            let st = starPath(center: focalPt, points: 12, outerR: R * 1.16, innerR: R * 0.86)
            ctx.fill(st, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: R * 1.16))
            ctx.stroke(st, with: .color(accent), lineWidth: 1.5)
            let st2 = starPath(center: focalPt, points: 12, outerR: R * 0.72, innerR: R * 0.44, rotation: .pi / 12.0)
            ctx.stroke(st2, with: .color(inlay.opacity(0.82)), lineWidth: 1.05)
            ctx.stroke(Path(ellipseIn: CGRect(x: focalPt.x - R * 0.34, y: focalPt.y - R * 0.34, width: R * 0.68, height: R * 0.68)), with: .color(accent), lineWidth: 0.95)

        case "khatam":
            let st = starPath(center: focalPt, points: 16, outerR: R * 1.18, innerR: R * 0.82)
            ctx.fill(st, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: R * 1.18))
            ctx.stroke(st, with: .color(inlay), lineWidth: 1.35)
            ctx.stroke(starPath(center: focalPt, points: 8, outerR: R * 0.78, innerR: R * 0.46), with: .color(accent), lineWidth: 1.15)
            ctx.stroke(starPath(center: focalPt, points: 8, outerR: R * 0.78, innerR: R * 0.46, rotation: .pi / 8.0), with: .color(inlay.opacity(0.75)), lineWidth: 0.9)

        case "baroque":
            let r1 = R * 1.14
            ctx.fill(Path(ellipseIn: CGRect(x: focalPt.x - r1, y: focalPt.y - r1, width: r1 * 2, height: r1 * 2)), with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: r1))
            ctx.stroke(Path(ellipseIn: CGRect(x: focalPt.x - r1, y: focalPt.y - r1, width: r1 * 2, height: r1 * 2)), with: .color(accent), lineWidth: 1.65)
            let r2 = R * 0.92
            ctx.stroke(Path(ellipseIn: CGRect(x: focalPt.x - r2, y: focalPt.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(inlay), style: StrokeStyle(lineWidth: 1.0, dash: [4, 3]))
            ctx.stroke(starPath(center: focalPt, points: 6, outerR: R * 0.78, innerR: R * 0.36), with: .color(accent), lineWidth: 1.1)
            ctx.stroke(starPath(center: focalPt, points: 6, outerR: R * 0.78, innerR: R * 0.36, rotation: .pi / 6.0), with: .color(inlay.opacity(0.78)), lineWidth: 0.9)

        case "zellij":
            let sq = R * 1.44
            let s1 = Path(roundedRect: CGRect(x: focalPt.x - sq * 0.5, y: focalPt.y - sq * 0.5, width: sq, height: sq), cornerRadius: 2.5)
            let s2 = rotatedRectPath(center: focalPt, size: sq, angle: .pi / 4.0)
            ctx.fill(s1, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: sq))
            ctx.stroke(s1, with: .color(accent), lineWidth: 1.45)
            ctx.fill(s2, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: sq))
            ctx.stroke(s2, with: .color(accent), lineWidth: 1.45)
            ctx.stroke(starPath(center: focalPt, points: 8, outerR: R * 0.62, innerR: R * 0.38), with: .color(inlay), lineWidth: 1.05)

        case "kufic":
            for (scale, color, lw) in [(1.88, accent, 1.55), (1.32, inlay, 1.2), (0.76, accent, 1.1)] {
                let s = R * scale
                let rect = CGRect(x: focalPt.x - s * 0.5, y: focalPt.y - s * 0.5, width: s, height: s)
                if scale > 1.8 {
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 2), with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: s))
                }
                ctx.stroke(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(color), lineWidth: lw)
            }

        case "vanguarda":
            var tri = Path()
            tri.move(to: pt(fU - 18, -54))
            tri.addCurve(to: pt(fU - 12, 32), control1: pt(fU + 38, -52), control2: pt(fU + 38, 22))
            tri.closeSubpath()
            ctx.fill(tri, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: R * 1.4))
            ctx.stroke(tri, with: .color(accent), lineWidth: 1.45)
            var quad = Path()
            quad.move(to: pt(fU - 28, -4)); quad.addLine(to: pt(fU + 22, -34)); quad.addLine(to: pt(fU + 26, 22)); quad.addLine(to: pt(fU - 22, 46)); quad.closeSubpath()
            ctx.fill(quad, with: .color(accent.opacity(0.18)))
            ctx.stroke(quad, with: .color(accent), lineWidth: 1.05)
            let dot = pt(fU + 6, -12)
            ctx.fill(Path(ellipseIn: CGRect(x: dot.x - 4.5, y: dot.y - 4.5, width: 9, height: 9)), with: .color(inlay.opacity(0.86)))

        case "ukiyoe":
            var moon = Path()
            moon.move(to: pt(fU - 14, -62))
            moon.addCurve(to: pt(fU - 12, 22), control1: pt(fU + 32, -50), control2: pt(fU + 34, 8))
            moon.addCurve(to: pt(fU - 14, -62), control1: pt(fU + 12, 0), control2: pt(fU + 10, -38))
            moon.closeSubpath()
            ctx.fill(moon, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: R * 1.5))
            ctx.stroke(moon, with: .color(Color(hex: 0xEAB949)), lineWidth: 1.45)

        case "artdeco":
            var fan = Path()
            fan.move(to: pt(fU - 28, -52))
            fan.addCurve(to: pt(fU + 42, 0), control1: pt(fU + 22, -56), control2: pt(fU + 42, -24))
            fan.addCurve(to: pt(fU - 28, 52), control1: pt(fU + 42, 24), control2: pt(fU + 22, 56))
            fan.addCurve(to: pt(fU - 28, -52), control1: pt(fU - 12, 22), control2: pt(fU - 12, -22))
            fan.closeSubpath()
            ctx.fill(fan, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: R * 1.5))
            ctx.stroke(fan, with: .color(accent), lineWidth: 1.45)
            for (idx, vOff) in [-36, -24, -12, 0, 12, 24, 36].enumerated() {
                let reach = sqrt(max(120.0, 52.0 * 52.0 - Double(vOff * vOff))) * 0.56
                var l = Path()
                l.move(to: pt(fU - CGFloat(reach) * 0.48, CGFloat(vOff)))
                l.addLine(to: pt(fU + CGFloat(reach) * 0.86, CGFloat(vOff)))
                ctx.stroke(l, with: .color(idx % 2 == 0 ? accent : inlay), lineWidth: idx % 2 == 0 ? 1.6 : 0.9)
            }

        case "african":
            var eye = Path()
            eye.move(to: pt(fU, -(W * 0.54)))
            eye.addCurve(to: pt(fU, W * 0.54), control1: pt(fU + 28, -(W * 0.22)), control2: pt(fU + 28, W * 0.22))
            eye.addCurve(to: pt(fU, -(W * 0.54)), control1: pt(fU - 22, W * 0.22), control2: pt(fU - 22, -(W * 0.22)))
            eye.closeSubpath()
            ctx.fill(eye, with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: R * 1.6))
            ctx.stroke(eye, with: .color(accent), lineWidth: 1.5)

        default:
            let r1 = R * 0.98
            ctx.fill(Path(ellipseIn: CGRect(x: focalPt.x - r1, y: focalPt.y - r1, width: r1 * 2, height: r1 * 2)), with: .radialGradient(cavityGrad, center: focalPt, startRadius: 2, endRadius: r1))
            ctx.stroke(Path(ellipseIn: CGRect(x: focalPt.x - r1, y: focalPt.y - r1, width: r1 * 2, height: r1 * 2)), with: .color(accent), lineWidth: 1.6)
            let r2 = R * 0.60
            ctx.fill(Path(ellipseIn: CGRect(x: focalPt.x - r2, y: focalPt.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(accent.opacity(0.22)))
            ctx.stroke(Path(ellipseIn: CGRect(x: focalPt.x - r2, y: focalPt.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(inlay), lineWidth: 1.0)
        }

        // Volumetric dream-matter acoustic portal: breathing concentric light rings + starlight vortex
        let focalBreath = 0.5 + 0.5 * sin(time * 0.85)
        let outerHaloR = R * (1.26 + CGFloat(focalBreath) * 0.08 + pulse * 0.34)
        ctx.fill(
            Path(ellipseIn: CGRect(x: focalPt.x - outerHaloR, y: focalPt.y - outerHaloR, width: outerHaloR * 2, height: outerHaloR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    accent.opacity(0.38 + focalBreath * 0.09 + Double(pulse) * 0.32),
                    p.accentBlue.opacity(0.13 + focalBreath * 0.05 + Double(pulse) * 0.16),
                    Color.clear
                ]),
                center: focalPt,
                startRadius: 2.0,
                endRadius: outerHaloR
            )
        )
        for (rIdx, ringScale) in [CGFloat(0.58), CGFloat(0.82)].enumerated() {
            let ringBreath = CGFloat(sin(time * 0.95 + Double(rIdx) * 1.4)) * 0.03
            let rr = R * (ringScale + ringBreath) * (1.0 + pulse * 0.08)
            ctx.stroke(
                Path(ellipseIn: CGRect(x: focalPt.x - rr, y: focalPt.y - rr, width: rr * 2, height: rr * 2)),
                with: .color(inlay.opacity(0.24 + focalBreath * 0.08 + Double(pulse) * 0.32)),
                lineWidth: 0.9
            )
        }
        var rimSpec = Path()
        let arcSpin = sin(time * 0.45) * 8.0
        rimSpec.addArc(center: focalPt, radius: R * 0.96, startAngle: .degrees(200 + arcSpin), endAngle: .degrees(325 + arcSpin), clockwise: false)
        ctx.stroke(rimSpec, with: .color(Color.white.opacity(0.36 + focalBreath * 0.08)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

        // Luminous starlight portal core
        let coreR: CGFloat = 5.0 + CGFloat(focalBreath) * 0.7 + pulse * 2.2
        ctx.fill(
            Path(ellipseIn: CGRect(x: focalPt.x - coreR, y: focalPt.y - coreR, width: coreR * 2, height: coreR * 2)),
            with: .radialGradient(
                Gradient(colors: [Color(hex: 0xFFFDF8), accent, accent.opacity(0.18)]),
                center: CGPoint(x: focalPt.x - 1.0, y: focalPt.y - 1.0),
                startRadius: 0.4,
                endRadius: coreR
            )
        )
    }

    // MARK: - 6. Exact Web renderArtisticNeckDress (Inlay Filetes & Smooth 10q Dissolution)

    public static func drawArtisticNeckDress(
        ctx: inout GraphicsContext,
        formId: String,
        palette p: SayrPalette,
        nutX: CGFloat,
        endX: CGFloat,
        nutTop: CGFloat,
        nutBot: CGFloat,
        endTop: CGFloat,
        endBot: CGFloat,
        dir: CGFloat = 1.0
    ) {
        let luth = p.luthier
        let accent = luth.rosetteRing
        let inlay = luth.inlayStripe
        let inset: CGFloat = 3.0
        let a1 = nutTop + inset
        let a2 = endTop + inset
        let b1 = nutBot - inset
        let b2 = endBot - inset
        let midAx = (nutX + endX) * 0.52

        if ["artnouveau", "vanguarda", "ukiyoe", "bauhaus", "tezhip", "baroque"].contains(formId) {
            var topF = Path()
            topF.move(to: CGPoint(x: nutX, y: a1))
            topF.addQuadCurve(to: CGPoint(x: endX, y: a2), control: CGPoint(x: midAx, y: (a1 + a2) * 0.5 - 2.2))
            ctx.stroke(topF, with: .color(accent.opacity(0.68)), lineWidth: 1.25)
            var botF = Path()
            botF.move(to: CGPoint(x: nutX, y: b1))
            botF.addQuadCurve(to: CGPoint(x: endX, y: b2), control: CGPoint(x: midAx, y: (b1 + b2) * 0.5 + 1.0))
            ctx.stroke(botF, with: .color(inlay.opacity(0.42)), lineWidth: 0.80)
        } else {
            var topF = Path(); topF.move(to: CGPoint(x: nutX, y: a1)); topF.addLine(to: CGPoint(x: endX, y: a2))
            ctx.stroke(topF, with: .color(inlay.opacity(0.44)), lineWidth: 0.90)
            var botF = Path(); botF.move(to: CGPoint(x: nutX, y: b1)); botF.addLine(to: CGPoint(x: endX, y: b2))
            ctx.stroke(botF, with: .color(inlay.opacity(0.44)), lineWidth: 0.90)
        }

        // Subtle ebony wood grain & satin upper bevel along fingerboard
        for g in 1...7 {
            if g == 4 { continue } // Nunca desenhar linha central que conflite com inlays e escala
            let frac = CGFloat(g) / 8.0
            let yStart = nutTop + (nutBot - nutTop) * frac
            let yFinish = endTop + (endBot - endTop) * frac
            var grain = Path()
            grain.move(to: CGPoint(x: nutX + 4, y: yStart))
            grain.addLine(to: CGPoint(x: endX - 2, y: yFinish))
            ctx.stroke(grain, with: .color(Color.black.opacity(g % 2 == 0 ? 0.08 : 0.13)), lineWidth: 0.72)
        }
        var topBevel = Path()
        topBevel.move(to: CGPoint(x: nutX, y: nutTop + 0.8))
        topBevel.addLine(to: CGPoint(x: endX, y: endTop + 0.8))
        ctx.stroke(topBevel, with: .color(Color.white.opacity(0.16)), lineWidth: 1.0)
        var botBevel = Path()
        botBevel.move(to: CGPoint(x: nutX, y: nutBot - 0.8))
        botBevel.addLine(to: CGPoint(x: endX, y: endBot - 0.8))
        ctx.stroke(botBevel, with: .color(Color.black.opacity(0.45)), lineWidth: 1.2)

        // Smooth liquid-gold dream dissolution at 10q
        let centerY = (endTop + endBot) * 0.5
        let endHalf = abs(endBot - endTop) * 0.5
        let waveOut: CGFloat = 26
        let asym: CGFloat = ["vanguarda", "artnouveau", "ukiyoe", "bauhaus"].contains(formId) ? 12 : 0
        var dissolve = Path()
        dissolve.move(to: CGPoint(x: endX - dir * 2, y: endTop))
        dissolve.addCurve(
            to: CGPoint(x: endX + dir * (waveOut * 0.65), y: endBot),
            control1: CGPoint(x: endX + dir * (waveOut + asym), y: centerY - endHalf * 0.54),
            control2: CGPoint(x: endX + dir * (waveOut * 0.25), y: centerY + endHalf * 0.16)
        )
        dissolve.addLine(to: CGPoint(x: endX - dir * 2, y: endBot))
        dissolve.closeSubpath()
        ctx.fill(
            dissolve,
            with: .linearGradient(
                Gradient(colors: [luth.ebony.opacity(0.84), accent.opacity(0.24), luth.ebony.opacity(0)]),
                startPoint: CGPoint(x: endX, y: centerY),
                endPoint: CGPoint(x: endX + dir * (waveOut + asym), y: centerY)
            )
        )
        var dissolveLip = Path()
        dissolveLip.move(to: CGPoint(x: endX - dir * 1, y: endTop))
        dissolveLip.addCurve(
            to: CGPoint(x: endX + dir * (waveOut * 0.65), y: endBot),
            control1: CGPoint(x: endX + dir * (waveOut + asym), y: centerY - endHalf * 0.54),
            control2: CGPoint(x: endX + dir * (waveOut * 0.25), y: centerY + endHalf * 0.16)
        )
        ctx.stroke(dissolveLip, with: .color(accent.opacity(0.42)), lineWidth: 1.0)
    }

    // MARK: - 7. Iqa' Wheel Aura (Preserved for IqaPortalView)

    public static func drawAbstractIqaAura(
        ctx: inout GraphicsContext,
        formId: String,
        palette: SayrPalette,
        center: CGPoint,
        radius: CGFloat,
        pulse: CGFloat
    ) {
        let opt = SayrArtisticFormCatalog.option(for: formId)
        let r = radius * (1.0 + pulse * 0.04)
        let strokeColor = palette.brass.opacity(0.28 + Double(pulse) * 0.25)

        switch opt.id {
        case "khatam", "mesopotamia":
            let hex = polygonPath(center: center, rx: r * 1.14, ry: r * 1.14, sides: 6, rotation: 0)
            ctx.stroke(hex, with: .color(strokeColor), lineWidth: 1.1)
        case "zellij", "artdeco":
            let sq1 = polygonPath(center: center, rx: r * 1.15, ry: r * 1.15, sides: 4, rotation: 0)
            let sq2 = polygonPath(center: center, rx: r * 1.15, ry: r * 1.15, sides: 4, rotation: .pi / 4)
            ctx.stroke(sq1, with: .color(strokeColor), lineWidth: 1.0)
            ctx.stroke(sq2, with: .color(palette.accentBlue.opacity(0.22)), lineWidth: 1.0)
        case "kufic", "bauhaus", "vanguarda":
            let box = CGRect(x: center.x - r * 1.12, y: center.y - r * 1.12, width: r * 2.24, height: r * 2.24)
            ctx.stroke(Path(roundedRect: box, cornerRadius: 8), with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.0, dash: [8, 6]))
        default:
            let ring = Path(ellipseIn: CGRect(x: center.x - r * 1.14, y: center.y - r * 1.14, width: r * 2.28, height: r * 2.28))
            ctx.stroke(ring, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.0, dash: [5, 5]))
        }
    }

    // MARK: - Geometric Path Helpers

    static func starPath(center: CGPoint, points pts: Int, outerR: CGFloat, innerR: CGFloat, rotation: Double = -.pi / 2.0) -> Path {
        var path = Path()
        for i in 0..<(pts * 2) {
            let r = (i % 2 == 0) ? outerR : innerR
            let a = rotation + (Double(i) * .pi) / Double(pts)
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * r, y: center.y + CGFloat(sin(a)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    static func rotatedRectPath(center: CGPoint, size: CGFloat, angle: Double) -> Path {
        let h = size * 0.5
        let corners = [CGPoint(x: -h, y: -h), CGPoint(x: h, y: -h), CGPoint(x: h, y: h), CGPoint(x: -h, y: h)]
        let c = CGFloat(cos(angle))
        let s = CGFloat(sin(angle))
        var path = Path()
        for (idx, p) in corners.enumerated() {
            let rot = CGPoint(x: center.x + p.x * c - p.y * s, y: center.y + p.x * s + p.y * c)
            if idx == 0 { path.move(to: rot) } else { path.addLine(to: rot) }
        }
        path.closeSubpath()
        return path
    }

    static func polygonPath(center: CGPoint, rx: CGFloat, ry: CGFloat, sides: Int, rotation: Double) -> Path {
        var path = Path()
        for i in 0..<sides {
            let a = rotation + (Double(i) / Double(sides)) * .pi * 2.0
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * rx, y: center.y + CGFloat(sin(a)) * ry)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}
