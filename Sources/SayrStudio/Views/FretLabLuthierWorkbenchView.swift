import SwiftUI

private final class LuthierWorkbenchUIState: ObservableObject {
    @Published var useKg: Bool = false
    @Published var scaleIdA: String = "25.5"
    @Published var materialA: LuthierStringMaterial = .nickelPlated
    @Published var gaugesA: [Double] = [0.010, 0.013, 0.017, 0.026, 0.036, 0.046]
    @Published var targetLbs: Double = 16.5

    @Published var compareEnabled: Bool = false
    @Published var tuningIdB: String = "g6_d_standard"
    @Published var scaleIdB: String = "25.5"
    @Published var materialB: LuthierStringMaterial = .nickelPlated
    @Published var gaugesB: [Double] = [0.011, 0.014, 0.018, 0.028, 0.038, 0.049]
}

struct FretLabLuthierWorkbenchView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = LuthierWorkbenchUIState()

    private var tuningA: InstrumentTuning { state.currentGuitarTuning }
    private var tuningB: InstrumentTuning {
        let list = MicrotonalTheory.guitarTunings(forStringCount: tuningA.stringCount)
        return list.first { $0.id == ui.tuningIdB } ?? tuningA
    }
    private var scaleA: LuthierScalePreset {
        LuthierTensionEngine.scalePresets.first { $0.id == ui.scaleIdA } ?? LuthierTensionEngine.scalePresets[3]
    }
    private var scaleB: LuthierScalePreset {
        LuthierTensionEngine.scalePresets.first { $0.id == ui.scaleIdB } ?? scaleA
    }

    var body: some View {
        let p = state.palette
        let analysisA = LuthierTensionEngine.analyzeSetup(
            tuning: tuningA,
            gauges: normalizedGauges(ui.gaugesA, count: tuningA.stringCount),
            scalePreset: scaleA,
            material: ui.materialA,
            a4Hz: state.a4Hz
        )
        let analysisB = LuthierTensionEngine.analyzeSetup(
            tuning: tuningB,
            gauges: normalizedGauges(ui.gaugesB, count: tuningB.stringCount),
            scalePreset: scaleB,
            material: ui.materialB,
            a4Hz: state.a4Hz
        )
        let deltaAB = LuthierTensionEngine.compareSetups(analysisA, analysisB)

        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(p.brass)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bancada de Luthieria — Tensão de Cordas & Comparador A/B")
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                    Text("\(tuningA.stringCount) cordas · \(tuningA.name) (\(tuningA.lowToHighSignature)) · A4 = \(Int(state.a4Hz)) Hz")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
                Spacer()

                Picker("Unidade", selection: $ui.useKg) {
                    Text("lbs").tag(false)
                    Text("kg").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 96)

                Toggle("Comparar A/B", isOn: $ui.compareEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(p.ink)

                Button("Fechar") { state.fretLuthierSheetOpen = false }
                    .keyboardShortcut(.escape, modifiers: [])
                    .buttonStyle(.borderedProminent)
                    .tint(p.brass)
                    .controlSize(.small)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(p.elevated)

            Divider().overlay(p.line)

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 14) {
                    // KPI Summary Row
                    HStack(spacing: 10) {
                        kpiCard(
                            title: "Tensão Total (A)",
                            value: formatTension(analysisA.totalLbs),
                            sub: "Média \(formatTension(analysisA.avgLbs))/corda",
                            accent: p.brass,
                            palette: p
                        )
                        kpiCard(
                            title: "Equilíbrio",
                            value: "\(analysisA.balanceScore)/100",
                            sub: "Amplitude Δ \(formatTension(analysisA.spreadLbs))",
                            accent: analysisA.balanceScore >= 80 ? p.statusOk : (analysisA.balanceScore >= 60 ? p.brass : p.luthier.rootGem),
                            palette: p
                        )
                        kpiCard(
                            title: "Sensação Geral",
                            value: analysisA.overallFeel.rawValue,
                            sub: analysisA.overallFeel.advice,
                            accent: feelColor(analysisA.overallFeel, palette: p),
                            palette: p
                        )
                        if ui.compareEnabled {
                            kpiCard(
                                title: "Delta B − A",
                                value: formatSignedTension(deltaAB.totalDeltaLbs),
                                sub: "Tensor: \(deltaAB.trussSeverity.rawValue)",
                                accent: deltaAB.trussSeverity == .minimal ? p.statusOk : (deltaAB.trussSeverity == .slight ? p.brass : p.luthier.rootGem),
                                palette: p
                            )
                        }
                    }

                    // Setup A Controls
                    setupControlsCard(
                        title: ui.compareEnabled ? "Setup A (Atual do Braço)" : "Configuração de Escala, Liga & Encordoamento",
                        scaleId: $ui.scaleIdA,
                        material: $ui.materialA,
                        gauges: $ui.gaugesA,
                        tuning: tuningA,
                        showTuningPicker: false,
                        tuningIdBinding: nil,
                        palette: p
                    )

                    // Per-String Interactive Tension Table & Bars
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("DISTRIBUIÇÃO POR CORDA")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(p.muted)
                            Spacer()
                            HStack(spacing: 8) {
                                Text("Alvo Balanceado: \(formatTension(ui.targetLbs))")
                                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(p.muted)
                                Slider(value: $ui.targetLbs, in: 12.0...22.0, step: 0.5)
                                    .tint(p.brass)
                                    .frame(width: 100)
                                Button {
                                    ui.gaugesA = LuthierTensionEngine.recommendBalancedGauges(
                                        tuning: tuningA,
                                        scalePreset: scaleA,
                                        material: ui.materialA,
                                        targetLbs: ui.targetLbs,
                                        a4Hz: state.a4Hz
                                    )
                                } label: {
                                    Label("Balancear Calibres", systemImage: "wand.and.stars")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(p.brass.opacity(0.18)))
                                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.9))
                                        .foregroundStyle(p.brass)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        ForEach(analysisA.strings) { s in
                            let idx = s.id
                            let bStr = (ui.compareEnabled && idx < analysisB.strings.count) ? analysisB.strings[idx] : nil
                            stringTensionRow(
                                resultA: s,
                                resultB: bStr,
                                gaugeBinding: Binding(
                                    get: { idx < ui.gaugesA.count ? ui.gaugesA[idx] : s.gaugeIn },
                                    set: { newVal in
                                        var arr = normalizedGauges(ui.gaugesA, count: tuningA.stringCount)
                                        if idx < arr.count { arr[idx] = newVal }
                                        ui.gaugesA = arr
                                    }
                                ),
                                palette: p
                            )
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(p.panel))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line.opacity(0.45), lineWidth: 0.9))

                    // Setup B Comparison Card + Truss Rod Advisory
                    if ui.compareEnabled {
                        setupControlsCard(
                            title: "Setup B (Comparação A/B)",
                            scaleId: $ui.scaleIdB,
                            material: $ui.materialB,
                            gauges: $ui.gaugesB,
                            tuning: tuningB,
                            showTuningPicker: true,
                            tuningIdBinding: $ui.tuningIdB,
                            palette: p
                        )

                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: deltaAB.trussSeverity == .minimal ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(deltaAB.trussSeverity == .minimal ? p.statusOk : (deltaAB.trussSeverity == .slight ? p.brass : p.luthier.rootGem))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Diagnóstico do Tensor (Truss Rod) · Impacto \(deltaAB.trussSeverity.rawValue)")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(p.ink)
                                Text(deltaAB.trussGuidance)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(p.muted)
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.brass.opacity(0.45), lineWidth: 0.9))
                    }
                }
                .padding(16)
            }
        }
        .frame(minWidth: 780, idealWidth: 860, minHeight: 560, idealHeight: 650)
        .background(p.ground)
        .onAppear {
            syncDefaultsForCurrentStringCount()
        }
        .onChange(of: state.guitarStringCount) { _, _ in
            syncDefaultsForCurrentStringCount()
        }
    }

    private func syncDefaultsForCurrentStringCount() {
        let count = tuningA.stringCount
        let defPack = LuthierTensionEngine.defaultPack(forStringCount: count)
        if ui.gaugesA.count != count { ui.gaugesA = defPack.gauges }
        if ui.gaugesB.count != count { ui.gaugesB = defPack.gauges }
        if count == 7 && ui.scaleIdA == "25.5" { ui.scaleIdA = "26.5"; ui.scaleIdB = "26.5" }
        if count == 8 && ui.scaleIdA == "25.5" { ui.scaleIdA = "28.0"; ui.scaleIdB = "28.0" }
        let list = MicrotonalTheory.guitarTunings(forStringCount: count)
        if !list.contains(where: { $0.id == ui.tuningIdB }) {
            ui.tuningIdB = list.dropFirst().first?.id ?? tuningA.id
        }
    }

    private func normalizedGauges(_ arr: [Double], count: Int) -> [Double] {
        if arr.count == count { return arr }
        return LuthierTensionEngine.defaultPack(forStringCount: count).gauges
    }

    private func formatTension(_ lbs: Double) -> String {
        ui.useKg
            ? String(format: "%.2f kg", lbs * LuthierTensionEngine.lbsToKg)
            : String(format: "%.1f lbs", lbs)
    }

    private func formatSignedTension(_ deltaLbs: Double) -> String {
        ui.useKg
            ? String(format: "%+.2f kg", deltaLbs * LuthierTensionEngine.lbsToKg)
            : String(format: "%+.1f lbs", deltaLbs)
    }

    private func feelColor(_ feel: LuthierFeelBand, palette p: SayrPalette) -> Color {
        switch feel {
        case .floppy: return p.luthier.rootGem
        case .light: return p.accentBlue
        case .balanced: return p.statusOk
        case .firm: return p.brass
        case .tight: return p.luthier.rootGem
        }
    }

    private func kpiCard(title: String, value: String, sub: String, accent: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(p.muted)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundStyle(accent)
            Text(sub)
                .font(.system(size: 10))
                .foregroundStyle(p.muted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.line.opacity(0.45), lineWidth: 0.9))
    }

    private func setupControlsCard(
        title: String,
        scaleId: Binding<String>,
        material: Binding<LuthierStringMaterial>,
        gauges: Binding<[Double]>,
        tuning: InstrumentTuning,
        showTuningPicker: Bool,
        tuningIdBinding: Binding<String>?,
        palette p: SayrPalette
    ) -> some View {
        let packs = LuthierTensionEngine.packs(forStringCount: tuning.stringCount)
        return VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(p.brass)

            HStack(spacing: 12) {
                if showTuningPicker, let tBind = tuningIdBinding {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Afinação B").font(.system(size: 10, weight: .semibold)).foregroundStyle(p.muted)
                        Picker("Afinação B", selection: tBind) {
                            ForEach(MicrotonalTheory.guitarTunings(forStringCount: tuning.stringCount)) { t in
                                Text("\(t.name) (\(t.lowToHighSignature))").tag(t.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Comprimento de Escala").font(.system(size: 10, weight: .semibold)).foregroundStyle(p.muted)
                    Picker("Escala", selection: scaleId) {
                        ForEach(LuthierTensionEngine.scalePresets) { sc in
                            Text(sc.label).tag(sc.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Liga Metálica").font(.system(size: 10, weight: .semibold)).foregroundStyle(p.muted)
                    Picker("Liga", selection: material) {
                        ForEach(LuthierStringMaterial.allCases) { m in
                            Text(m.label).tag(m)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Encordoamento Preset").font(.system(size: 10, weight: .semibold)).foregroundStyle(p.muted)
                    Menu("Aplicar Pack…") {
                        ForEach(packs) { pk in
                            Button(pk.label) {
                                gauges.wrappedValue = pk.gauges
                            }
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(p.elevated))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line.opacity(0.5), lineWidth: 0.8))
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12).fill(p.panel))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line.opacity(0.45), lineWidth: 0.9))
    }

    private func stringTensionRow(
        resultA: LuthierStringResult,
        resultB: LuthierStringResult?,
        gaugeBinding: Binding<Double>,
        palette p: SayrPalette
    ) -> some View {
        let barColor = feelColor(resultA.feel, palette: p)
        let fracA = min(1.0, max(0.05, resultA.tensionLbs / 28.0))
        return HStack(spacing: 10) {
            Text("\(resultA.stringNumber)ª")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 24, alignment: .trailing)

            Text(resultA.noteLabel)
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .foregroundStyle(p.ink)
                .frame(width: 36, alignment: .leading)

            Text(String(format: "%.1f Hz", resultA.freqHz))
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 58, alignment: .trailing)

            Picker("Calibre", selection: gaugeBinding) {
                ForEach(LuthierTensionEngine.commercialGauges, id: \.self) { g in
                    Text(LuthierTensionEngine.formatGauge(g)).tag(g)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 68)

            Text(String(format: "%.2f\"", resultA.scaleIn))
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(p.muted)
                .frame(width: 44, alignment: .trailing)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(p.elevated)
                    let minX = geo.size.width * (14.5 / 28.0)
                    let maxX = geo.size.width * (19.8 / 28.0)
                    Rectangle()
                        .fill(p.statusOk.opacity(0.14))
                        .frame(width: max(2, maxX - minX))
                        .offset(x: minX)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(barColor.opacity(0.85))
                        .frame(width: geo.size.width * fracA)

                    if let b = resultB {
                        let bx = geo.size.width * min(1.0, max(0.02, b.tensionLbs / 28.0))
                        Rectangle()
                            .fill(p.ink)
                            .frame(width: 2.2)
                            .offset(x: bx)
                    }
                }
            }
            .frame(height: 14)

            Text(formatTension(resultA.tensionLbs))
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(barColor)
                .frame(width: 66, alignment: .trailing)

            Text(resultA.feel.rawValue)
                .font(.system(size: 10, weight: .semibold))
                .padding(.horizontal, 7)
                .padding(.vertical, 2.5)
                .background(Capsule().fill(barColor.opacity(0.16)))
                .foregroundStyle(barColor)
                .frame(width: 78)

            if let b = resultB {
                let d = b.tensionLbs - resultA.tensionLbs
                Text(formatSignedTension(d))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(abs(d) < 1.0 ? p.muted : (d > 0 ? p.brass : p.accentBlue))
                    .frame(width: 62, alignment: .trailing)
            }
        }
        .padding(.vertical, 3)
    }
}
