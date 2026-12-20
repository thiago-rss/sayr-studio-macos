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
    }

    public static let irPresetLabels = [
        "Nativo (Oud)", "Oud Sírio (Cedro)", "Oud Turco (Abeto)", "Sala de Câmara", "Pátio de Pedra"
    ]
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

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pIrPreset, pIrMix, pSymp, pMaqam, pRoot,
            pFreezeOn, pFreezeMix, pRoom,
            pDelay, pChorus, pSat, pShimmer, pDryWet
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

    private func pushAllParametersToKernel() {
        guard let k = kernel else { return }
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        _ = sayr_dsp_load_ir_preset(k, Int32(round(val(.irPresetId, fallback: 1))))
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
    }

    public override func deallocateRenderResources() {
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
