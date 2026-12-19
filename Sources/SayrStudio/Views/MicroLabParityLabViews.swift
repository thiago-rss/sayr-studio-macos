import SwiftUI
import Foundation

// MARK: - MicroLab Parity Lab Views (2D Tonnetz, Plomp-Levelt Roughness Curve, 24-TET Chord Builder)

// MARK: 1. 2D Just-Intonation Tonnetz Lattice (5-limit: 3/2 horizontal × 5/4 diagonal)

private final class MicroLabTonnetzUIState: ObservableObject {
    @Published var lastPlayedLabel: String = "Toque qualquer nó (5-limit JI) ou tríade para ouvir razões puras"
    @Published var activeNodeKey: String? = nil
}

struct MicroLabTonnetz2DView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = MicroLabTonnetzUIState()

    private let cols = -3...3
    private let rows = -2...2

    private func ratioFor(fifths f: Int, thirds t: Int) -> (ratio: Double, cents: Double, label: String) {
        var r = pow(1.5, Double(f)) * pow(1.25, Double(t))
        while r >= 2.0 { r /= 2.0 }
        while r < 1.0 { r *= 2.0 }
        let cents = 1200.0 * log2(r)
        let qApprox = Int((cents / 50.0).rounded()) % 24
        let noteName = MicrotonalTheory.pitchClassLabel(forQuarterTone: (state.rootQ + qApprox) % 24)
        let ratioStr = approxRatioString(r)
        return (r, cents, "\(noteName) (\(ratioStr))")
    }

    private func approxRatioString(_ r: Double) -> String {
        let known: [(Double, String)] = [
            (1.0, "1:1"), (16.0/15.0, "16:15"), (10.0/9.0, "10:9"), (9.0/8.0, "9:8"),
            (6.0/5.0, "6:5"), (5.0/4.0, "5:4"), (4.0/3.0, "4:3"), (45.0/32.0, "45:32"),
            (3.0/2.0, "3:2"), (8.0/5.0, "8:5"), (5.0/3.0, "5:3"), (9.0/5.0, "9:5"),
            (15.0/8.0, "15:8"), (25.0/16.0, "25:16"), (32.0/25.0, "32:25"), (27.0/16.0, "27:16")
        ]
        if let hit = known.min(by: { abs($0.0 - r) < abs($1.0 - r) }), abs(hit.0 - r) < 0.012 {
            return hit.1
        }
        return String(format: "%.3f", r)
    }

    var body: some View {
        let p = state.palette
        let baseHz = MicrotonalTheory.frequencyHz(
            forQuarterTone: Double(state.microOctaveBaseQ + state.rootQ),
            rootQ: state.rootQ,
            temperament: state.temperament,
            a4Hz: state.a4Hz
        )

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("TONNETZ 2D — REDE DE ENTONAÇÃO JUSTA (5-LIMIT: 3:2 × 5:4)", systemImage: "triangle")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                Text(ui.lastPlayedLabel)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.ink)
            }

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let dx = min(92.0, w / 8.2)
                let dy = min(56.0, h / 5.4)
                let cx = w * 0.5
                let cy = h * 0.5

                ZStack {
                    Canvas { ctx, _ in
                        for t in rows {
                            for f in cols {
                                let pt = nodePos(f: f, t: t, cx: cx, cy: cy, dx: dx, dy: dy)
                                if f < cols.upperBound {
                                    let right = nodePos(f: f + 1, t: t, cx: cx, cy: cy, dx: dx, dy: dy)
                                    var path = Path()
                                    path.move(to: pt)
                                    path.addLine(to: right)
                                    ctx.stroke(path, with: .color(p.brass.opacity(0.32)), lineWidth: 1.2)
                                }
                                if t < rows.upperBound {
                                    let upRight = nodePos(f: f, t: t + 1, cx: cx, cy: cy, dx: dx, dy: dy)
                                    var path = Path()
                                    path.move(to: pt)
                                    path.addLine(to: upRight)
                                    ctx.stroke(path, with: .color(p.accentBlue.opacity(0.32)), lineWidth: 1.1)
                                    if f > cols.lowerBound {
                                        let upLeft = nodePos(f: f - 1, t: t + 1, cx: cx, cy: cy, dx: dx, dy: dy)
                                        var p2 = Path()
                                        p2.move(to: pt)
                                        p2.addLine(to: upLeft)
                                        ctx.stroke(p2, with: .color(p.micro.opacity(0.28)), lineWidth: 1.0)
                                    }
                                }
                            }
                        }
                    }

                    ForEach(Array(rows), id: \.self) { t in
                        ForEach(Array(cols), id: \.self) { f in
                            let key = "\(f)_\(t)"
                            let info = ratioFor(fifths: f, thirds: t)
                            let pt = nodePos(f: f, t: t, cx: cx, cy: cy, dx: dx, dy: dy)
                            let isOrigin = (f == 0 && t == 0)
                            let isActive = ui.activeNodeKey == key

                            Button {
                                ui.activeNodeKey = key
                                let hz = baseHz * info.ratio
                                state.audio.playPluck(frequencyHz: hz, velocity: 0.9)
                                ui.lastPlayedLabel = "\(info.label) · \(Int(info.cents.rounded()))¢ · \(String(format: "%.1f", hz)) Hz"
                            } label: {
                                VStack(spacing: 1) {
                                    Text(info.label.components(separatedBy: " ").first ?? "C")
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundStyle(isOrigin || isActive ? p.ground : p.ink)
                                    Text(approxRatioString(info.ratio))
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(isOrigin || isActive ? p.ground.opacity(0.85) : p.muted)
                                }
                                .frame(width: 44, height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(isActive ? p.micro : (isOrigin ? p.brass : p.elevated))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(isOrigin ? p.brass : p.line, lineWidth: isOrigin ? 1.5 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .position(pt)
                        }
                    }
                }
            }
            .frame(minHeight: 240)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.ground.opacity(0.45)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line, lineWidth: 1))

            HStack(spacing: 8) {
                Button("Ouvir Tríade Maior Pura (4:5:6)") {
                    for r in [1.0, 1.25, 1.5] {
                        state.audio.playPluck(frequencyHz: baseHz * r, velocity: 0.78)
                    }
                    ui.lastPlayedLabel = "Tríade Maior Justa (1:1 · 5:4 · 3:2)"
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(p.ground)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule().fill(p.brass))

                Button("Ouvir Tríade Menor Pura (10:12:15)") {
                    for r in [1.0, 1.2, 1.5] {
                        state.audio.playPluck(frequencyHz: baseHz * r, velocity: 0.78)
                    }
                    ui.lastPlayedLabel = "Tríade Menor Justa (1:1 · 6:5 · 3:2)"
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(p.ink)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule().fill(p.control))
                .overlay(Capsule().stroke(p.line, lineWidth: 1))

                Button("Ouvir Tríade Neutra (11:13.5:16.5)") {
                    for r in [1.0, 11.0 / 9.0, 1.5] {
                        state.audio.playPluck(frequencyHz: baseHz * r, velocity: 0.78)
                    }
                    ui.lastPlayedLabel = "Tríade Neutra (1:1 · 11:9 [347¢] · 3:2)"
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(p.micro)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule().fill(p.micro.opacity(0.14)))
                .overlay(Capsule().stroke(p.micro.opacity(0.45), lineWidth: 1))
            }
        }
        .padding(14)
    }

    private func nodePos(f: Int, t: Int, cx: CGFloat, cy: CGFloat, dx: CGFloat, dy: CGFloat) -> CGPoint {
        let x = cx + CGFloat(f) * dx + CGFloat(t) * (dx * 0.48)
        let y = cy - CGFloat(t) * dy
        return CGPoint(x: x, y: y)
    }
}

// MARK: 2. Plomp-Levelt Sensory Roughness / Dissonance Curve (0..1200¢)

private final class MicroLabRoughnessUIState: ObservableObject {
    @Published var probeCents: Double = 350.0
    @Published var partialCount: Int = 6
}

struct MicroLabRoughnessCurveView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = MicroLabRoughnessUIState()

    private func plompLeveltRoughness(f1: Double, f2: Double, partials: Int) -> Double {
        var total = 0.0
        for i in 1...partials {
            let a1 = pow(0.84, Double(i - 1))
            let fi = f1 * Double(i)
            for j in 1...partials {
                let a2 = pow(0.84, Double(j - 1))
                let fj = f2 * Double(j)
                let fmin = min(fi, fj)
                let df = abs(fj - fi)
                let s = 0.24 / (0.0207 * fmin + 18.96)
                let x = s * df
                let d = exp(-3.5 * x) - exp(-5.75 * x)
                total += min(a1, a2) * max(0, d)
            }
        }
        return total
    }

    var body: some View {
        let p = state.palette
        let baseHz = MicrotonalTheory.frequencyHz(
            forQuarterTone: Double(state.microOctaveBaseQ + state.rootQ),
            rootQ: state.rootQ,
            temperament: state.temperament,
            a4Hz: state.a4Hz
        )
        let activeSteps = state.activeEntity.orderedIntervalsQ
        let probeHz = baseHz * pow(2.0, ui.probeCents / 1200.0)
        let probeRough = plompLeveltRoughness(f1: baseHz, f2: probeHz, partials: ui.partialCount)

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("CURVA DE RUGOSIDADE SENSORIAL (PLOMP–LEVELT · 0–1200¢)", systemImage: "waveform.path.ecg")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                Stepper("Harmônicos: \(ui.partialCount)", value: $ui.partialCount, in: 3...8)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
            }

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let padL: CGFloat = 34
                let padR: CGFloat = 14
                let padT: CGFloat = 14
                let padB: CGFloat = 24
                let plotW = max(40, w - padL - padR)
                let plotH = max(40, h - padT - padB)

                Canvas { ctx, _ in
                    // Sample curve
                    let samples = 160
                    var vals: [Double] = []
                    vals.reserveCapacity(samples + 1)
                    var maxR = 0.001
                    for k in 0...samples {
                        let c = Double(k) / Double(samples) * 1200.0
                        let r = plompLeveltRoughness(f1: baseHz, f2: baseHz * pow(2.0, c / 1200.0), partials: ui.partialCount)
                        vals.append(r)
                        if r > maxR { maxR = r }
                    }

                    // Reference JI minima lines (3:2, 4:3, 5:4, 6:5, 11:9)
                    let refs: [(Double, String)] = [(204, "9:8"), (347, "11:9"), (386, "5:4"), (498, "4:3"), (702, "3:2"), (884, "5:3"), (1200, "2:1")]
                    for (cents, label) in refs {
                        let x = padL + CGFloat(cents / 1200.0) * plotW
                        var grid = Path()
                        grid.move(to: CGPoint(x: x, y: padT))
                        grid.addLine(to: CGPoint(x: x, y: padT + plotH))
                        ctx.stroke(grid, with: .color(p.line), style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                        ctx.draw(
                            Text(label).font(.system(size: 8.5, weight: .semibold, design: .monospaced)).foregroundColor(p.muted),
                            at: CGPoint(x: x, y: padT + plotH + 11)
                        )
                    }

                    // Curve path
                    var curve = Path()
                    for (k, r) in vals.enumerated() {
                        let x = padL + CGFloat(Double(k) / Double(samples)) * plotW
                        let y = padT + plotH - CGFloat(r / maxR) * (plotH - 6)
                        if k == 0 { curve.move(to: CGPoint(x: x, y: y)) }
                        else { curve.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    ctx.stroke(curve, with: .color(p.brass), lineWidth: 2.0)

                    // Active scale degrees overlay
                    for q in activeSteps where q >= 0 && q <= 24 {
                        let c = Double(q) * 50.0
                        let x = padL + CGFloat(c / 1200.0) * plotW
                        let r = plompLeveltRoughness(f1: baseHz, f2: baseHz * pow(2.0, c / 1200.0), partials: ui.partialCount)
                        let y = padT + plotH - CGFloat(r / maxR) * (plotH - 6)
                        let isMicro = (q % 2 == 1)
                        let dotCol = isMicro ? p.micro : p.accentBlue
                        ctx.fill(Path(ellipseIn: CGRect(x: x - 4.5, y: y - 4.5, width: 9, height: 9)), with: .color(dotCol))
                    }

                    // Probe cursor
                    let px = padL + CGFloat(ui.probeCents / 1200.0) * plotW
                    var pLine = Path()
                    pLine.move(to: CGPoint(x: px, y: padT))
                    pLine.addLine(to: CGPoint(x: px, y: padT + plotH))
                    ctx.stroke(pLine, with: .color(p.statusOk), lineWidth: 1.5)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            let norm = max(0, min(1, (val.location.x - padL) / plotW))
                            ui.probeCents = (Double(norm) * 1200.0).rounded()
                        }
                        .onEnded { _ in
                            state.audio.playPluck(frequencyHz: baseHz, velocity: 0.78)
                            state.audio.playPluck(frequencyHz: baseHz * pow(2.0, ui.probeCents / 1200.0), velocity: 0.78)
                        }
                )
            }
            .frame(minHeight: 215)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.ground.opacity(0.45)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line, lineWidth: 1))

            HStack(spacing: 10) {
                Text("Sonda: \(Int(ui.probeCents))¢ · \(String(format: "%.1f", probeHz)) Hz · Rugosidade: \(String(format: "%.2f", probeRough))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.ink)
                Spacer()
                Button("Ouvir Díade (\(Int(ui.probeCents))¢)") {
                    state.audio.playPluck(frequencyHz: baseHz, velocity: 0.82)
                    state.audio.playPluck(frequencyHz: probeHz, velocity: 0.82)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(p.ground)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(p.brass))
            }
        }
        .padding(14)
    }
}

// MARK: 3. Dedicated 24-TET Microtonal Chord Builder & Progression Player

private struct MicroChordSlot: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var intervalsQ: [Int] // relative quarter-tones from rootQ
}

private final class MicroLabChordBuilderUIState: ObservableObject {
    @Published var selectedIntervalsQ: Set<Int> = [0, 7, 14] // Neutral triad default
    @Published var progression: [MicroChordSlot] = [
        MicroChordSlot(name: "I Neutra (0-7-14)", intervalsQ: [0, 7, 14]),
        MicroChordSlot(name: "IV Justa (10-17-24)", intervalsQ: [10, 17, 24]),
        MicroChordSlot(name: "V Hijaz (14-20-26)", intervalsQ: [14, 20, 26]),
        MicroChordSlot(name: "I Rast (0-7-14-21)", intervalsQ: [0, 7, 14, 21])
    ]
    @Published var isPlayingProg: Bool = false
    @Published var activeSlotIdx: Int = -1
    private var timer: DispatchSourceTimer?
    private let timerQueue = DispatchQueue(label: "labs.sayraudio.microprog.clock", qos: .userInteractive)

    func toggleInterval(_ q: Int) {
        if selectedIntervalsQ.contains(q) {
            if selectedIntervalsQ.count > 1 { selectedIntervalsQ.remove(q) }
        } else {
            selectedIntervalsQ.insert(q)
        }
    }

    func addSlot() {
        let sorted = selectedIntervalsQ.sorted()
        let label = "Acorde (\(sorted.map { "\($0)q" }.joined(separator: "-")))"
        progression.append(MicroChordSlot(name: label, intervalsQ: sorted))
    }

    func stopProgression() {
        timer?.cancel()
        timer = nil
        isPlayingProg = false
        activeSlotIdx = -1
    }

    func toggleProgression(playSlot: @escaping (MicroChordSlot) -> Void) {
        if isPlayingProg {
            stopProgression()
            return
        }
        guard !progression.isEmpty else { return }
        isPlayingProg = true
        activeSlotIdx = 0
        playSlot(progression[0])
        let src = DispatchSource.makeTimerSource(flags: .strict, queue: timerQueue)
        src.schedule(deadline: .now() + 1.35, repeating: 1.35, leeway: .milliseconds(2))
        src.setEventHandler { [weak self] in
            DispatchQueue.main.async {
                guard let self, self.isPlayingProg else { return }
                guard !self.progression.isEmpty else {
                    self.stopProgression()
                    return
                }
                self.activeSlotIdx = (self.activeSlotIdx + 1) % self.progression.count
                playSlot(self.progression[self.activeSlotIdx])
            }
        }
        src.resume()
        timer = src
    }

    deinit {
        timer?.cancel()
    }
}

struct MicroLabChordBuilderView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = MicroLabChordBuilderUIState()

    var body: some View {
        let p = state.palette

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("CONSTRUTOR DE ACORDES 24-TET & PROGRESSÃO", systemImage: "pianokeys")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                Button("Ouvir Acorde") {
                    playIntervals(ui.selectedIntervalsQ.sorted())
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(p.ground)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.brass))

                Button("+ Adicionar à Progressão") {
                    ui.addSlot()
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(p.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.control))
                .overlay(Capsule().stroke(p.line, lineWidth: 1))
            }

            // 24-TET interval selector grid (0q..24q)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 13), spacing: 5) {
                ForEach(0...24, id: \.self) { q in
                    let on = ui.selectedIntervalsQ.contains(q)
                    let isMicro = (q % 2 == 1)
                    let note = MicrotonalTheory.pitchClassLabel(forQuarterTone: (state.rootQ + q) % 24)
                    Button {
                        ui.toggleInterval(q)
                        state.playNote(quarterTone: state.microOctaveBaseQ + state.rootQ + q, velocity: 0.72, recordToMotif: false)
                    } label: {
                        VStack(spacing: 1) {
                            Text(note)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(on ? p.ground : (isMicro ? p.micro : p.ink))
                            Text("\(q)q")
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundStyle(on ? p.ground.opacity(0.85) : p.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(on ? (isMicro ? p.micro : p.brass) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(on ? Color.clear : p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Progression Strip
            HStack(spacing: 8) {
                Button {
                    ui.toggleProgression { slot in
                        playIntervals(slot.intervalsQ)
                    }
                } label: {
                    Label(ui.isPlayingProg ? "Parar Loop" : "Tocar Progressão", systemImage: ui.isPlayingProg ? "stop.fill" : "play.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(ui.isPlayingProg ? p.statusDanger : p.ground)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(ui.isPlayingProg ? p.statusDanger.opacity(0.16) : p.brass))
                }
                .buttonStyle(.plain)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(Array(ui.progression.enumerated()), id: \.element.id) { idx, slot in
                            let active = ui.activeSlotIdx == idx
                            HStack(spacing: 6) {
                                Button(slot.name) {
                                    ui.selectedIntervalsQ = Set(slot.intervalsQ)
                                    playIntervals(slot.intervalsQ)
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(active ? p.ground : p.ink)

                                if ui.progression.count > 1 {
                                    Button {
                                        ui.progression.remove(at: idx)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 8.5, weight: .bold))
                                            .foregroundStyle(active ? p.ground : p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(active ? p.brass : p.panel))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? p.brass : p.line, lineWidth: 1))
                        }
                    }
                }
            }
        }
        .padding(14)
        .onDisappear { ui.stopProgression() }
    }

    private func playIntervals(_ intervalsQ: [Int]) {
        for q in intervalsQ {
            state.playNote(quarterTone: state.microOctaveBaseQ + state.rootQ + q, velocity: 0.72, recordToMotif: false)
        }
    }
}
