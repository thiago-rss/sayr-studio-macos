import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// ADR-003 Fase B (v46.0.0): Interface SwiftUI flagship do Sayr Oud Rig AUv3 (`aufx/soud/Sayr`).
/// Painel ao vivo de rastreamento tolerante a cordas duplas (Hz, nota 24-TET, cents, badge anti-batimento),
/// De-Piezo + Fase, Body IR (Shared Vault), Harmonizador Modal 24-TET, Cordas Simpáticas e Audio-to-MPE.
@objc(SayrOudRigViewController)
public final class SayrOudRigViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrOudRigAudioUnit?
    private var hostingController: NSHostingController<SayrOudRigAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 650))
        embedUI()
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let unit = try SayrOudRigAudioUnit(componentDescription: componentDescription)
        self.audioUnit = unit
        DispatchQueue.main.async { [weak self] in
            self?.embedUI()
        }
        return unit
    }

    private func embedUI() {
        guard isViewLoaded, let unit = audioUnit else { return }
        hostingController?.view.removeFromSuperview()
        let model = SayrOudRigViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrOudRigAUv3Panel(model: model))
        hc.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hc.view)
        NSLayoutConstraint.activate([
            hc.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hc.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hc.view.topAnchor.constraint(equalTo: view.topAnchor),
            hc.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hostingController = hc
    }
}

private final class SayrOudRigViewModel: ObservableObject {
    let audioUnit: SayrOudRigAudioUnit
    private var isSyncing = false
    private var observerToken: AUParameterObserverToken?
    private var telemetryTimer: Timer?

    @Published var hpfHz: Float = 70.0 { didSet { push(.hpfHz, hpfHz) } }
    @Published var dePiezoAmount: Float = 0.58 { didSet { push(.dePiezoAmount, dePiezoAmount) } }
    @Published var transientSoften: Float = 0.30 { didSet { push(.transientSoften, transientSoften) } }
    @Published var phaseInvert: Bool = false { didSet { push(.phaseInvert, phaseInvert ? 1 : 0) } }
    @Published var phaseDelayMs: Float = 0.0 { didSet { push(.phaseDelayMs, phaseDelayMs) } }
    @Published var bodyPreset: Int = 0 { didSet { push(.bodyPreset, Float(bodyPreset)) } }
    @Published var bodyMix: Float = 0.50 { didSet { push(.bodyMix, bodyMix) } }
    @Published var airGain: Float = 1.0 { didSet { push(.airGain, airGain) } }
    @Published var rootPitchClass: Int = 0 { didSet { push(.rootPitchClass, Float(rootPitchClass)) } }
    @Published var maqamIndex: Int = 0 { didSet { push(.maqamIndex, Float(maqamIndex)) } }
    @Published var harmMode: Int = 0 { didSet { push(.harmMode, Float(harmMode)) } }
    @Published var harmMix: Float = 0.0 { didSet { push(.harmMix, harmMix) } }
    @Published var sympAmount: Float = 0.28 { didSet { push(.sympAmount, sympAmount) } }
    @Published var wetMix: Float = 0.90 { didSet { push(.wetMix, wetMix) } }
    @Published var mpeEnabled: Bool = true { didSet { push(.mpeEnabled, mpeEnabled ? 1 : 0) } }
    @Published var mpeQuantizeMode: Int = 0 { didSet { push(.mpeQuantizeMode, Float(mpeQuantizeMode)) } }
    @Published var mpeGravity: Float = 0.35 { didSet { push(.mpeGravity, mpeGravity) } }
    @Published var mpeBendRange: Float = 48.0 { didSet { push(.mpeBendRange, mpeBendRange) } }
    @Published var gateDb: Float = -46.0 { didSet { push(.gateDb, gateDb) } }
    @Published var inputProfile: Int = 0 { didSet { push(.inputProfile, Float(inputProfile)) } }
    @Published var jawariAmount: Float = 0.0 { didSet { push(.jawariAmount, jawariAmount) } }
    @Published var jawariToneHz: Float = 2600.0 { didSet { push(.jawariToneHz, jawariToneHz) } }
    @Published var harmVoice2Mode: Int = 0 { didSet { push(.harmVoice2Mode, Float(harmVoice2Mode)) } }
    @Published var delayTimeMs: Float = 320.0 { didSet { push(.delayTimeMs, delayTimeMs) } }
    @Published var delayFeedback: Float = 0.38 { didSet { push(.delayFeedback, delayFeedback) } }
    @Published var delayMix: Float = 0.0 { didSet { push(.delayMix, delayMix) } }
    @Published var shimmerAmount: Float = 0.0 { didSet { push(.shimmerAmount, shimmerAmount) } }

    @Published var selectedPreset: Int = 0
    @Published var sharedScales: [SayrOudRigAudioUnit.SharedVaultScalaSummary] = []
    @Published var sharedIRs: [SayrOudRigAudioUnit.SharedVaultIRSummary] = []
    @Published var activeScalaName: String? = nil
    @Published var activeIRName: String? = nil
    @Published var telemetry = SayrOudRigTelemetryC(
        detectedHz: 0, confidence: 0, centsDeviation: 0, rishaVelocity: 0,
        spectralCentroidNorm: 0.5, inputPeak: 0, outputPeak: 0, dePiezoReductionDb: 0,
        nearestQuarterTone: 120, beatingSuppressed: 0, activeMpeNote: -1
    )

    init(audioUnit: SayrOudRigAudioUnit) {
        self.audioUnit = audioUnit
        sharedScales = audioUnit.loadSharedVaultScalaScales()
        sharedIRs = audioUnit.loadSharedVaultIRs()
        activeScalaName = audioUnit.activeScalaName
        activeIRName = audioUnit.activeCustomIRName
        syncFromParameterTree()
        observerToken = audioUnit.parameterTree?.token(byAddingParameterObserver: { [weak self] _, _ in
            DispatchQueue.main.async { self?.syncFromParameterTree() }
        })
        telemetryTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.telemetry = self.audioUnit.currentTelemetry()
        }
    }

    deinit {
        telemetryTimer?.invalidate()
        if let tok = observerToken {
            audioUnit.parameterTree?.removeParameterObserver(tok)
        }
    }

    func applyPreset(_ number: Int) {
        selectedPreset = number
        audioUnit.applyFactoryPreset(number: number)
        syncFromParameterTree()
    }

    func quarterToneLabel(_ q: Int32) -> String {
        let names = ["C", "C+", "C#", "Db+", "D", "D+", "Eb", "Ed", "E", "E+", "F", "F+", "F#", "Gb+", "G", "G+", "Ab", "Ad", "A", "A+", "Bb", "Bd", "B", "B+"]
        let idx = ((Int(q) % 24) + 24) % 24
        let oct = (Int(q) / 24) - 1
        return "\(names[idx])\(oct)"
    }

    private func push(_ addr: SayrOudRigAudioUnit.ParameterAddress, _ val: Float) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
    }

    private func syncFromParameterTree() {
        isSyncing = true
        defer { isSyncing = false }
        func read(_ addr: SayrOudRigAudioUnit.ParameterAddress, fallback: Float) -> Float {
            audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        hpfHz = read(.hpfHz, fallback: 70)
        dePiezoAmount = read(.dePiezoAmount, fallback: 0.58)
        transientSoften = read(.transientSoften, fallback: 0.30)
        phaseInvert = read(.phaseInvert, fallback: 0) >= 0.5
        phaseDelayMs = read(.phaseDelayMs, fallback: 0)
        bodyPreset = Int(round(read(.bodyPreset, fallback: 0)))
        bodyMix = read(.bodyMix, fallback: 0.50)
        airGain = read(.airGain, fallback: 1.0)
        rootPitchClass = Int(round(read(.rootPitchClass, fallback: 0)))
        maqamIndex = Int(round(read(.maqamIndex, fallback: 0)))
        harmMode = Int(round(read(.harmMode, fallback: 0)))
        harmMix = read(.harmMix, fallback: 0.0)
        sympAmount = read(.sympAmount, fallback: 0.28)
        wetMix = read(.wetMix, fallback: 0.90)
        mpeEnabled = read(.mpeEnabled, fallback: 1) >= 0.5
        mpeQuantizeMode = Int(round(read(.mpeQuantizeMode, fallback: 0)))
        mpeGravity = read(.mpeGravity, fallback: 0.35)
        mpeBendRange = read(.mpeBendRange, fallback: 48)
        gateDb = read(.gateDb, fallback: -46)
        inputProfile = Int(round(read(.inputProfile, fallback: 0)))
        jawariAmount = read(.jawariAmount, fallback: 0.0)
        jawariToneHz = read(.jawariToneHz, fallback: 2600)
        harmVoice2Mode = Int(round(read(.harmVoice2Mode, fallback: 0)))
        delayTimeMs = read(.delayTimeMs, fallback: 320)
        delayFeedback = read(.delayFeedback, fallback: 0.38)
        delayMix = read(.delayMix, fallback: 0.0)
        shimmerAmount = read(.shimmerAmount, fallback: 0.0)
    }
}

private struct SayrOudRigAUv3Panel: View {
    @ObservedObject var model: SayrOudRigViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                SayrStudioHeaderBar(
                    title: "SAYR OUD RIG · DOUBLE-COURSE STRIP",
                    subtitle: "De-Piezo Dinâmico · Body IR Vault · Tracker Cordas Duplas · Harmonizer 24-TET · MPE Out",
                    badgeText: "aufx / soud / Sayr",
                    ledColor: model.telemetry.detectedHz > 45 ? SayrVisualPalette.emerald : SayrVisualPalette.brass
                ) {
                    HStack(spacing: 8) {
                        SayrCoreBundleEmblemView(
                            resourceName: "production-hub-emblem",
                            fallbackSymbol: "waveform.badge.mic",
                            accent: SayrVisualPalette.brass,
                            size: 26
                        )
                        Picker("Preset", selection: Binding(
                            get: { model.selectedPreset },
                            set: { model.applyPreset($0) }
                        )) {
                            ForEach(model.audioUnit.factoryPresets ?? [], id: \.number) { p in
                                Text(p.name).tag(p.number)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 215)
                    }
                }

                // Live Double-Course Strings + De-Piezo Dynamic Notch + Jawari + MPE Out Stage
                SayrOudRigSignalCanvas(
                    detectedHz: Double(model.telemetry.detectedHz),
                    inputPeak: Double(model.telemetry.inputPeak),
                    outputPeak: Double(model.telemetry.outputPeak),
                    dePiezoAmount: Double(model.dePiezoAmount),
                    dePiezoReductionDb: Double(model.telemetry.dePiezoReductionDb),
                    beatingSuppressed: model.telemetry.beatingSuppressed != 0,
                    jawariAmount: Double(model.jawariAmount),
                    harmMix: Double(model.harmMix),
                    mpeEnabled: model.mpeEnabled,
                    activeMpeNote: Int(model.telemetry.activeMpeNote)
                )
                .frame(height: 162)

                // Live Double-Course Pitch Needle + De-Piezo + Dual Segmented VU Meters
                SayrStudioCard(
                    title: "AFINADOR 24-TET (CORDAS DUPLAS) & TELEMETRIA IN/OUT",
                    accent: model.telemetry.beatingSuppressed != 0 ? SayrVisualPalette.cyan : SayrVisualPalette.brass,
                    trailingText: model.telemetry.beatingSuppressed != 0 ? "ANTI-BATIMENTO ATIVO" : String(format: "DE-PIEZO -%.1f dB", model.telemetry.dePiezoReductionDb)
                ) {
                    VStack(spacing: 10) {
                        SayrPitchNeedleGauge(
                            cents: Double(model.telemetry.centsDeviation),
                            active: model.telemetry.detectedHz > 45,
                            noteLabel: model.quarterToneLabel(model.telemetry.nearestQuarterTone),
                            subtitle: model.telemetry.detectedHz > 45
                                ? String(format: "%.1f Hz (%+.1fc) · Conf %.0f%%", model.telemetry.detectedHz, model.telemetry.centsDeviation, model.telemetry.confidence * 100)
                                : "Aguardando sinal do Oud..."
                        )
                        HStack(spacing: 14) {
                            SayrSegmentedVUMeter(
                                level: Double(min(1.0, model.telemetry.inputPeak)),
                                segments: 14,
                                label: "INPUT"
                            )
                            SayrSegmentedVUMeter(
                                level: Double(min(1.0, model.telemetry.outputPeak / 0.891)),
                                segments: 14,
                                label: "OUTPUT"
                            )
                        }
                    }
                }

                // Stage 1: Input, De-Piezo & Phase
                sectionHeader("1. ENTRADA PIEZO / MIC & FASE")
                HStack(spacing: 10) {
                    Toggle("Inverter Fase (180°)", isOn: $model.phaseInvert).toggleStyle(.switch)
                    Spacer()
                    Picker("Corpo IR", selection: $model.bodyPreset) {
                        ForEach(0..<SayrOudRigAudioUnit.bodyPresetLabels.count, id: \.self) { idx in
                            Text(SayrOudRigAudioUnit.bodyPresetLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 220)

                    if !model.sharedIRs.isEmpty {
                        Menu(model.activeIRName ?? "IR Vault") {
                            ForEach(model.sharedIRs, id: \.filePath) { ir in
                                Button(ir.name) {
                                    if model.audioUnit.loadCustomIRFromFile(ir.filePath, name: ir.name) {
                                        model.activeIRName = model.audioUnit.activeCustomIRName
                                    }
                                }
                            }
                        }
                        .controlSize(.small)
                    }
                }
                VStack(spacing: 5) {
                    sliderRow("HPF Subsônico (24 dB/oct)", value: $model.hpfHz, range: 45...140, format: "%.0f Hz")
                    sliderRow("De-Piezo Dinâmico (Anti-Quack)", value: $model.dePiezoAmount, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Suavizador de Ataque (Risha)", value: $model.transientSoften, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Alinhamento Fase Piezo+Mic", value: $model.phaseDelayMs, range: 0...2.0, format: "%.2f ms")
                    sliderRow("Body Sculptor IR Mix", value: $model.bodyMix, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Ar / Presença Acústica", value: $model.airGain, range: -6...9, format: "%+.1f dB")
                }

                // Stage 2: Maqam 24-TET Harmonizer & Dynamic Sympathetic Strings
                sectionHeader("2. HARMONIZADOR MODAL 24-TET & CORDAS SIMPÁTICAS")
                HStack(spacing: 8) {
                    Picker("Tônica", selection: $model.rootPitchClass) {
                        ForEach(0..<SayrOudRigAudioUnit.rootLabels.count, id: \.self) { idx in
                            Text(SayrOudRigAudioUnit.rootLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 95)

                    Picker("Maqam", selection: $model.maqamIndex) {
                        ForEach(0..<SayrOudRigAudioUnit.maqamLabels.count, id: \.self) { idx in
                            Text(SayrOudRigAudioUnit.maqamLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 135)

                    Picker("Voz", selection: $model.harmMode) {
                        ForEach(0..<SayrOudRigAudioUnit.harmModeLabels.count, id: \.self) { idx in
                            Text(SayrOudRigAudioUnit.harmModeLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 170)

                    if !model.sharedScales.isEmpty {
                        Menu(model.activeScalaName ?? "Scala Vault") {
                            Button("Usar Maqam 24-TET") {
                                model.audioUnit.clearScalaTuning()
                                model.activeScalaName = nil
                            }
                            Divider()
                            ForEach(model.sharedScales, id: \.name) { sc in
                                Button(sc.name) {
                                    if model.audioUnit.loadScalaScl(sc.sclText, name: sc.name) {
                                        model.activeScalaName = model.audioUnit.activeScalaName
                                    }
                                }
                            }
                        }
                        .controlSize(.small)
                    }
                }
                HStack(spacing: 8) {
                    Picker("Voz 2", selection: $model.harmVoice2Mode) {
                        ForEach(0..<SayrOudRigAudioUnit.harmModeLabels.count, id: \.self) { idx in
                            Text(SayrOudRigAudioUnit.harmModeLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 190)
                    Picker("Perfil", selection: $model.inputProfile) {
                        ForEach(0..<SayrOudRigAudioUnit.inputProfileLabels.count, id: \.self) { idx in
                            Text(SayrOudRigAudioUnit.inputProfileLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 230)
                    Spacer()
                }
                VStack(spacing: 5) {
                    sliderRow("Harmonizador Modal Mix (2 Vozes)", value: $model.harmMix, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Jawari / Ponte Simpática", value: $model.jawariAmount, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Jawari Brilho Harmônico", value: $model.jawariToneHz, range: 800...5500, format: "%.0f Hz")
                    sliderRow("Cordas Simpáticas (6 Cordas)", value: $model.sympAmount, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Delay 24-TET Tempo", value: $model.delayTimeMs, range: 40...1200, format: "%.0f ms")
                    sliderRow("Delay Mix", value: $model.delayMix, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Shimmer Oitava Maqam", value: $model.shimmerAmount, range: 0...1, format: "%.0f%%", scale: 100)
                    sliderRow("Dry / Wet Global", value: $model.wetMix, range: 0...1, format: "%.0f%%", scale: 100)
                }

                // Stage 3: Audio-to-MPE Parallel Output
                sectionHeader("3. PONTE AUDIO-TO-MPE (SAÍDA PARALELA PARA DAW)")
                HStack(spacing: 10) {
                    Toggle("MPE Out Ativo", isOn: $model.mpeEnabled).toggleStyle(.switch)
                    Picker("Quantização", selection: $model.mpeQuantizeMode) {
                        ForEach(0..<SayrOudRigAudioUnit.mpeQuantizeLabels.count, id: \.self) { idx in
                            Text(SayrOudRigAudioUnit.mpeQuantizeLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 210)
                    Spacer()
                }
                VStack(spacing: 5) {
                    if model.mpeQuantizeMode == 1 {
                        sliderRow("Gravity Assist (Atração Modal)", value: $model.mpeGravity, range: 0...1, format: "%.0f%%", scale: 100)
                    }
                    sliderRow("MPE Pitch Bend Range", value: $model.mpeBendRange, range: 2...48, format: "±%.0f st")
                    sliderRow("Noise Gate do Tracker", value: $model.gateDb, range: -72 ... -18, format: "%.0f dB")
                }
            }
            .padding(16)
        }
        .background(SayrAmbientPortalBackdrop())
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(Color(red: 0.94, green: 0.80, blue: 0.48).opacity(0.9))
            .padding(.top, 2)
    }

    private func sliderRow(
        _ title: String,
        value: Binding<Float>,
        range: ClosedRange<Float>,
        format: String,
        scale: Float = 1.0
    ) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .frame(width: 210, alignment: .leading)
            Slider(value: value, in: range)
            Text(String(format: format, value.wrappedValue * scale))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .frame(width: 64, alignment: .trailing)
                .foregroundStyle(.secondary)
        }
    }
}
