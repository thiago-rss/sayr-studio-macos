import SwiftUI

extension MelographPortalView {

    // MARK: - Dynamic Intonation Color Helper

    func intonationColor(forCents cents: Double, palette p: SayrPalette) -> Color {
        let absC = abs(cents)
        if absC <= 15.0 { return p.statusOk }
        if absC <= 30.0 { return p.brass }
        return p.micro
    }

    /// Constrói um `Path` suave por splines Catmull-Rom → Bézier cúbica sobre um trecho contínuo de pontos,
    /// eliminando o aspecto espesso/borrado ("giz de cera") de segmentos isolados com round-cap sobrepostos.
    func smoothCatmullRomPath(for points: [CGPoint], tension: CGFloat = 0.45) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        if points.count == 1 { return path }
        if points.count == 2 {
            path.addLine(to: points[1])
            return path
        }
        for i in 0..<(points.count - 1) {
            let p0 = points[max(0, i - 1)]
            let p1 = points[i]
            let p2 = points[i + 1]
            let p3 = points[min(points.count - 1, i + 2)]
            let cp1 = CGPoint(
                x: p1.x + (p2.x - p0.x) * tension / 3.0,
                y: p1.y + (p2.y - p0.y) * tension / 3.0
            )
            let cp2 = CGPoint(
                x: p2.x - (p3.x - p1.x) * tension / 3.0,
                y: p2.y - (p3.y - p1.y) * tension / 3.0
            )
            path.addCurve(to: p2, control1: cp1, control2: cp2)
        }
        return path
    }

    /// Agrupa amostras em trechos melódicos contínuos (quebrando silêncios/pausas e saltos abruptos)
    /// e aplica suavização óptica de alta precisão para traçado contínuo de osciloscópio.
    private func continuousPhraseRuns(samples: [PitchSample], coords: [CGPoint]) -> [(indices: [Int], points: [CGPoint])] {
        guard !samples.isEmpty, samples.count == coords.count else { return [] }
        var runs: [(indices: [Int], points: [CGPoint])] = []
        var curIndices: [Int] = [0]
        var curPoints: [CGPoint] = [coords[0]]
        for i in 1..<samples.count {
            let dt = samples[i].timestamp - samples[i - 1].timestamp
            let dq = abs(samples[i].quarterTone - samples[i - 1].quarterTone)
            if dt > 0.42 || dt < 0.0 || dq > 7.5 {
                if !curPoints.isEmpty {
                    runs.append((curIndices, curPoints))
                }
                curIndices = [i]
                curPoints = [coords[i]]
            } else {
                curIndices.append(i)
                curPoints.append(coords[i])
            }
        }
        if !curPoints.isEmpty {
            runs.append((curIndices, curPoints))
        }
        return runs
    }

    /// Classifica a zona de entonação em 3 faixas para agrupar traços contínuos sem criar nós sobrepostos.
    private func intonationBand(forCents cents: Double) -> Int {
        let absC = abs(cents)
        if absC <= 15.0 { return 0 }
        if absC <= 30.0 { return 1 }
        return 2
    }

    private func bandColor(_ band: Int, palette p: SayrPalette) -> Color {
        switch band {
        case 0: return p.statusOk
        case 1: return p.brass
        default: return p.micro
        }
    }

    // MARK: - Lens 0: Full-Bleed Linear Corridors (Precision Optical Spline + Metal GPU)

    func linearLensView(
        entity: ActiveEntitySnapshot,
        activeSamples: [PitchSample],
        isOffline: Bool,
        highlightedTargetQ: Int?,
        palette p: SayrPalette
    ) -> some View {
        let useMetalSpec = SayrMetalRuntime.shared.isAvailable
        return GeometryReader { geo in
            let showHistogram = ui.showHistogram && activeSamples.count >= 4
            let histW: CGFloat = showHistogram ? 82 : 0
            let padL: CGFloat = 58
            let padR: CGFloat = 20 + histW
            let padTop: CGFloat = 122
            let padBot: CGFloat = 72
            let plotW = max(10, geo.size.width - padL - padR)
            let plotH = max(10, geo.size.height - padTop - padBot)

            ZStack(alignment: .topLeading) {
                if useMetalSpec && state.melographShowSpectrogram && !state.melographSpectrumHistory.isEmpty {
                    if state.proMotion120HzEnabled && SayrMetalRuntime.shared.isProMotionMelographAvailable {
                        let lastSample = activeSamples.last
                        let pitchNormY: Double = {
                            guard let s = lastSample else { return -1.0 }
                            let qMod = (s.quarterTone.truncatingRemainder(dividingBy: 24.0) + 24.0).truncatingRemainder(dividingBy: 24.0)
                            return max(0.05, min(0.95, qMod / 24.0))
                        }()
                        let lockGlow: Double = {
                            guard let s = lastSample else { return 0.0 }
                            return max(0.0, min(1.0, 1.0 - abs(s.centsDeviation) / 15.0))
                        }()
                        SayrProMotionMelographMetalView(
                            history: state.melographSpectrumHistory,
                            pitchNormY: pitchNormY,
                            centLockGlow: lockGlow,
                            energy: Double(max(state.micInputRms, state.telemetry.rmsLevel)) * 2.4,
                            preferredFPS: 120,
                            palette: p
                        )
                        .frame(width: plotW, height: plotH)
                        .offset(x: padL, y: padTop)
                        .allowsHitTesting(false)
                    } else {
                        SayrSpectrogramMetalView(history: state.melographSpectrumHistory, palette: p)
                            .frame(width: plotW, height: plotH)
                            .offset(x: padL, y: padTop)
                            .allowsHitTesting(false)
                    }
                }

                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        let isVocalMode = (ui.dockMode == 1)
                        let instBaseQ = state.playbackBaseOctaveQ()
                        let minQ = isVocalMode ? Double(state.vocalRegister.minQ - 2) : Double(max(48, instBaseQ - 24) + state.rootQ)
                        let maxQ = isVocalMode ? max(minQ + 36.0, Double(state.vocalRegister.maxQ + 2)) : (minQ + 36.0)
                        let bandH = max(4, plotH * CGFloat(0.60 / (maxQ - minQ))) // ±15¢ corridor
                        let tightBandH = max(2.5, plotH * CGFloat(0.48 / (maxQ - minQ))) // ±12¢ precision zone

                        var degreeCounts: [Int: Int] = [:]
                        var degreeAvgAbs: [Int: Double] = [:]
                        if showHistogram {
                            var sumAbs: [Int: Double] = [:]
                            for s in activeSamples {
                                let qKey = Int(round(s.quarterTone))
                                degreeCounts[qKey, default: 0] += 1
                                sumAbs[qKey, default: 0.0] += abs(s.centsDeviation)
                            }
                            for (k, cnt) in degreeCounts where cnt > 0 {
                                degreeAvgAbs[k] = (sumAbs[k] ?? 0.0) / Double(cnt)
                            }
                        }
                        let maxHistCount = max(1, degreeCounts.values.max() ?? 1)

                        if !useMetalSpec && state.melographShowSpectrogram && !state.melographSpectrumHistory.isEmpty {
                            let slices = state.melographSpectrumHistory
                            let colW = plotW / CGFloat(max(1, slices.count))
                            for (sIdx, bands) in slices.enumerated() {
                                let bandCount = max(1, bands.count)
                                let cellH = plotH / CGFloat(bandCount)
                                let x = padL + CGFloat(sIdx) * colW
                                for (bIdx, mag) in bands.enumerated() where mag > 0.03 {
                                    let norm = Double(min(1.0, mag))
                                    let y = padTop + plotH - CGFloat(bIdx + 1) * cellH
                                    let cellColor = norm > 0.55 ? p.brass : (norm > 0.25 ? p.micro : p.accentBlue)
                                    let alpha = norm * (p.isLight ? 0.24 : 0.30)
                                    ctx.fill(Path(CGRect(x: x, y: y, width: colW + 0.6, height: cellH + 0.5)), with: .color(cellColor.opacity(alpha)))
                                }
                            }
                        }

                        // Subtle archival vertical time-grid hairlines
                        for col in 1...5 {
                            let gx = padL + plotW * CGFloat(col) / 6.0
                            var vLine = Path()
                            vLine.move(to: CGPoint(x: gx, y: padTop))
                            vLine.addLine(to: CGPoint(x: gx, y: padTop + plotH))
                            ctx.stroke(vLine, with: .color(p.line.opacity(p.isLight ? 0.16 : 0.14)), style: StrokeStyle(lineWidth: 0.7, dash: [2, 5]))
                        }

                        if showHistogram {
                            let histX = padL + plotW + 10
                            var div = Path()
                            div.move(to: CGPoint(x: histX - 4, y: padTop))
                            div.addLine(to: CGPoint(x: histX - 4, y: padTop + plotH))
                            ctx.stroke(div, with: .color(p.line.opacity(0.32)), style: StrokeStyle(lineWidth: 0.8, dash: [3, 4]))
                            ctx.draw(
                                Text("HIST.")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.muted.opacity(0.85)),
                                at: CGPoint(x: histX + (histW - 14) * 0.5, y: padTop - 10)
                            )
                        }

                        // Fase 2: Faixa translúcida de Passaggio Vocal no Rolo Óptico (Companion Vocal)
                        if isVocalMode {
                            let reg = state.vocalRegister
                            let pLowNorm = max(0.0, min(1.0, (Double(reg.passaggioLowQ) - minQ) / (maxQ - minQ)))
                            let pHighNorm = max(0.0, min(1.0, (Double(reg.passaggioHighQ) - minQ) / (maxQ - minQ)))
                            let yTop = padTop + plotH * CGFloat(1.0 - pHighNorm)
                            let yBot = padTop + plotH * CGFloat(1.0 - pLowNorm)
                            if yBot > yTop + 2 {
                                let passRect = CGRect(x: padL, y: yTop, width: plotW, height: yBot - yTop)
                                ctx.fill(Path(passRect), with: .color(p.micro.opacity(p.isLight ? 0.14 : 0.12)))
                                var topLine = Path()
                                topLine.move(to: CGPoint(x: padL, y: yTop))
                                topLine.addLine(to: CGPoint(x: padL + plotW, y: yTop))
                                var botLine = Path()
                                botLine.move(to: CGPoint(x: padL, y: yBot))
                                botLine.addLine(to: CGPoint(x: padL + plotW, y: yBot))
                                ctx.stroke(topLine, with: .color(p.micro.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, dash: [4, 4]))
                                ctx.stroke(botLine, with: .color(p.micro.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, dash: [4, 4]))
                                ctx.draw(
                                    Text("PASSAGGIO · \(reg.shortLabel.uppercased()) (\(reg.passaggioLabel))")
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.micro),
                                    at: CGPoint(x: padL + plotW - 115, y: (yTop + yBot) * 0.5)
                                )
                            }
                        }

                        for qInt in Int(minQ)...Int(maxQ) {
                            let rel = ((qInt - state.rootQ) % 24 + 24) % 24
                            guard entity.contains(quarterToneFromRoot: rel) else { continue }
                            let normY = (Double(qInt) - minQ) / (maxQ - minQ)
                            let y = padTop + plotH * CGFloat(1.0 - normY)
                            let isRoot = rel == entity.activeRootOffsetQ
                            let isMicro = rel % 2 != 0
                            let isTarget = (highlightedTargetQ == qInt)

                            let corridorColor = isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.accentBlue))
                            let corridor = Path(CGRect(x: padL, y: y - bandH / 2, width: plotW, height: bandH))
                            ctx.fill(corridor, with: .color(corridorColor.opacity(isTarget ? 0.24 : (p.isLight ? 0.11 : 0.075))))

                            let innerZone = Path(CGRect(x: padL, y: y - tightBandH / 2, width: plotW, height: tightBandH))
                            ctx.fill(innerZone, with: .color(p.statusOk.opacity(isTarget ? 0.18 : (p.isLight ? 0.07 : 0.05))))

                            var line = Path()
                            line.move(to: CGPoint(x: padL, y: y))
                            line.addLine(to: CGPoint(x: padL + plotW, y: y))
                            ctx.stroke(
                                line,
                                with: .color(isTarget ? p.statusOk : (isRoot ? p.brass.opacity(0.72) : (isMicro ? p.micro.opacity(0.46) : p.ink.opacity(0.18)))),
                                style: StrokeStyle(lineWidth: (isTarget || isRoot) ? 1.5 : 0.9, dash: isMicro ? [4, 4] : [])
                            )

                            if let cmp = state.melographCompareTemperament {
                                let deltaCents = cmp.centsOffset(forRelativeQ: rel) - state.temperament.centsOffset(forRelativeQ: rel)
                                if abs(deltaCents) >= 1.0 {
                                    let cmpQ = Double(qInt) + deltaCents / 50.0
                                    let cmpNormY = (cmpQ - minQ) / (maxQ - minQ)
                                    let cmpY = padTop + plotH * CGFloat(1.0 - cmpNormY)
                                    var cmpLine = Path()
                                    cmpLine.move(to: CGPoint(x: padL, y: cmpY))
                                    cmpLine.addLine(to: CGPoint(x: padL + plotW, y: cmpY))
                                    ctx.stroke(cmpLine, with: .color(p.accentBlue.opacity(0.75)), style: StrokeStyle(lineWidth: 1.15, dash: [2, 3]))
                                    ctx.draw(
                                        Text(String(format: "%+.0f¢", deltaCents))
                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.accentBlue),
                                        at: CGPoint(x: padL + plotW - 18, y: cmpY - 6)
                                    )
                                }
                            }

                            let pillRect = CGRect(x: 8, y: y - 8.5, width: 42, height: 17)
                            let pillPath = Path(roundedRect: pillRect, cornerRadius: 8.5)
                            let pillAccent = isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.line))
                            ctx.fill(pillPath, with: .color(p.panel.opacity(isRoot || isTarget ? 0.88 : 0.68)))
                            ctx.stroke(pillPath, with: .color(pillAccent.opacity(isRoot || isTarget || isMicro ? 0.62 : 0.28)), lineWidth: (isRoot || isTarget) ? 1.1 : 0.7)
                            ctx.draw(
                                Text(MicrotonalTheory.noteLabel(forQuarterTone: qInt))
                                    .font(.system(size: 9.0, weight: (isRoot || isTarget) ? .bold : .semibold, design: .monospaced))
                                    .foregroundStyle(isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.ink.opacity(0.84)))),
                                at: CGPoint(x: 29, y: y)
                            )

                            if showHistogram, let cnt = degreeCounts[qInt], cnt > 0 {
                                let histX = padL + plotW + 10
                                let maxBarW = max(16, histW - 34)
                                let barW = max(4, maxBarW * CGFloat(cnt) / CGFloat(maxHistCount))
                                let barH = max(5.0, min(11.0, bandH * 0.72))
                                let avgErr = degreeAvgAbs[qInt] ?? 0.0
                                let barColor = intonationColor(forCents: avgErr, palette: p)
                                let barRect = CGRect(x: histX, y: y - barH / 2, width: barW, height: barH)
                                ctx.fill(Path(roundedRect: barRect, cornerRadius: barH / 2), with: .color(barColor.opacity(0.82)))
                                ctx.draw(
                                    Text("\(cnt)")
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.muted),
                                    at: CGPoint(x: histX + barW + 11, y: y)
                                )
                            }
                        }

                        let totalCount = activeSamples.count
                        guard totalCount >= 1 else { return }
                        let visibleCount = max(2, Int(round(Double(totalCount) / max(1.0, state.melographZoom))))
                        let maxStart = max(0, totalCount - visibleCount)
                        let startIdx = Int(round(Double(maxStart) * state.melographScroll))
                        let endIdx = min(totalCount, startIdx + visibleCount)
                        let pts = Array(activeSamples[startIdx..<endIdx])
                        guard !pts.isEmpty else { return }

                        let coords: [CGPoint] = pts.enumerated().map { i, sample in
                            let x = padL + plotW * CGFloat(i) / CGFloat(max(1, pts.count - 1))
                            let clampedQ = max(minQ, min(maxQ, sample.quarterTone))
                            let y = padTop + plotH * CGFloat(1.0 - (clampedQ - minQ) / (maxQ - minQ))
                            return CGPoint(x: x, y: y)
                        }

                        // Real-Time Lock-Free Onset Attack Markers (detected on CoreAudio RT thread)
                        if !isOffline, let tMin = pts.first?.timestamp, let tMax = pts.last?.timestamp, tMax > tMin + 0.05 {
                            let span = tMax - tMin
                            for onset in state.melographOnsets where onset.timestamp >= tMin && onset.timestamp <= tMax {
                                let ox = padL + plotW * CGFloat((onset.timestamp - tMin) / span)
                                var tick = Path()
                                tick.move(to: CGPoint(x: ox, y: padTop))
                                tick.addLine(to: CGPoint(x: ox, y: padTop + plotH))
                                let alpha = min(0.55, max(0.16, Double(onset.strength) * 0.55))
                                ctx.stroke(tick, with: .color(p.brass.opacity(alpha)), style: StrokeStyle(lineWidth: 0.9, dash: [2, 3]))
                                let diamond = Path { d in
                                    d.move(to: CGPoint(x: ox, y: padTop + 2))
                                    d.addLine(to: CGPoint(x: ox + 3, y: padTop + 5))
                                    d.addLine(to: CGPoint(x: ox, y: padTop + 8))
                                    d.addLine(to: CGPoint(x: ox - 3, y: padTop + 5))
                                    d.closeSubpath()
                                }
                                ctx.fill(diamond, with: .color(p.brass.opacity(min(0.88, alpha + 0.30))))
                            }
                        }

                        // Precision Optical Oscilloscope Trace (continuous Catmull-Rom spline, zero crayon blobs)
                        let phraseRuns = continuousPhraseRuns(samples: pts, coords: coords)
                        for run in phraseRuns {
                            guard run.points.count >= 2 else { continue }
                            let fullCurve = smoothCatmullRomPath(for: run.points)

                            // Subtle translucent gradient fill under the phrase curve
                            var area = fullCurve
                            if let lastP = run.points.last, let firstP = run.points.first {
                                area.addLine(to: CGPoint(x: lastP.x, y: padTop + plotH))
                                area.addLine(to: CGPoint(x: firstP.x, y: padTop + plotH))
                                area.closeSubpath()
                                ctx.fill(area, with: .linearGradient(
                                    Gradient(colors: [p.brass.opacity(p.isLight ? 0.14 : 0.16), Color.clear]),
                                    startPoint: CGPoint(x: 0, y: padTop),
                                    endPoint: CGPoint(x: 0, y: padTop + plotH)
                                ))
                            }

                            // Soft continuous optical halo (single unified stroke — zero overlapping knots)
                            ctx.stroke(
                                fullCurve,
                                with: .color(p.brass.opacity(p.isLight ? 0.14 : 0.18)),
                                style: StrokeStyle(lineWidth: 4.2, lineCap: .round, lineJoin: .round)
                            )

                            // Crisp anti-aliased primary stroke batched by contiguous intonation color runs
                            var runStart = 0
                            while runStart < run.indices.count - 1 {
                                let band = intonationBand(forCents: pts[run.indices[runStart + 1]].centsDeviation)
                                var runEnd = runStart + 1
                                while runEnd < run.indices.count - 1 &&
                                      intonationBand(forCents: pts[run.indices[runEnd + 1]].centsDeviation) == band {
                                    runEnd += 1
                                }
                                let slicePts = Array(run.points[runStart...runEnd])
                                let subPath = smoothCatmullRomPath(for: slicePts)
                                let col = bandColor(band, palette: p)
                                ctx.stroke(
                                    subPath,
                                    with: .color(col.opacity(0.95)),
                                    style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round)
                                )
                                if band == 0 {
                                    ctx.stroke(
                                        subPath,
                                        with: .color(Color(hex: 0xFFFDF8).opacity(0.72)),
                                        style: StrokeStyle(lineWidth: 0.70, lineCap: .round, lineJoin: .round)
                                    )
                                }
                                runStart = runEnd
                            }
                        }

                        // Ghost Sayr Reference Track (ascending/descending modal guide contour)
                        if ui.showGhostSayr && !entity.steps24.isEmpty {
                            let seq = entity.steps24 + entity.steps24.reversed().dropFirst()
                            let ghostBaseQ = isVocalMode ? state.vocalRegister.octaveAlignedRootQ(rootQ: state.rootQ) : (instBaseQ + state.rootQ)
                            var ghost = Path()
                            for (idx, st) in seq.enumerated() {
                                let gx = padL + plotW * CGFloat(idx) / CGFloat(max(1, seq.count - 1))
                                let gq = Double(ghostBaseQ + st)
                                let gy = padTop + plotH * CGFloat(1.0 - (max(minQ, min(maxQ, gq)) - minQ) / (maxQ - minQ))
                                let pt = CGPoint(x: gx, y: gy)
                                if idx == 0 { ghost.move(to: pt) } else { ghost.addLine(to: pt) }
                            }
                            ctx.stroke(ghost, with: .color(p.brass.opacity(0.42)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [6, 5]))
                        }

                        // Intiqal v2 Modulation Timeline Strip along bottom of Linear stage
                        if let rep = state.intiqalReport, !rep.segments.isEmpty, rep.totalDurationSec > 0.1 {
                            let stripY = padTop + plotH - 22
                            for (sIdx, seg) in rep.segments.enumerated() {
                                let x0 = padL + plotW * CGFloat(max(0.0, min(1.0, seg.startSec / rep.totalDurationSec)))
                                let x1 = padL + plotW * CGFloat(max(0.0, min(1.0, seg.endSec / rep.totalDurationSec)))
                                let segW = max(18, x1 - x0)
                                let segColor = seg.isModulation ? p.micro : (sIdx % 2 == 0 ? p.brass : p.accentBlue)
                                let segRect = CGRect(x: x0 + 1, y: stripY, width: segW - 2, height: 18)
                                ctx.fill(Path(roundedRect: segRect, cornerRadius: 5), with: .color(segColor.opacity(0.24)))
                                ctx.stroke(Path(roundedRect: segRect, cornerRadius: 5), with: .color(segColor.opacity(0.70)), lineWidth: 0.9)
                                ctx.draw(
                                    Text("\(seg.maqamName) (\(seg.confidencePct)%)")
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.ink),
                                    at: CGPoint(x: segRect.midX, y: segRect.midY)
                                )
                                if seg.isModulation {
                                    var modLine = Path()
                                    modLine.move(to: CGPoint(x: x0, y: padTop))
                                    modLine.addLine(to: CGPoint(x: x0, y: stripY))
                                    ctx.stroke(modLine, with: .color(p.micro.opacity(0.65)), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                                    ctx.draw(
                                        Text("INTIQAL")
                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.micro),
                                        at: CGPoint(x: x0 + 22, y: padTop + 10)
                                    )
                                }
                            }
                        }

                        if isOffline, let firstT = pts.first?.timestamp, let lastT = pts.last?.timestamp, lastT > firstT {
                            let normC = (state.melographCursorSec - firstT) / (lastT - firstT)
                            if normC >= 0.0 && normC <= 1.0 {
                                let cx = padL + plotW * CGFloat(normC)
                                var curLine = Path()
                                curLine.move(to: CGPoint(x: cx, y: padTop))
                                curLine.addLine(to: CGPoint(x: cx, y: padTop + plotH))
                                ctx.stroke(curLine, with: .color(p.micro), style: StrokeStyle(lineWidth: 1.4, dash: [4, 3]))
                                ctx.draw(
                                    Text(String(format: "%.2fs", state.melographCursorSec))
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.micro),
                                    at: CGPoint(x: min(size.width - padR - 20, max(padL + 24, cx)), y: padTop - 10)
                                )
                            }
                        } else if let last = pts.last, let lastPt = coords.last {
                            let isEmeraldLock = abs(last.centsDeviation) <= 4.0
                            let headColor = intonationColor(forCents: last.centsDeviation, palette: p)
                            let haloR: CGFloat = isEmeraldLock ? (18.0 + CGFloat(sin(now * 7.0)) * 2.5) : 13.0
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: lastPt.x - haloR, y: lastPt.y - haloR, width: haloR * 2, height: haloR * 2)),
                                with: .radialGradient(Gradient(colors: [headColor.opacity(isEmeraldLock ? 0.55 : 0.40), Color.clear]), center: lastPt, startRadius: 2, endRadius: haloR)
                            )
                            if isEmeraldLock {
                                let phase = (now * 1.4).truncatingRemainder(dividingBy: 1.0)
                                let convR = 22.0 - CGFloat(phase) * 14.0
                                ctx.stroke(
                                    Path(ellipseIn: CGRect(x: lastPt.x - convR, y: lastPt.y - convR, width: convR * 2, height: convR * 2)),
                                    with: .color(p.statusOk.opacity((1.0 - phase) * 0.80)),
                                    lineWidth: 1.3
                                )
                            }
                            let burstAge = now - ui.lastLockBurstAt
                            if burstAge >= 0 && burstAge < 0.85 {
                                for ptcl in SayrVisualPhysics.lockInBurstParticles(age: burstAge, count: 16, maxRadius: 56) {
                                    let px = lastPt.x + ptcl.dx
                                    let py = lastPt.y + ptcl.dy
                                    let pr = ptcl.radius
                                    let pCol = ptcl.isGold ? p.brass : p.statusOk
                                    ctx.fill(
                                        Path(ellipseIn: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2)),
                                        with: .color(pCol.opacity(ptcl.opacity))
                                    )
                                }
                            }
                            let head = Path(ellipseIn: CGRect(x: lastPt.x - 4.5, y: lastPt.y - 4.5, width: 9, height: 9))
                            ctx.fill(head, with: .color(Color(hex: 0xFFFDF8)))
                            ctx.stroke(head, with: .color(headColor), lineWidth: 2.0)
                        }
                    }
                    .drawingGroup()
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        handleCanvasScrub(at: val.location, in: geo.size, samples: activeSamples, audition: false)
                    }
                    .onEnded { val in
                        handleCanvasScrub(at: val.location, in: geo.size, samples: activeSamples, audition: true)
                    }
            )
        }
    }

    // MARK: - Lens 1: Polar 360° 24-TET Optical Compass (Metal GPU)

    func polarLensView(
        entity: ActiveEntitySnapshot,
        activeSamples: [PitchSample],
        cursorSample: PitchSample?,
        palette p: SayrPalette
    ) -> some View {
        Canvas { ctx, sz in
            let center = CGPoint(x: sz.width / 2, y: sz.height / 2 + 20)
            let radius = max(40, min(sz.width, sz.height - 180) * 0.41)

            ctx.fill(
                Path(ellipseIn: CGRect(x: center.x - radius * 1.15, y: center.y - radius * 1.15, width: radius * 2.3, height: radius * 2.3)),
                with: .radialGradient(
                    Gradient(colors: [p.brass.opacity(0.14), p.stageSpot.opacity(0.18), Color.clear]),
                    center: center,
                    startRadius: radius * 0.15,
                    endRadius: radius * 1.15
                )
            )

            var cross = Path()
            cross.move(to: CGPoint(x: center.x - radius * 0.96, y: center.y))
            cross.addLine(to: CGPoint(x: center.x + radius * 0.96, y: center.y))
            cross.move(to: CGPoint(x: center.x, y: center.y - radius * 0.96))
            cross.addLine(to: CGPoint(x: center.x, y: center.y + radius * 0.96))
            ctx.stroke(cross, with: .color(p.line.opacity(0.24)), style: StrokeStyle(lineWidth: 0.75, dash: [3, 4]))

            for frac in [0.55, 0.78, 1.0] {
                let r = max(20, radius * frac)
                let ring = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                ctx.stroke(ring, with: .color(p.lineStrong.opacity(frac == 1.0 ? 0.75 : 0.32)), style: StrokeStyle(lineWidth: frac == 1.0 ? 1.4 : 0.9, dash: frac < 1.0 ? [4, 4] : []))
            }

            for tick in 0..<24 {
                let a = -Double.pi / 2.0 + (Double(tick) / 24.0) * 2.0 * Double.pi
                let isSemi = (tick % 2 == 0)
                let r0 = radius + (isSemi ? 2.0 : 4.0)
                let r1 = radius + (isSemi ? 9.0 : 6.5)
                var tp = Path()
                tp.move(to: CGPoint(x: center.x + cos(a) * r0, y: center.y + sin(a) * r0))
                tp.addLine(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
                ctx.stroke(tp, with: .color((isSemi ? p.brass : p.micro).opacity(isSemi ? 0.54 : 0.30)), lineWidth: isSemi ? 1.2 : 0.75)
            }

            var poly = Path()
            for (idx, step) in entity.steps24.enumerated() {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
            }
            poly.closeSubpath()
            ctx.fill(poly, with: .color(p.brass.opacity(0.10)))
            ctx.stroke(poly, with: .color(p.brass.opacity(0.60)), lineWidth: 1.4)

            for step in 0..<24 {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                let inScale = entity.contains(quarterToneFromRoot: step)
                let isRoot = step == entity.activeRootOffsetQ
                let isMicro = step % 2 != 0
                let dotR: CGFloat = isRoot ? 7.5 : (inScale ? 5.5 : 2.5)
                let dot = Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2))
                ctx.fill(dot, with: .color(isRoot ? p.luthier.rootGem : (inScale ? (isMicro ? p.luthier.microGem : p.ink) : p.muted.opacity(0.32))))

                if inScale {
                    let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 18), y: center.y + sin(angle) * (radius + 18))
                    let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                    ctx.draw(Text(lbl).font(.system(size: 10, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)), at: lblPt)
                }
            }

            for (idx, s) in activeSamples.suffix(24).enumerated() {
                let relQ = (s.quarterTone - Double(state.rootQ)).truncatingRemainder(dividingBy: 24.0)
                let normQ = relQ < 0 ? relQ + 24.0 : relQ
                let angle = -Double.pi / 2.0 + (normQ / 24.0) * 2.0 * Double.pi
                let rTrail = radius * (0.62 + 0.30 * CGFloat(idx) / 24.0)
                let pt = CGPoint(x: center.x + cos(angle) * rTrail, y: center.y + sin(angle) * rTrail)
                let alpha = Double(idx + 1) / 25.0
                let trailColor = intonationColor(forCents: s.centsDeviation, palette: p)
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 2.8, y: pt.y - 2.8, width: 5.6, height: 5.6)), with: .color(trailColor.opacity(alpha * 0.78)))
            }

            if let cur = cursorSample {
                let relQ = (cur.quarterTone - Double(state.rootQ)).truncatingRemainder(dividingBy: 24.0)
                let normQ = relQ < 0 ? relQ + 24.0 : relQ
                let angle = -Double.pi / 2.0 + (normQ / 24.0) * 2.0 * Double.pi
                let tip = CGPoint(x: center.x + cos(angle) * (radius * 0.94), y: center.y + sin(angle) * (radius * 0.94))
                let rayColor = intonationColor(forCents: cur.centsDeviation, palette: p)

                var ray = Path()
                ray.move(to: center)
                ray.addLine(to: tip)
                ctx.stroke(ray, with: .color(rayColor.opacity(0.24)), lineWidth: 5.0)
                ctx.stroke(ray, with: .color(rayColor), lineWidth: 2.0)
                ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 12, y: tip.y - 12, width: 24, height: 24)), with: .radialGradient(Gradient(colors: [rayColor.opacity(0.42), Color.clear]), center: tip, startRadius: 2, endRadius: 12))
                ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 5, y: tip.y - 5, width: 10, height: 10)), with: .color(rayColor))
            }

            ctx.draw(
                Text(cursorSample?.noteLabel ?? entity.shortName)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundStyle(p.brass),
                at: CGPoint(x: center.x, y: center.y - 7)
            )
            ctx.draw(
                Text(cursorSample.map { String(format: "%+.1f¢", $0.centsDeviation) } ?? "POLAR 24-TET")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted),
                at: CGPoint(x: center.x, y: center.y + 13)
            )
        }
        .drawingGroup()
    }

    // MARK: - Lens 2: Sub-Cent Microscope (±105¢ Scope, Precision Spline Curve)

    func microscopeLensView(
        activeSamples: [PitchSample],
        cursorSample: PitchSample?,
        palette p: SayrPalette
    ) -> some View {
        Canvas { ctx, sz in
            let padL: CGFloat = 58
            let padR: CGFloat = 20
            let padTop: CGFloat = 122
            let padBot: CGFloat = 72
            let plotW = max(10, sz.width - padL - padR)
            let plotH = max(10, sz.height - padTop - padBot)
            let maxRange = 105.0

            for col in 1...5 {
                let gx = padL + plotW * CGFloat(col) / 6.0
                var vLine = Path()
                vLine.move(to: CGPoint(x: gx, y: padTop))
                vLine.addLine(to: CGPoint(x: gx, y: padTop + plotH))
                ctx.stroke(vLine, with: .color(p.line.opacity(p.isLight ? 0.16 : 0.14)), style: StrokeStyle(lineWidth: 0.7, dash: [2, 5]))
            }

            let yTop15 = padTop + plotH * CGFloat(0.5 - 15.0 / (2.0 * maxRange))
            let yBot15 = padTop + plotH * CGFloat(0.5 + 15.0 / (2.0 * maxRange))
            ctx.fill(
                Path(CGRect(x: padL, y: yTop15, width: plotW, height: yBot15 - yTop15)),
                with: .color(p.statusOk.opacity(p.isLight ? 0.16 : 0.12))
            )

            let yZero = padTop + plotH * 0.5
            ctx.fill(
                Path(CGRect(x: padL, y: yZero - 6, width: plotW, height: 12)),
                with: .linearGradient(
                    Gradient(colors: [Color.clear, p.statusOk.opacity(0.18), Color.clear]),
                    startPoint: CGPoint(x: 0, y: yZero - 6),
                    endPoint: CGPoint(x: 0, y: yZero + 6)
                )
            )

            for tick in [100.0, 50.0, 15.0, 0.0, -15.0, -50.0, -100.0] {
                let y = padTop + plotH * CGFloat(0.5 - tick / (2.0 * maxRange))
                var line = Path()
                line.move(to: CGPoint(x: padL, y: y))
                line.addLine(to: CGPoint(x: padL + plotW, y: y))
                let isZero = tick == 0.0
                let isTol = abs(tick) == 15.0
                ctx.stroke(
                    line,
                    with: .color(isZero ? p.statusOk : (isTol ? p.statusOk.opacity(0.45) : p.line)),
                    style: StrokeStyle(lineWidth: isZero ? 1.6 : 0.85, dash: isZero ? [] : [4, 4])
                )
                let pillRect = CGRect(x: 6, y: y - 8.5, width: 46, height: 17)
                let pillPath = Path(roundedRect: pillRect, cornerRadius: 8.5)
                ctx.fill(pillPath, with: .color(p.panel.opacity(isZero ? 0.90 : 0.66)))
                ctx.stroke(pillPath, with: .color((isZero ? p.statusOk : (isTol ? p.statusOk.opacity(0.42) : p.line)).opacity(0.65)), lineWidth: isZero ? 1.1 : 0.7)
                ctx.draw(
                    Text(String(format: "%+.0f¢", tick))
                        .font(.system(size: 9.0, weight: isZero ? .bold : .semibold, design: .monospaced))
                        .foregroundStyle(isZero ? p.statusOk : p.muted),
                    at: CGPoint(x: 29, y: y)
                )
            }

            let pts = Array(activeSamples.suffix(80))
            guard !pts.isEmpty else { return }

            let coords: [CGPoint] = pts.enumerated().map { i, sample in
                let x = padL + plotW * CGFloat(i) / CGFloat(max(1, pts.count - 1))
                let clamped = max(-maxRange, min(maxRange, sample.centsDeviation))
                let y = padTop + plotH * CGFloat(0.5 - clamped / (2.0 * maxRange))
                return CGPoint(x: x, y: y)
            }

            if coords.count > 1 {
                let smooth = smoothCatmullRomPath(for: coords)
                ctx.stroke(smooth, with: .color(p.brass.opacity(0.16)), style: StrokeStyle(lineWidth: 3.8, lineCap: .round, lineJoin: .round))
                var runStart = 0
                while runStart < coords.count - 1 {
                    let band = intonationBand(forCents: pts[runStart + 1].centsDeviation)
                    var runEnd = runStart + 1
                    while runEnd < coords.count - 1 && intonationBand(forCents: pts[runEnd + 1].centsDeviation) == band {
                        runEnd += 1
                    }
                    let subPath = smoothCatmullRomPath(for: Array(coords[runStart...runEnd]))
                    let col = bandColor(band, palette: p)
                    ctx.stroke(subPath, with: .color(col.opacity(0.95)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
                    if band == 0 {
                        ctx.stroke(subPath, with: .color(Color(hex: 0xFFFDF8).opacity(0.68)), style: StrokeStyle(lineWidth: 0.65, lineCap: .round, lineJoin: .round))
                    }
                    runStart = runEnd
                }
            }

            if let cur = cursorSample {
                let clamped = max(-maxRange, min(maxRange, cur.centsDeviation))
                let y = padTop + plotH * CGFloat(0.5 - clamped / (2.0 * maxRange))
                let headPt = CGPoint(x: padL + plotW, y: y)
                let headColor = intonationColor(forCents: cur.centsDeviation, palette: p)
                ctx.fill(Path(ellipseIn: CGRect(x: headPt.x - 12, y: headPt.y - 12, width: 24, height: 24)), with: .radialGradient(Gradient(colors: [headColor.opacity(0.42), Color.clear]), center: headPt, startRadius: 2, endRadius: 12))
                let head = Path(ellipseIn: CGRect(x: headPt.x - 5, y: headPt.y - 5, width: 10, height: 10))
                ctx.fill(head, with: .color(headColor))
                ctx.stroke(head, with: .color(Color(hex: 0xFFFDF8)), lineWidth: 1.4)
            }
        }
        .drawingGroup()
    }
}
