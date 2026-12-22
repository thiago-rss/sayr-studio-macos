import AudioToolbox
import AVFoundation
import Foundation

/// ADR-003 Fase A (v45.0.0): Sayr Tape AUv3 Audio Effect (`aufx` / `stpe` / `Sayr`).
/// Processador de fita magnética de 4 rolos (Hermite varispeed, Host/Iqa' BPM Sync,
/// Feedback HPF, Splice Crossfade, Hiss analógico, diafonia estéreo, smoothing per-sample
/// e congelamento de rolo) apoiado pelo kernel C++20 `SayrDreamDSPKernel` v4.0.
public final class SayrTapeAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case speed = 0
        case feedback = 1
        case wowDepth = 2
        case wear = 3
        case crosstalk = 4
        case mix = 5
        case freeze = 6
        case hpfHz = 7
        case hissAmount = 8
        case hostSync = 9
        case beatsPerCycle = 10
        case iqaPreset = 11
        case quantizeVarispeed24TET = 12
    }

    public static let iqaPresetLabels = [
        "Livre",
        "10/8 Sama'i",
        "9/8 Aksak",
        "7/8 Dawr Hindi",
        "10/16 Jurjina",
        "4/4 Maqsum"
    ]

    private var kernel: OpaquePointer?
    private var inputBus: AUAudioUnitBus?
    private var outputBus: AUAudioUnitBus?
    private var inputBusArray: AUAudioUnitBusArray?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    private var inputPCMBuffer: AVAudioPCMBuffer?
    private var _currentPreset: AUAudioUnitPreset?

    private var cachedHostSync: Bool = false
    private var cachedBeatsPerCycle: Int32 = 8
    private var lastSyncedBpm: Double = 112.0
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
        if let k = kernel, followStudioTuning {
            mtsEspFrequencies128.withUnsafeBufferPointer { ptr in
                if let base = ptr.baseAddress { sayr_dream_set_tuning_128(k, base) }
            }
        }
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

    private static let _factoryPresets: [AUAudioUnitPreset] = [
        (0,  "Polirritmia Prima (Fitas Sintéticas)"),
        (1,  "Oitavas & Reverso (Varispeed)"),
        (2,  "Fita Desgastada (Histerese & Drift)"),
        (3,  "Cânone Hijaz (Cabeçote Duplo)"),
        (4,  "Drone Obsidiana (Sub-Oitavas)"),
        (5,  "Tempestade Magnética (Crosstalk)"),
        (6,  "Decaimento Alquímico (Oxidação)"),
        (7,  "Sinos de Vidro (Agudos Cristalinos)"),
        (8,  "Micro-Cortes Relógio (Loops Curtos)"),
        (9,  "Âmbar Bayati (3/4 de Tom)"),
        (10, "Veludo Reverso (Espelho Total)"),
        (11, "Catedral Astral (Deriva Longa)")
    ].map { num, title in
        let p = AUAudioUnitPreset()
        p.number = num
        p.name = title
        return p
    }

    public override var factoryPresets: [AUAudioUnitPreset]? { Self._factoryPresets }
    public override var supportsUserPresets: Bool { true }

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
        switch number {
        case 0: // Polirritmia Prima (Fitas Sintéticas)
            set(.speed, 1.0); set(.feedback, 0.56); set(.wowDepth, 0.22); set(.wear, 0.24)
            set(.crosstalk, 0.18); set(.mix, 0.54); set(.freeze, 0)
            set(.hpfHz, 75); set(.hissAmount, 0.08); set(.hostSync, 1); set(.beatsPerCycle, 8)
            set(.iqaPreset, 1); set(.quantizeVarispeed24TET, 0)
        case 1: // Oitavas & Reverso (Varispeed)
            set(.speed, -0.5); set(.feedback, 0.64); set(.wowDepth, 0.26); set(.wear, 0.30)
            set(.crosstalk, 0.22); set(.mix, 0.65); set(.freeze, 0)
            set(.hpfHz, 95); set(.hissAmount, 0.10); set(.hostSync, 0); set(.beatsPerCycle, 8)
            set(.iqaPreset, 0); set(.quantizeVarispeed24TET, 1)
        case 2: // Fita Desgastada (Histerese & Drift)
            set(.speed, 0.96); set(.feedback, 0.68); set(.wowDepth, 0.58); set(.wear, 0.78)
            set(.crosstalk, 0.34); set(.mix, 0.62); set(.freeze, 0)
            set(.hpfHz, 130); set(.hissAmount, 0.38); set(.hostSync, 0); set(.beatsPerCycle, 8)
            set(.iqaPreset, 0); set(.quantizeVarispeed24TET, 0)
        case 3: // Cânone Hijaz (Cabeçote Duplo)
            set(.speed, 1.0); set(.feedback, 0.62); set(.wowDepth, 0.20); set(.wear, 0.28)
            set(.crosstalk, 0.28); set(.mix, 0.58); set(.freeze, 0)
            set(.hpfHz, 110); set(.hissAmount, 0.09); set(.hostSync, 1); set(.beatsPerCycle, 10)
            set(.iqaPreset, 1); set(.quantizeVarispeed24TET, 1)
        case 4: // Drone Obsidiana (Sub-Oitavas)
            set(.speed, 0.5); set(.feedback, 0.86); set(.wowDepth, 0.30); set(.wear, 0.42)
            set(.crosstalk, 0.32); set(.mix, 0.78); set(.freeze, 1)
            set(.hpfHz, 65); set(.hissAmount, 0.14); set(.hostSync, 0); set(.beatsPerCycle, 12)
            set(.iqaPreset, 0); set(.quantizeVarispeed24TET, 1)
        case 5: // Tempestade Magnética (Crosstalk)
            set(.speed, 1.33); set(.feedback, 0.76); set(.wowDepth, 0.46); set(.wear, 0.55)
            set(.crosstalk, 0.48); set(.mix, 0.68); set(.freeze, 0)
            set(.hpfHz, 160); set(.hissAmount, 0.26); set(.hostSync, 1); set(.beatsPerCycle, 9)
            set(.iqaPreset, 2); set(.quantizeVarispeed24TET, 0)
        case 6: // Decaimento Alquímico (Oxidação)
            set(.speed, 0.84); set(.feedback, 0.72); set(.wowDepth, 0.44); set(.wear, 0.88)
            set(.crosstalk, 0.26); set(.mix, 0.66); set(.freeze, 0)
            set(.hpfHz, 180); set(.hissAmount, 0.42); set(.hostSync, 0); set(.beatsPerCycle, 7)
            set(.iqaPreset, 3); set(.quantizeVarispeed24TET, 0)
        case 7: // Sinos de Vidro (Agudos Cristalinos)
            set(.speed, 2.0); set(.feedback, 0.58); set(.wowDepth, 0.12); set(.wear, 0.10)
            set(.crosstalk, 0.16); set(.mix, 0.52); set(.freeze, 0)
            set(.hpfHz, 320); set(.hissAmount, 0.03); set(.hostSync, 1); set(.beatsPerCycle, 8)
            set(.iqaPreset, 5); set(.quantizeVarispeed24TET, 1)
        case 8: // Micro-Cortes Relógio (Loops Curtos)
            set(.speed, 1.5); set(.feedback, 0.60); set(.wowDepth, 0.14); set(.wear, 0.20)
            set(.crosstalk, 0.20); set(.mix, 0.56); set(.freeze, 0)
            set(.hpfHz, 210); set(.hissAmount, 0.06); set(.hostSync, 1); set(.beatsPerCycle, 4)
            set(.iqaPreset, 4); set(.quantizeVarispeed24TET, 0)
        case 9: // Âmbar Bayati (3/4 de Tom)
            set(.speed, 1.09); set(.feedback, 0.64); set(.wowDepth, 0.24); set(.wear, 0.34)
            set(.crosstalk, 0.24); set(.mix, 0.60); set(.freeze, 0)
            set(.hpfHz, 90); set(.hissAmount, 0.12); set(.hostSync, 1); set(.beatsPerCycle, 8)
            set(.iqaPreset, 5); set(.quantizeVarispeed24TET, 1)
        case 10: // Veludo Reverso (Espelho Total)
            set(.speed, -1.0); set(.feedback, 0.66); set(.wowDepth, 0.28); set(.wear, 0.32)
            set(.crosstalk, 0.26); set(.mix, 0.72); set(.freeze, 0)
            set(.hpfHz, 100); set(.hissAmount, 0.10); set(.hostSync, 0); set(.beatsPerCycle, 8)
            set(.iqaPreset, 0); set(.quantizeVarispeed24TET, 0)
        case 11: // Catedral Astral (Deriva Longa)
            set(.speed, 0.75); set(.feedback, 0.84); set(.wowDepth, 0.34); set(.wear, 0.36)
            set(.crosstalk, 0.36); set(.mix, 0.74); set(.freeze, 0)
            set(.hpfHz, 85); set(.hissAmount, 0.11); set(.hostSync, 0); set(.beatsPerCycle, 14)
            set(.iqaPreset, 1); set(.quantizeVarispeed24TET, 1)
        default:
            break
        }
        pushAllParametersToKernel()
    }

    public func resetReels() {
        if let k = kernel {
            sayr_dream_tape_reset(k)
        }
    }

    public func currentPeakLevel() -> Float {
        guard let k = kernel else { return 0.0 }
        return sayr_dream_tape_get_peak(k)
    }

    public func reelPhases() -> [Float] {
        guard let k = kernel else { return [0, 0, 0, 0] }
        return (0..<4).map { sayr_dream_tape_get_reel_phase(k, Int32($0)) }
    }

    public override var fullState: [String: Any]? {
        get {
            var state = super.fullState ?? [:]
            var paramsDict: [String: Double] = [:]
            if let all = _parameterTree?.allParameters {
                for p in all { paramsDict[p.identifier] = Double(p.value) }
            }
            state["sayrTapeParameters"] = paramsDict
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrTapeParameters"] as? [String: Double],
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
            throw NSError(domain: "labs.sayraudio.tape.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let inBus = try AUAudioUnitBus(format: format)
        let outBus = try AUAudioUnitBus(format: format)
        inputBus = inBus
        outputBus = outBus
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inBus])
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pSpeed = AUParameterTree.createParameter(withIdentifier: "speed", name: "Tape Speed", address: ParameterAddress.speed.rawValue, min: -2.0, max: 2.0, unit: .rate, unitName: "x", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFeedback = AUParameterTree.createParameter(withIdentifier: "feedback", name: "Reel Feedback", address: ParameterAddress.feedback.rawValue, min: 0.0, max: 0.94, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pWow = AUParameterTree.createParameter(withIdentifier: "wowDepth", name: "Wow & Flutter", address: ParameterAddress.wowDepth.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pWear = AUParameterTree.createParameter(withIdentifier: "wear", name: "Magnetic Wear", address: ParameterAddress.wear.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pCrosstalk = AUParameterTree.createParameter(withIdentifier: "crosstalk", name: "Reel Crosstalk", address: ParameterAddress.crosstalk.rawValue, min: 0.0, max: 0.5, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pMix = AUParameterTree.createParameter(withIdentifier: "mix", name: "Dry / Wet Mix", address: ParameterAddress.mix.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFreeze = AUParameterTree.createParameter(withIdentifier: "freeze", name: "Loop Freeze", address: ParameterAddress.freeze.rawValue, min: 0.0, max: 1.0, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pHpf = AUParameterTree.createParameter(withIdentifier: "hpfHz", name: "Feedback HPF", address: ParameterAddress.hpfHz.rawValue, min: 20.0, max: 650.0, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pHiss = AUParameterTree.createParameter(withIdentifier: "hissAmount", name: "Tape Hiss", address: ParameterAddress.hissAmount.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pHostSync = AUParameterTree.createParameter(withIdentifier: "hostSync", name: "Host / Iqa' Sync", address: ParameterAddress.hostSync.rawValue, min: 0.0, max: 1.0, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pBeats = AUParameterTree.createParameter(withIdentifier: "beatsPerCycle", name: "Iqa' Cycle Beats", address: ParameterAddress.beatsPerCycle.rawValue, min: 2.0, max: 16.0, unit: .generic, unitName: "beats", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pIqaPreset = AUParameterTree.createParameter(withIdentifier: "iqaPreset", name: "Polymetric Iqa' Mode", address: ParameterAddress.iqaPreset.rawValue, min: 0.0, max: Float(Self.iqaPresetLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.iqaPresetLabels, dependentParameters: nil)
        let pQuantVarispeed = AUParameterTree.createParameter(withIdentifier: "quantizeVarispeed24TET", name: "Varispeed 24-TET Quantize", address: ParameterAddress.quantizeVarispeed24TET.rawValue, min: 0.0, max: 1.0, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)

        pSpeed.value = 1.0
        pFeedback.value = 0.45
        pWow.value = 0.18
        pWear.value = 0.24
        pCrosstalk.value = 0.15
        pMix.value = 0.50
        pFreeze.value = 0.0
        pHpf.value = 65.0
        pHiss.value = 0.08
        pHostSync.value = 0.0
        pBeats.value = 8.0
        pIqaPreset.value = 0.0
        pQuantVarispeed.value = 0.0

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pSpeed, pFeedback, pWow, pWear, pCrosstalk, pMix, pFreeze,
            pHpf, pHiss, pHostSync, pBeats, pIqaPreset, pQuantVarispeed
        ])

        _parameterTree?.implementorValueObserver = { [weak self] _, _ in
            self?.pushAllParametersToKernel()
        }
    }

    private func pushAllParametersToKernel() {
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        cachedHostSync = val(.hostSync, fallback: 0.0) >= 0.5
        cachedBeatsPerCycle = Int32(max(2, min(16, Int(round(val(.beatsPerCycle, fallback: 8.0))))))
        guard let k = kernel else { return }
        sayr_dream_tape_set_params(
            k,
            val(.speed, fallback: 1.0),
            val(.feedback, fallback: 0.45),
            val(.wowDepth, fallback: 0.18),
            val(.wear, fallback: 0.24),
            val(.crosstalk, fallback: 0.15),
            val(.mix, fallback: 0.50),
            val(.freeze, fallback: 0.0) >= 0.5 ? 1 : 0
        )
        sayr_dream_tape_set_extended(
            k,
            val(.hpfHz, fallback: 65.0),
            val(.hissAmount, fallback: 0.08)
        )
        sayr_dream_tape_set_host_sync(k, cachedHostSync ? 1 : 0, lastSyncedBpm, cachedBeatsPerCycle)
        let iqaIdx = Int32(max(0, min(Self.iqaPresetLabels.count - 1, Int(round(val(.iqaPreset, fallback: 0.0))))))
        let quant24: Int32 = val(.quantizeVarispeed24TET, fallback: 0.0) >= 0.5 ? 1 : 0
        sayr_dream_tape_set_iqa_mode(k, iqaIdx, quant24)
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
            sayr_dream_destroy(existing)
        }
        kernel = sayr_dream_create(sr > 8000 ? sr : 48000.0)
        if followStudioTuning && mtsEspFrequencies128.count == 128, let k = kernel {
            mtsEspFrequencies128.withUnsafeBufferPointer { ptr in
                if let base = ptr.baseAddress { sayr_dream_set_tuning_128(k, base) }
            }
        }
        pushAllParametersToKernel()
        startMTSESPWatcher()
    }

    public override func deallocateRenderResources() {
        mtsEspWatcher?.stop()
        inputPCMBuffer = nil
        if let existing = kernel {
            sayr_dream_destroy(existing)
            kernel = nil
        }
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] _, timestamp, frameCount, _, outputData, realtimeEventListHead, pullInputBlock in
            guard let self, let k = self.kernel else { return noErr }

            if self.cachedHostSync, let musicalCtx = self.musicalContextBlock {
                var tempo: Double = self.lastSyncedBpm
                if musicalCtx(&tempo, nil, nil, nil, nil, nil), tempo.isFinite, tempo >= 30.0, tempo <= 280.0 {
                    if abs(tempo - self.lastSyncedBpm) > 0.05 {
                        self.lastSyncedBpm = tempo
                        sayr_dream_tape_set_host_sync(k, 1, tempo, self.cachedBeatsPerCycle)
                    }
                }
            }

            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                let evType = ev.pointee.head.eventType
                if evType == .parameter || evType == .parameterRamp {
                    let pEv = ev.pointee.parameter
                    self._parameterTree?.parameter(withAddress: pEv.parameterAddress)?.setValue(pEv.value, originator: nil)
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
                    sayr_dream_tape_process(k, inL, inR, outL, outR, nFrames)
                    return noErr
                }
            }

            for i in 0..<Int(nFrames) {
                outL[i] = 0.0
                outR?[i] = 0.0
            }
            return noErr
        }
    }
}
