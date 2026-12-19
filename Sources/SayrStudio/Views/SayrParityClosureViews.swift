import SwiftUI
import Foundation
import AppKit
import UniformTypeIdentifiers

// MARK: - Sayr Studio Parity Closure Views
// 1. FretLab / Oud: Tension Engine + Modal Diff + Technical Etude Generator
// 2. Oud / FretLab: Taqsim Arc Coach + Hands-Free MIDI Pedal + Printable Plate/Workbook Exporter
// 3. MicroLab: Acoustic Beat Lab + Scala (.scl / .kbm) Package Exporter

// MARK: - 1. Tension Engine, Modal Diff & Technical Etude Generator

private enum EtudePatternKind: String, CaseIterable, Identifiable {
    case brokenThirds = "Terças Quebradas"
    case groupsOf3 = "Grupos de 3"
    case groupsOf4 = "Grupos de 4"
    case sixthLeaps = "Saltos de Sexta"
    case microApproach = "Aproximação Microtonal"
    var id: String { rawValue }
}

private final class ModalDiffAndTensionUIState: ObservableObject {
    @Published var compareMaqamId: String = "hijaz"
    @Published var etudePattern: EtudePatternKind = .brokenThirds
    @Published var isPlayingEtude: Bool = false
    private var timer: DispatchSourceTimer?
    private let timerQueue = DispatchQueue(label: "labs.sayraudio.etude.clock", qos: .userInteractive)
    private var stepIdx: Int = 0
    private var sequenceQ: [Int] = []

    func stopEtude() {
        timer?.cancel()
        timer = nil
        isPlayingEtude = false
        stepIdx = 0
    }

    func playEtude(steps: [Int], rootQ: Int, baseQ: Int, bpm: Int, playNote: @escaping (Int) -> Void) {
        if isPlayingEtude {
            stopEtude()
            return
        }
        let sorted = Array(Set(steps)).sorted()
        guard sorted.count >= 3 else { return }
        var seq: [Int] = []
        switch etudePattern {
        case .brokenThirds:
            for i in 0..<(sorted.count - 2) {
                seq.append(sorted[i]); seq.append(sorted[i + 2])
            }
            seq.append(24)
        case .groupsOf3:
            for i in 0..<(sorted.count - 2) {
                seq.append(sorted[i]); seq.append(sorted[i + 1]); seq.append(sorted[i + 2])
            }
        case .groupsOf4:
            for i in 0..<max(1, sorted.count - 3) {
                for k in 0..<min(4, sorted.count - i) { seq.append(sorted[i + k]) }
            }
        case .sixthLeaps:
            for i in 0..<sorted.count {
                seq.append(sorted[i])
                let hi = sorted[(i + 5) % sorted.count] + (i + 5 >= sorted.count ? 24 : 0)
                seq.append(hi)
            }
        case .microApproach:
            for q in sorted {
                if q > 0 { seq.append(q - 1) }
                seq.append(q)
            }
        }
        sequenceQ = seq.map { baseQ + rootQ + $0 }
        guard !sequenceQ.isEmpty else { return }
        isPlayingEtude = true
        stepIdx = 0
        playNote(sequenceQ[0])
        let interval = max(0.16, 60.0 / Double(max(40, bpm)) / 2.0)
        let src = DispatchSource.makeTimerSource(flags: .strict, queue: timerQueue)
        src.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(2))
        src.setEventHandler { [weak self] in
            DispatchQueue.main.async {
                guard let self, self.isPlayingEtude else { return }
                self.stepIdx += 1
                if self.stepIdx >= self.sequenceQ.count {
                    self.stopEtude()
                } else {
                    playNote(self.sequenceQ[self.stepIdx])
                }
            }
        }
        src.resume()
        timer = src
    }

    deinit { timer?.cancel() }
}

struct SayrModalDiffAndTensionView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = ModalDiffAndTensionUIState()

    private func tensionScore(forQuarterTone q: Int, ghammazQ: Int) -> (score: Double, label: String) {
        let mod = ((q % 24) + 24) % 24
        if mod == 0 { return (0.08, "Repouso (Tônica)") }
        if mod == ghammazQ { return (0.24, "Dominante (Ghammaz)") }
        if mod == 14 { return (0.20, "Quinta Justa") }
        if mod == 10 { return (0.32, "Quarta Justa") }
        if mod == 7 || mod == 17 { return (0.58, "Neutro / Microtonal") }
        if mod == 2 || mod == 22 || mod == 12 { return (0.86, "Sensível / Alta Tensão") }
        if mod % 2 == 1 { return (0.72, "Quarto de Tom") }
        return (0.48, "Passagem")
    }

    var body: some View {
        let p = state.palette
        let entity = state.activeEntity
        let activeSteps = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : entity.orderedIntervalsQ
        let targetMaqam = MicrotonalTheory.maqamat.first(where: { $0.id == ui.compareMaqamId }) ?? MicrotonalTheory.maqamat[0]
        let setA = Set(activeSteps.map { $0 % 24 })
        let setB = Set(targetMaqam.steps24.map { $0 % 24 })
        let shared = setA.intersection(setB).sorted()
        let onlyA = setA.subtracting(setB).sorted()
        let onlyB = setB.subtracting(setA).sorted()
        let unionCount = max(1, setA.union(setB).count)
        let affinityPct = Int(round(Double(shared.count) / Double(unionCount) * 100.0))

        HStack(alignment: .top, spacing: 12) {
            // LEFT: Tension Engine + Etude Generator
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SayrIcon(.roughnessCurve, size: 13, palette: p, active: true)
                    Text("MAPA DE TENSÃO & GERADOR DE ESTUDOS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Picker("Estudo", selection: $ui.etudePattern) {
                        ForEach(EtudePatternKind.allCases) { kind in
                            Text(kind.rawValue).tag(kind)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: 148)

                    Button {
                        ui.playEtude(steps: activeSteps, rootQ: state.rootQ, baseQ: 48, bpm: state.bpm) { q in
                            state.playNote(quarterTone: q, velocity: 0.80, recordToMotif: false)
                        }
                    } label: {
                        Label(ui.isPlayingEtude ? "Parar" : "Tocar Estudo", systemImage: ui.isPlayingEtude ? "stop.fill" : "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(p.ground)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(ui.isPlayingEtude ? p.statusDanger : p.brass))
                    }
                    .buttonStyle(.plain)
                }

                ScrollView {
                    VStack(spacing: 5) {
                        ForEach(activeSteps.filter { $0 < 24 }, id: \.self) { q in
                            let info = tensionScore(forQuarterTone: q, ghammazQ: entity.ghammazQ)
                            let note = MicrotonalTheory.pitchClassLabel(forQuarterTone: (state.rootQ + q) % 24)
                            let barCol: Color = info.score >= 0.72 ? p.statusDanger : (info.score >= 0.45 ? p.micro : p.statusOk)
                            Button {
                                state.playNote(quarterTone: 48 + state.rootQ + q, velocity: 0.82, recordToMotif: false)
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
                                    state.playNote(quarterTone: 48 + state.rootQ, velocity: 0.78, recordToMotif: false)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Text(note)
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                        .frame(width: 34, alignment: .leading)
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(p.ground.opacity(0.55))
                                            Capsule().fill(barCol.opacity(0.85))
                                                .frame(width: max(8, geo.size.width * CGFloat(info.score)))
                                        }
                                    }
                                    .frame(height: 8)
                                    Text(info.label)
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(p.muted)
                                        .frame(width: 112, alignment: .trailing)
                                }
                                .padding(.vertical, 2)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)

            // RIGHT: Modal Diff (Side-by-Side Scale/Maqam Comparator)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SayrIcon(.modulationRadar, size: 13, palette: p, active: true)
                    Text("MODAL DIFF · AFINIDADE \(affinityPct)%")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Picker("Comparar", selection: $ui.compareMaqamId) {
                        ForEach(MicrotonalTheory.maqamat) { m in
                            Text(m.name).tag(m.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: 138)
                }

                VStack(alignment: .leading, spacing: 6) {
                    diffRow(title: "Em Comum (\(shared.count))", steps: shared, color: p.statusOk, palette: p)
                    diffRow(title: "Só em \(entity.shortName) (\(onlyA.count))", steps: onlyA, color: p.brass, palette: p)
                    diffRow(title: "Só em \(targetMaqam.name) (\(onlyB.count))", steps: onlyB, color: p.micro, palette: p)
                }

                Spacer(minLength: 4)

                HStack(spacing: 8) {
                    Button("Aplicar \(targetMaqam.name)") {
                        state.entityMode = .maqam
                        state.maqamId = targetMaqam.id
                        state.persistPrefs()
                        state.whisper("Modal Diff: alterado para \(targetMaqam.name)")
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(p.ground)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.brass))

                    Button("Ouvir Pivôs") {
                        for (idx, q) in shared.enumerated() {
                            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.22) {
                                state.playNote(quarterTone: 48 + state.rootQ + q, velocity: 0.78, recordToMotif: false)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.control))
                    .overlay(Capsule().stroke(p.line, lineWidth: 1))
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)
        }
        .onDisappear { ui.stopEtude() }
    }

    private func diffRow(title: String, steps: [Int], color: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
            if steps.isEmpty {
                Text("Nenhuma nota exclusiva")
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
            } else {
                HStack(spacing: 4) {
                    ForEach(steps, id: \.self) { q in
                        let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: (state.rootQ + q) % 24)
                        Button(lbl) {
                            state.playNote(quarterTone: 48 + state.rootQ + q, velocity: 0.80, recordToMotif: false)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.ink)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill(color.opacity(0.18)))
                        .overlay(Capsule().stroke(color.opacity(0.55), lineWidth: 0.8))
                    }
                }
            }
        }
    }
}

// MARK: - 2. Taqsim Arc Coach, Hands-Free MIDI Pedal & Printable Plate/Workbook Exporter

private final class TaqsimAndPedalUIState: ObservableObject {
    @Published var activePhase: Int = 0 // 0: Istihlal, 1: Intiqal, 2: Dhirwa, 3: Qafla
    @Published var durationPreset: TaqsimDurationPreset = .twoMin
    @Published var pedalCC: Int = 64
    @Published var pedalAction: String = "nextPos" // "nextPos", "toggleDrone", "toggleIqa"
    @Published var lastExportMessage: String = ""
}

struct SayrTaqsimAndPedalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = TaqsimAndPedalUIState()

    private let phases: [(title: String, role: String, hint: String)] = [
        ("I · Istihlal", "Abertura na Tônica", "Estabeleça o centro gravitacional e o primeiro Jins com frases lentas e pausas respiradas."),
        ("II · Intiqal", "Ghammaz & Modulação", "Desenvolva motivos curtos e explore uma modulação (Intiqal) para um Maqam vizinho."),
        ("III · Dhirwa", "Clímax no Jawab", "Alcance o clímax expressivo no Jawab (oitava aguda) com máxima tensão melódica."),
        ("IV · Qafla", "Cadência de Retorno", "Desça resolutamente ao Jins de origem e repouse na Tônica com estabilidade.")
    ]

    var body: some View {
        let p = state.palette
        let entity = state.activeEntity
        let steps = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : entity.orderedIntervalsQ
        let snap = state.taqsimSnapshot
        let blueprint = state.taqsimSession?.blueprint ?? TaqsimArcBlueprint.build(for: entity, maqamId: state.maqamId, rootQ: state.rootQ, catalog: state.allMaqamat)
        let currentActIdx = snap?.activeAct.index ?? ui.activePhase

        HStack(alignment: .top, spacing: 12) {
            // LEFT: Interactive 4-Act Taqsim Arc Coach
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    SayrIcon(.maqamCrescent, size: 13, palette: p, active: true)
                    Text("TAQSIM ARC COACH · 4 ATOS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Picker("Duração", selection: $ui.durationPreset) {
                        ForEach(TaqsimDurationPreset.allCases) { preset in
                            Text(preset.label).tag(preset)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 145)

                    if snap?.status == .running {
                        Button("Avançar Ato") {
                            state.advanceTaqsimAct()
                            if let nextIdx = state.taqsimSnapshot?.activeAct.index { ui.activePhase = nextIdx }
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.ground)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.brass))

                        Button("Finalizar") {
                            state.finishTaqsimSession()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(p.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.control))
                    } else {
                        Button(snap?.status == .finished ? "Novo Arco" : "Iniciar Arco") {
                            state.startTaqsimSession(duration: ui.durationPreset)
                            ui.activePhase = 0
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.ground)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.brass))
                    }

                    Button("Ouvir") {
                        auditionPhase(currentActIdx, steps: steps, ghammazQ: entity.ghammazQ)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(p.control))
                }

                HStack(spacing: 5) {
                    ForEach(TaqsimActID.allCases) { act in
                        let idx = act.index
                        let active = currentActIdx == idx
                        let pct = snap?.actProgressPct[idx] ?? 0
                        Button {
                            ui.activePhase = idx
                            state.selectTaqsimAct(act)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(act.shortTitle)
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(active ? p.ground : p.ink)
                                    Spacer()
                                    if snap != nil {
                                        Text("\(pct)%")
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(active ? p.ground.opacity(0.9) : p.brass)
                                    }
                                }
                                Text(phases[idx].role)
                                    .font(.system(size: 8.5))
                                    .foregroundStyle(active ? p.ground.opacity(0.85) : p.muted)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(active ? p.brass : p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? p.brass : p.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let snap, snap.status == .finished {
                    HStack(spacing: 8) {
                        Text("Precisão \(snap.accuracyPct)% · ±\(String(format: "%.1f", snap.meanAbsCents))¢ · \(snap.totalSamples) notas")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                        Text(snap.focusTip)
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.ink.opacity(0.92))
                            .lineLimit(2)
                    }
                } else {
                    HStack(spacing: 8) {
                        Text(TaqsimActID.allCases[currentActIdx].goal)
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.ink.opacity(0.9))
                            .lineLimit(2)
                        Spacer(minLength: 4)
                        if !blueprint.suggestedModulations.isEmpty {
                            ForEach(blueprint.suggestedModulations.prefix(2)) { mod in
                                Button("→ \(mod.name)") {
                                    state.applyTaqsimModulation(maqamId: mod.id, name: mod.name)
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(p.micro)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(p.micro.opacity(0.14)))
                            }
                        }
                    }
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)

            // RIGHT: Hands-Free MIDI Pedal + Printable Workbook/Plate Exporter
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SayrIcon(.luthierBench, size: 13, palette: p, active: true)
                    Text("PEDAL MIDI MÃOS-LIVRES & PRANCHA IMPRIMÍVEL")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                }

                HStack(spacing: 6) {
                    Picker("CC", selection: $ui.pedalCC) {
                        Text("CC 64 (Sustain)").tag(64)
                        Text("CC 66 (Sostenuto)").tag(66)
                        Text("CC 67 (Soft)").tag(67)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)

                    Picker("Ação", selection: $ui.pedalAction) {
                        Text("Avançar Posição Oud").tag("nextPos")
                        Text("Alternar Drone").tag("toggleDrone")
                        Text("Play/Pausa Iqa'").tag("toggleIqa")
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)

                    Button("Acionar") {
                        triggerPedalAction()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.control))
                    .overlay(Capsule().stroke(p.line, lineWidth: 1))
                }

                HStack(spacing: 8) {
                    Button {
                        exportPrintablePlate(entity: entity)
                    } label: {
                        Label("Exportar Prancha / Caderno (HTML/PDF)", systemImage: "printer")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(p.ground)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.brass))
                    }
                    .buttonStyle(.plain)

                    if !ui.lastExportMessage.isEmpty {
                        Text(ui.lastExportMessage)
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                            .lineLimit(1)
                    }
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)
        }
    }

    private func auditionPhase(_ phase: Int, steps: [Int], ghammazQ: Int) {
        let lower = Array(steps.prefix(4))
        let upper = steps.filter { $0 >= ghammazQ }
        let seq: [Int]
        switch phase {
        case 0: seq = [0, lower.count > 1 ? lower[1] : 4, 0]
        case 1: seq = lower + [lower.first ?? 0]
        case 2: seq = (upper.isEmpty ? [ghammazQ, ghammazQ + 4, ghammazQ] : upper)
        default: seq = [lower.count > 2 ? lower[2] : 7, lower.count > 1 ? lower[1] : 4, 0]
        }
        for (idx, q) in seq.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.34) {
                state.playNote(quarterTone: 48 + state.rootQ + q, velocity: 0.80, recordToMotif: false)
            }
        }
    }

    private func triggerPedalAction() {
        switch ui.pedalAction {
        case "nextPos":
            let all: [OudPositionMode] = [.firstPos, .secondPos, .thirdPos, .movableBox, .fullNeck]
            let idx = all.firstIndex(of: state.oudPositionMode) ?? 0
            let next = all[(idx + 1) % all.count]
            state.setOudPositionMode(next)
        case "toggleDrone":
            state.toggleDrone()
        default:
            state.toggleTransport()
        }
    }

    private func exportPrintablePlate(entity: ActiveEntitySnapshot) {
        let safeTitle = entity.title.replacingOccurrences(of: " ", with: "_").replacingOccurrences(of: "/", with: "-")
        let steps = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : entity.orderedIntervalsQ
        let rows = steps.enumerated().map { idx, q in
            let note = MicrotonalTheory.pitchClassLabel(forQuarterTone: (state.rootQ + q) % 24)
            let cents = q * 50
            return "<tr><td>\(idx + 1)</td><td><strong>\(note)</strong></td><td>\(q)q</td><td>\(cents)¢</td></tr>"
        }.joined(separator: "\n")
        let html = """
        <!doctype html>
        <html lang="pt-BR"><head><meta charset="utf-8"><title>Sayr Studio — Prancha \(entity.title)</title>
        <style>body{font-family:Georgia,serif;max-width:780px;margin:36px auto;color:#1b1917;line-height:1.5}
        h1{border-bottom:2px solid #b5893a;padding-bottom:8px}table{width:100%;border-collapse:collapse;margin-top:16px}
        th,td{border:1px solid #d6cec2;padding:8px 12px;text-align:left}th{background:#f5f0e6}
        .meta{color:#665e53;font-size:13px}</style></head>
        <body><h1>Sayr Studio · \(entity.title)</h1>
        <p class="meta">Tônica: \(MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ)) · Temperamento: \(state.temperament.name) · A4: \(Int(state.a4Hz)) Hz · Iqa': \(state.currentIqa.name) (\(state.bpm) BPM)</p>
        <p>\(entity.description)</p>
        <table><thead><tr><th>Grau</th><th>Nota</th><th>24-TET</th><th>Cents</th></tr></thead><tbody>\(rows)</tbody></table>
        </body></html>
        """
        let panel = NSSavePanel()
        panel.title = "Exportar Prancha / Caderno"
        panel.nameFieldStringValue = "Sayr_Prancha_\(safeTitle).html"
        panel.allowedContentTypes = [.html]
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try html.write(to: url, atomically: true, encoding: .utf8)
            ui.lastExportMessage = "Salvo: \(url.lastPathComponent)"
            NSWorkspace.shared.open(url)
            state.whisper("Prancha imprimível exportada: \(url.lastPathComponent)")
        } catch {
            ui.lastExportMessage = "Erro ao salvar"
        }
    }
}

// MARK: - 3. MicroLab Acoustic Beat Lab & Scala (.scl / .kbm) Exporter

private final class AcousticBeatAndScalaUIState: ObservableObject {
    @Published var ratioIndex: Int = 0 // 0: 5:4 vs 12-TET, 1: 3:2 vs 12-TET, 2: 11:9 vs 24-TET, 3: 7:4 vs 12-TET
    @Published var exportStatus: String = ""
}

struct MicroLabBeatsAndScalaExportView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = AcousticBeatAndScalaUIState()

    private let presets: [(name: String, pureRatio: Double, equalCents: Double)] = [
        ("Terça Maior (5:4 = 386,3¢ vs 400¢)", 5.0 / 4.0, 400.0),
        ("Quinta Justa (3:2 = 702,0¢ vs 700¢)", 3.0 / 2.0, 700.0),
        ("Terça Neutra (11:9 = 347,4¢ vs 350¢)", 11.0 / 9.0, 350.0),
        ("Sétima Harmônica (7:4 = 968,8¢ vs 1000¢)", 7.0 / 4.0, 1000.0)
    ]

    var body: some View {
        let p = state.palette
        let preset = presets[ui.ratioIndex]
        let baseHz = MicrotonalTheory.frequencyHz(
            forQuarterTone: Double(state.microOctaveBaseQ + state.rootQ),
            rootQ: state.rootQ,
            temperament: state.temperament,
            a4Hz: state.a4Hz
        )
        let pureHz = baseHz * preset.pureRatio
        let eqHz = baseHz * pow(2.0, preset.equalCents / 1200.0)
        let beatHz = abs(eqHz - pureHz)

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SayrIcon(.roughnessCurve, size: 14, palette: p, active: true)
                Text("BATIMENTOS ACÚSTICOS (Δf EM HZ) & EXPORTAÇÃO SCALA (.SCL / .KBM)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                Spacer()
                Picker("Comparação", selection: $ui.ratioIndex) {
                    ForEach(0..<presets.count, id: \.self) { idx in
                        Text(presets[idx].name).tag(idx)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }

            // Beat envelope visualizer
            Canvas { ctx, size in
                let midY = size.height * 0.5
                let amp = size.height * 0.36
                let samples = 240
                var wave = Path()
                for i in 0...samples {
                    let t = Double(i) / Double(samples) // 1.0 second window
                    let carrier = sin(2.0 * .pi * 24.0 * t)
                    let env = cos(.pi * min(16.0, max(0.4, beatHz)) * t)
                    let y = midY - CGFloat(carrier * env) * amp
                    let x = CGFloat(t) * size.width
                    if i == 0 { wave.move(to: CGPoint(x: x, y: y)) }
                    else { wave.addLine(to: CGPoint(x: x, y: y)) }
                }
                ctx.stroke(wave, with: .color(p.brass), lineWidth: 1.8)
            }
            .frame(minHeight: 150)
            .background(RoundedRectangle(cornerRadius: 10).fill(p.ground.opacity(0.45)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))

            HStack(spacing: 8) {
                Text("Batimento Δf = \(String(format: "%.2f", beatHz)) Hz (\(String(format: "%.1f", pureHz)) Hz vs \(String(format: "%.1f", eqHz)) Hz)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.ink)

                Spacer()

                Button("Ouvir Justo (0 Hz)") {
                    state.audio.playPluck(frequencyHz: baseHz, velocity: 0.80)
                    state.audio.playPluck(frequencyHz: pureHz, velocity: 0.80)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(p.statusOk)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.statusOk.opacity(0.16)))

                Button("Ouvir Temperado (\(String(format: "%.1f", beatHz)) Hz)") {
                    state.audio.playPluck(frequencyHz: baseHz, velocity: 0.80)
                    state.audio.playPluck(frequencyHz: eqHz, velocity: 0.80)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(p.ground)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.brass))

                Button("Exportar .scl + .kbm") {
                    exportScalaPackage()
                }
                .buttonStyle(.plain)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(p.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.control))
                .overlay(Capsule().stroke(p.line, lineWidth: 1))
            }

            if !ui.exportStatus.isEmpty {
                Text(ui.exportStatus)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(p.statusOk)
            }
        }
        .padding(14)
    }

    private func exportScalaPackage() {
        let entity = state.activeEntity
        let safe = entity.shortName.replacingOccurrences(of: " ", with: "_")
        let steps = (entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : entity.orderedIntervalsQ)
            .filter { $0 > 0 && $0 < 24 }
            .sorted()
        var sclLines = [
            "! \(safe).scl — Exported by Sayr Studio",
            "\(entity.title) (\(state.temperament.name))",
            "\(steps.count + 1)",
            "!"
        ]
        for q in steps {
            sclLines.append(String(format: "%.3f", Double(q) * 50.0))
        }
        sclLines.append("2/1")

        let kbm = """
        ! \(safe).kbm — Sayr Studio Keyboard Mapping
        \(steps.count + 1)
        0
        127
        60
        69
        \(String(format: "%.2f", state.a4Hz))
        \(steps.count + 1)
        """
        let panel = NSSavePanel()
        panel.title = "Exportar Pacote Scala (.scl + .kbm)"
        panel.prompt = "Exportar"
        panel.nameFieldStringValue = "Sayr_\(safe).scl"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let sclUrl = panel.url else { return }
        let kbmUrl = sclUrl.deletingPathExtension().appendingPathExtension("kbm")
        do {
            try sclLines.joined(separator: "\n").write(to: sclUrl, atomically: true, encoding: .utf8)
            try kbm.write(to: kbmUrl, atomically: true, encoding: .utf8)
            ui.exportStatus = "Exportado: \(sclUrl.lastPathComponent) + \(kbmUrl.lastPathComponent)"
            state.whisper("Pacote Scala .scl/.kbm exportado")
        } catch {
            ui.exportStatus = "Erro ao exportar pacote Scala"
        }
    }
}
