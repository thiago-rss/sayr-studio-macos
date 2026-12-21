import AudioToolbox
import AVFoundation
import Foundation

/// Etapa 3 (ADR-002 Pilar 2): Sayr Tape AUv3 Audio Effect (`aufx` / `stpe` / `Sayr`).
/// Processador de fita magnética de 4 rolos (Hermite varispeed, wow/flutter, desgaste LP,
/// diafonia estéreo, saturação tanh e congelamento de rolo) apoiado pelo kernel C++20 `SayrDreamDSPKernel`.
public final class SayrTapeAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case speed = 0
        case feedback = 1
        case wowDepth = 2
        case wear = 3
        case crosstalk = 4
        case mix = 5
        case freeze = 6
    }

    private var kernel: OpaquePointer?
    private var inputBus: AUAudioUnitBus?
    private var outputBus: AUAudioUnitBus?
    private var inputBusArray: AUAudioUnitBusArray?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    private var inputPCMBuffer: AVAudioPCMBuffer?
    private var _currentPreset: AUAudioUnitPreset?

    private static let _factoryPresets: [AUAudioUnitPreset] = [
        (0, "Fita Quente · 1x Estúdio"),
        (1, "Meia Velocidade · -1 Oitava"),
        (2, "Rolo Desgastado · Lo-Fi"),
        (3, "Fita Reversa · Espelho"),
        (4, "Drone Congelado · Freeze")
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
        case 0: // Fita Quente · 1x
            set(.speed, 1.0); set(.feedback, 0.42); set(.wowDepth, 0.16); set(.wear, 0.22)
            set(.crosstalk, 0.14); set(.mix, 0.45); set(.freeze, 0)
        case 1: // Meia Velocidade · -1 Oitava
            set(.speed, 0.5); set(.feedback, 0.58); set(.wowDepth, 0.26); set(.wear, 0.35)
            set(.crosstalk, 0.22); set(.mix, 0.65); set(.freeze, 0)
        case 2: // Rolo Desgastado · Lo-Fi
            set(.speed, 0.96); set(.feedback, 0.64); set(.wowDepth, 0.52); set(.wear, 0.72)
            set(.crosstalk, 0.36); set(.mix, 0.60); set(.freeze, 0)
        case 3: // Fita Reversa · Espelho
            set(.speed, -1.0); set(.feedback, 0.55); set(.wowDepth, 0.22); set(.wear, 0.28)
            set(.crosstalk, 0.20); set(.mix, 0.68); set(.freeze, 0)
        case 4: // Drone Congelado · Freeze
            set(.speed, 0.5); set(.feedback, 0.85); set(.wowDepth, 0.28); set(.wear, 0.40)
            set(.crosstalk, 0.30); set(.mix, 0.75); set(.freeze, 1)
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

        pSpeed.value = 1.0
        pFeedback.value = 0.45
        pWow.value = 0.18
        pWear.value = 0.24
        pCrosstalk.value = 0.15
        pMix.value = 0.50
        pFreeze.value = 0.0

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pSpeed, pFeedback, pWow, pWear, pCrosstalk, pMix, pFreeze
        ])

        _parameterTree?.implementorValueObserver = { [weak self] _, _ in
            self?.pushAllParametersToKernel()
        }
    }

    private func pushAllParametersToKernel() {
        guard let k = kernel else { return }
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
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
        pushAllParametersToKernel()
    }

    public override func deallocateRenderResources() {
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
