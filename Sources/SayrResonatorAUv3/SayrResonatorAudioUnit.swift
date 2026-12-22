import AudioToolbox
import AVFoundation
import Foundation

/// Phase 6: Sayr Resonator AUv3 Audio Effect (`aufx` / `sres` / `Sayr`).
/// Processes any live DAW audio track (real Oud mic, acoustic guitar, bass, vocals, synths)
/// through the lock-free C++20 SayrDSPKernel acoustic body IR convolution, maqam-tuned
/// sympathetic waveguide resonator, Spectral Freeze harmonic drone, and modular Post-FX rack.
public final class SayrResonatorAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case irPresetId = 0
        case irMix = 1
        case sympathetic = 2
        case maqamIndex = 3
        case rootPitchClass = 4
        case spectralFreezeEnabled = 5
        case spectralFreezeMix = 6
        case roomAmbience = 7
        case fxDelayMix = 8
        case fxChorusMix = 9
        case fxSaturationDrive = 10
        case fxShimmerMix = 11
        case dryWetMix = 12
        // Phase 7B / 8B / 9C DAW Automation Parity
        case svfMode = 13
        case svfCutoffHz = 14
        case svfResonance = 15
        case phaserMix = 16
        case tremoloDepth = 17
        case springMix = 18
        case harmonizerMix = 19
        case harmonizerVoice1Cents = 20
        case granularMix = 21
        case tapeEchoMix = 22
        case tapeEchoFeedback = 23
        case midSideWidth = 24
        case micPreampProfile = 25
        case micPreampDrive = 26
        // v42.0 Trilha A4: True Stereo 4ch IR Convolution
        case trueStereoIRPreset = 27
    }

    public static let irPresetLabels = [
        "Nativo (Oud)", "Oud Sírio (Cedro)", "Oud Turco (Abeto)", "Sala de Câmara", "Pátio de Pedra"
    ]
    public static let trueStereoIRLabels = [
        "Off (IR Padrão)", "Damasco Cedar Hall 4ch", "Istambul Marble Dome 4ch", "Cairo Intimate Salon 4ch"
    ]
    public static let appGroupIdentifier = "group.labs.sayraudio.studio.shared"
    public static let maqamLabels = [
        "Livre (12-TET)", "Rast", "Bayati", "Hijaz", "Saba",
        "Nahawand", "Kurd", "Sikah", "Ajam", "Huzam", "Nikriz"
    ]
    private static let maqamIntervals24: [[Double]] = [
        [],
        [0, 4, 7, 10, 14, 18, 21, 24],
        [0, 3, 6, 10, 14, 16, 20, 24],
        [0, 2, 8, 10, 14, 16, 20, 24],
        [0, 3, 6, 8, 12, 16, 18, 24],
        [0, 4, 6, 10, 14, 16, 22, 24],
        [0, 2, 6, 10, 14, 16, 20, 24],
        [0, 3, 7, 11, 14, 17, 21, 24],
        [0, 4, 8, 10, 14, 18, 22, 24],
        [0, 3, 7, 9, 15, 17, 21, 24],
        [0, 4, 6, 12, 14, 18, 20, 24]
    ]
    public static let rootLabels = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    private var kernel: OpaquePointer?
    private var inputBus: AUAudioUnitBus?
    private var outputBus: AUAudioUnitBus?
    private var inputBusArray: AUAudioUnitBusArray?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    private var inputPCMBuffer: AVAudioPCMBuffer?

    private var cachedMaqamIndex: Int = 1
    private var cachedRootPitchClass: Int = 0
    private var cachedDryWetMix: Double = 0.65
    private var _currentPreset: AUAudioUnitPreset?
    private var mtsEspFrequencies128: [Double] = []
    public private(set) var activeMTSESPName: String? = nil
    private var mtsEspWatcher: SayrSharedVaultTuningWatcher?
    public var followStudioTuning: Bool = true {
        didSet { mtsEspWatcher?.isEnabled = followStudioTuning }
    }

    public func applyMTSESPSnapshot(_ snapshot: SayrSharedVaultTuningSnapshot) {
        guard snapshot.frequenciesHz.count == 128 else { return }
        mtsEspFrequencies128 = snapshot.frequenciesHz
        activeMTSESPName = snapshot.name
    }

    private func startMTSESPWatcher() {
        if mtsEspWatcher == nil {
            let watcher = SayrSharedVaultTuningWatcher { [weak self] snap in
                self?.applyMTSESPSnapshot(snap)
            }
            watcher.isEnabled = followStudioTuning
            mtsEspWatcher = watcher
        }
        if let snap = mtsEspWatcher?.pollNow() { applyMTSESPSnapshot(snap) }
        mtsEspWatcher?.start()
    }

    private static let _factoryPresets: [AUAudioUnitPreset] = {
        let specs: [(Int, String)] = [
            (0, "Oud Damasco · Sala de Câmara"),
            (1, "Ressonador Rast · Simpático"),
            (2, "Spectral Freeze · Drone Modal"),
            (3, "Fita & Shimmer · Espaço Amplo"),
            (4, "Warm Ribbon · Pré-Amp Acústico"),
            (5, "Piezo Tamer · Controle de Palco")
        ]
        return specs.map { num, title in
            let p = AUAudioUnitPreset()
            p.number = num
            p.name = title
            return p
        }
    }()

    public override var factoryPresets: [AUAudioUnitPreset]? {
        Self._factoryPresets
    }

    public override var supportsUserPresets: Bool {
        true
    }

    public override var currentPreset: AUAudioUnitPreset? {
        get { _currentPreset }
        set {
            _currentPreset = newValue
            guard let num = newValue?.number else { return }
            applyFactoryPreset(number: num)
        }
    }

    public func applyFactoryPreset(number: Int) {
        func set(_ addr: ParameterAddress, _ val: AUValue) {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
        }
        // Reset creative sends before applying preset profile
        set(.spectralFreezeEnabled, 0); set(.spectralFreezeMix, 0.45)
        set(.fxDelayMix, 0); set(.fxChorusMix, 0); set(.fxSaturationDrive, 0); set(.fxShimmerMix, 0)
        set(.svfMode, 0); set(.svfCutoffHz, 12000); set(.svfResonance, 0.85)
        set(.phaserMix, 0); set(.tremoloDepth, 0); set(.springMix, 0)
        set(.harmonizerMix, 0); set(.harmonizerVoice1Cents, 350)
        set(.granularMix, 0); set(.tapeEchoMix, 0); set(.tapeEchoFeedback, 0.42)
        set(.midSideWidth, 1.0); set(.micPreampProfile, 0); set(.micPreampDrive, 0.15)

        switch number {
        case 0: // Oud Damasco · Sala de Câmara
            set(.irPresetId, 1); set(.irMix, 0.62); set(.sympathetic, 0.36)
            set(.maqamIndex, 1); set(.rootPitchClass, 0); set(.roomAmbience, 0.32)
            set(.micPreampProfile, 1); set(.micPreampDrive, 0.18); set(.dryWetMix, 0.62)
        case 1: // Ressonador Rast · Simpático
            set(.irPresetId, 1); set(.irMix, 0.48); set(.sympathetic, 0.78)
            set(.maqamIndex, 1); set(.rootPitchClass, 0); set(.roomAmbience, 0.38)
            set(.midSideWidth, 1.25); set(.dryWetMix, 0.72)
        case 2: // Spectral Freeze · Drone Modal
            set(.irPresetId, 3); set(.irMix, 0.50); set(.sympathetic, 0.52)
            set(.maqamIndex, 2); set(.rootPitchClass, 2); set(.spectralFreezeEnabled, 1)
            set(.spectralFreezeMix, 0.68); set(.granularMix, 0.28); set(.roomAmbience, 0.48)
            set(.midSideWidth, 1.35); set(.dryWetMix, 0.75)
        case 3: // Fita & Shimmer · Espaço Amplo
            set(.irPresetId, 4); set(.irMix, 0.45); set(.sympathetic, 0.30)
            set(.roomAmbience, 0.45); set(.tapeEchoMix, 0.36); set(.tapeEchoFeedback, 0.48)
            set(.fxShimmerMix, 0.34); set(.springMix, 0.18); set(.midSideWidth, 1.40); set(.dryWetMix, 0.68)
        case 4: // Warm Ribbon · Pré-Amp Acústico
            set(.irPresetId, 1); set(.irMix, 0.55); set(.sympathetic, 0.22)
            set(.roomAmbience, 0.24); set(.micPreampProfile, 2); set(.micPreampDrive, 0.34)
            set(.fxSaturationDrive, 0.14); set(.dryWetMix, 0.58)
        case 5: // Piezo Tamer · Controle de Palco
            set(.irPresetId, 2); set(.irMix, 0.72); set(.sympathetic, 0.20)
            set(.roomAmbience, 0.22); set(.svfMode, 1); set(.svfCutoffHz, 6800); set(.svfResonance, 0.75)
            set(.micPreampProfile, 3); set(.micPreampDrive, 0.22); set(.dryWetMix, 0.78)
        default:
            break
        }
        pushAllParametersToKernel()
    }

    public override var fullState: [String: Any]? {
        get {
            var state = super.fullState ?? [:]
            var paramsDict: [String: Double] = [:]
            if let all = _parameterTree?.allParameters {
                for p in all { paramsDict[p.identifier] = Double(p.value) }
            }
            state["sayrResonatorParameters"] = paramsDict
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrResonatorParameters"] as? [String: Double],
               let all = _parameterTree?.allParameters {
                for p in all {
                    if let v = paramsDict[p.identifier], v.isFinite {
                        p.value = AUValue(v)
                    }
                }
            }
            pushAllParametersToKernel()
        }
    }

    public override init(
        componentDescription: AudioComponentDescription,
        options: AudioComponentInstantiationOptions = []
    ) throws {
        try super.init(componentDescription: componentDescription, options: options)

        guard let format = AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2) else {
            throw NSError(domain: "labs.sayraudio.resonator.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let inBus = try AUAudioUnitBus(format: format)
        let outBus = try AUAudioUnitBus(format: format)
        inputBus = inBus
        outputBus = outBus
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inBus])
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pIrPreset = AUParameterTree.createParameter(withIdentifier: "irPresetId", name: "Body IR Preset", address: ParameterAddress.irPresetId.rawValue, min: 0, max: Float(Self.irPresetLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.irPresetLabels, dependentParameters: nil)
        let pIrMix = AUParameterTree.createParameter(withIdentifier: "irMix", name: "Body IR Mix", address: ParameterAddress.irMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSymp = AUParameterTree.createParameter(withIdentifier: "sympathetic", name: "Sympathetic Resonance", address: ParameterAddress.sympathetic.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqam", name: "Resonator Maqam", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: Float(Self.maqamLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.maqamLabels, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "root", name: "Tonic Root", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.rootLabels, dependentParameters: nil)
        let pFreezeOn = AUParameterTree.createParameter(withIdentifier: "spectralFreezeEnabled", name: "Spectral Freeze", address: ParameterAddress.spectralFreezeEnabled.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pFreezeMix = AUParameterTree.createParameter(withIdentifier: "spectralFreezeMix", name: "Spectral Freeze Mix", address: ParameterAddress.spectralFreezeMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pRoom = AUParameterTree.createParameter(withIdentifier: "roomAmbience", name: "Room Ambience", address: ParameterAddress.roomAmbience.rawValue, min: 0, max: 0.85, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDelay = AUParameterTree.createParameter(withIdentifier: "fxDelayMix", name: "Tape Delay Mix", address: ParameterAddress.fxDelayMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pChorus = AUParameterTree.createParameter(withIdentifier: "fxChorusMix", name: "BBD Chorus Mix", address: ParameterAddress.fxChorusMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSat = AUParameterTree.createParameter(withIdentifier: "fxSaturationDrive", name: "Tube Saturation", address: ParameterAddress.fxSaturationDrive.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pShimmer = AUParameterTree.createParameter(withIdentifier: "fxShimmerMix", name: "Shimmer Reverb", address: ParameterAddress.fxShimmerMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDryWet = AUParameterTree.createParameter(withIdentifier: "dryWetMix", name: "Dry / Wet Mix", address: ParameterAddress.dryWetMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSvfMode = AUParameterTree.createParameter(withIdentifier: "svfMode", name: "SVF Mode", address: ParameterAddress.svfMode.rawValue, min: 0, max: 3, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: ["Bypass", "Low-Pass", "Band-Pass", "High-Pass"], dependentParameters: nil)
        let pSvfCutoff = AUParameterTree.createParameter(withIdentifier: "svfCutoffHz", name: "SVF Cutoff", address: ParameterAddress.svfCutoffHz.rawValue, min: 45, max: 18000, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSvfRes = AUParameterTree.createParameter(withIdentifier: "svfResonance", name: "SVF Resonance", address: ParameterAddress.svfResonance.rawValue, min: 0.5, max: 8.5, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pPhaser = AUParameterTree.createParameter(withIdentifier: "phaserMix", name: "Phaser Mix", address: ParameterAddress.phaserMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTremDepth = AUParameterTree.createParameter(withIdentifier: "tremoloDepth", name: "Tremolo Depth", address: ParameterAddress.tremoloDepth.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pSpring = AUParameterTree.createParameter(withIdentifier: "springMix", name: "Spring Reverb", address: ParameterAddress.springMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pHarmMix = AUParameterTree.createParameter(withIdentifier: "harmonizerMix", name: "24-TET Harmonizer", address: ParameterAddress.harmonizerMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pHarmV1 = AUParameterTree.createParameter(withIdentifier: "harmonizerVoice1Cents", name: "Harmonizer Interval", address: ParameterAddress.harmonizerVoice1Cents.rawValue, min: -2400, max: 2400, unit: .cents, unitName: "¢", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pGranMix = AUParameterTree.createParameter(withIdentifier: "granularMix", name: "Granular Cloud", address: ParameterAddress.granularMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTapeMix = AUParameterTree.createParameter(withIdentifier: "tapeEchoMix", name: "Tape Echo Mix", address: ParameterAddress.tapeEchoMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTapeFb = AUParameterTree.createParameter(withIdentifier: "tapeEchoFeedback", name: "Tape Echo Feedback", address: ParameterAddress.tapeEchoFeedback.rawValue, min: 0, max: 0.90, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pMsWidth = AUParameterTree.createParameter(withIdentifier: "midSideWidth", name: "Mid/Side Width", address: ParameterAddress.midSideWidth.rawValue, min: 0, max: 2.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pPreampProf = AUParameterTree.createParameter(withIdentifier: "micPreampProfile", name: "Mic/Preamp Profile", address: ParameterAddress.micPreampProfile.rawValue, min: 0, max: 4, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: ["Flat", "Condenser LDC", "Warm Ribbon", "Piezo", "Tube Preamp"], dependentParameters: nil)
        let pPreampDrive = AUParameterTree.createParameter(withIdentifier: "micPreampDrive", name: "Mic/Preamp Drive", address: ParameterAddress.micPreampDrive.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pTrueStereoIR = AUParameterTree.createParameter(withIdentifier: "trueStereoIRPreset", name: "True Stereo 4ch IR", address: ParameterAddress.trueStereoIRPreset.rawValue, min: 0, max: Float(Self.trueStereoIRLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.trueStereoIRLabels, dependentParameters: nil)

        pIrPreset.value = 1
        pIrMix.value = 0.58
        pSymp.value = 0.42
        pMaqam.value = 1
        pRoot.value = 0
        pFreezeOn.value = 0
        pFreezeMix.value = 0.45
        pRoom.value = 0.28
        pDelay.value = 0.0
        pChorus.value = 0.0
        pSat.value = 0.0
        pShimmer.value = 0.0
        pDryWet.value = 0.65
        pSvfMode.value = 0
        pSvfCutoff.value = 12000.0
        pSvfRes.value = 0.85
        pPhaser.value = 0.0
        pTremDepth.value = 0.0
        pSpring.value = 0.0
        pHarmMix.value = 0.0
        pHarmV1.value = 350.0
        pGranMix.value = 0.0
        pTapeMix.value = 0.0
        pTapeFb.value = 0.42
        pMsWidth.value = 1.0
        pPreampProf.value = 0
        pPreampDrive.value = 0.20
        pTrueStereoIR.value = 0

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pIrPreset, pIrMix, pSymp, pMaqam, pRoot,
            pFreezeOn, pFreezeMix, pRoom,
            pDelay, pChorus, pSat, pShimmer, pDryWet,
            pSvfMode, pSvfCutoff, pSvfRes, pPhaser, pTremDepth, pSpring,
            pHarmMix, pHarmV1, pGranMix, pTapeMix, pTapeFb, pMsWidth,
            pPreampProf, pPreampDrive, pTrueStereoIR
        ])

        _parameterTree?.implementorValueObserver = { [weak self] param, value in
            guard let self else { return }
            switch ParameterAddress(rawValue: param.address) {
            case .irPresetId:
                if let k = self.kernel { _ = sayr_dsp_load_ir_preset(k, Int32(round(value))) }
            case .irMix, .roomAmbience:
                if let k = self.kernel {
                    sayr_dsp_set_acoustic_model(k, 0, 0.42, Double(pRoom.value), Double(pIrMix.value))
                }
            case .sympathetic:
                if let k = self.kernel { sayr_dsp_set_sympathetic(k, Double(value)) }
            case .maqamIndex:
                self.cachedMaqamIndex = max(0, min(Self.maqamIntervals24.count - 1, Int(round(value))))
                self.syncSympatheticScale()
            case .rootPitchClass:
                self.cachedRootPitchClass = max(0, min(11, Int(round(value))))
                self.syncSympatheticScale()
            case .spectralFreezeEnabled, .spectralFreezeMix:
                if let k = self.kernel {
                    sayr_dsp_set_spectral_freeze(k, pFreezeOn.value >= 0.5 ? 1 : 0, Double(pFreezeMix.value))
                }
            case .fxDelayMix, .fxChorusMix, .fxSaturationDrive, .fxShimmerMix:
                if let k = self.kernel {
                    sayr_dsp_set_fx_rack(
                        k,
                        Double(pDelay.value),
                        340.0,
                        0.38,
                        Double(pChorus.value),
                        Double(pSat.value),
                        Double(pShimmer.value)
                    )
                }
            case .dryWetMix:
                self.cachedDryWetMix = max(0.0, min(1.0, Double(value)))
            case .svfMode, .svfCutoffHz, .svfResonance, .phaserMix, .tremoloDepth, .springMix:
                if let k = self.kernel {
                    sayr_dsp_set_fx_rack_v2(k, Int32(round(pSvfMode.value)), Double(pSvfCutoff.value), Double(pSvfRes.value), Double(pPhaser.value), Double(pTremDepth.value), 4.2, Double(pSpring.value))
                }
            case .harmonizerMix, .harmonizerVoice1Cents:
                if let k = self.kernel {
                    sayr_dsp_set_harmonizer(k, Double(pHarmMix.value), Double(pHarmV1.value), 700.0)
                }
            case .granularMix:
                if let k = self.kernel {
                    sayr_dsp_set_granular(k, Double(pGranMix.value), 85.0, 1200.0, 0.35)
                }
            case .tapeEchoMix, .tapeEchoFeedback:
                if let k = self.kernel {
                    sayr_dsp_set_tape_echo(k, Double(pTapeMix.value), 375.0, Double(pTapeFb.value), 0.25)
                }
            case .midSideWidth:
                if let k = self.kernel {
                    sayr_dsp_set_mid_side(k, Double(pMsWidth.value), 120.0)
                }
            case .micPreampProfile, .micPreampDrive:
                if let k = self.kernel {
                    sayr_dsp_set_mic_preamp(k, Int32(round(pPreampProf.value)), Double(pPreampDrive.value), 0.50)
                }
            case .trueStereoIRPreset:
                let idx = Int(round(value))
                if idx >= 1 {
                    self.loadTrueStereoIRPresetToKernel(idx)
                } else if let k = self.kernel {
                    _ = sayr_dsp_load_ir_preset(k, Int32(round(pIrPreset.value)))
                }
            case .none:
                break
            }
        }
    }

    private func syncSympatheticScale() {
        guard let k = kernel else { return }
        let rootMidi = 48 + cachedRootPitchClass
        let intervals: [Double]
        if cachedMaqamIndex > 0, cachedMaqamIndex < Self.maqamIntervals24.count {
            let sc = Self.maqamIntervals24[cachedMaqamIndex]
            let pickIdx = [0, min(2, sc.count - 1), min(4, sc.count - 1), min(6, sc.count - 1), sc.count - 1]
            intervals = pickIdx.map { sc[$0] }
        } else {
            intervals = [0, 8, 14, 20, 24]
        }
        let freqs = intervals.map { q -> Double in
            let effMidi = Double(rootMidi) + q * 0.5
            return 440.0 * pow(2.0, (effMidi - 69.0) / 12.0)
        }
        freqs.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress {
                sayr_dsp_set_sympathetic_scale(k, base, Int32(ptr.count))
            }
        }
    }

    public static func sharedVaultDirectoryURL() -> URL {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return groupURL.appendingPathComponent("SayrSharedVault", isDirectory: true)
        }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return appSupport.appendingPathComponent("SayrAudioLabs/SharedVault", isDirectory: true)
    }

    public func loadSharedVaultPresetNames() -> [String] {
        let url = Self.sharedVaultDirectoryURL().appendingPathComponent("shared-presets.json")
        guard let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return raw.compactMap { $0["name"] as? String }
    }

    public func loadSharedVaultIRNames() -> [String] {
        let irDir = Self.sharedVaultDirectoryURL().appendingPathComponent("shared-irs", isDirectory: true)
        guard let urls = try? FileManager.default.contentsOfDirectory(at: irDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else {
            return []
        }
        return urls
            .filter { $0.pathExtension.lowercased() == "wav" }
            .map { $0.deletingPathExtension().lastPathComponent }
            .sorted()
    }

    private func loadTrueStereoIRPresetToKernel(_ presetIndex: Int) {
        guard let k = kernel, presetIndex >= 1 else { return }
        let taps = 512
        var ll = [Float](repeating: 0, count: taps)
        var lr = [Float](repeating: 0, count: taps)
        var rl = [Float](repeating: 0, count: taps)
        var rr = [Float](repeating: 0, count: taps)
        let decayRate: Double = presetIndex == 1 ? 6.2 : (presetIndex == 2 ? 4.4 : 8.5)
        let crossFeed: Float = presetIndex == 1 ? 0.34 : (presetIndex == 2 ? 0.46 : 0.24)
        ll[0] = 0.86; rr[0] = 0.86
        lr[3] = 0.14 * crossFeed; rl[4] = 0.14 * crossFeed
        for i in 1..<taps {
            let t = Double(i) / Double(taps)
            let env = Float(exp(-decayRate * t))
            let p1 = Float(sin(Double(i) * (presetIndex == 2 ? 0.21 : 0.17)))
            let p2 = Float(cos(Double(i) * (presetIndex == 3 ? 0.31 : 0.23)))
            ll[i] += env * 0.22 * p1
            rr[i] += env * 0.22 * p2
            lr[i] += env * 0.16 * crossFeed * p2
            rl[i] += env * 0.16 * crossFeed * p1
        }
        ll.withUnsafeBufferPointer { bLL in
            lr.withUnsafeBufferPointer { bLR in
                rl.withUnsafeBufferPointer { bRL in
                    rr.withUnsafeBufferPointer { bRR in
                        _ = sayr_dsp_load_true_stereo_ir(k, bLL.baseAddress, bLR.baseAddress, bRL.baseAddress, bRR.baseAddress, Int32(taps))
                    }
                }
            }
        }
    }

    private func pushAllParametersToKernel() {
        guard let k = kernel else { return }
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        let tsPreset = Int(round(val(.trueStereoIRPreset)))
        if tsPreset >= 1 {
            loadTrueStereoIRPresetToKernel(tsPreset)
        } else {
            _ = sayr_dsp_load_ir_preset(k, Int32(round(val(.irPresetId, fallback: 1))))
        }
        sayr_dsp_set_acoustic_model(k, 0, 0.42, Double(val(.roomAmbience, fallback: 0.28)), Double(val(.irMix, fallback: 0.58)))
        sayr_dsp_set_sympathetic(k, Double(val(.sympathetic, fallback: 0.42)))
        sayr_dsp_set_spectral_freeze(k, val(.spectralFreezeEnabled) >= 0.5 ? 1 : 0, Double(val(.spectralFreezeMix, fallback: 0.45)))
        sayr_dsp_set_fx_rack(
            k,
            Double(val(.fxDelayMix)),
            340.0,
            0.38,
            Double(val(.fxChorusMix)),
            Double(val(.fxSaturationDrive)),
            Double(val(.fxShimmerMix))
        )
        sayr_dsp_set_fx_rack_v2(k, Int32(round(val(.svfMode))), Double(val(.svfCutoffHz, fallback: 12000.0)), Double(val(.svfResonance, fallback: 0.85)), Double(val(.phaserMix)), Double(val(.tremoloDepth)), 4.2, Double(val(.springMix)))
        sayr_dsp_set_harmonizer(k, Double(val(.harmonizerMix)), Double(val(.harmonizerVoice1Cents, fallback: 350.0)), 700.0)
        sayr_dsp_set_granular(k, Double(val(.granularMix)), 85.0, 1200.0, 0.35)
        sayr_dsp_set_tape_echo(k, Double(val(.tapeEchoMix)), 375.0, Double(val(.tapeEchoFeedback, fallback: 0.42)), 0.25)
        sayr_dsp_set_mid_side(k, Double(val(.midSideWidth, fallback: 1.0)), 120.0)
        sayr_dsp_set_mic_preamp(k, Int32(round(val(.micPreampProfile))), Double(val(.micPreampDrive, fallback: 0.20)), 0.50)
        cachedDryWetMix = max(0.0, min(1.0, Double(val(.dryWetMix, fallback: 0.65))))
        syncSympatheticScale()
    }

    public override var inputBusses: AUAudioUnitBusArray {
        inputBusArray ?? AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [])
    }
    public override var outputBusses: AUAudioUnitBusArray {
        outputBusArray ?? AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [])
    }
    public override var parameterTree: AUParameterTree? {
        get { _parameterTree }
        set { _parameterTree = newValue }
    }

    public override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        let format = outputBus?.format ?? AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2)!
        let maxFrames = max(maximumFramesToRender, 4096)
        inputPCMBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: maxFrames)
        let sr = format.sampleRate
        if let existing = kernel {
            sayr_dsp_destroy(existing)
        }
        kernel = sayr_dsp_create(sr > 8000 ? sr : 48000.0)
        pushAllParametersToKernel()
        startMTSESPWatcher()
    }

    public override func deallocateRenderResources() {
        mtsEspWatcher?.stop()
        inputPCMBuffer = nil
        if let existing = kernel {
            sayr_dsp_destroy(existing)
            kernel = nil
        }
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] actionFlags, timestamp, frameCount, _, outputData, realtimeEventListHead, pullInputBlock in
            guard let self, let k = self.kernel else { return noErr }

            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                let evType = ev.pointee.head.eventType
                if evType == .parameter || evType == .parameterRamp {
                    let pEv = ev.pointee.parameter
                    if let param = self._parameterTree?.parameter(withAddress: pEv.parameterAddress) {
                        param.setValue(pEv.value, originator: nil)
                    }
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }

            let nFrames = Int32(frameCount)
            let outAbl = UnsafeMutableAudioBufferListPointer(outputData)
            guard let outL = outAbl.first?.mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }
            let outR: UnsafeMutablePointer<Float>? = outAbl.count >= 2
                ? outAbl[1].mData?.assumingMemoryBound(to: Float.self)
                : nil

            if let pull = pullInputBlock, let inBuf = self.inputPCMBuffer, frameCount <= inBuf.frameCapacity {
                inBuf.frameLength = frameCount
                var pullFlags: AudioUnitRenderActionFlags = []
                let status = pull(&pullFlags, timestamp, frameCount, 0, inBuf.mutableAudioBufferList)
                if status == noErr {
                    let inAbl = UnsafeMutableAudioBufferListPointer(inBuf.mutableAudioBufferList)
                    let inL = inAbl.first?.mData?.assumingMemoryBound(to: Float.self)
                    let inR: UnsafePointer<Float>? = inAbl.count >= 2
                        ? UnsafePointer(inAbl[1].mData?.assumingMemoryBound(to: Float.self))
                        : UnsafePointer(inL)
                    sayr_dsp_process_effect(k, inL, inR, outL, outR, nFrames, self.cachedDryWetMix)
                    return noErr
                }
            }

            // Fallback silence if host has no active input pull
            for i in 0..<Int(nFrames) {
                outL[i] = 0.0
                outR?[i] = 0.0
            }
            return noErr
        }
    }
}
