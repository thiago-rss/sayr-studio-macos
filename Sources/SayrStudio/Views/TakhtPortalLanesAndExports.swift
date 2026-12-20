import AppKit
import SwiftUI
import UniformTypeIdentifiers

extension TakhtPortalView {
    // MARK: - 5. Voice Lanes (Sculptural Score / Tactile Grid / Microtonal Staff)

    func ensembleVoiceLanes(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let hasSolo = ensemble.tracks.contains(where: { $0.solo })
        return VStack(spacing: 9) {
            ForEach(ensemble.tracks.indices, id: \.self) { tIdx in
                let track = ensemble.tracks[tIdx]
                let accent = familyAccentColor(for: track.family, palette: p)
                let isMutedPlayAlong = ensemble.playAlongEnabled && ensemble.playAlongMutedTrackId == track.id
                let isAudible = !track.muted && !isMutedPlayAlong && (!hasSolo || track.solo)
                let isArmed = (ensemble.armedTrackId == track.id)

                HStack(spacing: 10) {
                    voiceHeaderPlate(
                        trackIndex: tIdx,
                        track: track,
                        accent: accent,
                        isAudible: isAudible,
                        isArmed: isArmed,
                        palette: p,
                        arch: arch
                    )

                    switch ui.scoreViewMode {
                    case .sculpturalScore:
                        sculpturalScoreLane(trackIndex: tIdx, track: track, accent: accent, isAudible: isAudible, palette: p, arch: arch)
                    case .tactileGrid:
                        tactileGridLane(trackIndex: tIdx, track: track, accent: accent, isAudible: isAudible, palette: p, arch: arch)
                    case .microtonalStaff:
                        microtonalStaffLane(trackIndex: tIdx, track: track, accent: accent, isAudible: isAudible, palette: p, arch: arch)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .sayrSmokeGlass(
                    palette: p,
                    cornerRadius: arch.cardRadius,
                    material: .hudWindow,
                    tintOpacity: p.isLight ? 0.64 : 0.48,
                    borderAccent: isArmed ? Color.red.opacity(0.62) : (track.solo ? p.brass.opacity(0.60) : (ui.hoveredTrackId == track.id ? accent.opacity(0.45) : nil))
                )
                .onHover { hovering in
                    if hovering { ui.hoveredTrackId = track.id }
                    else if ui.hoveredTrackId == track.id { ui.hoveredTrackId = nil }
                }
            }
        }
    }

    private func voiceHeaderPlate(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        accent: Color,
        isAudible: Bool,
        isArmed: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(isArmed ? Color.red : (isAudible ? accent : p.muted.opacity(0.30)))
                    .frame(width: 3.5, height: 18)

                Menu {
                    ForEach(EnsembleInstrumentFamily.allCases) { fam in
                        Menu(fam.title) {
                            ForEach(EnsembleVoiceTemplate.templates(in: fam)) { tpl in
                                Button(tpl.name) {
                                    ensemble.pushUndoSnapshot()
                                    ensemble.tracks[tIdx].role = tpl.role
                                    ensemble.tracks[tIdx].timbre = tpl.timbre
                                    ensemble.tracks[tIdx].customName = tpl.name
                                    ensemble.auditionTrack(ensemble.tracks[tIdx], state: state)
                                    ensemble.autoSave(bpm: state.bpm)
                                }
                            }
                        }
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 3) {
                            Text(track.displayName)
                                .font(.system(size: 11.2, weight: .bold))
                                .foregroundStyle(isAudible ? p.ink : p.muted)
                                .lineLimit(1)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 7.2, weight: .bold))
                                .foregroundStyle(p.muted.opacity(0.7))
                        }
                        Text(track.subtitleLabel)
                            .font(.system(size: 8.8, weight: .medium))
                            .foregroundStyle(p.muted)
                            .lineLimit(1)
                    }
                }
                .menuStyle(.borderlessButton)

                Spacer(minLength: 2)

                // Arm REC (Bidirectional recording from instruments & MIDI/MPE)
                Button {
                    ensemble.toggleArmTrack(id: track.id)
                    if ensemble.armedTrackId == track.id {
                        state.whisper("Pista armada: \(track.displayName) — toque em qualquer instrumento ou MIDI")
                    }
                } label: {
                    Circle()
                        .fill(isArmed ? Color.red : p.muted.opacity(0.42))
                        .frame(width: 8, height: 8)
                        .frame(width: 19, height: 18)
                        .background(RoundedRectangle(cornerRadius: 5).fill(isArmed ? Color.red.opacity(0.18) : p.control))
                }
                .buttonStyle(.plain)
                .help("Armar para gravar direto dos instrumentos ou MIDI")

                // Open in Native Instrument Portal (Ensemble -> Instruments)
                Button {
                    ensemble.openTrackInNativePortal(trackId: track.id, barIndex: ensemble.selectedBarIndex, state: state)
                } label: {
                    Image(systemName: "arrow.up.forward.app")
                        .font(.system(size: 9.0, weight: .semibold))
                        .foregroundStyle(p.accentBlue)
                        .frame(width: 19, height: 18)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.control))
                }
                .buttonStyle(.plain)
                .help("Abrir em \(track.nativePortal.title) para estudar ou gravar")

                // Track Action Menu (Block edit, Kits, Iqa' Import, Counterpoint, Vault, Rename, Reorder)
                Menu {
                    Button("Renomear Pista...") {
                        ui.renameDraft = track.displayName
                        ui.renamingTrackId = track.id
                    }
                    if tIdx > 0 {
                        Button("Mover para Cima") { ensemble.moveTrack(fromIndex: tIdx, toIndex: tIdx - 1, bpm: state.bpm) }
                    }
                    if tIdx + 1 < ensemble.tracks.count {
                        Button("Mover para Baixo") { ensemble.moveTrack(fromIndex: tIdx, toIndex: tIdx + 1, bpm: state.bpm) }
                    }

                    Divider()
                    let selB = ensemble.selectedBarIndex
                    Button("Copiar Compasso C\(selB + 1)") {
                        ensemble.copyBar(trackIndex: tIdx, barIndex: selB)
                        state.whisper("Compasso C\(selB + 1) copiado de \(track.displayName)")
                    }
                    if ensemble.clipboardBarNotes != nil {
                        Button("Colar em C\(selB + 1)") {
                            ensemble.pasteBar(trackIndex: tIdx, barIndex: selB, bpm: state.bpm)
                            state.whisper("Colado em \(track.displayName) C\(selB + 1)")
                        }
                    }
                    if selB + 1 < ensemble.barCount {
                        Button("Duplicar C\(selB + 1) → C\(selB + 2)") {
                            ensemble.duplicateBarToNext(trackIndex: tIdx, barIndex: selB, bpm: state.bpm)
                        }
                    }
                    Button("Salvar C\(selB + 1) no Cofre de Frases") {
                        ensemble.saveBarToPhraseVault(trackIndex: tIdx, barIndex: selB)
                        state.whisper("Frase C\(selB + 1) salva no Cofre")
                    }

                    if track.isPercussion {
                        Divider()
                        Menu("Kit de Percussão (16 Kits)") {
                            ForEach(PercussionKitCategory.allCases) { cat in
                                Menu(cat.label) {
                                    ForEach(PercussionKitProfile.kits(in: cat)) { kit in
                                        Button(kit.label) {
                                            ensemble.pushUndoSnapshot()
                                            ensemble.tracks[tIdx].drumKitRaw = kit.rawValue
                                            ensemble.auditionTrack(ensemble.tracks[tIdx], state: state)
                                            ensemble.autoSave(bpm: state.bpm)
                                        }
                                    }
                                }
                            }
                        }
                        Menu("Importar Ciclo do Iqa' Studio (84+)") {
                            ForEach(MicrotonalTheory.culturalRegions.filter { $0.id != "all" }, id: \.id) { reg in
                                let pats = MicrotonalTheory.iqaPatterns.filter { $0.region == reg.id }
                                if !pats.isEmpty {
                                    Menu(reg.label) {
                                        ForEach(pats) { pat in
                                            Button("\(pat.name) (\(pat.meterLabel))") {
                                                ensemble.importIqaPattern(pat, intoTrackIndex: tIdx, bpm: state.bpm)
                                                state.whisper("Ciclo \(pat.name) importado em \(track.displayName)")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    } else {
                        Divider()
                        Button("Transpor +1 Grau") { ensemble.transposeTrack(trackIndex: tIdx, deltaDegrees: 1, bpm: state.bpm) }
                        Button("Transpor −1 Grau") { ensemble.transposeTrack(trackIndex: tIdx, deltaDegrees: -1, bpm: state.bpm) }
                        Menu("Assistente de Contraponto Modal") {
                            ForEach(EnsembleCounterpointStyle.allCases) { style in
                                Button(style.title) {
                                    ensemble.applyCounterpoint(style: style, toTrackIndex: tIdx, allMaqamat: state.allMaqamat, bpm: state.bpm)
                                    state.whisper("\(style.shortTitle) gerado em \(track.displayName)")
                                }
                            }
                        }
                    }

                    Divider()
                    Button("Limpar Notas desta Pista") { ensemble.clearTrack(at: tIdx, bpm: state.bpm) }
                    Button("Remover Pista", role: .destructive) { ensemble.removeTrack(id: track.id, bpm: state.bpm) }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                        .frame(width: 19, height: 18)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.control))
                }
                .menuStyle(.borderlessButton)
            }

            // Bottom micro-controls: M / S + Volume + Octave
            HStack(spacing: 5) {
                Button("M") { ensemble.tracks[tIdx].muted.toggle() }
                    .buttonStyle(.plain)
                    .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                    .foregroundStyle(track.muted ? p.ground : p.muted)
                    .frame(width: 18, height: 16)
                    .background(RoundedRectangle(cornerRadius: 4).fill(track.muted ? p.micro : p.control))

                Button("S") { ensemble.tracks[tIdx].solo.toggle() }
                    .buttonStyle(.plain)
                    .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                    .foregroundStyle(track.solo ? p.ground : p.muted)
                    .frame(width: 18, height: 16)
                    .background(RoundedRectangle(cornerRadius: 4).fill(track.solo ? p.brass : p.control))

                Slider(value: $ensemble.tracks[tIdx].volume, in: 0.0...1.0)
                    .controlSize(.mini)
                    .tint(accent)

                if !track.isPercussion {
                    HStack(spacing: 1) {
                        Button("−") { ensemble.tracks[tIdx].octaveOffset = max(-2, ensemble.tracks[tIdx].octaveOffset - 1) }
                            .buttonStyle(.plain)
                            .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .frame(width: 13, height: 14)
                        Text(track.octaveOffset == 0 ? "8ª" : "\(track.octaveOffset > 0 ? "+" : "")\(track.octaveOffset)")
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .foregroundStyle(track.octaveOffset == 0 ? p.muted : p.brass)
                            .frame(minWidth: 15)
                        Button("+") { ensemble.tracks[tIdx].octaveOffset = min(2, ensemble.tracks[tIdx].octaveOffset + 1) }
                            .buttonStyle(.plain)
                            .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted)
                            .frame(width: 13, height: 14)
                    }
                    .padding(.horizontal, 3)
                    .padding(.vertical, 1.5)
                    .background(Capsule().fill(p.control.opacity(0.75)))
                }
            }
        }
        .frame(width: 214)
    }

    // MARK: - 5A. Sculptural Melodic Contour & Polyphonic Cabochon Score Lane

    private func sculpturalScoreLane(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        accent: Color,
        isAudible: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let laneHeight: CGFloat = track.isPercussion ? 58 : 84
        let degreeLevels = track.isPercussion ? 3 : 7
        let total = max(4, ensemble.totalSteps)
        let spb = max(1, ensemble.stepsPerBar)
        let minLaneW: CGFloat = max(560.0, CGFloat(total) * 24.0)

        return ScrollView(.horizontal, showsIndicators: total > 32) {
            GeometryReader { geo in
                let w = max(1, geo.size.width)
                let h = max(1, geo.size.height)

                Canvas { ctx, size in
                    let stepW = size.width / CGFloat(total)
                    let padY: CGFloat = track.isPercussion ? 12.0 : 13.0
                    let usableH = max(12.0, size.height - padY * 2)

                    func yForDegree(_ d: Int) -> CGFloat {
                        let clamped = max(0, min(degreeLevels - 1, d))
                        let norm = CGFloat(clamped) / CGFloat(max(1, degreeLevels - 1))
                        return size.height - padY - norm * usableH
                    }

                    // 1. Bar chambers + modulation & loop highlights
                    for barIdx in 0..<ensemble.barCount {
                        let bx = CGFloat(barIdx * spb) * stepW
                        let bw = stepW * CGFloat(spb)
                        let isEven = (barIdx % 2 == 0)
                        let inLoop = ensemble.loopEnabled && barIdx >= ensemble.loopStartBar && barIdx <= ensemble.loopEndBar
                        let isMod = barIdx > 0 && (
                            ensemble.bars[barIdx - 1].maqamId != ensemble.bars[barIdx].maqamId ||
                            ensemble.bars[barIdx - 1].rootQ != ensemble.bars[barIdx].rootQ
                        )
                        ctx.fill(
                            Path(CGRect(x: bx, y: 0, width: bw, height: size.height)),
                            with: .color(inLoop ? p.statusOk.opacity(0.06) : p.ink.opacity(isEven ? (p.isLight ? 0.032 : 0.044) : (p.isLight ? 0.012 : 0.018)))
                        )
                        if barIdx > 0 {
                            var barLine = Path()
                            barLine.move(to: CGPoint(x: bx, y: 4))
                            barLine.addLine(to: CGPoint(x: bx, y: size.height - 4))
                            ctx.stroke(
                                barLine,
                                with: .color(isMod ? p.micro.opacity(0.65) : p.line.opacity(0.38)),
                                style: isMod ? StrokeStyle(lineWidth: 1.4, dash: [3, 2]) : StrokeStyle(lineWidth: 0.9)
                            )
                        }
                    }

                    // 2. Guide rails
                    if track.isPercussion {
                        let labels = ["D", "T", "K"]
                        for lvl in 0..<3 {
                            let y = yForDegree(lvl)
                            var line = Path()
                            line.move(to: CGPoint(x: 4, y: y))
                            line.addLine(to: CGPoint(x: size.width - 4, y: y))
                            ctx.stroke(line, with: .color(p.line.opacity(lvl == 0 ? 0.34 : 0.20)), lineWidth: 0.75)
                            ctx.draw(Text(labels[lvl]).font(.system(size: 7.5, weight: .bold, design: .monospaced)).foregroundStyle(p.muted.opacity(0.45)), at: CGPoint(x: 9, y: y - 5))
                        }
                    } else {
                        for lvl in [0, 2, 4, 6] {
                            let y = yForDegree(lvl)
                            var line = Path()
                            line.move(to: CGPoint(x: 4, y: y))
                            line.addLine(to: CGPoint(x: size.width - 4, y: y))
                            let col = lvl == 0 ? p.brass.opacity(0.32) : (lvl == 4 ? p.luthier.ghammazGem.opacity(0.24) : p.line.opacity(0.18))
                            ctx.stroke(line, with: .color(col), lineWidth: lvl == 0 ? 0.95 : 0.70)
                        }
                    }

                    // 3. Step-Record Cursor (when armed)
                    if ensemble.armedTrackId == track.id && ensemble.stepRecordCursor < total {
                        let rx = CGFloat(ensemble.stepRecordCursor) * stepW
                        ctx.fill(Path(CGRect(x: rx, y: 0, width: stepW, height: size.height)), with: .color(Color.red.opacity(0.14)))
                    }

                    // 4. Playhead Light Beam
                    if ensemble.currentStep >= 0 && ensemble.currentStep < total {
                        let px = (CGFloat(ensemble.currentStep) + 0.5) * stepW
                        ctx.fill(
                            Path(CGRect(x: px - stepW * 0.5, y: 0, width: stepW, height: size.height)),
                            with: .linearGradient(Gradient(colors: [accent.opacity(0.26), accent.opacity(0.08)]), startPoint: CGPoint(x: px, y: 0), endPoint: CGPoint(x: px, y: size.height))
                        )
                        var needle = Path()
                        needle.move(to: CGPoint(x: px, y: 0))
                        needle.addLine(to: CGPoint(x: px, y: size.height))
                        ctx.stroke(needle, with: .color(accent.opacity(0.82)), lineWidth: 1.4)
                    }

                    // 5. Hover Ghost Cabochon
                    if let hover = ui.hoveredTarget, hover.trackId == track.id, hover.stepIndex >= 0, hover.stepIndex < total {
                        let hx = (CGFloat(hover.stepIndex) + 0.5) * stepW
                        let hy = yForDegree(hover.degree)
                        ctx.stroke(
                            Path(ellipseIn: CGRect(x: hx - 8.5, y: hy - 8.5, width: 17, height: 17)),
                            with: .color(accent.opacity(0.65)),
                            style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2.0])
                        )
                    }

                    // 6. Melodic Silk Contour Ribbon (primary voice)
                    if !track.isPercussion {
                        var activePoints: [CGPoint] = []
                        for sIdx in 0..<total {
                            if let deg = track.primaryDegree(at: sIdx) {
                                activePoints.append(CGPoint(x: (CGFloat(sIdx) + 0.5) * stepW, y: yForDegree(deg)))
                            }
                        }
                        if activePoints.count >= 2 {
                            var ribbon = Path()
                            ribbon.move(to: activePoints[0])
                            for i in 1..<activePoints.count {
                                let prev = activePoints[i - 1]
                                let cur = activePoints[i]
                                let midX = (prev.x + cur.x) * 0.5
                                ribbon.addCurve(to: cur, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: cur.y))
                            }
                            ctx.stroke(ribbon, with: .color(accent.opacity(isAudible ? 0.36 : 0.12)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                        }
                    }

                    // 7. Polyphonic Atelier Cabochons + Duration Tails + Articulation Glyphs
                    for sIdx in 0..<total {
                        let notes = track.notes(at: sIdx)
                        guard !notes.isEmpty else { continue }
                        let barIdx = min(ensemble.bars.count - 1, sIdx / spb)
                        let cx = (CGFloat(sIdx) + 0.5) * stepW
                        let isPlayhead = (sIdx == ensemble.currentStep)

                        // Vertical chord stem if polyphonic (>1 note at this step)
                        if notes.count > 1, let firstNote = notes.first, let lastNote = notes.last {
                            let yLow = yForDegree(firstNote.degree)
                            let yHigh = yForDegree(lastNote.degree)
                            var stem = Path()
                            stem.move(to: CGPoint(x: cx, y: yLow))
                            stem.addLine(to: CGPoint(x: cx, y: yHigh))
                            ctx.stroke(stem, with: .color(accent.opacity(isAudible ? 0.72 : 0.22)), lineWidth: 1.8)
                        }

                        for ev in notes {
                            let pt = CGPoint(x: cx, y: yForDegree(ev.degree))
                            let noteInfo = resolvedNoteInfo(track: track, barIdx: barIdx, degree: ev.degree, palette: p, accent: accent)

                            // Duration sustain tail ribbon when durationSteps > 1
                            if ev.durationSteps > 1 {
                                let tailW = CGFloat(min(total - sIdx, ev.durationSteps) - 1) * stepW + stepW * 0.38
                                let tailRect = CGRect(x: pt.x, y: pt.y - 3.2, width: tailW, height: 6.4)
                                ctx.fill(Path(roundedRect: tailRect, cornerRadius: 3.2), with: .color(noteInfo.bg.opacity(isAudible ? 0.32 : 0.10)))
                            }

                            ctx.drawLayer { layer in
                                layer.opacity = (isAudible ? 1.0 : 0.30) * (ev.articulation == .ghost ? 0.65 : 1.0)
                                if isPlayhead {
                                    let haloR: CGFloat = 15.0
                                    layer.fill(
                                        Path(ellipseIn: CGRect(x: pt.x - haloR, y: pt.y - haloR, width: haloR * 2, height: haloR * 2)),
                                        with: .radialGradient(Gradient(colors: [accent.opacity(0.65), Color.clear]), center: pt, startRadius: 2, endRadius: haloR)
                                    )
                                }
                                let jewelScale: CGFloat = (isPlayhead ? 0.72 : 0.60) * (ev.articulation == .accent ? 1.10 : 1.0)
                                SayrFretboardCanvasHelpers.drawAtelierNoteJewel(
                                    ctx: &layer,
                                    center: pt,
                                    isRoot: track.isPercussion ? (ev.degree == 0) : noteInfo.isRoot,
                                    isGhammaz: track.isPercussion ? (ev.degree == 1) : noteInfo.isGhammaz,
                                    isMicro: track.isPercussion ? (ev.degree >= 2) : noteInfo.isMicro,
                                    isOpen: false,
                                    colorblindActive: state.colorblindMode != .off,
                                    luth: p.luthier,
                                    scale: jewelScale
                                )
                                layer.draw(
                                    Text(noteInfo.label)
                                        .font(.system(size: noteInfo.label.count > 2 ? 7.0 : 8.0, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color(hex: 0xFFFDF8)),
                                    at: pt
                                )
                                if !ev.articulation.glyph.isEmpty {
                                    layer.draw(
                                        Text(ev.articulation.glyph)
                                            .font(.system(size: 8.5, weight: .bold))
                                            .foregroundStyle(p.brass),
                                        at: CGPoint(x: pt.x + 8.5, y: pt.y - 8.5)
                                    )
                                }
                            }
                        }
                    }
                }
                .contentShape(Rectangle())
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let loc):
                        let stepIdx = max(0, min(total - 1, Int((loc.x / w) * CGFloat(total))))
                        let deg = degreeFromY(loc.y, height: h, levels: degreeLevels, isPercussion: track.isPercussion)
                        ui.hoveredTarget = EnsembleHoverTarget(trackId: track.id, stepIndex: stepIdx, degree: deg)
                    case .ended:
                        if ui.hoveredTarget?.trackId == track.id { ui.hoveredTarget = nil }
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { val in
                            let stepIdx = max(0, min(total - 1, Int((val.location.x / w) * CGFloat(total))))
                            let deg = degreeFromY(val.location.y, height: h, levels: degreeLevels, isPercussion: track.isPercussion)
                            ensemble.paintOrToggleStep(trackIndex: tIdx, stepIndex: stepIdx, targetDegree: deg, state: state)
                        }
                )
                .clipShape(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous).stroke(p.line.opacity(0.32), lineWidth: 0.85))
            }
            .frame(minWidth: minLaneW, maxWidth: .infinity, minHeight: laneHeight, maxHeight: laneHeight)
        }
        .frame(height: laneHeight)
    }

    private func degreeFromY(_ y: CGFloat, height: CGFloat, levels: Int, isPercussion: Bool) -> Int {
        let padY: CGFloat = isPercussion ? 12.0 : 13.0
        let usableH = max(12.0, height - padY * 2)
        let norm = 1.0 - max(0.0, min(1.0, (y - padY) / usableH))
        return max(0, min(levels - 1, Int((norm * CGFloat(levels - 1)).rounded())))
    }

    // MARK: - 5B. Tactile Grid Lane

    private func tactileGridLane(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        accent: Color,
        isAudible: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let spb = max(1, ensemble.stepsPerBar)
        return ScrollView(.horizontal, showsIndicators: ensemble.totalSteps > 32) {
            HStack(spacing: 5) {
                ForEach(0..<ensemble.barCount, id: \.self) { barIdx in
                    let isBarEven = (barIdx % 2 == 0)
                    HStack(spacing: 2.5) {
                        ForEach(0..<spb, id: \.self) { beat in
                            let stepIdx = barIdx * spb + beat
                            tactileGridCell(
                                trackIndex: tIdx,
                                track: track,
                                barIdx: barIdx,
                                stepIdx: stepIdx,
                                isBarEven: isBarEven,
                                accent: accent,
                                isAudible: isAudible,
                                palette: p,
                                arch: arch
                            )
                        }
                    }
                    .padding(2.5)
                    .background(RoundedRectangle(cornerRadius: min(9, arch.controlRadius + 1), style: .continuous).fill(p.ink.opacity(isBarEven ? 0.018 : 0.0)))
                }
            }
        }
    }

    private func tactileGridCell(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        barIdx: Int,
        stepIdx: Int,
        isBarEven: Bool,
        accent: Color,
        isAudible: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let notes = track.notes(at: stepIdx)
        let deg = notes.first?.degree
        let isPlayhead = (stepIdx == ensemble.currentStep)
        let info = deg.map { resolvedNoteInfo(track: track, barIdx: barIdx, degree: $0, palette: p, accent: accent) }
        let labelText: String = {
            guard let base = info?.label else { return "·" }
            return notes.count > 1 ? "\(base)+\(notes.count - 1)" : base
        }()
        let cornerRadius: CGFloat = min(7, arch.controlRadius)
        let fontWeight: Font.Weight = (deg != nil) ? .bold : .regular
        let fgColor: Color = isPlayhead ? p.ground : (info?.fg ?? p.muted.opacity(0.38))
        let idleOpacity: Double = isBarEven ? (p.isLight ? 0.045 : 0.055) : (p.isLight ? 0.024 : 0.028)
        let bgColor: Color = {
            if isPlayhead { return accent }
            if let resolved = info { return resolved.bg.opacity(isAudible ? 0.24 : 0.08) }
            return p.ink.opacity(idleOpacity)
        }()
        let borderColor: Color = {
            if isPlayhead { return p.luthier.rosetteRing }
            if let resolved = info { return resolved.border.opacity(isAudible ? 0.72 : 0.22) }
            return .clear
        }()
        let borderWidth: CGFloat = isPlayhead ? 1.3 : 0.85

        return Button {
            ensemble.cycleCell(trackIndex: tIdx, stepIndex: stepIdx, state: state)
        } label: {
            Text(labelText)
                .font(.system(size: 9.0, weight: fontWeight, design: .monospaced))
                .foregroundStyle(fgColor)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .frame(minWidth: 22, maxWidth: .infinity, minHeight: 40)
                .background(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(bgColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(borderColor, lineWidth: borderWidth)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 5C. Synchronized Traditional Microtonal Western Staff Lane (Tier 4 #15)

    private func microtonalStaffLane(
        trackIndex tIdx: Int,
        track: TakhtTrack,
        accent: Color,
        isAudible: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let total = max(4, ensemble.totalSteps)
        let spb = max(1, ensemble.stepsPerBar)
        let laneH: CGFloat = 86
        let minLaneW: CGFloat = max(580.0, CGFloat(total) * 26.0)

        return ScrollView(.horizontal, showsIndicators: total > 32) {
            Canvas { ctx, size in
                let leftClefW: CGFloat = 34.0
                let usableW = max(1.0, size.width - leftClefW - 8.0)
                let stepW = usableW / CGFloat(total)
                let lineGap: CGFloat = 7.5
                let staffTop = (size.height - lineGap * 4) * 0.5

                // 5 traditional staff lines
                for l in 0..<5 {
                    let y = staffTop + CGFloat(l) * lineGap
                    var path = Path()
                    path.move(to: CGPoint(x: 6, y: y))
                    path.addLine(to: CGPoint(x: size.width - 6, y: y))
                    ctx.stroke(path, with: .color(p.ink.opacity(p.isLight ? 0.34 : 0.30)), lineWidth: 0.85)
                }

                // Clef glyph
                let clefText = track.isPercussion ? "∥" : (track.family == .bass ? "𝄢" : "𝄞")
                ctx.draw(
                    Text(clefText)
                        .font(.system(size: track.isPercussion ? 14 : 24))
                        .foregroundStyle(p.brass.opacity(0.88)),
                    at: CGPoint(x: 18, y: staffTop + lineGap * 2)
                )

                // Barlines
                for b in 0...ensemble.barCount {
                    let bx = leftClefW + CGFloat(b * spb) * stepW
                    var bl = Path()
                    bl.move(to: CGPoint(x: bx, y: staffTop))
                    bl.addLine(to: CGPoint(x: bx, y: staffTop + lineGap * 4))
                    ctx.stroke(bl, with: .color(p.ink.opacity(b == ensemble.barCount ? 0.65 : 0.32)), lineWidth: b == ensemble.barCount ? 1.6 : 0.9)
                }

                // Playhead
                if ensemble.currentStep >= 0 && ensemble.currentStep < total {
                    let px = leftClefW + (CGFloat(ensemble.currentStep) + 0.5) * stepW
                    ctx.fill(Path(CGRect(x: px - stepW * 0.45, y: 4, width: stepW * 0.9, height: size.height - 8)), with: .color(accent.opacity(0.18)))
                }

                // Notes with quarter-tone accidentals (d, ‡, ♭, ♯)
                for sIdx in 0..<total {
                    let notes = track.notes(at: sIdx)
                    guard !notes.isEmpty else { continue }
                    let barIdx = min(ensemble.bars.count - 1, sIdx / spb)
                    let bar = ensemble.bars[barIdx]
                    let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
                    let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
                    let nx = leftClefW + (CGFloat(sIdx) + 0.5) * stepW
                    let isPlayhead = (sIdx == ensemble.currentStep)

                    for ev in notes {
                        let ny: CGFloat
                        let acc: String
                        if track.isPercussion {
                            ny = staffTop + CGFloat(3 - min(2, ev.degree)) * lineGap
                            acc = ev.degree == 0 ? "D" : (ev.degree == 1 ? "T" : "K")
                        } else {
                            let absQ = track.effectiveOctaveBaseQ + bar.rootQ + steps24[ev.degree % steps24.count]
                            let diatonic = EnsembleExporter.staffDiatonicOffset(absQ: absQ, isBassClef: track.family == .bass)
                            ny = staffTop + 2 * lineGap - CGFloat(diatonic) * (lineGap * 0.5)
                            acc = EnsembleExporter.quarterToneAccidentalGlyph(absQ: absQ)
                        }
                        let clampedY = max(12, min(size.height - 12, ny))
                        let noteColor = isPlayhead ? p.brass : (isAudible ? p.ink : p.muted.opacity(0.35))

                        // Notehead
                        ctx.fill(Path(ellipseIn: CGRect(x: nx - 4.0, y: clampedY - 2.9, width: 8.0, height: 5.8)), with: .color(noteColor))

                        // Stem
                        var stem = Path()
                        stem.move(to: CGPoint(x: nx + 3.6, y: clampedY))
                        stem.addLine(to: CGPoint(x: nx + 3.6, y: clampedY - 19))
                        ctx.stroke(stem, with: .color(noteColor), lineWidth: 1.0)

                        if !acc.isEmpty {
                            ctx.draw(
                                Text(acc)
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle((acc == "d" || acc == "‡") ? p.micro : noteColor),
                                at: CGPoint(x: nx - 9.0, y: clampedY)
                            )
                        }
                        if !ev.articulation.glyph.isEmpty {
                            ctx.draw(
                                Text(ev.articulation.glyph)
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(p.brass),
                                at: CGPoint(x: nx, y: clampedY - 24)
                            )
                        }
                    }
                }
            }
            .frame(minWidth: minLaneW, maxWidth: .infinity, minHeight: laneH, maxHeight: laneH)
            .background(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.025 : 0.045)))
            .overlay(RoundedRectangle(cornerRadius: arch.controlRadius + 2, style: .continuous).stroke(p.line.opacity(0.32), lineWidth: 0.85))
        }
        .frame(height: laneH)
    }

    // MARK: - 6. Open-Add Footer Strip

    func openAddFooterStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 10) {
            if ensemble.tracks.count < 8 {
                Button {
                    ui.instrumentPickerOpen = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("Adicionar Instrumento à Câmara (\(ensemble.tracks.count)/8)")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(p.brass)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(p.brass.opacity(0.12)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.40), lineWidth: 0.9))
                }
                .buttonStyle(.plain)
            } else {
                Text("Limite de 8 vozes simultâneas na câmara atingido")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            }

            Spacer()

            Button {
                ensemble.loadOpenChamber(
                    maqamId: state.currentMaqam.id,
                    maqamName: state.currentMaqam.name,
                    rootQ: state.rootQ,
                    rootLabel: state.currentRoot.label,
                    bpm: state.bpm
                )
                state.whisper("Câmara esvaziada")
            } label: {
                Text("Esvaziar Câmara")
                    .font(.system(size: 10.2, weight: .medium))
                    .foregroundStyle(p.muted)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.control.opacity(0.65)))
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 2)
    }

    // MARK: - 7. Atelier 6-Family Instrument Picker & Rename Sheet

    func instrumentPickerBody(palette p: SayrPalette, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CATÁLOGO DA CÂMARA · \(ensemble.tracks.count)/8 VOZES")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(p.brass)
                    Text("Selecione qualquer instrumento para adicionar ao conjunto")
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                if !compact {
                    Button("Fechar") { ui.instrumentPickerOpen = false }
                        .buttonStyle(.plain)
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.control))
                        .foregroundStyle(p.ink)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(EnsembleInstrumentFamily.allCases) { fam in
                        let sel = ui.pickerFamily == fam
                        let accent = familyAccentColor(for: fam, palette: p)
                        Button { ui.pickerFamily = fam } label: {
                            HStack(spacing: 5) {
                                Image(systemName: fam.sfSymbol).font(.system(size: 10, weight: .semibold))
                                Text(fam.shortTitle).font(.system(size: 10.2, weight: sel ? .bold : .medium))
                            }
                            .foregroundStyle(sel ? p.ground : p.ink.opacity(0.86))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(sel ? accent : p.control.opacity(0.80)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            let templates = EnsembleVoiceTemplate.templates(in: ui.pickerFamily)
            let accent = familyAccentColor(for: ui.pickerFamily, palette: p)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 7) {
                ForEach(templates) { tpl in
                    let alreadyCount = ensemble.tracks.filter {
                        tpl.role == .iqa ? $0.isPercussion : (!$0.isPercussion && $0.timbre == tpl.timbre)
                    }.count
                    Button {
                        if let added = ensemble.addVoice(from: tpl, bpm: state.bpm) {
                            ensemble.auditionTrack(added, state: state)
                            state.whisper("Adicionado: \(tpl.name)")
                        } else {
                            state.whisper("Máximo de 8 vozes na câmara")
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Circle().fill(accent.opacity(0.85)).frame(width: 7, height: 7)
                            VStack(alignment: .leading, spacing: 1.5) {
                                Text(tpl.name).font(.system(size: 11, weight: .bold)).foregroundStyle(p.ink).lineLimit(1)
                                Text(tpl.subtitle).font(.system(size: 9.4)).foregroundStyle(p.muted).lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            if alreadyCount > 0 {
                                Text("×\(alreadyCount)")
                                    .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                                    .foregroundStyle(accent)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(accent.opacity(0.16)))
                            }
                            Image(systemName: "plus").font(.system(size: 10, weight: .bold)).foregroundStyle(p.brass)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(p.elevated.opacity(p.isLight ? 0.85 : 0.72)))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(alreadyCount > 0 ? accent.opacity(0.45) : p.line.opacity(0.35), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    .disabled(ensemble.tracks.count >= 8)
                }
            }
        }
    }

    func renameTrackSheet(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Renomear Pista")
                .font(.system(size: 14, weight: .bold, design: .serif))
                .foregroundStyle(p.ink)
            TextField("Nome da pista", text: $ui.renameDraft)
                .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("Cancelar") { ui.renamingTrackId = nil }
                Button("Salvar") {
                    if let id = ui.renamingTrackId {
                        ensemble.renameTrack(trackId: id, newName: ui.renameDraft, bpm: state.bpm)
                    }
                    ui.renamingTrackId = nil
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 300)
        .background(p.panel)
        .preferredColorScheme(p.isLight ? .light : .dark)
    }

    // MARK: - Helpers & Export Actions

    func familyAccentColor(for family: EnsembleInstrumentFamily, palette p: SayrPalette) -> Color {
        switch family {
        case .plucked: return p.brass
        case .bass: return p.statusOk
        case .windsAndVoice: return p.micro
        case .bowed: return p.accentBlue
        case .keysAndZithers: return p.luthier.rootGem
        case .percussion: return p.luthier.ghammazGem
        }
    }

    private func resolvedNoteInfo(track: TakhtTrack, barIdx: Int, degree: Int, palette p: SayrPalette, accent: Color) -> (label: String, fg: Color, bg: Color, border: Color, isRoot: Bool, isGhammaz: Bool, isMicro: Bool) {
        if track.isPercussion {
            switch degree {
            case 0: return ("D", p.brass, p.brass, p.luthier.rosetteRing, true, false, false)
            case 1: return ("T", p.luthier.sadaf, p.luthier.sadaf, p.luthier.sadaf, false, true, false)
            default: return ("K", p.micro, p.micro, p.micro, false, false, true)
            }
        }
        let bar = ensemble.bars.indices.contains(barIdx) ? ensemble.bars[barIdx] : ensemble.bars[0]
        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let relQ = steps[degree % steps.count]
        let isRoot = (relQ == 0)
        let isGhammaz = (maqam.ghammazQ > 0 && relQ == maqam.ghammazQ) || (degree == 4 && !isRoot)
        let isMicro = (relQ % 2 != 0)
        let absQ = track.effectiveOctaveBaseQ + bar.rootQ + relQ
        let label = ui.showNoteNames ? MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ) : "\(degree + 1)"
        let fg: Color = isRoot ? p.luthier.rootGem : (isMicro ? p.micro : (isGhammaz ? p.luthier.ghammazGem : accent))
        let border: Color = isRoot ? p.luthier.rosetteRing : (isMicro ? p.micro : accent)
        return (label, fg, fg, border, isRoot, isGhammaz, isMicro)
    }

    func hoverTelemetryText(track: TakhtTrack, stepIndex: Int, degree: Int) -> String {
        let spb = max(1, ensemble.stepsPerBar)
        let barIdx = min(ensemble.bars.count - 1, max(0, stepIndex / spb))
        let beat = (stepIndex % spb) + 1
        if track.isPercussion {
            let stroke = degree == 0 ? "Dum (Grave)" : (degree == 1 ? "Tak (Borda)" : "Ka (Ornamento)")
            return "\(track.displayName) · C\(barIdx + 1):\(beat) · \(stroke)"
        }
        let bar = ensemble.bars[barIdx]
        let maqam = state.allMaqamat.first(where: { $0.id == bar.maqamId }) ?? state.allMaqamat[0]
        let steps = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let relQ = steps[degree % steps.count]
        let absQ = track.effectiveOctaveBaseQ + bar.rootQ + relQ
        let noteName = MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
        let microTag = (relQ % 2 != 0) ? " · ¼ tom" : ""
        return "\(track.displayName) · C\(barIdx + 1):\(beat) · \(noteName) (Grau \(degree + 1))\(microTag)"
    }

    func exportEnsembleMIDI() {
        guard !ensemble.tracks.isEmpty else {
            state.whisper("Adicione ao menos uma voz antes de exportar MIDI")
            return
        }
        let data = EnsembleExporter.exportMIDI(
            title: ensemble.chamberTitle,
            bpm: state.bpm,
            timeSignature: ensemble.timeSignature,
            subdivision: ensemble.subdivision,
            bars: ensemble.bars,
            tracks: ensemble.tracks,
            allMaqamat: state.allMaqamat,
            temperament: state.temperament
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-ensemble-\(ensemble.selectedPresetId)-\(state.bpm)bpm.mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try data.write(to: url, options: .atomic)
                state.whisper("MIDI 24-TET salvo: \(url.lastPathComponent)")
            } catch {
                state.whisper("Erro ao salvar MIDI: \(error.localizedDescription)")
            }
        }
    }

    func exportEnsembleWAVStems() {
        guard !ensemble.tracks.isEmpty else {
            state.whisper("Adicione ao menos uma voz antes de exportar WAV 24-bit")
            return
        }
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Exportar Master + Stems Aqui"
        panel.title = "Escolha a pasta para salvar Master 24-bit + Stems do Sayr Ensemble"
        if panel.runModal() == .OK, let folder = panel.url {
            state.whisper("Renderizando Master + Stems 24-bit via SayrDSP C++20...")
            let files = EnsembleExporter.renderWavMasterAndStems24Bit(
                bpm: state.bpm,
                timeSignature: ensemble.timeSignature,
                subdivision: ensemble.subdivision,
                bars: ensemble.bars,
                tracks: ensemble.tracks,
                allMaqamat: state.allMaqamat,
                temperament: state.temperament,
                a4Hz: state.a4Hz,
                globalHumanize: ensemble.globalHumanize
            )
            var saved = 0
            for (fname, wavData) in files {
                let target = folder.appendingPathComponent(fname)
                if (try? wavData.write(to: target, options: .atomic)) != nil {
                    saved += 1
                }
            }
            state.whisper("Exportados \(saved) arquivos WAV 24-bit em \(folder.lastPathComponent)")
        }
    }

    func exportEnsembleMusicXML() {
        guard !ensemble.tracks.isEmpty else {
            state.whisper("Adicione ao menos um instrumento antes de exportar MusicXML")
            return
        }
        let xml = EnsembleExporter.exportMusicXML(
            title: ensemble.chamberTitle,
            bpm: state.bpm,
            timeSignature: ensemble.timeSignature,
            subdivision: ensemble.subdivision,
            bars: ensemble.bars,
            tracks: ensemble.tracks,
            allMaqamat: state.allMaqamat
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-ensemble-\(ensemble.selectedPresetId).musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            state.writeTextWithFeedback(xml, to: url, successMessage: "MusicXML 4.0 salvo: \(url.lastPathComponent)")
        }
    }

    func exportEnsemblePDF() {
        guard !ensemble.tracks.isEmpty else {
            state.whisper("Adicione ao menos um instrumento antes de exportar Partitura PDF")
            return
        }
        guard let pdf = EnsembleExporter.renderMicrotonalStaffPDF(
            title: ensemble.chamberTitle,
            bpm: state.bpm,
            timeSignature: ensemble.timeSignature,
            subdivision: ensemble.subdivision,
            bars: ensemble.bars,
            tracks: ensemble.tracks,
            allMaqamat: state.allMaqamat
        ) else {
            state.whisper("Não foi possível gerar a partitura PDF")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-ensemble-\(ensemble.selectedPresetId)-24tet.pdf"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try pdf.write(to: url, options: .atomic)
                state.whisper("Partitura PDF 24-TET salva: \(url.lastPathComponent)")
            } catch {
                state.whisper("Erro ao salvar PDF: \(error.localizedDescription)")
            }
        }
    }

    func exportUnifiedWorkbookPDF() {
        guard let pdf = StudySheetExporter.renderUnifiedWorkbookPDF(
            maqam: state.currentMaqam,
            root: state.currentRoot,
            a4Hz: state.a4Hz,
            iqa: state.currentIqa,
            temperament: state.temperament,
            modulationTarget: state.showIntiqalOverlay ? state.intiqalTargetMaqam : nil,
            ensembleTitle: ensemble.chamberTitle,
            bpm: state.bpm,
            timeSignature: ensemble.timeSignature,
            subdivision: ensemble.subdivision,
            bars: ensemble.bars,
            tracks: ensemble.tracks,
            allMaqamat: state.allMaqamat
        ) else {
            state.whisper("Não foi possível gerar o Caderno Unificado PDF")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-caderno-unificado-\(state.currentMaqam.id)-24tet.pdf"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try pdf.write(to: url, options: .atomic)
                state.whisper("Caderno Unificado PDF salvo: \(url.lastPathComponent)")
            } catch {
                state.whisper("Erro ao salvar Caderno PDF: \(error.localizedDescription)")
            }
        }
    }
}
