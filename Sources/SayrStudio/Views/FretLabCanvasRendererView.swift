import SwiftUI

extension FretLabPortalView {
    // MARK: - Exact 1:1 Web SVG Abstract Guitar Renderer (1120 × 430)

    func drawVirtualGuitar(
        ctx: inout GraphicsContext,
        now: TimeInterval,
        palette p: SayrPalette,
        entity: ActiveEntitySnapshot,
        tuning: InstrumentTuning,
        formId: String,
        hoverVirtual: CGPoint?
    ) {
        let luth = p.luthier
        let count = tuning.openQuarterTones.count
        let nutHH = vHalfH(atX: vNutX, stringCount: count)
        let endHH = vHalfH(atX: vNeckEndX, stringCount: count)
        let nodeR = effectiveNodeRadius(forStringCount: count)
        let mScale = markerScale(forStringCount: count)

        let recentVib = state.guitarVibrations.map { max(0.0, 1.0 - (now - $0.startedAt) / 1.4) }.max() ?? 0.0
        let rmsLift = min(1.0, Double(state.dspRmsLevel) * 2.0)
        let pulseEnergy = max(rmsLift, state.droneEnabled ? max(recentVib, 0.25 + 0.14 * sin(now * 2.4)) : recentVib)

        // 1. Exact Web Soundboard + Volumetric Dream-Matter Acoustic Portal
        let body = SculpturalBodyFrame(
            dir: 1.0,
            axisOrigin: vNeckEndX,
            farAxis: vFarX,
            centerPerp: vCenterY,
            neckHalfEnd: endHH,
            maxHalfPerp: vMaxHalfPerp,
            rosetteU: vPickupX - vNeckEndX
        )
        SayrGuitarFormRenderer.drawGuitarSoundboard(
            ctx: &ctx,
            formId: formId,
            palette: p,
            body: body,
            focalRadius: vFocalR,
            pulseEnergy: pulseEnergy,
            time: now
        )

        // 2. Differentiated Sculptural Guitar Headstock + 6/7/8 Clickable Tuning Jewels
        let stringNutYs = (0..<count).map { vStringY(index: $0, total: count, atX: vNutX) }
        let stringLabels = (0..<count).map { MicrotonalTheory.pitchClassLabel(forQuarterTone: tuning.openQuarterTones[$0]) }
        let openStates: [SayrOpenStringScaleState]
        if entity.mode == .free {
            openStates = []
        } else {
            let steps24 = Set(entity.steps24)
            let targetSteps24 = (state.showIntiqalOverlay && entity.mode == .maqam) ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
            let ghammazRel = entity.steps24.contains(entity.ghammazQ) ? entity.ghammazQ : (entity.steps24.contains(14) ? 14 : (entity.steps24.contains(10) ? 10 : -1))
            let openInFocus = fretInFocusRange(0)
            openStates = (0..<count).map { i in
                let absQ = tuning.openQuarterTones[i]
                let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                let exactInScale = steps24.contains(relQ)
                let microBendMatch = !exactInScale && steps24.contains((relQ + 1) % 24)
                let inCurrent = exactInScale || microBendMatch
                let inTarget = targetSteps24.contains(relQ) || targetSteps24.contains((relQ + 1) % 24)
                let pc12 = (((absQ / 2) % 12) + 12) % 12
                let isRoot = (relQ == entity.activeRootOffsetQ)
                let isGhammaz = (relQ == ghammazRel && !isRoot)
                let isPivot = state.showIntiqalOverlay && entity.mode == .maqam && inCurrent && inTarget
                let isSympathetic = (state.fretLastPluckedPitchClass == pc12)
                let isChordTone = inCurrent && (state.highlightedChordSteps.contains(relQ) || entity.mode == .chord || entity.mode == .cadence)
                let isVoicingMatch = state.activeGuitarVoicing.map { i < $0.fretsByString.count && $0.fretsByString[i] == 0 } ?? false
                let clarity = FretLabFingeringEngine.clarityOpacity(
                    mode: state.fretClarityMode,
                    relativeQ: relQ,
                    ghammazQ: ghammazRel,
                    emphasisSteps: state.currentMaqam.emphasisSteps
                )
                let badge: String? = inCurrent
                    ? (state.neckLabelMode == .notes ? (microBendMatch ? "↓" : nil) : formattedLabel(absQ: absQ, relQ: relQ, entity: entity, isBend: microBendMatch))
                    : nil
                return SayrOpenStringScaleState(
                    scaleActive: true,
                    inScale: inCurrent,
                    inFocus: openInFocus,
                    isRoot: isRoot,
                    isGhammaz: isGhammaz,
                    isMicro: microBendMatch,
                    isIntiqalTarget: inTarget,
                    isPivot: isPivot,
                    isChordTone: isChordTone,
                    isSympathetic: isSympathetic,
                    isVoicingMatch: isVoicingMatch,
                    badgeText: badge,
                    clarityOpacity: clarity
                )
            }
        }
        let head = SculpturalHeadFrame(
            nutAxis: vNutX,
            openAxis: vNutX - 8,
            awayDir: -1.0,
            availAxis: vNutX - 24,
            centerPerp: vCenterY,
            nutHalfW: nutHH
        )
        _ = SayrGuitarFormRenderer.drawGuitarHeadstock(
            ctx: &ctx,
            formId: formId,
            palette: p,
            head: head,
            stringNutYs: stringNutYs,
            stringLabels: stringLabels,
            activeIndex: recentVib > 0.15 ? state.fretLastPluckedString : -1,
            nodeRadius: nodeR,
            openStringStates: openStates,
            colorblindActive: state.colorblindMode.isEnabled,
            isLeftHanded: state.leftHandedMode
        )

        // 3. Detailed Tapered Liquid-Obsidian Silk Fingerboard
        var fb = Path()
        fb.move(to: CGPoint(x: vNutX, y: vCenterY - nutHH))
        fb.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY - endHH))
        fb.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY + endHH))
        fb.addLine(to: CGPoint(x: vNutX, y: vCenterY + nutHH))
        fb.closeSubpath()
        ctx.fill(
            fb,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyDark, luth.ebonyLight, luth.ebony, luth.ebonyDark]),
                startPoint: CGPoint(x: vNutX, y: vCenterY - endHH),
                endPoint: CGPoint(x: vNutX, y: vCenterY + endHH)
            )
        )
        SayrArtisticFormRenderer.drawArtisticNeckDress(
            ctx: &ctx,
            formId: formId,
            palette: p,
            nutX: vNutX,
            endX: vNeckEndX,
            nutTop: vCenterY - nutHH,
            nutBot: vCenterY + nutHH,
            endTop: vCenterY - endHH,
            endBot: vCenterY + endHH,
            dir: 1.0
        )

        // Fase 4C: Dream-Matter Silk Curvature, Flowing Harmonic Veins & Cursor-Reactive Pearlescence
        SayrDreamLuthierPrimitives.drawDreamNeckOverlay(
            ctx: &ctx,
            neckPath: fb,
            nutX: vNutX,
            endX: vNeckEndX,
            nutTop: vCenterY - nutHH,
            nutBot: vCenterY + nutHH,
            endTop: vCenterY - endHH,
            endBot: vCenterY + endHH,
            hoverVirtual: hoverVirtual,
            now: now,
            energy: pulseEnergy,
            palette: p
        )

        // PESTANA label above nut (1:1 Web FretLab guide)
        drawUnflippedText(
            ctx: &ctx,
            text: "PESTANA",
            font: .system(size: 9.0, weight: .bold, design: .monospaced),
            color: p.brass.opacity(0.88),
            at: CGPoint(x: vNutX + 16, y: vCenterY - nutHH - 13)
        )

        // Active Position Highlight Window (when clarity == .position and no CAGED/3NPS box active)
        if entity.mode != .free && state.fretDisplayClarityMode == .position && state.activeFretBox == nil {
            let x0 = state.fretWindowStart == 0 ? (vNutX - 12) : vFretX(state.fretWindowStart - 1)
            let x1 = vFretX(min(fretCount, state.fretWindowStart + state.fretWindowSpan))
            let hhTop = max(vHalfH(atX: max(vNutX, x0), stringCount: count), vHalfH(atX: min(vNeckEndX, x1), stringCount: count))
            let winRect = CGRect(x: x0, y: vCenterY - hhTop - 6, width: max(36, x1 - x0), height: hhTop * 2 + 12)
            ctx.fill(Path(roundedRect: winRect, cornerRadius: 10), with: .color(p.brass.opacity(0.065)))
            ctx.stroke(Path(roundedRect: winRect, cornerRadius: 10), with: .color(p.brass.opacity(0.46)), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
            let endF = min(fretCount, state.fretWindowStart + state.fretWindowSpan)
            drawUnflippedText(
                ctx: &ctx,
                text: state.fretWindowStart == 0 ? "Posição Aberta (0–\(endF))" : "Posição (\(state.fretWindowStart)–\(endF))",
                font: .system(size: 9.5, weight: .bold, design: .monospaced),
                color: p.brass,
                at: CGPoint(x: winRect.midX, y: winRect.minY - 12)
            )
        }

        // Plane 3: Real-Guitar Fret Inlays (decoupled from themes, user-selectable in Braço & Forma) + Top 4-point star guides
        let inlayFrets = [3, 5, 7, 9, 12, 15, 17, 19, 21, 24].filter { $0 <= fretCount }
        let numberedFrets = [1, 3, 5, 7, 9, 12, 15, 17, 19, 21, 24].filter { $0 <= fretCount }
        drawFretInlays(
            ctx: &ctx,
            style: state.fretInlayStyle,
            fretCount: fretCount,
            inlayFrets: inlayFrets,
            stringCount: count,
            luth: luth,
            palette: p
        )
        for dotFret in inlayFrets {
            let cx = vFretCenterX(dotFret)
            let hh = vHalfH(atX: cx, stringCount: count)
            let isOctave = (dotFret == 12 || dotFret == 24)
            // Top 4-point star guide above fretboard edge (1:1 Web Atelier)
            SayrFretboardCanvasHelpers.drawFourPointStar(
                ctx: &ctx,
                center: CGPoint(x: cx, y: vCenterY - hh - 9),
                outerR: isOctave ? 5.8 : 4.6,
                innerR: 1.8,
                color: isOctave ? p.brass.opacity(0.94) : luth.sadaf.opacity(0.84)
            )
        }

        // Plane 4: Crisp thin metallic fret wires + optional 24-TET dashed micro-frets
        for f in 1...fretCount {
            let fx = vFretX(f)
            let hh = vHalfH(atX: fx, stringCount: count)
            let wireW: CGFloat = f >= 18 ? 1.15 : 1.55
            let isOctaveFret = (f == 12 || f == 24)

            if state.fretMicroMode == .frets24 {
                let mx = vFretCenterX(f)
                let mhh = vHalfH(atX: mx, stringCount: count)
                var mLine = Path()
                mLine.move(to: CGPoint(x: mx, y: vCenterY - mhh + 2.0))
                mLine.addLine(to: CGPoint(x: mx, y: vCenterY + mhh - 2.0))
                ctx.stroke(mLine, with: .color(p.micro.opacity(0.28)), style: StrokeStyle(lineWidth: 0.9, dash: [3, 4]))
            }

            var fretShadow = Path()
            fretShadow.move(to: CGPoint(x: fx + 1.0, y: vCenterY - hh + 2.0))
            fretShadow.addLine(to: CGPoint(x: fx + 1.0, y: vCenterY + hh - 2.0))
            ctx.stroke(fretShadow, with: .color(Color.black.opacity(0.32)), lineWidth: wireW + 0.4)

            var wire = Path()
            wire.move(to: CGPoint(x: fx, y: vCenterY - hh + 1.5))
            wire.addLine(to: CGPoint(x: fx, y: vCenterY + hh - 1.5))
            ctx.stroke(
                wire,
                with: .color(isOctaveFret ? p.brass.opacity(0.78) : Color(hex: 0xC8D4E0, alpha: 0.68)),
                lineWidth: wireW
            )

            var crest = Path()
            crest.move(to: CGPoint(x: fx - 0.35, y: vCenterY - hh + 2.0))
            crest.addLine(to: CGPoint(x: fx - 0.35, y: vCenterY + hh - 2.0))
            ctx.stroke(crest, with: .color(Color(hex: 0xFFFFFF, alpha: isOctaveFret ? 0.65 : 0.48)), lineWidth: 0.55)

            if numberedFrets.contains(f) {
                drawUnflippedText(
                    ctx: &ctx,
                    text: "\(f)",
                    font: .system(size: f >= 18 ? 10.0 : 11.5, weight: isOctaveFret ? .heavy : .semibold, design: .monospaced),
                    color: isOctaveFret ? p.brass : p.muted.opacity(0.84),
                    at: CGPoint(x: vFretCenterX(f), y: vCenterY + hh + 17)
                )
            }
        }

        // Clean Sculpted Nut (width 6.5px centered at vNutX, no halo bleed into open-string zone)
        let nutRect = CGRect(x: vNutX - 3.25, y: vCenterY - nutHH - 1.5, width: 6.5, height: nutHH * 2 + 3)
        ctx.fill(Path(roundedRect: nutRect.offsetBy(dx: 1.6, dy: 0.8), cornerRadius: 2), with: .color(Color.black.opacity(0.38)))
        ctx.fill(
            Path(roundedRect: nutRect, cornerRadius: 2),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFFDF8), luth.sadaf, p.brass.opacity(0.78)]),
                startPoint: CGPoint(x: nutRect.minX, y: nutRect.midY),
                endPoint: CGPoint(x: nutRect.maxX, y: nutRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: nutRect, cornerRadius: 2), with: .color(Color.white.opacity(0.38)), lineWidth: 0.7)
        for i in 0..<count {
            let sy = vStringY(index: i, total: count, atX: vNutX)
            var slot = Path()
            slot.move(to: CGPoint(x: nutRect.minX + 1.0, y: sy))
            slot.addLine(to: CGPoint(x: nutRect.maxX - 1.0, y: sy))
            ctx.stroke(slot, with: .color(Color.black.opacity(0.30)), lineWidth: 0.9)
        }

        // Plane 5: Fingering Box & Line Overlays cleanly BEHIND strings
        if let box = state.activeFretBox {
            let x0 = vFretX(max(0, box.startFret - 1))
            let x1 = vFretX(min(fretCount, box.endFret))
            let hhTop = max(vHalfH(atX: x0, stringCount: count), vHalfH(atX: x1, stringCount: count))
            let boxRect = CGRect(x: x0, y: vCenterY - hhTop - 4, width: max(18, x1 - x0), height: hhTop * 2 + 8)
            ctx.fill(Path(roundedRect: boxRect, cornerRadius: 8), with: .color(p.brass.opacity(0.10)))
            ctx.stroke(Path(roundedRect: boxRect, cornerRadius: 8), with: .color(p.brass.opacity(0.52)), style: StrokeStyle(lineWidth: 1.3, dash: [6, 4]))
            drawUnflippedText(
                ctx: &ctx,
                text: box.shapeName,
                font: .system(size: 10, weight: .bold, design: .monospaced),
                color: p.brass,
                at: CGPoint(x: boxRect.midX, y: boxRect.minY - 12)
            )
        }

        if let line = state.currentFretLinePath, line.nodes.count >= 2 {
            let sorted = line.nodes.sorted { $0.fret < $1.fret }
            var linePath = Path()
            for (idx, n) in sorted.enumerated() where n.stringIndex >= 0 && n.stringIndex < count && n.fret <= fretCount {
                let lx = vFretCenterX(n.fret)
                let ly = vStringY(index: n.stringIndex, total: count, atX: max(vNutX, lx))
                if idx == 0 { linePath.move(to: CGPoint(x: lx, y: ly)) } else { linePath.addLine(to: CGPoint(x: lx, y: ly)) }
            }
            ctx.stroke(linePath, with: .color(p.micro.opacity(0.30)), style: StrokeStyle(lineWidth: 6.0, lineCap: .round, lineJoin: .round))
            ctx.stroke(linePath, with: .color(p.micro.opacity(0.86)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))
        }

        // Integrated Bridge / Saddle Bar at vNeckEndX (strings anchor cleanly here, never crossing the abstract body)
        let bridgeRect = CGRect(x: vNeckEndX - 3.5, y: vCenterY - endHH + 3, width: 7.0, height: endHH * 2 - 6)
        ctx.fill(
            Path(roundedRect: bridgeRect, cornerRadius: 3.0),
            with: .linearGradient(
                Gradient(colors: [luth.ebonyDark.opacity(0.92), luth.ebonyLight.opacity(0.85), p.brass.opacity(0.45)]),
                startPoint: CGPoint(x: bridgeRect.minX, y: bridgeRect.midY),
                endPoint: CGPoint(x: bridgeRect.maxX, y: bridgeRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: bridgeRect, cornerRadius: 3.0), with: .color(p.brass.opacity(0.45)), lineWidth: 0.8)

        // Plane 6: Multi-harmonic dream-matter strings anchored cleanly at vNeckEndX
        var peakVibEnergy: Double = 0.0
        for i in 0..<count {
            let isWound = i >= 3
            let baseColor = isWound ? luth.bassString : luth.trebleString
            let thick: CGFloat = isWound ? min(3.4, 1.85 + CGFloat(i - 3) * 0.36) : (1.1 + CGFloat(i) * 0.22)
            let yNut = vStringY(index: i, total: count, atX: vNutX)
            let yEnd = vStringY(index: i, total: count, atX: vNeckEndX)

            // Saddle pin on integrated bridge bar
            ctx.fill(Path(ellipseIn: CGRect(x: vNeckEndX - 1.5, y: yEnd - 1.5, width: 3.0, height: 3.0)), with: .color(p.brass.opacity(0.80)))

            if let vib = state.guitarVibrations.first(where: { $0.stringIndex == i && (now - $0.startedAt) < 2.5 }) {
                let dt = now - vib.startedAt
                peakVibEnergy = max(peakVibEnergy, max(0.0, 1.0 - dt / 1.4) * vib.amplitude)
                let xStart = (vib.isSympathetic || vib.stepIndex == 0) ? vNutX : vFretX(vib.stepIndex)
                let yStart = vStringY(index: i, total: count, atX: xStart)
                let visFreq = (vib.isSympathetic ? 20.0 : 28.0) + Double(count - i) * 5.0
                SayrDreamLuthierPrimitives.drawDreamMultiHarmonicString(
                    ctx: &ctx,
                    xNut: vNutX,
                    yNut: yNut,
                    xStart: xStart,
                    yStart: yStart,
                    xEnd: vNeckEndX,
                    yEnd: yEnd,
                    xAnchor: vNeckEndX,
                    thickness: thick,
                    isBass: isWound,
                    baseColor: baseColor,
                    dt: dt,
                    amplitude: vib.amplitude,
                    isSympathetic: vib.isSympathetic,
                    visualFreq: visFreq,
                    phaseOffset: 0.0,
                    drawNodesAndSparks: true,
                    palette: p
                )
            } else {
                // Soft caustic shadow on dream-silk fretboard
                var restShadow = Path()
                restShadow.move(to: CGPoint(x: vNutX, y: yNut + 2.0))
                restShadow.addLine(to: CGPoint(x: vNeckEndX, y: yEnd + 2.0))
                ctx.stroke(restShadow, with: .color(Color.black.opacity(0.32)), lineWidth: thick + 0.4)

                // Spun-starlight / metallic string body
                var rest = Path()
                rest.move(to: CGPoint(x: vNutX, y: yNut))
                rest.addLine(to: CGPoint(x: vNeckEndX, y: yEnd))
                ctx.stroke(rest, with: .color(baseColor.opacity(0.92)), lineWidth: thick)

                // Luminous specular filament core
                var restSpec = Path()
                restSpec.move(to: CGPoint(x: vNutX, y: yNut - 0.4))
                restSpec.addLine(to: CGPoint(x: vNeckEndX, y: yEnd - 0.4))
                ctx.stroke(restSpec, with: .color(Color.white.opacity(isWound ? 0.36 : 0.52)), lineWidth: max(0.45, thick * 0.26))
            }
        }

        // Acoustic resonance transfer: concentric ripple on pickup/body focal point without wires crossing body
        let ambientSymp = state.droneEnabled ? 0.24 : (state.sympatheticResonance > 0.15 ? state.sympatheticResonance * 0.22 : 0.0)
        let shimmerEnergy = max(peakVibEnergy, ambientSymp * (0.65 + 0.35 * sin(now * 2.1)))
        if shimmerEnergy > 0.03 {
            let r1 = vFocalR * (0.95 + CGFloat(1.0 - shimmerEnergy) * 0.68)
            let r2 = vFocalR * (1.18 + CGFloat(1.0 - shimmerEnergy) * 1.02)
            ctx.stroke(
                Path(ellipseIn: CGRect(x: vPickupX - r1, y: vCenterY - r1, width: r1 * 2, height: r1 * 2)),
                with: .color(p.brass.opacity(shimmerEnergy * 0.42)),
                lineWidth: 1.4
            )
            ctx.stroke(
                Path(ellipseIn: CGRect(x: vPickupX - r2, y: vCenterY - r2, width: r2 * 2, height: r2 * 2)),
                with: .color(p.micro.opacity(shimmerEnergy * 0.24)),
                lineWidth: 0.9
            )
        }

        // Unified Atelier Note Markers (100% identical to Oud Visualizer) + Ghost Dots for out-of-position notes
        if entity.mode != .free {
            let steps24 = Set(entity.steps24)
            let targetSteps24 = (state.showIntiqalOverlay && entity.mode == .maqam) ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
            let ghammazRel = entity.steps24.contains(entity.ghammazQ) ? entity.ghammazQ : (entity.steps24.contains(14) ? 14 : (entity.steps24.contains(10) ? 10 : -1))

            for i in 0..<count {
                let openQ = tuning.openQuarterTones[i]
                for f in 0...fretCount {
                    if f == 0 {
                        if i < openStates.count {
                            let cyOpen = vStringY(index: i, total: count, atX: vNutX)
                            var openRipple: CGFloat? = nil
                            if let vib = state.guitarVibrations.first(where: { $0.stringIndex == i && $0.stepIndex == 0 }) {
                                let dt = now - vib.startedAt
                                if dt >= 0 && dt < 0.85 { openRipple = CGFloat(dt / 0.85) }
                            }
                            SayrFretboardCanvasHelpers.drawOpenStringNutJewel(
                                ctx: &ctx,
                                center: CGPoint(x: vNutX, y: cyOpen),
                                state: openStates[i],
                                colorblindActive: state.colorblindMode.isEnabled,
                                luth: luth,
                                palette: p,
                                scale: mScale,
                                rippleProgress: openRipple
                            )
                        }
                        continue
                    }
                    let absQ = openQ + f * 2
                    let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                    let exactInScale = steps24.contains(relQ)
                    let microBendMatch = !exactInScale && steps24.contains((relQ + 1) % 24)
                    let inCurrent = exactInScale || microBendMatch
                    let inTarget = targetSteps24.contains(relQ) || targetSteps24.contains((relQ + 1) % 24)
                    guard inCurrent || inTarget else { continue }

                    let pc12 = (((absQ / 2) % 12) + 12) % 12
                    let cx = vFretCenterX(f)
                    let cy = vStringY(index: i, total: count, atX: max(vNutX, cx))
                    let center = CGPoint(x: cx, y: cy)

                    let isRoot = (relQ == entity.activeRootOffsetQ)
                    let isGhammaz = (relQ == ghammazRel && !isRoot)
                    let fretScale: CGFloat = f >= 20 ? 0.74 : (f >= 16 ? 0.84 : 1.0)
                    let nodeScale = mScale * fretScale

                    if !fretInFocusRange(f) {
                        if inCurrent {
                            SayrFretboardCanvasHelpers.drawGhostDot(
                                ctx: &ctx,
                                center: center,
                                isRoot: isRoot,
                                isGhammaz: isGhammaz,
                                isMicro: microBendMatch,
                                luth: luth,
                                scale: nodeScale
                            )
                        }
                        continue
                    }

                    if !inCurrent && inTarget {
                        let r: CGFloat = 10.6 * nodeScale
                        let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                        ctx.fill(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.22)))
                        ctx.stroke(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.92)), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                        drawUnflippedText(ctx: &ctx, text: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ), font: .system(size: 10.0 * nodeScale, weight: .bold, design: .monospaced), color: p.accentBlue, at: center)
                        continue
                    }

                    let isPivot = state.showIntiqalOverlay && entity.mode == .maqam && inCurrent && inTarget
                    let isSympathetic = (state.fretLastPluckedPitchClass == pc12)
                    let isChordTone = state.highlightedChordSteps.contains(relQ) || entity.mode == .chord || entity.mode == .cadence

                    if let vib = state.guitarVibrations.first(where: { $0.stringIndex == i && $0.stepIndex == f }) {
                        let dt = now - vib.startedAt
                        if dt < 0.85 {
                            let t = CGFloat(dt / 0.85)
                            let r1 = 14 + t * 32
                            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)), with: .color((microBendMatch ? p.micro : p.brass).opacity(Double(1.0 - t) * 0.82)), lineWidth: 2.4)
                        }
                    }

                    if isPivot {
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 17.5, y: center.y - 17.5, width: 35, height: 35)), with: .color(p.statusOk.opacity(0.88)), lineWidth: 2.0)
                    }

                    if isChordTone {
                        let dr: CGFloat = 18.8
                        var diamond = Path()
                        diamond.move(to: CGPoint(x: center.x, y: center.y - dr))
                        diamond.addLine(to: CGPoint(x: center.x + dr, y: center.y))
                        diamond.addLine(to: CGPoint(x: center.x, y: center.y + dr))
                        diamond.addLine(to: CGPoint(x: center.x - dr, y: center.y))
                        diamond.closeSubpath()
                        ctx.stroke(diamond, with: .color(p.accentBlue), lineWidth: 2.4)
                    }

                    if isSympathetic {
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 18.5, y: center.y - 18.5, width: 37, height: 37)), with: .color(p.brass.opacity(0.65)), lineWidth: 2.0)
                    }

                    let clarity = FretLabFingeringEngine.clarityOpacity(
                        mode: state.fretClarityMode,
                        relativeQ: relQ,
                        ghammazQ: ghammazRel,
                        emphasisSteps: state.currentMaqam.emphasisSteps
                    )
                    if let voicing = state.activeGuitarVoicing, i < voicing.fretsByString.count, voicing.fretsByString[i] == f {
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 19.5, y: center.y - 19.5, width: 39, height: 39)), with: .color(p.statusOk.opacity(0.92)), lineWidth: 2.6)
                    }

                    let lbl = formattedLabel(absQ: absQ, relQ: relQ, entity: entity, isBend: microBendMatch)
                    ctx.drawLayer { layer in
                        layer.opacity = clarity
                        SayrFretboardCanvasHelpers.drawAtelierNoteJewel(
                            ctx: &layer,
                            center: center,
                            isRoot: isRoot,
                            isGhammaz: isGhammaz,
                            isMicro: microBendMatch,
                            isOpen: f == 0,
                            colorblindActive: state.colorblindMode.isEnabled,
                            luth: luth,
                            scale: nodeScale
                        )
                        drawUnflippedText(
                            ctx: &layer,
                            text: lbl,
                            font: .system(size: (state.neckLabelMode == .cents ? 8.8 : 11.0) * nodeScale, weight: .bold, design: .monospaced),
                            color: Color(hex: 0xFFFDF8),
                            at: center
                        )
                    }
                }
            }
        }

        // Fase 2: Projeção do Ouvido Global (Melograph YIN) ao vivo no braço do FretLab
        if state.micListening, let live = state.pitchHistory.last {
            let liveQ = live.quarterTone
            let cents = live.centsDeviation
            let liveCol = abs(cents) <= 15.0 ? p.statusOk : (abs(cents) <= 30.0 ? p.brass : p.micro)
            var bestHit: (str: Int, fret: Int)? = nil
            var bestDist = Double.greatestFiniteMagnitude
            for i in 0..<count {
                let openQ = Double(tuning.openQuarterTones[i])
                let fretD = (liveQ - openQ) / 2.0
                let fretInt = Int(round(fretD))
                if fretInt >= 0 && fretInt <= fretCount && abs(fretD - Double(fretInt)) <= 0.45 {
                    let dist = abs(Double(fretInt) - 5.0)
                    if dist < bestDist {
                        bestDist = dist
                        bestHit = (i, fretInt)
                    }
                }
            }
            if let hit = bestHit {
                let px = vFretCenterX(hit.fret)
                let py = vStringY(index: hit.str, total: count, atX: max(vNutX, px))
                let pt = CGPoint(x: px, y: py)
                let rHalo: CGFloat = 22.0 + CGFloat(sin(now * 6.0)) * 2.5
                ctx.fill(
                    Path(ellipseIn: CGRect(x: pt.x - rHalo, y: pt.y - rHalo, width: rHalo * 2, height: rHalo * 2)),
                    with: .radialGradient(Gradient(colors: [liveCol.opacity(0.45), Color.clear]), center: pt, startRadius: 3, endRadius: rHalo)
                )
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: pt.x - 15.5, y: pt.y - 15.5, width: 31, height: 31)),
                    with: .color(liveCol),
                    lineWidth: 2.2
                )
                let badgePt = CGPoint(x: pt.x, y: pt.y - 23.0)
                let badgeRect = CGRect(x: badgePt.x - 22, y: badgePt.y - 7.5, width: 44, height: 15)
                ctx.fill(Path(roundedRect: badgeRect, cornerRadius: 7.5), with: .color(p.ground.opacity(0.92)))
                ctx.stroke(Path(roundedRect: badgeRect, cornerRadius: 7.5), with: .color(liveCol.opacity(0.85)), lineWidth: 1.0)
                drawUnflippedText(ctx: &ctx, text: String(format: "%+.0f¢", cents), font: .system(size: 8.5, weight: .bold, design: .monospaced), color: liveCol, at: badgePt)
            }
        }

        // Live Interactive Microtonal Vertical Bend Overlay (-50¢ / +50¢ / +100¢)
        if ui.activeBendString >= 0 && abs(ui.activeBendCents) >= 3.0 {
            let bx = ui.activeBendFret > 0 ? vFretCenterX(ui.activeBendFret) : vNutX + 12
            let by = vStringY(index: ui.activeBendString, total: count, atX: bx)
            let bendOffsetY = CGFloat(-ui.activeBendCents * 0.36)
            let apex = CGPoint(x: bx, y: by + bendOffsetY)
            let isQuarterTarget = abs(abs(ui.activeBendCents) - 50.0) <= 5.0
            let bendColor = isQuarterTarget ? p.micro : p.brass

            var arc = Path()
            arc.move(to: CGPoint(x: max(vNutX, bx - 44), y: by))
            arc.addQuadCurve(to: CGPoint(x: min(vNeckEndX, bx + 44), y: by), control: CGPoint(x: bx, y: by + bendOffsetY * 1.45))
            ctx.stroke(arc, with: .color(bendColor.opacity(0.45)), style: StrokeStyle(lineWidth: 6.0, lineCap: .round))
            ctx.stroke(arc, with: .color(Color(hex: 0xFFFDF8).opacity(0.92)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))

            let badgePt = CGPoint(x: apex.x, y: max(28, apex.y - 24))
            let badgeRect = CGRect(x: badgePt.x - 30, y: badgePt.y - 12, width: 60, height: 24)
            ctx.fill(Path(roundedRect: badgeRect, cornerRadius: 12), with: .color(p.ground.opacity(0.92)))
            ctx.stroke(Path(roundedRect: badgeRect, cornerRadius: 12), with: .color(bendColor), lineWidth: 1.5)
            drawUnflippedText(
                ctx: &ctx,
                text: String(format: "%+.0f¢", ui.activeBendCents),
                font: .system(size: 11, weight: .bold, design: .monospaced),
                color: bendColor,
                at: badgePt
            )
        }
    }

    func drawThemedFretNode(ctx: inout GraphicsContext, center: CGPoint, isRoot: Bool, isGhammaz: Bool, isBend: Bool, shape: FretNodeShape, luth: LuthierColors, scale: CGFloat = 1.0) {
        // Grounded contact shadow beneath every 3D cabochon fret node
        let sR: CGFloat = (isRoot ? 15.6 : (isBend ? 15.8 : (isGhammaz ? 14.8 : 12.6))) * scale
        ctx.fill(
            Path(ellipseIn: CGRect(x: center.x - sR + 1.3, y: center.y - sR + 2.6, width: sR * 2, height: sR * 2)),
            with: .radialGradient(Gradient(colors: [Color.black.opacity(0.46), Color.clear]), center: CGPoint(x: center.x + 1.3, y: center.y + 2.6), startRadius: sR * 0.25, endRadius: sR)
        )

        if state.colorblindMode.isEnabled {
            let r: CGFloat = (isRoot ? 14.2 : (isBend ? 14.8 : (isGhammaz ? 13.5 : 11.4))) * scale
            let cbPath = SayrFretboardCanvasHelpers.degreeMarkerPath(
                center: center,
                radius: r,
                isRoot: isRoot,
                isGhammaz: isGhammaz,
                isMicro: isBend,
                colorblindActive: true
            )
            let fillA = isRoot ? luth.rootGem : (isBend ? luth.microGem : (isGhammaz ? luth.ghammazGem : luth.ebonyLight.opacity(0.94)))
            let fillB = isRoot ? luth.rootGemDark : (isBend ? luth.microGemDark : (isGhammaz ? luth.ghammazGemDark : luth.ebonyDark.opacity(0.96)))
            ctx.fill(cbPath, with: .radialGradient(Gradient(colors: [fillA, fillB]), center: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.25), startRadius: 1.0, endRadius: r * 1.25))
            ctx.stroke(cbPath, with: .color(isRoot || isGhammaz ? luth.rosetteRing : luth.sadaf.opacity(0.95)), lineWidth: 1.9 * scale)
            return
        }

        // Mapa de Tensão Harmônica (halo radial térmico por grau)
        if state.fretTensionHeatEnabled {
            let pal = state.palette
            let heatColor: Color = isRoot ? pal.statusOk : (isBend ? pal.statusDanger : (isGhammaz ? pal.brass : pal.accentBlue))
            let heatR: CGFloat = 21.5 * scale
            ctx.fill(
                Path(ellipseIn: CGRect(x: center.x - heatR, y: center.y - heatR, width: heatR * 2, height: heatR * 2)),
                with: .radialGradient(Gradient(colors: [heatColor.opacity(0.46), heatColor.opacity(0.0)]), center: center, startRadius: 3.0 * scale, endRadius: heatR)
            )
        }

        if isRoot {
            let r: CGFloat = 14.2 * scale
            let path = polygonPath(center: center, radius: r, sides: shape == .bauhaus || shape == .hanko ? 4 : (shape == .hex ? 6 : 8), rotation: .pi / 8.0)
            ctx.fill(path, with: .radialGradient(Gradient(colors: [luth.rootGem, luth.rootGemDark]), center: CGPoint(x: center.x - r * 0.28, y: center.y - r * 0.30), startRadius: 1.2, endRadius: r * 1.25))
            ctx.stroke(path, with: .color(luth.rosetteRing), lineWidth: 1.9 * scale)
            var glint = Path()
            glint.addArc(center: center, radius: r * 0.66, startAngle: .degrees(205), endAngle: .degrees(310), clockwise: false)
            ctx.stroke(glint, with: .color(Color.white.opacity(0.38)), style: StrokeStyle(lineWidth: 1.3 * scale, lineCap: .round))
        } else if isBend {
            let r: CGFloat = 14.8 * scale
            var star = Path()
            for k in 0..<16 {
                let a = Double(k) * .pi / 8.0
                let rad = (k % 2 == 0) ? r : r * 0.65
                let pt = CGPoint(x: center.x + CGFloat(cos(a)) * rad, y: center.y + CGFloat(sin(a)) * rad)
                if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.fill(star, with: .radialGradient(Gradient(colors: [luth.microGem, luth.microGemDark]), center: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.28), startRadius: 1.2, endRadius: r * 1.2))
            ctx.stroke(star, with: .color(luth.sadaf.opacity(0.92)), lineWidth: 1.4 * scale)
            var glint = Path()
            glint.addArc(center: center, radius: r * 0.48, startAngle: .degrees(205), endAngle: .degrees(310), clockwise: false)
            ctx.stroke(glint, with: .color(Color.white.opacity(0.34)), style: StrokeStyle(lineWidth: 1.15 * scale, lineCap: .round))
        } else if isGhammaz {
            let r: CGFloat = 13.5 * scale
            let path: Path
            switch shape {
            case .hex: path = polygonPath(center: center, radius: r, sides: 6, rotation: 0)
            case .bauhaus, .hanko: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: shape == .hanko ? 5 : 2.5)
            default: path = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            ctx.fill(path, with: .radialGradient(Gradient(colors: [luth.ghammazGem, luth.ghammazGemDark]), center: CGPoint(x: center.x - r * 0.28, y: center.y - r * 0.30), startRadius: 1.0, endRadius: r * 1.25))
            ctx.stroke(path, with: .color(luth.rosetteRing), lineWidth: 1.9 * scale)
            var glint = Path()
            glint.addArc(center: center, radius: r * 0.66, startAngle: .degrees(205), endAngle: .degrees(310), clockwise: false)
            ctx.stroke(glint, with: .color(Color.white.opacity(0.34)), style: StrokeStyle(lineWidth: 1.25 * scale, lineCap: .round))
        } else {
            let r: CGFloat = 11.4 * scale
            let path: Path
            switch shape {
            case .hex: path = polygonPath(center: center, radius: r, sides: 6, rotation: 0)
            case .bauhaus: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: 2.0)
            case .hanko: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: 4.5)
            case .ceramic: path = polygonPath(center: center, radius: r + 0.8, sides: 8, rotation: .pi / 8.0)
            default: path = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            ctx.fill(path, with: .radialGradient(Gradient(colors: [luth.ebonyLight.opacity(0.92), luth.ebonyDark.opacity(0.96)]), center: CGPoint(x: center.x - r * 0.25, y: center.y - r * 0.25), startRadius: 0.8, endRadius: r * 1.2))
            ctx.stroke(path, with: .color(shape == .brassRing ? luth.rosetteRing : luth.sadaf.opacity(0.95)), lineWidth: 1.9)
        }
    }

    /// Original luthier-inspired fretboard inlays aligned with Sayr Studio's aesthetic (zero third-party trademarks),
    /// scaled proportionally to real fret width and neck height with mother-of-pearl / brass gradients and dark sockets.
    func drawFretInlays(
        ctx: inout GraphicsContext,
        style: FretInlayStyle,
        fretCount: Int,
        inlayFrets: [Int],
        stringCount: Int,
        luth: LuthierColors,
        palette p: SayrPalette
    ) {
        guard style != .none else { return }

        if style == .continuousFiligree {
            drawContinuousFiligreeInlay(ctx: &ctx, fretCount: fretCount, inlayFrets: inlayFrets, stringCount: stringCount, luth: luth, palette: p)
            return
        }

        for dotFret in inlayFrets {
            let x0 = vFretX(dotFret - 1)
            let x1 = vFretX(dotFret)
            let fretW = max(8.0, x1 - x0)
            let cx = (x0 + x1) * 0.5
            let hh = vHalfH(atX: cx, stringCount: stringCount)
            let isOctave = (dotFret == 12 || dotFret == 24)

            let pearlGrad = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [
                    Color.white.opacity(0.64),
                    luth.sadaf.opacity(0.56),
                    p.brass.opacity(isOctave ? 0.46 : 0.30),
                    luth.sadaf.opacity(0.60)
                ]),
                startPoint: CGPoint(x: cx - fretW * 0.35, y: vCenterY - hh * 0.65),
                endPoint: CGPoint(x: cx + fretW * 0.35, y: vCenterY + hh * 0.65)
            )
            let socketStroke = Color.black.opacity(0.54)
            let rimHighlight = Color.white.opacity(0.34)

            switch style {
            case .crownTrapezoids:
                // Coroa Trapezoidal autoral com concavidade sutil nas extremidades e filete interno
                let halfW = min(fretW * 0.30, 16.5)
                let leftH = hh * (isOctave ? 0.74 : 0.66)
                let rightH = hh * (isOctave ? 0.58 : 0.52)
                var crown = Path()
                crown.move(to: CGPoint(x: cx - halfW, y: vCenterY - leftH))
                crown.addQuadCurve(to: CGPoint(x: cx + halfW, y: vCenterY - rightH), control: CGPoint(x: cx, y: vCenterY - (leftH + rightH) * 0.46))
                crown.addLine(to: CGPoint(x: cx + halfW, y: vCenterY + rightH))
                crown.addQuadCurve(to: CGPoint(x: cx - halfW, y: vCenterY + leftH), control: CGPoint(x: cx, y: vCenterY + (leftH + rightH) * 0.46))
                crown.closeSubpath()
                ctx.fill(crown, with: pearlGrad)
                ctx.stroke(crown, with: .color(socketStroke), lineWidth: 1.15)
                ctx.stroke(crown, with: .color(rimHighlight), lineWidth: 0.55)
                if isOctave {
                    let gem = Path(ellipseIn: CGRect(x: cx - 3.2, y: vCenterY - 3.2, width: 6.4, height: 6.4))
                    ctx.fill(gem, with: .color(p.brass.opacity(0.75)))
                }

            case .marquetryBlocks:
                // Blocos de Marchetaria com moldura dupla e filete interno em latão
                let w = min(fretW * 0.56, 29.0)
                let h = hh * (isOctave ? 1.50 : 1.40)
                let rect = CGRect(x: cx - w * 0.5, y: vCenterY - h * 0.5, width: w, height: h)
                let outer = Path(roundedRect: rect, cornerRadius: 2.0)
                ctx.fill(outer, with: pearlGrad)
                ctx.stroke(outer, with: .color(socketStroke), lineWidth: 1.2)
                let inner = rect.insetBy(dx: min(3.2, w * 0.16), dy: 3.6)
                if inner.width > 3 && inner.height > 6 {
                    ctx.stroke(Path(roundedRect: inner, cornerRadius: 1.0), with: .color(p.brass.opacity(0.65)), lineWidth: 0.85)
                }

            case .obliqueArrows:
                // Flechas Oblíquas autorais (corte diagonal com bisel geométrico direcional)
                let xL = cx - fretW * 0.34
                let xR = cx + fretW * 0.34
                let yT = vCenterY - hh * 0.72
                let yB = vCenterY + hh * 0.72
                var arrow = Path()
                arrow.move(to: CGPoint(x: xL, y: yB))
                arrow.addLine(to: CGPoint(x: cx + fretW * 0.12, y: yB))
                arrow.addLine(to: CGPoint(x: xR, y: vCenterY - hh * 0.10))
                arrow.addLine(to: CGPoint(x: xR, y: yT))
                arrow.addLine(to: CGPoint(x: cx - fretW * 0.04, y: vCenterY - hh * 0.12))
                arrow.closeSubpath()
                ctx.fill(arrow, with: pearlGrad)
                ctx.stroke(arrow, with: .color(socketStroke), lineWidth: 1.1)
                ctx.stroke(arrow, with: .color(rimHighlight), lineWidth: 0.5)

            case .constellation:
                // Constelação Sayr — astrolábio de 4/8 pontas e anéis orbitais por casa
                drawConstellationInlay(ctx: &ctx, fret: dotFret, cx: cx, cy: vCenterY, fretW: fretW, hh: hh, isOctave: isOctave, luth: luth, palette: p)

            case .splitFlags:
                // Bandeiras Bipartidas espelhadas com filete central luminoso
                let w = min(fretW * 0.48, 24.0)
                let blockH = hh * 0.56
                let gap = hh * 0.16
                for sign in [-1.0, 1.0] as [CGFloat] {
                    let yStart = vCenterY + sign * gap
                    let yEnd = vCenterY + sign * (gap + blockH)
                    let skew: CGFloat = sign * min(fretW * 0.11, 4.2)
                    var flag = Path()
                    flag.move(to: CGPoint(x: cx - w * 0.5 + skew, y: yStart))
                    flag.addLine(to: CGPoint(x: cx + w * 0.5 + skew, y: yStart))
                    flag.addLine(to: CGPoint(x: cx + w * 0.5 - skew, y: yEnd))
                    flag.addLine(to: CGPoint(x: cx - w * 0.5 - skew, y: yEnd))
                    flag.closeSubpath()
                    ctx.fill(flag, with: pearlGrad)
                    ctx.stroke(flag, with: .color(socketStroke), lineWidth: 1.0)
                }
                var centerLine = Path()
                centerLine.move(to: CGPoint(x: cx - w * 0.36, y: vCenterY))
                centerLine.addLine(to: CGPoint(x: cx + w * 0.36, y: vCenterY))
                ctx.stroke(centerLine, with: .color(p.brass.opacity(0.60)), lineWidth: 1.0)

            case .bassOffsetDots:
                // Pontos Marginais deslocados rente à borda dos bordões com anel fino de latão
                let r: CGFloat = dotFret >= 19 ? 4.4 : (dotFret >= 15 ? 5.0 : 5.8)
                if isOctave {
                    let pts = [
                        CGPoint(x: cx - fretW * 0.12, y: vCenterY - hh * 0.58),
                        CGPoint(x: cx + fretW * 0.12, y: vCenterY + hh * 0.58)
                    ]
                    for pt in pts {
                        let c = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                        ctx.fill(c, with: pearlGrad)
                        ctx.stroke(c, with: .color(p.brass.opacity(0.55)), lineWidth: 0.95)
                    }
                } else {
                    let pt = CGPoint(x: cx, y: vCenterY - hh * 0.58)
                    let c = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                    ctx.fill(c, with: pearlGrad)
                    ctx.stroke(c, with: .color(p.brass.opacity(0.45)), lineWidth: 0.9)
                }

            case .motherOfPearlDots:
                // Pontos Clássicos centrais em madrepérola com encaixe chanfrado
                let r: CGFloat = dotFret >= 19 ? 4.6 : (dotFret >= 15 ? 5.4 : 6.2)
                if isOctave {
                    let off = hh * 0.44
                    for dy in [-off, off] {
                        let c = Path(ellipseIn: CGRect(x: cx - r, y: vCenterY + dy - r, width: r * 2, height: r * 2))
                        ctx.fill(c, with: pearlGrad)
                        ctx.stroke(c, with: .color(socketStroke), lineWidth: 0.95)
                    }
                } else {
                    let c = Path(ellipseIn: CGRect(x: cx - r, y: vCenterY - r, width: r * 2, height: r * 2))
                    ctx.fill(c, with: pearlGrad)
                    ctx.stroke(c, with: .color(socketStroke), lineWidth: 0.95)
                }

            case .continuousFiligree, .none:
                break
            }
        }
    }

    func drawConstellationInlay(
        ctx: inout GraphicsContext,
        fret: Int,
        cx: CGFloat,
        cy: CGFloat,
        fretW: CGFloat,
        hh: CGFloat,
        isOctave: Bool,
        luth: LuthierColors,
        palette p: SayrPalette
    ) {
        let baseR = min(fretW * 0.34, hh * 0.56, 17.0)
        if isOctave {
            // Oitava (12/24): Anel orbital duplo + estrela de 8 pontas em madrepérola e latão
            let orbitR = min(fretW * 0.38, hh * 0.62, 19.0)
            let orbit = Path(ellipseIn: CGRect(x: cx - orbitR, y: cy - orbitR, width: orbitR * 2, height: orbitR * 2))
            ctx.stroke(orbit, with: .color(p.brass.opacity(0.68)), lineWidth: 1.2)
            let star = starPath(center: CGPoint(x: cx, y: cy), points: 8, outerR: orbitR * 0.88, innerR: orbitR * 0.34)
            ctx.fill(star, with: .color(luth.sadaf.opacity(0.64)))
            ctx.stroke(star, with: .color(Color.black.opacity(0.48)), lineWidth: 0.9)
            let core = Path(ellipseIn: CGRect(x: cx - 3.2, y: cy - 3.2, width: 6.4, height: 6.4))
            ctx.fill(core, with: .color(p.brass.opacity(0.85)))
        } else {
            // Casas ímpares: estrela de 4 pontas + satélites orbitais que progridem ao longo do braço
            let star = starPath(center: CGPoint(x: cx, y: cy), points: 4, outerR: baseR, innerR: baseR * 0.32)
            ctx.fill(star, with: .color(luth.sadaf.opacity(0.58)))
            ctx.stroke(star, with: .color(Color.black.opacity(0.45)), lineWidth: 0.9)
            let arcR = baseR * 0.78
            let satAngle: Double = (fret % 4 == 1) ? -.pi * 0.25 : .pi * 0.25
            let sx = cx + CGFloat(cos(satAngle)) * arcR * 1.1
            let sy = cy + CGFloat(sin(satAngle)) * arcR * 1.1
            ctx.fill(Path(ellipseIn: CGRect(x: sx - 2.3, y: sy - 2.3, width: 4.6, height: 4.6)), with: .color(p.brass.opacity(0.75)))
            var arc = Path()
            arc.addArc(center: CGPoint(x: cx, y: cy), radius: arcR, startAngle: .radians(satAngle - 0.9), endAngle: .radians(satAngle + 0.9), clockwise: false)
            ctx.stroke(arc, with: .color(p.brass.opacity(0.46)), lineWidth: 0.85)
        }
    }

    func starPath(center: CGPoint, points: Int, outerR: CGFloat, innerR: CGFloat) -> Path {
        var path = Path()
        let total = points * 2
        for k in 0..<total {
            let ang = Double(k) * .pi / Double(points) - .pi * 0.5
            let r = (k % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(ang)) * r, y: center.y + CGFloat(sin(ang)) * r)
            if k == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    func drawContinuousFiligreeInlay(
        ctx: inout GraphicsContext,
        fretCount: Int,
        inlayFrets: [Int],
        stringCount: Int,
        luth: LuthierColors,
        palette p: SayrPalette
    ) {
        let startX = vFretCenterX(1)
        let endX = vFretCenterX(fretCount)
        let steps = max(24, fretCount * 4)
        var stem = Path()
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let x = startX + (endX - startX) * t
            let hh = vHalfH(atX: x, stringCount: stringCount)
            let y = vCenterY + sin(t * .pi * 4.5) * (hh * 0.30)
            if i == 0 { stem.move(to: CGPoint(x: x, y: y)) }
            else { stem.addLine(to: CGPoint(x: x, y: y)) }
        }
        ctx.stroke(stem, with: .color(Color.black.opacity(0.46)), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
        ctx.stroke(stem, with: .color(p.brass.opacity(0.58)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        for f in inlayFrets {
            let cx = vFretCenterX(f)
            let fretW = max(8.0, vFretX(f) - vFretX(f - 1))
            let hh = vHalfH(atX: cx, stringCount: stringCount)
            let t = (cx - startX) / max(1, endX - startX)
            let vy = vCenterY + sin(t * .pi * 4.5) * (hh * 0.30)
            let isOctave = (f == 12 || f == 24)
            let r = min(fretW * 0.30, hh * 0.34, isOctave ? 13.0 : 9.5)

            // Losangos de madrepérola simétricos irradiando do fio de latão
            for dir in [-1.0, 1.0] as [CGFloat] {
                var diamond = Path()
                diamond.move(to: CGPoint(x: cx, y: vy))
                diamond.addLine(to: CGPoint(x: cx + dir * r * 0.65, y: vy - dir * r * 0.35))
                diamond.addLine(to: CGPoint(x: cx + dir * r * 0.95, y: vy - dir * r * 1.15))
                diamond.addLine(to: CGPoint(x: cx + dir * r * 0.18, y: vy - dir * r * 0.78))
                diamond.closeSubpath()
                ctx.fill(diamond, with: .color(isOctave ? p.brass.opacity(0.62) : luth.sadaf.opacity(0.56)))
                ctx.stroke(diamond, with: .color(Color.black.opacity(0.42)), lineWidth: 0.75)
            }
            if isOctave {
                let rosette = starPath(center: CGPoint(x: cx, y: vy), points: 8, outerR: r * 0.95, innerR: r * 0.42)
                ctx.fill(rosette, with: .color(luth.sadaf.opacity(0.76)))
                ctx.stroke(rosette, with: .color(p.brass.opacity(0.85)), lineWidth: 0.9)
            }
        }
    }

    func polygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: Double = 0) -> Path {
        var path = Path()
        for k in 0..<sides {
            let ang = Double(k) * (2.0 * .pi / Double(sides)) + rotation
            let pt = CGPoint(x: center.x + CGFloat(cos(ang)) * radius, y: center.y + CGFloat(sin(ang)) * radius)
            if k == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    func formattedLabel(absQ: Int, relQ: Int, entity: ActiveEntitySnapshot, isBend: Bool) -> String {
        switch state.neckLabelMode {
        case .notes:
            let base = MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
            return isBend ? "\(base)↓" : base
        case .degrees:
            let targetRel = isBend ? (relQ + 1) % 24 : relQ
            return entity.degreeLabel(forRelativeQ: targetRel) ?? "•"
        case .cents: return "\((isBend ? relQ + 1 : relQ) * 50)"
        case .intervals: return MicrotonalTheory.intervalShortLabel(forRelativeQ: isBend ? (relQ + 1) % 24 : relQ)
        }
    }

    func drawUnflippedText(ctx: inout GraphicsContext, text: String, font: Font, color: Color, at pt: CGPoint) {
        if state.leftHandedMode {
            ctx.drawLayer { layer in
                layer.translateBy(x: pt.x, y: pt.y)
                layer.scaleBy(x: -1, y: 1)
                layer.draw(Text(text).font(font).foregroundStyle(color), at: .zero)
            }
        } else {
            ctx.draw(Text(text).font(font).foregroundStyle(color), at: pt)
        }
    }
}
