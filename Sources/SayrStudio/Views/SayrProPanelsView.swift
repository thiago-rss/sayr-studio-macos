import AppKit
import Foundation
import SwiftUI

// MARK: - Pillar 1 & 3: Modular Post-FX Rack + LUFS Meter + Sound-Body Atmosphere Strip

public struct SayrFXRackAndAtmospherePanel: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(p.brass)
                Text("RACK POST-FX · LUFS · ATMOSFERA")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)
                Spacer()
                Text(String(format: "%.1f LUFS", state.dspLufsMomentary))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(state.dspLufsMomentary > -10.0 ? p.statusDanger : p.ink)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
            }

            HStack(spacing: 10) {
                fxSlider(label: "Saturação", value: Binding(
                    get: { state.fxRack.saturationDrive },
                    set: { state.fxRack.saturationDrive = $0; state.syncFXRack() }
                ), p: p)
                fxSlider(label: "Chorus BBD", value: Binding(
                    get: { state.fxRack.chorusMix },
                    set: { state.fxRack.chorusMix = $0; state.syncFXRack() }
                ), p: p)
                fxSlider(label: "Tape Delay", value: Binding(
                    get: { state.fxRack.delayMix },
                    set: { state.fxRack.delayMix = $0; state.syncFXRack() }
                ), p: p)
                fxSlider(label: "Shimmer", value: Binding(
                    get: { state.fxRack.shimmerMix },
                    set: { state.fxRack.shimmerMix = $0; state.syncFXRack() }
                ), p: p)
            }

            HStack(spacing: 6) {
                Text("Corpo:")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(p.muted)
                ForEach(SoundBodyAtmosphere.allCases) { atm in
                    Button {
                        state.setSoundBodyAtmosphere(atm)
                    } label: {
                        Text(atm.shortLabel)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(state.soundBodyAtmosphere == atm ? p.ground : p.ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(state.soundBodyAtmosphere == atm ? p.brass : p.elevated))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                overlayToggle(label: "Sayr", active: state.showSayrFlowOverlay, p: p) {
                    state.showSayrFlowOverlay.toggle()
                }
                overlayToggle(label: "Ajnas", active: state.showAjnasHighlightOverlay, p: p) {
                    state.showAjnasHighlightOverlay.toggle()
                }
                overlayToggle(label: "Nós", active: state.showHarmonicNodesOverlay, p: p) {
                    state.showHarmonicNodesOverlay.toggle()
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
    }

    private func fxSlider(label: String, value: Binding<Double>, p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(p.muted)
                Spacer()
                Text("\(Int(round(value.wrappedValue * 100)))%")
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(p.ink)
            }
            Slider(value: value, in: 0...1)
                .tint(p.brass)
        }
        .frame(maxWidth: .infinity)
    }

    private func overlayToggle(label: String, active: Bool, p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(active ? p.ground : p.muted)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 5).fill(active ? p.micro : p.elevated))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pillar 2: Arbitrary N-EDO Keyboard + 2D Just Intonation Tonnetz + Plomp-Levelt Roughness Curve

public final class TonnetzViewModel: ObservableObject {
    @Published public var selectedNodeIds: Set<String> = ["0_0", "1_0", "0_1", "-1_0"]
    @Published public var activeEdo: Int = 19
    @Published public var activeNedoPressed: Set<Int> = []
}

public struct SayrMicrotonalProLabPanel: View {
    @ObservedObject var state: StudioState
    @StateObject private var vm = TonnetzViewModel()

    private let edoPresets = [17, 19, 22, 31, 41, 72]

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        let baseQ = Double(state.microOctaveBaseQ + state.rootQ)
        let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: baseQ, a4Hz: state.a4Hz)
        let roughnessCurve = AcousticRoughnessEngine.roughnessCurve(rootHz: rootHz, steps: 72, maxCents: 1200.0, partials: 6)
        let scaleCents: [Double] = state.useCustomCentsMode
            ? state.customCentsTable
            : state.activeEntity.steps24.map { Double($0) * 50.0 }
        let consonancePct = Int(round(AcousticRoughnessEngine.scaleConsonanceScore(rootHz: rootHz, centsOffsets: scaleCents)))

        VStack(alignment: .leading, spacing: 12) {
            // Dynamic N-EDO Strip
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text("TECLADO N-EDO DINÂMICO")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(p.brass)
                    ForEach(edoPresets, id: \.self) { edo in
                        Button {
                            vm.activeEdo = edo
                            state.applyEdoPreset(edo)
                        } label: {
                            Text("\(edo)-EDO")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(vm.activeEdo == edo ? p.ground : p.ink)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(RoundedRectangle(cornerRadius: 5).fill(vm.activeEdo == edo ? p.brass : p.elevated))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    Text("Consonância Sethares: \(consonancePct)%")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.micro)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 3) {
                        ForEach(0...vm.activeEdo, id: \.self) { step in
                            let cents = (Double(step) / Double(max(1, vm.activeEdo))) * 1200.0
                            let hz = rootHz * pow(2.0, cents / 1200.0)
                            Button {
                                state.audio.playPluck(frequencyHz: hz, velocity: 0.88)
                                state.lastPlayedLabel = "\(step)/\(vm.activeEdo) (\(Int(round(cents)))¢)"
                                state.lastPlayedHz = hz
                            } label: {
                                VStack(spacing: 2) {
                                    Text("\(step)")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(step == 0 || step == vm.activeEdo ? p.brass : p.ink)
                                    Text("\(Int(round(cents)))¢")
                                        .font(.system(size: 8, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }
                                .frame(width: 38, height: 42)
                                .background(RoundedRectangle(cornerRadius: 6).fill(step == 0 || step == vm.activeEdo ? p.brass.opacity(0.18) : p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack(alignment: .top, spacing: 12) {
                // 2D Just Intonation Lattice (5-limit Tonnetz)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("TONNETZ 2D (5-LIMIT JUSTO)")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(0.9)
                            .foregroundStyle(p.brass)
                        Spacer()
                        Button {
                            let allNodes = JustIntonationLattice.grid(radiusX: 2, radiusY: 1)
                            let chosen = allNodes.filter { vm.selectedNodeIds.contains($0.id) }
                            let scl = JustIntonationLattice.exportScalaSCL(name: "Sayr Tonnetz Just", nodes: chosen)
                            let panel = NSSavePanel()
                            panel.nameFieldStringValue = "sayr-tonnetz-just.scl"
                            panel.canCreateDirectories = true
                            if panel.runModal() == .OK, let url = panel.url {
                                try? scl.write(to: url, atomically: true, encoding: .utf8)
                                state.whisper("Tonnetz .scl exportado: \(url.lastPathComponent)")
                            }
                        } label: {
                            Text("Exportar .scl")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(p.ground)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(RoundedRectangle(cornerRadius: 5).fill(p.brass))
                        }
                        .buttonStyle(.plain)
                    }

                    let nodes = JustIntonationLattice.grid(radiusX: 2, radiusY: 1)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 5), spacing: 4) {
                        ForEach(nodes) { node in
                            let selected = vm.selectedNodeIds.contains(node.id)
                            Button {
                                if selected {
                                    vm.selectedNodeIds.remove(node.id)
                                } else {
                                    vm.selectedNodeIds.insert(node.id)
                                }
                                let hz = rootHz * node.ratio
                                state.audio.playPluck(frequencyHz: hz, velocity: 0.88)
                                state.lastPlayedLabel = "\(node.ratioLabel) (\(String(format: "%.1f¢", node.cents)))"
                                state.lastPlayedHz = hz
                            } label: {
                                VStack(spacing: 1) {
                                    Text(node.ratioLabel)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(selected ? p.ground : p.ink)
                                    Text(String(format: "%.0f¢", node.cents))
                                        .font(.system(size: 8, design: .monospaced))
                                        .foregroundStyle(selected ? p.ground.opacity(0.85) : p.muted)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(RoundedRectangle(cornerRadius: 6).fill(selected ? p.brass : p.elevated))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                // Plomp-Levelt / Sethares Roughness Curve
                VStack(alignment: .leading, spacing: 6) {
                    Text("CURVA DE RUGOSIDADE (PLOMP-LEVELT)")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(0.9)
                        .foregroundStyle(p.brass)
                    Canvas { ctx, size in
                        var path = Path()
                        for (idx, pt) in roughnessCurve.enumerated() {
                            let x = CGFloat(pt.cents / 1200.0) * size.width
                            let y = size.height - CGFloat(pt.roughness) * (size.height - 10) - 4
                            if idx == 0 { path.move(to: CGPoint(x: x, y: y)) }
                            else { path.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        ctx.stroke(path, with: .color(p.brass), lineWidth: 1.8)
                        for c in scaleCents where c >= 0 && c <= 1200 {
                            let x = CGFloat(c / 1200.0) * size.width
                            var tick = Path()
                            tick.move(to: CGPoint(x: x, y: 0))
                            tick.addLine(to: CGPoint(x: x, y: size.height))
                            ctx.stroke(tick, with: .color(p.micro.opacity(0.45)), lineWidth: 1.0)
                        }
                    }
                    .frame(height: 92)
                    .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
    }
}

// MARK: - Pillar 4: Extended Percussion Pads (Bendir, Darbuka Slap, Daf) + Arranger + SMF MIDI Export

public struct SayrIqaProExtensionsPanel: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("PERCUSSÃO ESTENDIDA · ARRANJADOR · SWING · SMF")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                Spacer()
                Toggle("Arranjador Ao Vivo", isOn: $state.iqaArrangerEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(p.ink)
                Button {
                    state.exportIqaSmfMidiPanel()
                } label: {
                    Label("Ciclo (.mid)", systemImage: "arrow.down.doc")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(p.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated))
                }
                .buttonStyle(.plain)
                Button {
                    state.exportArrangerIqaMidiPanel()
                } label: {
                    Label("Exportar Arranjo (.mid)", systemImage: "music.note.list")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.ground)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(p.brass))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                percPad(title: "Bendir", subtitle: "Snare Frame", color: p.brass, p: p) {
                    state.triggerBendir()
                }
                percPad(title: "Darbuka Slap", subtitle: "Ataque Seco", color: p.micro, p: p) {
                    state.triggerDarbukaSlap()
                }
                percPad(title: "Daf", subtitle: "Anéis Metálicos", color: p.statusOk, p: p) {
                    state.triggerDaf()
                }
            }

            HStack(spacing: 6) {
                Text("Swing Cultural:")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(p.muted)
                ForEach(IqaCulturalSwingPreset.allCases) { preset in
                    let active = state.iqaCulturalSwing == preset
                    Button {
                        state.iqaCulturalSwing = preset
                        state.whisper("Swing Cultural: \(preset.rawValue)")
                    } label: {
                        Text(preset.shortLabel)
                            .font(.system(size: 9.5, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? p.ground : p.ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.micro : p.elevated))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            HStack(spacing: 6) {
                Text("Seções (\(state.iqaArranger.totalCycles) ciclos):")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(p.muted)
                ForEach(Array(state.iqaArranger.sections.enumerated()), id: \.element.id) { idx, sec in
                    let isLive = state.transportRunning && state.iqaArrangerEnabled && state.activeArrangerSectionIndex == idx
                    Button {
                        state.activeArrangerSectionIndex = idx
                        state.selectIqa(sec.iqaId)
                        state.whisper("Arranjador → \(sec.label) (\(sec.iqaId.capitalized) ×\(sec.repeats), \(sec.bpmOffset >= 0 ? "+" : "")\(sec.bpmOffset) BPM)")
                    } label: {
                        HStack(spacing: 4) {
                            Text("\(sec.label) ×\(sec.repeats)")
                            if sec.bpmOffset != 0 {
                                Text("\(sec.bpmOffset > 0 ? "+" : "")\(sec.bpmOffset)")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .opacity(0.82)
                            }
                        }
                        .font(.system(size: 9.5, weight: isLive ? .bold : .semibold))
                        .foregroundStyle(isLive ? p.ground : p.ink)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(isLive ? p.brass : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(isLive ? p.brass : p.line.opacity(0.35), lineWidth: isLive ? 1.2 : 0.7))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
    }

    private func percPad(title: String, subtitle: String, color: Color, p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(p.ink)
                Text(subtitle)
                    .font(.system(size: 9))
                    .foregroundStyle(p.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(color.opacity(0.65), lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pillar 5: Realtime Maqam Detector + Regional School + Intiqal Modulation Graph

public struct SayrMelographIntiqalProPanel: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        let bridges = state.currentIntiqalBridges()

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("DETECTOR DE MAQAM AO VIVO · INTIQAL")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                Spacer()
                ForEach(RegionalIntonationSchool.allCases) { school in
                    Button {
                        state.setRegionalIntonationSchool(school)
                    } label: {
                        Text(school.rawValue)
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(state.regionalIntonationSchool == school ? p.ground : p.ink)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: 5).fill(state.regionalIntonationSchool == school ? p.brass : p.elevated))
                    }
                    .buttonStyle(.plain)
                }
                Button("Limpar") {
                    state.resetRealtimeMaqamDetector()
                }
                .font(.system(size: 9.5, weight: .semibold))
                .buttonStyle(.plain)
                .foregroundStyle(p.muted)
            }

            if state.realtimeMaqamMatches.isEmpty {
                Text("Toque ou cante algumas notas para o detector 24-TET ranquear os Maqamat compatíveis (\(state.regionalIntonationSchool.rawValue)).")
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
            } else {
                HStack(spacing: 8) {
                    ForEach(state.realtimeMaqamMatches) { m in
                        Button {
                            state.modulateTo(m.maqamId)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(m.name)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(p.ink)
                                    Spacer()
                                    Text("\(Int(round(m.confidence * 100)))%")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.brass)
                                }
                                Text("\(m.matchedDegrees)/\(m.totalDegrees) graus")
                                    .font(.system(size: 9))
                                    .foregroundStyle(p.muted)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 8).fill(p.elevated))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("PONTES DE MODULAÇÃO (GRAUS PIVÔ / GHAMMAZ)")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(p.muted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(bridges) { br in
                            Button {
                                state.playIntiqalBridge(br)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("→ \(br.targetName)")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(p.ink)
                                    Text("\(br.pivotLabel) · \(br.sharedDegreeCount) comuns")
                                        .font(.system(size: 9))
                                        .foregroundStyle(p.micro)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 7).fill(p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(p.brass.opacity(0.45), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
    }
}

// MARK: - Pillar 6: Adaptive Microtonal Ear Trainer + Unified .sayrproj Controls

public struct SayrAcademyProEarAndProjectPanel: View {
    @ObservedObject var state: StudioState

    public init(state: StudioState) {
        self.state = state
    }

    public var body: some View {
        let p = state.palette
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("TREINADOR AUDITIVO MICROTONAL · .SAYRPROJ")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                Spacer()
                Text("Precisão: \(state.proEarTrainer.accuracyPercent)% · Seq: \(state.proEarTrainer.streak)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.ink)
                Button {
                    state.exportSayrProjectPanel()
                } label: {
                    Text("Salvar .sayrproj")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.ground)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.brass))
                }
                .buttonStyle(.plain)
                Button {
                    state.importSayrProjectPanel()
                } label: {
                    Text("Abrir .sayrproj")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(p.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                ForEach(EarDrillCategory.allCases) { cat in
                    Button {
                        state.startProEarDrill(category: cat)
                    } label: {
                        Text(cat.rawValue)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(state.proEarTrainer.currentQuestion?.category == cat ? p.ground : p.ink)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(state.proEarTrainer.currentQuestion?.category == cat ? p.brass : p.elevated))
                    }
                    .buttonStyle(.plain)
                }
                if state.proEarTrainer.currentQuestion != nil {
                    Button {
                        state.replayProEarDrill()
                    } label: {
                        Label("Ouvir", systemImage: "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(p.micro)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            if let q = state.proEarTrainer.currentQuestion {
                Text(q.prompt)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.ink)
                HStack(spacing: 6) {
                    ForEach(Array(q.options.enumerated()), id: \.offset) { idx, opt in
                        Button {
                            state.answerProEarDrill(optionIndex: idx)
                        } label: {
                            Text(opt)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(p.ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 7).fill(p.elevated))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(p.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                if let fb = state.proEarFeedback {
                    Text(fb)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(fb.hasPrefix("Correto") ? p.statusOk : p.brass)
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line, lineWidth: 1))
    }
}
