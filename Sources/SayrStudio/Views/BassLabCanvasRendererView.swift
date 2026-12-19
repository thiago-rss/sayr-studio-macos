import SwiftUI

extension BassLabPortalView {
    // MARK: - Sculptural Open-Air Bass Luthiery Renderer (1180 × 440 · 60fps)

    func drawVirtualBass(
        ctx: inout GraphicsContext,
        now: TimeInterval,
        palette p: SayrPalette,
        entity: ActiveEntitySnapshot,
        tuning: BassTuningPreset,
        hoverVirtual: CGPoint?
    ) {
        let luth = p.luthier
        let strings = tuning.stringsTopToBottom
        let count = strings.count
        let nutHH = vHalfH(atX: vNutX, stringCount: count)
        let endHH = vHalfH(atX: vNeckEndX, stringCount: count)
        let isUpright = ui.instrument.isAcousticUpright
        let isFretless = ui.instrument.isFretless

        let recentVib = ui.vibrations.map { max(0.0, 1.0 - (now - $0.startedAt) / 1.6) }.max() ?? 0.0
        let rmsLift = min(1.0, Double(state.telemetry.rmsLevel) * 2.2)
        let pulseEnergy = max(rmsLift, state.droneEnabled ? max(recentVib, 0.24 + 0.12 * sin(now * 2.1)) : recentVib)

        // 1. Bespoke Sculptural Body Silhouette (Electric Bass / Fretless / Upright 3/4)
        if isUpright {
            drawUprightSoundboard(ctx: &ctx, endHH: endHH, palette: p, pulseEnergy: pulseEnergy, now: now)
        } else {
            drawElectricBassBody(ctx: &ctx, endHH: endHH, isFretless: isFretless, palette: p, pulseEnergy: pulseEnergy, now: now)
        }

        // 2. Sculptural Headstock (Electric Elephant-Ear Pegs vs Upright Carved Scroll)
        if isUpright {
            drawUprightScrollHeadstock(ctx: &ctx, strings: strings, nutHH: nutHH, palette: p, activeIndex: recentVib > 0.15 ? ui.lastPluckedStringIdx : -1)
        } else {
            drawElectricBassHeadstock(ctx: &ctx, strings: strings, nutHH: nutHH, palette: p, activeIndex: recentVib > 0.15 ? ui.lastPluckedStringIdx : -1)
        }

        // 3. Tapered Long-Scale Ebony / Rosewood Fingerboard + Dream-Matter Silk Overlay
        var fb = Path()
        fb.move(to: CGPoint(x: vNutX, y: vCenterY - nutHH))
        fb.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY - endHH))
        fb.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY + endHH))
        fb.addLine(to: CGPoint(x: vNutX, y: vCenterY + nutHH))
        fb.closeSubpath()

        let woodTop = isUpright ? Color(hex: 0x161210) : luth.ebonyDark
        let woodMid = isUpright ? Color(hex: 0x241E1A) : luth.ebonyLight
        ctx.fill(
            fb,
            with: .linearGradient(
                Gradient(colors: [woodTop, woodMid, luth.ebony, woodTop]),
                startPoint: CGPoint(x: vNutX, y: vCenterY - endHH),
                endPoint: CGPoint(x: vNutX, y: vCenterY + endHH)
            )
        )
        ctx.stroke(fb, with: .color(p.brass.opacity(0.42)), lineWidth: 1.2)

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

        // PESTANA label above nut
        drawUnflippedText(
            ctx: &ctx,
            text: "PESTANA",
            font: .system(size: 8.8, weight: .bold, design: .monospaced),
            color: p.brass.opacity(0.88),
            at: CGPoint(x: vNutX + 18, y: vCenterY - nutHH - 13)
        )

        // Upright Simandl Position Rail (½ · I · II · III · IV · THUMB 12ª)
        if isUpright {
            let simandlPositions: [(semi: Double, label: String)] = [
                (1.0, "½"), (2.5, "I"), (5.0, "II"), (7.0, "III"), (9.5, "IV"), (12.0, "THUMB 12ª")
            ]
            for pos in simandlPositions {
                let px = vSemiX(pos.semi)
                let hh = vHalfH(atX: px, stringCount: count)
                let isThumb = pos.semi >= 12.0
                drawUnflippedText(
                    ctx: &ctx,
                    text: pos.label,
                    font: .system(size: isThumb ? 8.5 : 9.0, weight: .bold, design: .monospaced),
                    color: isThumb ? p.brass : p.muted.opacity(0.88),
                    at: CGPoint(x: px, y: vCenterY - hh - 13)
                )
            }
        }

        // Active Position Window Highlight
        if entity.mode != .free && ui.clarityMode == .position {
            let x0 = ui.positionStartSemi == 0 ? (vNutX - 28) : vSemiX(Double(ui.positionStartSemi - 1))
            let x1 = vSemiX(Double(min(maxSemitones, ui.positionStartSemi + ui.positionSpanSemi)))
            let hhTop = max(vHalfH(atX: max(vNutX, x0), stringCount: count), vHalfH(atX: min(vNeckEndX, x1), stringCount: count))
            let winRect = CGRect(x: x0, y: vCenterY - hhTop - 6, width: max(36, x1 - x0), height: hhTop * 2 + 12)
            ctx.fill(Path(roundedRect: winRect, cornerRadius: 10), with: .color(p.brass.opacity(0.065)))
            ctx.stroke(Path(roundedRect: winRect, cornerRadius: 10), with: .color(p.brass.opacity(0.48)), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
        }

        // 4. Frets / Fretless Lines + Quarter-Tone 24-TET Guides + Pearl Inlays
        let markerSemis = [3, 5, 7, 9, 12, 15, 17, 19, 21].filter { $0 <= maxSemitones }
        for semi in 1...maxSemitones {
            let fx = vSemiX(Double(semi))
            let hh = vHalfH(atX: fx, stringCount: count)
            let isOctave = (semi == 12)

            if isFretless {
                // Subtle inlaid fretless reference line (maple/brass hairline)
                var fLine = Path()
                fLine.move(to: CGPoint(x: fx, y: vCenterY - hh + 2))
                fLine.addLine(to: CGPoint(x: fx, y: vCenterY + hh - 2))
                ctx.stroke(
                    fLine,
                    with: .color(isOctave ? p.brass.opacity(0.62) : Color.white.opacity(isUpright ? 0.14 : 0.24)),
                    style: StrokeStyle(lineWidth: isOctave ? 1.5 : 0.85, dash: isUpright ? [3, 5] : [])
                )

                // Quarter-tone (-50¢) 24-TET microtonal guide
                if ui.showQuarterToneGuides {
                    let qx = vSemiX(Double(semi) - 0.5)
                    let qhh = vHalfH(atX: qx, stringCount: count)
                    var qLine = Path()
                    qLine.move(to: CGPoint(x: qx, y: vCenterY - qhh + 3))
                    qLine.addLine(to: CGPoint(x: qx, y: vCenterY + qhh - 3))
                    ctx.stroke(qLine, with: .color(p.micro.opacity(0.26)), style: StrokeStyle(lineWidth: 0.8, dash: [2, 5]))
                }
            } else {
                // Crisp metallic jumbo bass frets
                let wireW: CGFloat = semi >= 17 ? 1.25 : 1.7
                var fShadow = Path()
                fShadow.move(to: CGPoint(x: fx + 1.1, y: vCenterY - hh + 2))
                fShadow.addLine(to: CGPoint(x: fx + 1.1, y: vCenterY + hh - 2))
                ctx.stroke(fShadow, with: .color(Color.black.opacity(0.34)), lineWidth: wireW + 0.4)

                var wire = Path()
                wire.move(to: CGPoint(x: fx, y: vCenterY - hh + 1.5))
                wire.addLine(to: CGPoint(x: fx, y: vCenterY + hh - 1.5))
                ctx.stroke(wire, with: .color(isOctave ? p.brass.opacity(0.82) : Color(hex: 0xC8D4E0, alpha: 0.72)), lineWidth: wireW)

                var crest = Path()
                crest.move(to: CGPoint(x: fx - 0.35, y: vCenterY - hh + 2))
                crest.addLine(to: CGPoint(x: fx - 0.35, y: vCenterY + hh - 2))
                ctx.stroke(crest, with: .color(Color.white.opacity(isOctave ? 0.65 : 0.48)), lineWidth: 0.55)
            }

            // Pearl Inlays (Blocks on Electric Bass, subtle side-stars above neck)
            if markerSemis.contains(semi) {
                let cx = vSemiCenterX(semi)
                let chh = vHalfH(atX: cx, stringCount: count)
                if !isFretless {
                    let fretW = max(8.0, vSemiX(Double(semi)) - vSemiX(Double(semi - 1)))
                    let bw = min(fretW * 0.48, 24.0)
                    let bh = chh * (isOctave ? 1.36 : 1.18)
                    let blockRect = CGRect(x: cx - bw * 0.5, y: vCenterY - bh * 0.5, width: bw, height: bh)
                    ctx.fill(
                        Path(roundedRect: blockRect, cornerRadius: 2.0),
                        with: .linearGradient(
                            Gradient(colors: [Color.white.opacity(0.46), luth.sadaf.opacity(0.38), p.brass.opacity(isOctave ? 0.38 : 0.22)]),
                            startPoint: CGPoint(x: blockRect.minX, y: blockRect.minY),
                            endPoint: CGPoint(x: blockRect.maxX, y: blockRect.maxY)
                        )
                    )
                    ctx.stroke(Path(roundedRect: blockRect, cornerRadius: 2.0), with: .color(Color.black.opacity(0.42)), lineWidth: 0.9)
                }

                if !isUpright {
                    SayrFretboardCanvasHelpers.drawFourPointStar(
                        ctx: &ctx,
                        center: CGPoint(x: cx, y: vCenterY - chh - 9),
                        outerR: isOctave ? 5.6 : 4.4,
                        innerR: 1.7,
                        color: isOctave ? p.brass.opacity(0.94) : luth.sadaf.opacity(0.82)
                    )
                }

                drawUnflippedText(
                    ctx: &ctx,
                    text: (isUpright && isOctave) ? "12 · T" : "\(semi)",
                    font: .system(size: semi >= 17 ? 9.8 : 11.0, weight: isOctave ? .heavy : .semibold, design: .monospaced),
                    color: isOctave ? p.brass : p.muted.opacity(0.85),
                    at: CGPoint(x: isFretless ? fx : cx, y: vCenterY + chh + 17)
                )
            }
        }

        // 5. Sculpted Bone / Brass Nut
        let nutRect = CGRect(x: vNutX - 3.5, y: vCenterY - nutHH - 1.5, width: 7.0, height: nutHH * 2 + 3)
        ctx.fill(Path(roundedRect: nutRect.offsetBy(dx: 1.5, dy: 0.8), cornerRadius: 2), with: .color(Color.black.opacity(0.40)))
        ctx.fill(
            Path(roundedRect: nutRect, cornerRadius: 2),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFFDF8), luth.sadaf, p.brass.opacity(0.82)]),
                startPoint: CGPoint(x: nutRect.minX, y: nutRect.midY),
                endPoint: CGPoint(x: nutRect.maxX, y: nutRect.midY)
            )
        )

        // 6. Heavy Wound 60fps Vibrating Bass Strings (anchored from Nut to Bridge)
        let stringAnchorX = isUpright ? (vBridgeX - 8) : vBridgeX
        for i in 0..<count {
            let spec = strings[i]
            let thick = CGFloat(spec.gauge)
            let yNut = vStringY(index: i, total: count, atX: vNutX)
            let yEnd = vStringY(index: i, total: count, atX: vNeckEndX)
            let slope = (yEnd - yNut) / max(1, vNeckEndX - vNutX)
            let yBridge = yEnd + slope * (stringAnchorX - vNeckEndX)
            let baseColor = isFretless ? luth.sadaf.opacity(0.86) : luth.bassString

            if let vib = ui.vibrations.first(where: { $0.stringIndex == i && (now - $0.startedAt) < 2.6 }) {
                let dt = now - vib.startedAt
                let xStart = (vib.isSympathetic || vib.quarterToneOffset <= 0.1) ? vNutX : vSemiX(vib.quarterToneOffset * 0.5)
                let yStart = vStringY(index: i, total: count, atX: xStart)
                let visFreq = (vib.isSympathetic ? 14.0 : 19.0) + Double(count - i) * 3.5
                SayrDreamLuthierPrimitives.drawDreamMultiHarmonicString(
                    ctx: &ctx,
                    xNut: vNutX,
                    yNut: yNut,
                    xStart: xStart,
                    yStart: yStart,
                    xEnd: stringAnchorX,
                    yEnd: yBridge,
                    xAnchor: stringAnchorX,
                    thickness: thick,
                    isBass: true,
                    baseColor: baseColor,
                    dt: dt,
                    amplitude: vib.amplitude * 1.18,
                    isSympathetic: vib.isSympathetic,
                    visualFreq: visFreq,
                    phaseOffset: 0.0,
                    drawNodesAndSparks: true,
                    palette: p
                )
            } else {
                var restShadow = Path()
                restShadow.move(to: CGPoint(x: vNutX, y: yNut + 2.4))
                restShadow.addLine(to: CGPoint(x: stringAnchorX, y: yBridge + 2.4))
                ctx.stroke(restShadow, with: .color(Color.black.opacity(0.36)), lineWidth: thick + 0.6)

                var rest = Path()
                rest.move(to: CGPoint(x: vNutX, y: yNut))
                rest.addLine(to: CGPoint(x: stringAnchorX, y: yBridge))
                ctx.stroke(rest, with: .color(baseColor.opacity(0.92)), lineWidth: thick)

                var specLine = Path()
                specLine.move(to: CGPoint(x: vNutX, y: yNut - 0.5))
                specLine.addLine(to: CGPoint(x: stringAnchorX, y: yBridge - 0.5))
                ctx.stroke(specLine, with: .color(Color.white.opacity(0.38)), lineWidth: max(0.5, thick * 0.25))
            }
        }

        // Arco Bow Friction Shimmer (when technique == .arco on Upright 3/4)
        if ui.technique == .arco {
            let bowX = (vNeckEndX + stringAnchorX) * 0.5
            let bowGlow = 0.22 + 0.14 * sin(now * 3.2) + pulseEnergy * 0.28
            let bowRect = CGRect(x: bowX - 18, y: vCenterY - endHH * 0.92, width: 36, height: endHH * 1.84)
            ctx.fill(
                Path(roundedRect: bowRect, cornerRadius: 18),
                with: .radialGradient(Gradient(colors: [p.brass.opacity(bowGlow), Color.clear]), center: CGPoint(x: bowX, y: vCenterY), startRadius: 4, endRadius: endHH)
            )
            drawUnflippedText(
                ctx: &ctx,
                text: "ARCO",
                font: .system(size: 8.5, weight: .bold, design: .monospaced),
                color: p.brass.opacity(0.82),
                at: CGPoint(x: bowX, y: vCenterY - endHH - 10)
            )
        }

        // 7. Unified Atelier Note Jewels (Root Octagon, Ghammaz Gold, Micro Star, Scale Cabochons + Ghost Dots)
        if entity.mode != .free {
            let steps24 = Set(entity.steps24)
            let targetSteps24 = (state.showIntiqalOverlay && entity.mode == .maqam) ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
            let ghammazRel = entity.steps24.contains(entity.ghammazQ) ? entity.ghammazQ : (entity.steps24.contains(14) ? 14 : (entity.steps24.contains(10) ? 10 : -1))
            let baseScale: CGFloat = count >= 6 ? 0.86 : (count == 5 ? 0.94 : 1.02)
            let stepInc = isFretless ? 1 : 2

            for i in 0..<count {
                let openQ = strings[i].openQ
                var qOff = 0
                while qOff <= ui.instrument.maxQuarterTones {
                    let absQ = openQ + qOff
                    let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                    let exactInScale = steps24.contains(relQ)
                    let microBendMatch = !isFretless && !exactInScale && steps24.contains((relQ + 1) % 24)
                    let isMicroExact = isFretless && exactInScale && (relQ % 2 == 1)
                    let inCurrent = exactInScale || microBendMatch
                    let inTarget = targetSteps24.contains(relQ) || (!isFretless && targetSteps24.contains((relQ + 1) % 24))

                    if inCurrent || inTarget {
                        let semi = qOff / 2
                        let cx = vQuarterToneX(qOff)
                        let cy = vStringY(index: i, total: count, atX: max(vNutX, cx))
                        let center = CGPoint(x: cx, y: cy)
                        let isRoot = (relQ == entity.activeRootOffsetQ)
                        let isGhammaz = (relQ == ghammazRel && !isRoot)
                        let isMicro = microBendMatch || isMicroExact
                        let fretScale: CGFloat = semi >= 17 ? 0.78 : (semi >= 13 ? 0.88 : 1.0)
                        let nodeScale = baseScale * fretScale

                        if !semiInFocusRange(semi) {
                            if inCurrent {
                                SayrFretboardCanvasHelpers.drawGhostDot(
                                    ctx: &ctx,
                                    center: center,
                                    isRoot: isRoot,
                                    isGhammaz: isGhammaz,
                                    isMicro: isMicro,
                                    luth: luth,
                                    scale: nodeScale
                                )
                            }
                        } else if !inCurrent && inTarget {
                            let r: CGFloat = 10.4 * nodeScale
                            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                            ctx.fill(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.22)))
                            ctx.stroke(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.92)), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                            drawUnflippedText(ctx: &ctx, text: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ), font: .system(size: 9.8 * nodeScale, weight: .bold, design: .monospaced), color: p.accentBlue, at: center)
                        } else {
                            let isPivot = state.showIntiqalOverlay && entity.mode == .maqam && inCurrent && inTarget
                            let isSympathetic = (ui.lastPluckedPitchClassQ == ((absQ % 24 + 24) % 24))

                            // Expanding ripple ring on plucked note
                            if let vib = ui.vibrations.first(where: { $0.stringIndex == i && abs($0.quarterToneOffset - Double(qOff)) < 0.6 }) {
                                let dt = now - vib.startedAt
                                if dt < 0.85 {
                                    let t = CGFloat(dt / 0.85)
                                    let r1 = 14 + t * 34
                                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)), with: .color((isMicro ? p.micro : p.brass).opacity(Double(1.0 - t) * 0.84)), lineWidth: 2.5)
                                }
                            }

                            if isPivot {
                                ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 17.5, y: center.y - 17.5, width: 35, height: 35)), with: .color(p.statusOk.opacity(0.88)), lineWidth: 2.0)
                            }
                            if isSympathetic {
                                ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 18.2, y: center.y - 18.2, width: 36.4, height: 36.4)), with: .color(p.brass.opacity(0.68)), lineWidth: 2.0)
                            }

                            SayrFretboardCanvasHelpers.drawAtelierNoteJewel(
                                ctx: &ctx,
                                center: center,
                                isRoot: isRoot,
                                isGhammaz: isGhammaz,
                                isMicro: isMicro,
                                isOpen: qOff == 0,
                                colorblindActive: state.colorblindMode.isEnabled,
                                luth: luth,
                                scale: nodeScale
                            )

                            let finger = ui.fingering.fingerLabel(forSemitone: semi)
                            let lbl: String
                            if ui.fingering != .none && !finger.isEmpty {
                                lbl = finger
                            } else {
                                switch state.neckLabelMode {
                                case .notes: lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
                                case .degrees: lbl = entity.degreeLabel(forRelativeQ: relQ) ?? "•"
                                case .cents: lbl = "\(relQ * 50)"
                                case .intervals: lbl = MicrotonalTheory.intervalShortLabel(forRelativeQ: relQ)
                                }
                            }

                            drawUnflippedText(
                                ctx: &ctx,
                                text: lbl,
                                font: .system(size: (state.neckLabelMode == .cents ? 8.6 : 10.8) * nodeScale, weight: .bold, design: .monospaced),
                                color: Color(hex: 0xFFFDF8),
                                at: center
                            )
                        }
                    }
                    qOff += stepInc
                }
            }
        }

        // 8. Live Melograph YIN Projection on Bass Fingerboard
        if state.micListening, let live = state.pitchHistory.last {
            let liveQ = live.quarterTone
            let cents = live.centsDeviation
            let liveCol = abs(cents) <= 15.0 ? p.statusOk : (abs(cents) <= 30.0 ? p.brass : p.micro)
            var bestHit: (str: Int, qOff: Int)? = nil
            var bestDist = Double.greatestFiniteMagnitude
            for s in strings {
                let diff = liveQ - Double(s.openQ)
                let qOff = Int(diff.rounded())
                if qOff >= 0 && qOff <= ui.instrument.maxQuarterTones && abs(diff - Double(qOff)) <= 0.6 {
                    let dist = abs(Double(qOff) - 10.0)
                    if dist < bestDist { bestDist = dist; bestHit = (s.index, qOff) }
                }
            }
            if let hit = bestHit {
                let px = vQuarterToneX(hit.qOff)
                let py = vStringY(index: hit.str, total: count, atX: max(vNutX, px))
                let rHalo: CGFloat = 22.0 + CGFloat(sin(now * 6.0)) * 2.5
                ctx.fill(
                    Path(ellipseIn: CGRect(x: px - rHalo, y: py - rHalo, width: rHalo * 2, height: rHalo * 2)),
                    with: .radialGradient(Gradient(colors: [liveCol.opacity(0.45), Color.clear]), center: CGPoint(x: px, y: py), startRadius: 3, endRadius: rHalo)
                )
                ctx.stroke(Path(ellipseIn: CGRect(x: px - 15.5, y: py - 15.5, width: 31, height: 31)), with: .color(liveCol), lineWidth: 2.2)
            }
        }

        // 9. Active Fretless Glissando / Vibrato Cents Badge
        if ui.activeGlissString >= 0 && abs(ui.activeGlissCents) >= 3.0 {
            let pt = ui.activeGlissVirtualPt
            let badgePt = CGPoint(x: max(vNutX + 36, min(vNeckEndX - 36, pt.x)), y: max(28, pt.y - 30))
            let rect = CGRect(x: badgePt.x - 30, y: badgePt.y - 12, width: 60, height: 24)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 12), with: .color(p.ground.opacity(0.92)))
            ctx.stroke(Path(roundedRect: rect, cornerRadius: 12), with: .color(p.micro), lineWidth: 1.4)
            drawUnflippedText(ctx: &ctx, text: String(format: "%+.0f¢", ui.activeGlissCents), font: .system(size: 11, weight: .bold, design: .monospaced), color: p.micro, at: badgePt)
        }
    }

    // MARK: - Bespoke Luthiery Silhouettes

    func headstockPegPoint(index: Int, total: Int) -> CGPoint {
        if ui.instrument.isAcousticUpright {
            // 2+2 classical scroll pegbox
            let isTop = index < total / 2
            let slot = isTop ? index : (index - total / 2)
            let px: CGFloat = vNutX - 58 - CGFloat(slot) * 34
            let py: CGFloat = vCenterY + (isTop ? -44 - CGFloat(slot) * 8 : 44 + CGFloat(slot) * 8)
            return CGPoint(x: px, y: py)
        } else {
            // Electric bass headstock: 4-in-line or 3+2 / 3+3 ergonomic arrangement
            let topCount = total <= 4 ? total : (total == 5 ? 4 : 3)
            if index < topCount {
                let px = vNutX - 42 - CGFloat(index) * 31
                let py = vCenterY - 46 - CGFloat(index) * 9
                return CGPoint(x: px, y: py)
            } else {
                let bIdx = index - topCount
                let px = vNutX - 54 - CGFloat(bIdx) * 34
                let py = vCenterY + 52 + CGFloat(bIdx) * 10
                return CGPoint(x: px, y: py)
            }
        }
    }

    private func drawElectricBassHeadstock(
        ctx: inout GraphicsContext,
        strings: [BassStringSpec],
        nutHH: CGFloat,
        palette p: SayrPalette,
        activeIndex: Int
    ) {
        let count = strings.count
        let luth = p.luthier

        // Sculpted modern-classic bass headstock contour
        var head = Path()
        head.move(to: CGPoint(x: vNutX, y: vCenterY - nutHH))
        head.addCurve(
            to: CGPoint(x: 30, y: vCenterY - nutHH - 26),
            control1: CGPoint(x: vNutX - 56, y: vCenterY - nutHH - 14),
            control2: CGPoint(x: 78, y: vCenterY - nutHH - 42)
        )
        head.addQuadCurve(
            to: CGPoint(x: 24, y: vCenterY + nutHH * 0.65),
            control: CGPoint(x: 12, y: vCenterY - 6)
        )
        head.addCurve(
            to: CGPoint(x: vNutX, y: vCenterY + nutHH),
            control1: CGPoint(x: 72, y: vCenterY + nutHH + 22),
            control2: CGPoint(x: vNutX - 44, y: vCenterY + nutHH + 8)
        )
        head.closeSubpath()

        ctx.fill(
            head,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyLight, luth.ebonyDark]),
                startPoint: CGPoint(x: 24, y: vCenterY - nutHH),
                endPoint: CGPoint(x: vNutX, y: vCenterY + nutHH)
            )
        )
        ctx.stroke(head, with: .color(p.brass.opacity(0.52)), lineWidth: 1.4)

        // String guide lines from nut to pegs + clickable tuning jewels
        for i in 0..<count {
            let yNut = vStringY(index: i, total: count, atX: vNutX)
            let peg = headstockPegPoint(index: i, total: count)
            let active = (i == activeIndex)

            var sLine = Path()
            sLine.move(to: CGPoint(x: vNutX, y: yNut))
            sLine.addLine(to: peg)
            ctx.stroke(sLine, with: .color(luth.bassString.opacity(0.68)), lineWidth: CGFloat(strings[i].gauge) * 0.72)

            // Elephant-ear brass clover tuning key
            let keyR: CGFloat = 14.5
            let pegCircle = Path(ellipseIn: CGRect(x: peg.x - keyR, y: peg.y - keyR, width: keyR * 2, height: keyR * 2))
            ctx.fill(pegCircle, with: .radialGradient(Gradient(colors: [active ? p.brass : p.panel, p.ground]), center: peg, startRadius: 1, endRadius: keyR))
            ctx.stroke(pegCircle, with: .color(active ? p.statusOk : p.brass.opacity(0.85)), lineWidth: active ? 2.2 : 1.4)

            drawUnflippedText(
                ctx: &ctx,
                text: strings[i].label,
                font: .system(size: 9.5, weight: .bold, design: .monospaced),
                color: active ? p.ground : p.brass,
                at: peg
            )
        }
    }

    private func drawUprightScrollHeadstock(
        ctx: inout GraphicsContext,
        strings: [BassStringSpec],
        nutHH: CGFloat,
        palette p: SayrPalette,
        activeIndex: Int
    ) {
        let count = strings.count
        let luth = p.luthier

        // Classical Pegbox + Carved Spiral Scroll
        var box = Path()
        box.move(to: CGPoint(x: vNutX, y: vCenterY - nutHH * 0.85))
        box.addLine(to: CGPoint(x: 68, y: vCenterY - 22))
        box.addQuadCurve(to: CGPoint(x: 24, y: vCenterY), control: CGPoint(x: 34, y: vCenterY - 36))
        box.addQuadCurve(to: CGPoint(x: 68, y: vCenterY + 22), control: CGPoint(x: 34, y: vCenterY + 36))
        box.addLine(to: CGPoint(x: vNutX, y: vCenterY + nutHH * 0.85))
        box.closeSubpath()

        ctx.fill(
            box,
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x3D2314), Color(hex: 0x24140B)]),
                startPoint: CGPoint(x: 24, y: vCenterY - 30),
                endPoint: CGPoint(x: vNutX, y: vCenterY + 30)
            )
        )
        ctx.stroke(box, with: .color(p.brass.opacity(0.65)), lineWidth: 1.5)

        // Spiral scroll volute ornament
        let scrollCenter = CGPoint(x: 42, y: vCenterY)
        for r in [16.0, 10.5, 5.0] as [CGFloat] {
            ctx.stroke(
                Path(ellipseIn: CGRect(x: scrollCenter.x - r, y: scrollCenter.y - r, width: r * 2, height: r * 2)),
                with: .color(p.brass.opacity(0.55)),
                lineWidth: 1.1
            )
        }

        for i in 0..<count {
            let yNut = vStringY(index: i, total: count, atX: vNutX)
            let peg = headstockPegPoint(index: i, total: count)
            let active = (i == activeIndex)

            var sLine = Path()
            sLine.move(to: CGPoint(x: vNutX, y: yNut))
            sLine.addLine(to: CGPoint(x: peg.x, y: vCenterY + (i < 2 ? -10 : 10)))
            ctx.stroke(sLine, with: .color(luth.sadaf.opacity(0.58)), lineWidth: CGFloat(strings[i].gauge) * 0.65)

            let r: CGFloat = 14.0
            let c = Path(ellipseIn: CGRect(x: peg.x - r, y: peg.y - r, width: r * 2, height: r * 2))
            ctx.fill(c, with: .color(active ? p.brass : p.panel.opacity(0.95)))
            ctx.stroke(c, with: .color(p.brass.opacity(0.85)), lineWidth: 1.4)
            drawUnflippedText(
                ctx: &ctx,
                text: strings[i].label,
                font: .system(size: 9.5, weight: .bold, design: .monospaced),
                color: active ? p.ground : p.brass,
                at: peg
            )
        }
    }

    private func drawElectricBassBody(
        ctx: inout GraphicsContext,
        endHH: CGFloat,
        isFretless: Bool,
        palette p: SayrPalette,
        pulseEnergy: Double,
        now: TimeInterval
    ) {
        let luth = p.luthier
        let bx0 = vNeckEndX - 18

        // Sculpted offset electric bass body (long ergonomic upper horn + sleek lower cutaway)
        var body = Path()
        body.move(to: CGPoint(x: bx0, y: vCenterY - endHH * 0.85))
        body.addCurve(
            to: CGPoint(x: bx0 - 52, y: vCenterY - 148),
            control1: CGPoint(x: bx0 - 6, y: vCenterY - 112),
            control2: CGPoint(x: bx0 - 24, y: vCenterY - 150)
        )
        body.addCurve(
            to: CGPoint(x: vFarX, y: vCenterY - 118),
            control1: CGPoint(x: bx0 + 38, y: vCenterY - 186),
            control2: CGPoint(x: vFarX - 42, y: vCenterY - 168)
        )
        body.addCurve(
            to: CGPoint(x: vFarX, y: vCenterY + 122),
            control1: CGPoint(x: vFarX + 18, y: vCenterY - 40),
            control2: CGPoint(x: vFarX + 18, y: vCenterY + 42)
        )
        body.addCurve(
            to: CGPoint(x: bx0 - 16, y: vCenterY + 132),
            control1: CGPoint(x: vFarX - 52, y: vCenterY + 178),
            control2: CGPoint(x: bx0 + 26, y: vCenterY + 168)
        )
        body.addCurve(
            to: CGPoint(x: bx0, y: vCenterY + endHH * 0.85),
            control1: CGPoint(x: bx0 - 24, y: vCenterY + 104),
            control2: CGPoint(x: bx0 - 8, y: vCenterY + endHH + 10)
        )
        body.closeSubpath()

        ctx.fill(
            body,
            with: .radialGradient(
                Gradient(colors: [
                    p.brass.opacity(0.18 + pulseEnergy * 0.14),
                    luth.ebonyLight.opacity(0.86),
                    luth.ebonyDark.opacity(0.95)
                ]),
                center: CGPoint(x: vBridgeX - 18, y: vCenterY),
                startRadius: 16,
                endRadius: 210
            )
        )
        ctx.stroke(body, with: .color(p.brass.opacity(0.55 + pulseEnergy * 0.25)), lineWidth: 1.6)

        // Dual Jazz / Precision Magnetic Pickups with brass pole-pieces
        let pickupXs: [CGFloat] = isFretless ? [vNeckEndX + 44] : [vNeckEndX + 26, vNeckEndX + 66]
        for px in pickupXs {
            let pRect = CGRect(x: px - 11, y: vCenterY - endHH * 0.84, width: 22, height: endHH * 1.68)
            ctx.fill(Path(roundedRect: pRect, cornerRadius: 5), with: .color(Color.black.opacity(0.72)))
            ctx.stroke(Path(roundedRect: pRect, cornerRadius: 5), with: .color(p.brass.opacity(0.56)), lineWidth: 1.1)
            let poles = ui.currentTuning.stringCount
            for k in 0..<poles {
                let py = vStringY(index: k, total: poles, atX: vNeckEndX)
                ctx.fill(Path(ellipseIn: CGRect(x: px - 3.2, y: py - 3.2, width: 6.4, height: 6.4)), with: .color(p.brass.opacity(0.86)))
            }
        }

        // High-Mass Brass Bass Bridge
        let brRect = CGRect(x: vBridgeX - 9, y: vCenterY - endHH * 0.90, width: 22, height: endHH * 1.80)
        ctx.fill(
            Path(roundedRect: brRect, cornerRadius: 4),
            with: .linearGradient(
                Gradient(colors: [p.brass.opacity(0.72), luth.ebonyLight, p.brass.opacity(0.45)]),
                startPoint: CGPoint(x: brRect.minX, y: brRect.midY),
                endPoint: CGPoint(x: brRect.maxX, y: brRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: brRect, cornerRadius: 4), with: .color(p.brass.opacity(0.85)), lineWidth: 1.0)

        // Sub-bass resonance aura ripple
        if pulseEnergy > 0.04 {
            let r1 = 36 + CGFloat(1.0 - min(1.0, pulseEnergy)) * 42 + CGFloat(sin(now * 3.0)) * 3
            ctx.stroke(
                Path(ellipseIn: CGRect(x: vBridgeX - 24 - r1, y: vCenterY - r1, width: r1 * 2, height: r1 * 2)),
                with: .color((isFretless ? p.micro : p.brass).opacity(pulseEnergy * 0.36)),
                lineWidth: 1.4
            )
        }
    }

    private func drawUprightSoundboard(
        ctx: inout GraphicsContext,
        endHH: CGFloat,
        palette p: SayrPalette,
        pulseEnergy: Double,
        now: TimeInterval
    ) {
        let bx0 = vNeckEndX - 110

        // Classical Gamba-shouldered Acoustic Upright 3/4 Spruce Soundboard
        var body = Path()
        body.move(to: CGPoint(x: bx0, y: vCenterY - endHH * 0.72))
        body.addCurve(
            to: CGPoint(x: vFarX, y: vCenterY - 158),
            control1: CGPoint(x: bx0 + 54, y: vCenterY - 156),
            control2: CGPoint(x: vFarX - 64, y: vCenterY - 178)
        )
        body.addLine(to: CGPoint(x: vFarX, y: vCenterY + 158))
        body.addCurve(
            to: CGPoint(x: bx0, y: vCenterY + endHH * 0.72),
            control1: CGPoint(x: vFarX - 64, y: vCenterY + 178),
            control2: CGPoint(x: bx0 + 54, y: vCenterY + 156)
        )
        body.closeSubpath()

        ctx.fill(
            body,
            with: .radialGradient(
                Gradient(colors: [
                    Color(hex: 0x5A361C, alpha: 0.78 + pulseEnergy * 0.16),
                    Color(hex: 0x351E0F, alpha: 0.90),
                    Color(hex: 0x1A0F08, alpha: 0.96)
                ]),
                center: CGPoint(x: vBridgeX - 12, y: vCenterY),
                startRadius: 18,
                endRadius: 230
            )
        )
        ctx.stroke(body, with: .color(p.brass.opacity(0.62)), lineWidth: 1.8)

        // Carved Golden F-Holes (top & bottom soundboard wings)
        for sign in [-1.0, 1.0] as [CGFloat] {
            var fHole = Path()
            let fy = vCenterY + sign * 96
            fHole.move(to: CGPoint(x: vNeckEndX + 16, y: fy - sign * 8))
            fHole.addCurve(
                to: CGPoint(x: vBridgeX + 34, y: fy + sign * 12),
                control1: CGPoint(x: vNeckEndX + 48, y: fy - sign * 24),
                control2: CGPoint(x: vBridgeX + 4, y: fy + sign * 26)
            )
            ctx.stroke(fHole, with: .color(Color.black.opacity(0.82)), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
            ctx.stroke(fHole, with: .color(p.brass.opacity(0.62)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }

        // Carved Maple Upright Bridge
        let brRect = CGRect(x: vBridgeX - 14, y: vCenterY - endHH * 0.92, width: 12, height: endHH * 1.84)
        ctx.fill(Path(roundedRect: brRect, cornerRadius: 3), with: .color(Color(hex: 0xD8B480, alpha: 0.88)))
        ctx.stroke(Path(roundedRect: brRect, cornerRadius: 3), with: .color(p.brass.opacity(0.85)), lineWidth: 1.0)

        if pulseEnergy > 0.04 {
            let r1 = 44 + CGFloat(sin(now * 2.5)) * 4
            ctx.stroke(
                Path(ellipseIn: CGRect(x: vBridgeX - 8 - r1, y: vCenterY - r1, width: r1 * 2, height: r1 * 2)),
                with: .color(p.brass.opacity(pulseEnergy * 0.34)),
                lineWidth: 1.3
            )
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
