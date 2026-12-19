import SwiftUI

// MARK: - Sayr BassLab UI State (StateObject)

@MainActor
final class BassLabUIState: ObservableObject {
    @Published var instrument: BassInstrumentKind = .electric4
    @Published var technique: BassTechnique = .fingerstyle
    @Published var fingering: BassFingeringSystem = .onePerFret
    @Published var grooveStyle: BassGrooveStyle = .walkingJazz
    @Published var showQuarterToneGuides: Bool = true
    @Published var lastPlayedNote: String = "E1"
    @Published var lastPlayedHz: Double = 41.20
    @Published var lastPlayedString: String = "4ª · E1"
    @Published var lastPlayedFinger: String = "0"
    @Published var activeCellKey: String? = nil
    @Published var isPlayingGroove: Bool = false
    @Published var activeGrooveStep: Int = -1
    var grooveTimer: Timer? = nil

    func stopGroove() {
        grooveTimer?.invalidate()
        grooveTimer = nil
        isPlayingGroove = false
        activeGrooveStep = -1
    }
}

// MARK: - Sayr BassLab Portal View (Option A — Dedicated Low-End & Fretless 24-TET Studio)

public struct BassLabPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = BassLabUIState()

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        let arch = state.architecture
        let entity = state.activeEntity

        VStack(spacing: 12) {
            // Top Instrument & Technique Ribbon
            bassControlHeader(entity: entity, palette: p, arch: arch)

            // Main Interactive Fingerboard (Electric 4/5/6c, Fretless 24-TET, Acoustic Upright 3/4)
            bassFingerboardCard(entity: entity, palette: p, arch: arch)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Bottom Bass Clef Telemetry + Walking Bass / Groove Bar
            bassBottomDock(entity: entity, palette: p, arch: arch)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .onAppear {
            syncBassTimbre()
        }
        .onDisappear {
            ui.stopGroove()
        }
    }

    // MARK: - Header Controls

    private func bassControlHeader(entity: ActiveEntitySnapshot, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 10) {
            // Instrument Selector
            HStack(spacing: 4) {
                ForEach(BassInstrumentKind.allCases) { kind in
                    let active = ui.instrument == kind
                    Button {
                        ui.instrument = kind
                        switch kind {
                        case .electric4, .electric5, .electric6:
                            ui.technique = .fingerstyle
                            ui.fingering = .onePerFret
                        case .fretless24:
                            ui.technique = .fretlessMwah
                            ui.fingering = .onePerFret
                            ui.showQuarterToneGuides = true
                        case .upright34:
                            ui.technique = .pizzicato
                            ui.fingering = .simandl
                        }
                        syncBassTimbre()
                        state.whisper("BassLab: \(kind.title) (\(kind.subtitle))")
                    } label: {
                        Text(kind.title)
                            .font(.system(size: 10.5, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? p.ground : p.ink.opacity(0.88))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.62 : 0.48)

            Spacer(minLength: 6)

            // Articulation / Technique Picker
            HStack(spacing: 4) {
                ForEach(BassTechnique.allCases) { tech in
                    let active = ui.technique == tech
                    Button {
                        ui.technique = tech
                        syncBassTimbre()
                    } label: {
                        Text(tech.label)
                            .font(.system(size: 10, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? p.ground : p.ink.opacity(0.82))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(active ? p.micro : Color.clear))
                            .overlay(Capsule().stroke(active ? p.micro : p.line.opacity(0.30), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.62 : 0.48)

            // Fingering Overlay Selector
            HStack(spacing: 4) {
                ForEach(BassFingeringSystem.allCases) { sys in
                    let active = ui.fingering == sys
                    Button {
                        ui.fingering = sys
                    } label: {
                        Text(sys.label)
                            .font(.system(size: 10, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? p.brass : p.muted)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(active ? p.brass.opacity(0.16) : Color.clear))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.62 : 0.48)
        }
    }

    // MARK: - Interactive Fingerboard Canvas

    private func bassFingerboardCard(entity: ActiveEntitySnapshot, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let strings = ui.instrument.stringsTopToBottom
        let isFretless = ui.instrument.isFretless
        let maxSemi = ui.instrument.maxQuarterTones / 2
        let scaleSteps = Set(entity.steps24)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ui.instrument.title.uppercased() + " · " + entity.title)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Text(ui.instrument.subtitle + (isFretless ? " · Arraste horizontalmente para glissando 24-TET" : " · Clique nas notas da escala ou toque livremente"))
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                if isFretless {
                    Button {
                        ui.showQuarterToneGuides.toggle()
                    } label: {
                        Label("Guias ¼ Tom", systemImage: ui.showQuarterToneGuides ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(ui.showQuarterToneGuides ? p.micro : p.muted)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(ui.showQuarterToneGuides ? p.micro.opacity(0.16) : p.control))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)

            GeometryReader { geo in
                let padL: CGFloat = 58
                let padR: CGFloat = 18
                let padT: CGFloat = 24
                let padB: CGFloat = 26
                let boardW = max(200, geo.size.width - padL - padR)
                let boardH = max(140, geo.size.height - padT - padB)
                let stringSpacing = boardH / CGFloat(max(1, strings.count))

                ZStack(alignment: .topLeading) {
                    Canvas { ctx, _ in
                        // Fingerboard ebony / rosewood backdrop
                        let boardRect = CGRect(x: padL, y: padT, width: boardW, height: boardH)
                        let boardGrad = Gradient(colors: [
                            p.isLight ? Color(red: 0.16, green: 0.13, blue: 0.11) : Color(red: 0.10, green: 0.09, blue: 0.08),
                            p.isLight ? Color(red: 0.11, green: 0.09, blue: 0.08) : Color(red: 0.06, green: 0.05, blue: 0.05)
                        ])
                        ctx.fill(Path(roundedRect: boardRect, cornerRadius: 10), with: .linearGradient(boardGrad, startPoint: CGPoint(x: padL, y: padT), endPoint: CGPoint(x: padL, y: padT + boardH)))
                        ctx.stroke(Path(roundedRect: boardRect, cornerRadius: 10), with: .color(p.brass.opacity(0.32)), lineWidth: 1.2)

                        // Nut (Pestana)
                        let nutRect = CGRect(x: padL, y: padT, width: 6, height: boardH)
                        ctx.fill(Path(nutRect), with: .color(p.brass.opacity(0.88)))

                        // Frets or Fretless guides
                        for semi in 1...maxSemi {
                            let x = padL + boardW * CGFloat(semi) / CGFloat(maxSemi)
                            var line = Path()
                            line.move(to: CGPoint(x: x, y: padT))
                            line.addLine(to: CGPoint(x: x, y: padT + boardH))
                            if isFretless {
                                ctx.stroke(line, with: .color(Color.white.opacity(semi == 12 ? 0.34 : 0.14)), style: StrokeStyle(lineWidth: semi == 12 ? 1.4 : 0.8, dash: [3, 4]))
                            } else {
                                ctx.stroke(line, with: .color(Color.white.opacity(semi == 12 ? 0.55 : 0.28)), lineWidth: semi == 12 ? 1.8 : 1.1)
                            }

                            // Quarter-tone intermediate guide for fretless 24-TET
                            if isFretless && ui.showQuarterToneGuides {
                                let qx = padL + boardW * (CGFloat(semi) - 0.5) / CGFloat(maxSemi)
                                var qLine = Path()
                                qLine.move(to: CGPoint(x: qx, y: padT + 4))
                                qLine.addLine(to: CGPoint(x: qx, y: padT + boardH - 4))
                                ctx.stroke(qLine, with: .color(p.micro.opacity(0.22)), style: StrokeStyle(lineWidth: 0.7, dash: [2, 5]))
                            }

                            // Fret / Position markers (3, 5, 7, 9, 12, 15, 17, 19)
                            if [3, 5, 7, 9, 12, 15, 17, 19].contains(semi) {
                                let labelX = padL + boardW * (CGFloat(semi) - 0.5) / CGFloat(maxSemi)
                                let posText = (ui.instrument == .upright34 && semi == 12) ? "12 (Thumb)" : "\(semi)"
                                ctx.draw(
                                    Text(posText)
                                        .font(.system(size: 9, weight: semi == 12 ? .bold : .medium, design: .monospaced))
                                        .foregroundStyle(semi == 12 ? p.brass : p.muted),
                                    at: CGPoint(x: labelX, y: padT + boardH + 13)
                                )
                            }
                        }

                        // Strings (thick wound bass strings)
                        for (idx, str) in strings.enumerated() {
                            let y = padT + (CGFloat(idx) + 0.5) * stringSpacing
                            var sPath = Path()
                            sPath.move(to: CGPoint(x: padL, y: y))
                            sPath.addLine(to: CGPoint(x: padL + boardW, y: y))
                            ctx.stroke(sPath, with: .color(p.brass.opacity(0.55 + Double(idx) * 0.06)), lineWidth: CGFloat(str.gauge))

                            // Open string badge on the left
                            let badgeRect = CGRect(x: 8, y: y - 11, width: 42, height: 22)
                            ctx.fill(Path(roundedRect: badgeRect, cornerRadius: 7), with: .color(p.panel.opacity(0.92)))
                            ctx.stroke(Path(roundedRect: badgeRect, cornerRadius: 7), with: .color(p.brass.opacity(0.45)), lineWidth: 0.9)
                            ctx.draw(
                                Text(str.label)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.brass),
                                at: CGPoint(x: 29, y: y)
                            )

                            // Scale / Maqam nodes along the string
                            let stepIncrement = isFretless ? 1 : 2 // 1q on fretless, 2q (1 semitone) on fretted
                            var qOffset = 0
                            while qOffset <= ui.instrument.maxQuarterTones {
                                let absQ = str.openQ + qOffset
                                let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                                let inScale = scaleSteps.isEmpty || scaleSteps.contains(relQ)
                                if inScale {
                                    let isRoot = (relQ == 0)
                                    let isGhammaz = (relQ == entity.ghammazQ && entity.ghammazQ > 0)
                                    let isMicro = (relQ % 2 == 1)
                                    let nx: CGFloat = qOffset == 0
                                        ? padL - 1
                                        : padL + boardW * (CGFloat(qOffset) / 2.0 - 0.35) / CGFloat(maxSemi)
                                    let r: CGFloat = isRoot ? 11.5 : (isGhammaz ? 10.5 : (isMicro ? 9.5 : 8.5))
                                    let nodeColor: Color = isRoot ? p.brass : (isGhammaz ? p.accentBlue : (isMicro ? p.micro : Color.white.opacity(0.86)))
                                    let cellKey = "\(idx)_\(qOffset)"
                                    let isActive = (ui.activeCellKey == cellKey)

                                    let circleRect = CGRect(x: nx - r, y: y - r, width: r * 2, height: r * 2)
                                    ctx.fill(Path(ellipseIn: circleRect), with: .color(isActive ? p.statusOk : nodeColor.opacity(isRoot || isGhammaz || isMicro ? 0.92 : 0.24)))
                                    ctx.stroke(Path(ellipseIn: circleRect), with: .color(nodeColor.opacity(0.95)), lineWidth: isActive ? 2.0 : 1.0)

                                    let semi = qOffset / 2
                                    let finger = ui.fingering.fingerLabel(forSemitone: semi)
                                    let labelText = (ui.fingering != .none && !finger.isEmpty)
                                        ? finger
                                        : MicrotonalTheory.noteLabel(forQuarterTone: absQ)
                                    ctx.draw(
                                        Text(labelText)
                                            .font(.system(size: isRoot ? 8.5 : 7.8, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isRoot || isGhammaz || isMicro || isActive ? Color.black : Color.white),
                                        at: CGPoint(x: nx, y: y)
                                    )
                                }
                                qOffset += stepIncrement
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleFingerboardTouch(
                                    at: value.location,
                                    padL: padL,
                                    padT: padT,
                                    boardW: boardW,
                                    boardH: boardH,
                                    strings: strings,
                                    isFretless: isFretless
                                )
                            }
                    )
                }
            }
            .padding(.bottom, 8)
        }
        .sayrSmokeGlass(palette: p, cornerRadius: 20, material: .hudWindow, tintOpacity: p.isLight ? 0.68 : 0.56, borderAccent: p.brass.opacity(0.26))
    }

    // MARK: - Bottom Telemetry & Walking Bass / Groove Dock

    private func bassBottomDock(entity: ActiveEntitySnapshot, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 12) {
            // Bass Clef Live Telemetry Pod
            HStack(spacing: 10) {
                Text("𝄢")
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(p.brass)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(ui.lastPlayedNote)
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ink)
                        Text(String(format: "%.2f Hz", ui.lastPlayedHz))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.brass)
                    }
                    Text("\(ui.lastPlayedString) · Dedo \(ui.lastPlayedFinger) · \(ui.technique.label)")
                        .font(.system(size: 10))
                        .foregroundStyle(p.muted)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.65 : 0.52)

            Spacer()

            // Walking Bass / Groove / Maqam Line Generator
            HStack(spacing: 6) {
                ForEach(BassGrooveStyle.allCases) { style in
                    let active = ui.grooveStyle == style
                    Button {
                        ui.grooveStyle = style
                    } label: {
                        Text(style.label)
                            .font(.system(size: 10, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? p.ground : p.ink.opacity(0.85))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    toggleGroovePlayback(entity: entity)
                } label: {
                    Label(ui.isPlayingGroove ? "Parar Linha" : "Tocar Linha", systemImage: ui.isPlayingGroove ? "stop.fill" : "play.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.ground)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(ui.isPlayingGroove ? p.micro : p.statusOk))
                }
                .buttonStyle(.plain)
            }
            .padding(5)
            .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.65 : 0.52)
        }
    }

    // MARK: - Audio & Interaction Helpers

    private func syncBassTimbre() {
        state.audio.updateAcousticModel(
            timbre: ui.technique.timbre,
            rishaPosition: ui.technique.brightness,
            roomAmbience: state.roomAmbience,
            irMix: 0.45
        )
    }

    private func handleFingerboardTouch(
        at loc: CGPoint,
        padL: CGFloat,
        padT: CGFloat,
        boardW: CGFloat,
        boardH: CGFloat,
        strings: [BassStringSpec],
        isFretless: Bool
    ) {
        let relY = (loc.y - padT) / max(1, boardH)
        let strIdx = max(0, min(strings.count - 1, Int(relY * CGFloat(strings.count))))
        let str = strings[strIdx]

        let maxSemi = ui.instrument.maxQuarterTones / 2
        let normX = max(0.0, min(1.0, (loc.x - padL) / max(1, boardW)))
        let rawQ = normX * Double(ui.instrument.maxQuarterTones)
        let qOffset: Int
        if loc.x < padL + 8 {
            qOffset = 0
        } else if isFretless {
            qOffset = max(0, min(ui.instrument.maxQuarterTones, Int(rawQ.rounded())))
        } else {
            let semi = max(1, min(maxSemi, Int((normX * Double(maxSemi)).rounded(.up))))
            qOffset = semi * 2
        }

        let cellKey = "\(strIdx)_\(qOffset)"
        if ui.activeCellKey == cellKey { return }
        ui.activeCellKey = cellKey

        let absQ = Double(str.openQ + qOffset)
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: absQ, rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
        let label = MicrotonalTheory.noteLabel(forQuarterTone: Int(absQ.rounded()))
        ui.lastPlayedNote = label
        ui.lastPlayedHz = hz
        ui.lastPlayedString = "\(strIdx + 1)ª · \(str.label)"
        ui.lastPlayedFinger = ui.fingering.fingerLabel(forSemitone: qOffset / 2)

        syncBassTimbre()
        state.audio.playPluck(frequencyHz: hz, velocity: ui.technique.velocity)
        state.lastPlayedLabel = label
        state.lastPlayedHz = hz
    }

    private func toggleGroovePlayback(entity: ActiveEntitySnapshot) {
        if ui.isPlayingGroove {
            ui.stopGroove()
            return
        }
        syncBassTimbre()
        let line = ui.grooveStyle.generateLine(entity: entity, rootQ: state.rootQ)
        guard !line.isEmpty else { return }
        ui.isPlayingGroove = true
        ui.activeGrooveStep = 0
        let beatSec = 60.0 / Double(max(40, state.bpm))
        var idx = 0

        func playCurrent() {
            let step = line[idx % line.count]
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: step.q, rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            let label = MicrotonalTheory.noteLabel(forQuarterTone: Int(step.q.rounded()))
            ui.activeGrooveStep = idx % line.count
            ui.lastPlayedNote = label
            ui.lastPlayedHz = hz
            state.audio.playPluck(frequencyHz: hz, velocity: step.accent ? ui.technique.velocity : ui.technique.velocity * 0.78)
            idx += 1
        }

        playCurrent()
        ui.grooveTimer = Timer.scheduledTimer(withTimeInterval: beatSec, repeats: true) { _ in
            Task { @MainActor in
                guard ui.isPlayingGroove else { return }
                playCurrent()
            }
        }
    }
}
