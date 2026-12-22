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
        hostingController?.removeFromParent()
        let model = SayrOudRigViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrOudRigAUv3Panel(model: model))
        addChild(hc)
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

    @Published var activeStage: Int = 0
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
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.setValue(val, originator: observerToken)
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
        let presets = model.audioUnit.factoryPresets ?? []
        let presetNames = presets.map { $0.name }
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
                        if !presetNames.isEmpty {
                            SayrGlassMenuPicker(
                                caption: "Preset",
                                options: presetNames,
                                selection: Binding(
                                    get: {
                                        presets.firstIndex(where: { $0.number == model.selectedPreset }) ?? 0
                                    },
                                    set: { idx in
                                        if idx >= 0 && idx < presets.count {
                                            model.applyPreset(presets[idx].number)
                                        }
                                    }
                                ),
                                accent: SayrVisualPalette.brass,
                                maxWidth: 225
                            )
                        }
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

                // 3-Stage Console Switcher (Replaces 18 stacked sliders)
                SayrGlassSegmentedBar(
                    options: [
                        "1. Entrada Piezo & Corpo",
                        "2. Maqam, Jawari & FX",
                        "3. Ponte Audio-to-MPE"
                    ],
                    selection: $model.activeStage,
                    accent: SayrVisualPalette.brass
                )

                if model.activeStage == 0 {
                    stage1PiezoAndBodyDeck
                } else if model.activeStage == 1 {
                    stage2MaqamAndFXDeck
                } else {
                    stage3MpeBridgeDeck
                }
            }
            .padding(16)
        }
        .background(SayrAmbientPortalBackdrop())
        .preferredColorScheme(.dark)
    }

    private var stage1PiezoAndBodyDeck: some View {
        SayrConsoleDeck(
            title: "Entrada Piezo / Mic, Fase & Body Sculptor",
            accent: SayrVisualPalette.brass,
            trailingText: model.phaseInvert ? "FASE 180°" : "FASE 0°"
        ) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    SayrGlassTogglePill(
                        label: "Inverter Fase 180°",
                        isOn: $model.phaseInvert,
                        accent: SayrVisualPalette.cyan,
                        icon: "arrow.triangle.2.circlepath"
                    )
                    SayrGlassMenuPicker(
                        caption: "Corpo IR",
                        options: SayrOudRigAudioUnit.bodyPresetLabels,
                        selection: $model.bodyPreset,
                        accent: SayrVisualPalette.brass
                    )
                    if !model.sharedIRs.isEmpty {
                        Menu {
                            ForEach(model.sharedIRs, id: \.filePath) { ir in
                                Button(ir.name) {
                                    if model.audioUnit.loadCustomIRFromFile(ir.filePath, name: ir.name) {
                                        model.activeIRName = model.audioUnit.activeCustomIRName
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text("VAULT")
                                    .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(SayrVisualPalette.cyan)
                                Text(model.activeIRName ?? "IR Vault")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(SayrVisualPalette.ink)
                                    .lineLimit(1)
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(SayrVisualPalette.cyan)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Color.black.opacity(0.38), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(SayrVisualPalette.cyan.opacity(0.35), lineWidth: 1))
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                    }
                }

                HStack(spacing: 8) {
                    SayrSculpturalKnob(
                        label: "HPF Subsônico",
                        floatValue: $model.hpfHz,
                        range: 45...140,
                        defaultValue: 70,
                        accent: SayrVisualPalette.cyan,
                        format: "%.0f Hz",
                        displayScale: 1
                    )
                    SayrSculpturalKnob(
                        label: "De-Piezo",
                        floatValue: $model.dePiezoAmount,
                        range: 0...1,
                        defaultValue: 0.58,
                        accent: SayrVisualPalette.brass
                    )
                    SayrSculpturalKnob(
                        label: "Ataque Risha",
                        floatValue: $model.transientSoften,
                        range: 0...1,
                        defaultValue: 0.30,
                        accent: SayrVisualPalette.brass
                    )
                }

                HStack(spacing: 8) {
                    SayrSculpturalKnob(
                        label: "Fase Piezo",
                        floatValue: $model.phaseDelayMs,
                        range: 0...2.0,
                        defaultValue: 0.0,
                        accent: SayrVisualPalette.cyan,
                        format: "%.2f ms",
                        displayScale: 1
                    )
                    SayrSculpturalKnob(
                        label: "Body IR Mix",
                        floatValue: $model.bodyMix,
                        range: 0...1,
                        defaultValue: 0.50,
                        accent: SayrVisualPalette.brass
                    )
                    SayrSculpturalKnob(
                        label: "Ar Acústico",
                        floatValue: $model.airGain,
                        range: -6...9,
                        defaultValue: 1.0,
                        accent: SayrVisualPalette.emerald,
                        bipolar: true,
                        format: "%+.1f dB",
                        displayScale: 1
                    )
                }
            }
        }
    }

    private var stage2MaqamAndFXDeck: some View {
        SayrConsoleDeck(
            title: "Harmonizador Modal 24-TET, Jawari & Cordas Simpáticas",
            accent: SayrVisualPalette.cyan,
            trailingText: model.activeScalaName ?? "24-TET"
        ) {
            VStack(spacing: 10) {
                HStack(spacing: 6) {
                    SayrGlassMenuPicker(
                        caption: "Tônica",
                        options: SayrOudRigAudioUnit.rootLabels,
                        selection: $model.rootPitchClass,
                        accent: SayrVisualPalette.brass,
                        maxWidth: 96
                    )
                    SayrGlassMenuPicker(
                        caption: "Maqam",
                        options: SayrOudRigAudioUnit.maqamLabels,
                        selection: $model.maqamIndex,
                        accent: SayrVisualPalette.cyan
                    )
                    SayrGlassMenuPicker(
                        caption: "Voz 1",
                        options: SayrOudRigAudioUnit.harmModeLabels,
                        selection: $model.harmMode,
                        accent: SayrVisualPalette.brass
                    )
                    if !model.sharedScales.isEmpty {
                        Menu {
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
                        } label: {
                            HStack(spacing: 5) {
                                Text("SCALA")
                                    .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(SayrVisualPalette.brass)
                                Text(model.activeScalaName ?? "Vault")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(SayrVisualPalette.ink)
                                    .lineLimit(1)
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(SayrVisualPalette.brass)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Color.black.opacity(0.38), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(SayrVisualPalette.brass.opacity(0.35), lineWidth: 1))
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                    }
                }

                HStack(spacing: 6) {
                    SayrGlassMenuPicker(
                        caption: "Voz 2",
                        options: SayrOudRigAudioUnit.harmModeLabels,
                        selection: $model.harmVoice2Mode,
                        accent: SayrVisualPalette.cyan
                    )
                    SayrGlassMenuPicker(
                        caption: "Perfil",
                        options: SayrOudRigAudioUnit.inputProfileLabels,
                        selection: $model.inputProfile,
                        accent: SayrVisualPalette.brass
                    )
                }

                HStack(spacing: 6) {
                    SayrSculpturalKnob(
                        label: "Harmonizer",
                        floatValue: $model.harmMix,
                        range: 0...1,
                        defaultValue: 0.0,
                        accent: SayrVisualPalette.cyan,
                        size: 46
                    )
                    SayrSculpturalKnob(
                        label: "Jawari",
                        floatValue: $model.jawariAmount,
                        range: 0...1,
                        defaultValue: 0.0,
                        accent: SayrVisualPalette.brass,
                        size: 46
                    )
                    SayrSculpturalKnob(
                        label: "Jawari Hz",
                        floatValue: $model.jawariToneHz,
                        range: 800...5500,
                        defaultValue: 2600,
                        accent: SayrVisualPalette.brass,
                        format: "%.0f Hz",
                        displayScale: 1,
                        size: 46
                    )
                    SayrSculpturalKnob(
                        label: "Simpáticas",
                        floatValue: $model.sympAmount,
                        range: 0...1,
                        defaultValue: 0.28,
                        accent: SayrVisualPalette.emerald,
                        size: 46
                    )
                }

                HStack(spacing: 6) {
                    SayrSculpturalKnob(
                        label: "Delay ms",
                        floatValue: $model.delayTimeMs,
                        range: 40...1200,
                        defaultValue: 320,
                        accent: SayrVisualPalette.cyan,
                        format: "%.0f ms",
                        displayScale: 1,
                        size: 46
                    )
                    SayrSculpturalKnob(
                        label: "Delay Mix",
                        floatValue: $model.delayMix,
                        range: 0...1,
                        defaultValue: 0.0,
                        accent: SayrVisualPalette.cyan,
                        size: 46
                    )
                    SayrSculpturalKnob(
                        label: "Shimmer",
                        floatValue: $model.shimmerAmount,
                        range: 0...1,
                        defaultValue: 0.0,
                        accent: SayrVisualPalette.violet,
                        size: 46
                    )
                    SayrSculpturalKnob(
                        label: "Dry / Wet",
                        floatValue: $model.wetMix,
                        range: 0...1,
                        defaultValue: 0.90,
                        accent: SayrVisualPalette.brass,
                        size: 46
                    )
                }
            }
        }
    }

    private var stage3MpeBridgeDeck: some View {
        SayrConsoleDeck(
            title: "Ponte Audio-to-MPE (Saída Paralela para DAW)",
            accent: SayrVisualPalette.emerald,
            trailingText: model.mpeEnabled ? "MPE ATIVO" : "MPE OFF"
        ) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    SayrGlassTogglePill(
                        label: "MPE Out Ativo",
                        isOn: $model.mpeEnabled,
                        accent: SayrVisualPalette.emerald,
                        icon: "pianokeys"
                    )
                    SayrGlassMenuPicker(
                        caption: "Quantização",
                        options: SayrOudRigAudioUnit.mpeQuantizeLabels,
                        selection: $model.mpeQuantizeMode,
                        accent: SayrVisualPalette.cyan
                    )
                }

                HStack(spacing: 8) {
                    SayrSculpturalKnob(
                        label: "Gravity Assist",
                        floatValue: $model.mpeGravity,
                        range: 0...1,
                        defaultValue: 0.35,
                        accent: SayrVisualPalette.cyan,
                        disabled: model.mpeQuantizeMode != 1
                    )
                    SayrSculpturalKnob(
                        label: "Pitch Bend",
                        floatValue: $model.mpeBendRange,
                        range: 2...48,
                        defaultValue: 48,
                        accent: SayrVisualPalette.emerald,
                        format: "±%.0f st",
                        displayScale: 1
                    )
                    SayrSculpturalKnob(
                        label: "Noise Gate",
                        floatValue: $model.gateDb,
                        range: -72 ... -18,
                        defaultValue: -46,
                        accent: SayrVisualPalette.brass,
                        format: "%.0f dB",
                        displayScale: 1
                    )
                }
            }
        }
    }
}
