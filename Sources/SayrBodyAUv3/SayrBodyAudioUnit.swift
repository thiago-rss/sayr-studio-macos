import AudioToolbox
import AVFoundation
import Foundation

/// Etapa 3 (ADR-002 Pilar 2): Sayr Body AUv3 Audio Effect (`aufx` / `sbdy` / `Sayr`).
/// Escultor acústico modal de 16 modos (Oud Cedro, Domo de Pedra, Tanque de Mola, Caverna Etérea)
/// + FDN Householder de 8 canais + Congelamento Espectral no kernel C++20 `SayrDreamDSPKernel`.
public final class SayrBodyAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case geometry = 0
        case sizeScale = 1
        case damping = 2
        case fdnFeedback = 3
        case wetMix = 4
        case exciteGain = 5
        case freeze = 6
    }

    public static let geometryLabels = [
        "Oud (Cedro)", "Domo de Pedra", "Tanque de Mola", "Caverna Etérea"
    ]

    private var kernel: OpaquePointer?
    private var inputBus: AUAudioUnitBus?
    private var outputBus: AUAudioUnitBus?
    private var inputBusArray: AUAudioUnitBusArray?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    private var inputPCMBuffer: AVAudioPCMBuffer?
    private var _currentPreset: AUAudioUnitPreset?

    private static let _factoryPresets: [AUAudioUnitPreset] = [
        (0, "Caixa de Oud · Cedro Íntimo"),
        (1, "Domo de Pedra · Ressonância Sagrada"),
        (2, "Tanque de Mola · Metálico Vintage"),
        (3, "Caverna Etérea · Drone Congelado")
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
        case 0: // Oud Cedro
            set(.geometry, 0); set(.sizeScale, 1.0); set(.damping, 0.42)
            set(.fdnFeedback, 0.35); set(.wetMix, 0.48); set(.exciteGain, 0.85); set(.freeze, 0)
        case 1: // Domo de Pedra
            set(.geometry, 1); set(.sizeScale, 1.25); set(.damping, 0.32)
            set(.fdnFeedback, 0.68); set(.wetMix, 0.58); set(.exciteGain, 0.90); set(.freeze, 0)
        case 2: // Tanque de Mola
            set(.geometry, 2); set(.sizeScale, 0.92); set(.damping, 0.28)
            set(.fdnFeedback, 0.54); set(.wetMix, 0.46); set(.exciteGain, 1.0); set(.freeze, 0)
        case 3: // Caverna Etérea · Freeze
            set(.geometry, 3); set(.sizeScale, 1.65); set(.damping, 0.20)
            set(.fdnFeedback, 0.84); set(.wetMix, 0.72); set(.exciteGain, 0.85); set(.freeze, 1)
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
            state["sayrBodyParameters"] = paramsDict
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrBodyParameters"] as? [String: Double],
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
            throw NSError(domain: "labs.sayraudio.body.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let inBus = try AUAudioUnitBus(format: format)
        let outBus = try AUAudioUnitBus(format: format)
        inputBus = inBus
        outputBus = outBus
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inBus])
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pGeom = AUParameterTree.createParameter(withIdentifier: "geometry", name: "Cavity Geometry", address: ParameterAddress.geometry.rawValue, min: 0, max: Float(Self.geometryLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.geometryLabels, dependentParameters: nil)
        let pSize = AUParameterTree.createParameter(withIdentifier: "sizeScale", name: "Cavity Size", address: ParameterAddress.sizeScale.rawValue, min: 0.4, max: 2.5, unit: .generic, unitName: "x", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pDamp = AUParameterTree.createParameter(withIdentifier: "damping", name: "Wood / Air Damping", address: ParameterAddress.damping.rawValue, min: 0.05, max: 0.95, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFdn = AUParameterTree.createParameter(withIdentifier: "fdnFeedback", name: "8ch FDN Decay", address: ParameterAddress.fdnFeedback.rawValue, min: 0.0, max: 0.92, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pWet = AUParameterTree.createParameter(withIdentifier: "wetMix", name: "Dry / Wet Mix", address: ParameterAddress.wetMix.rawValue, min: 0.0, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pExcite = AUParameterTree.createParameter(withIdentifier: "exciteGain", name: "Modal Excite", address: ParameterAddress.exciteGain.rawValue, min: 0.1, max: 2.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pFreeze = AUParameterTree.createParameter(withIdentifier: "freeze", name: "Spectral Freeze", address: ParameterAddress.freeze.rawValue, min: 0.0, max: 1.0, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)

        pGeom.value = 0
        pSize.value = 1.0
        pDamp.value = 0.40
        pFdn.value = 0.50
        pWet.value = 0.52
        pExcite.value = 0.90
        pFreeze.value = 0.0

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pGeom, pSize, pDamp, pFdn, pWet, pExcite, pFreeze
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
        sayr_dream_body_set_params(
            k,
            Int32(round(val(.geometry))),
            val(.sizeScale, fallback: 1.0),
            val(.damping, fallback: 0.40),
            val(.fdnFeedback, fallback: 0.50),
            val(.wetMix, fallback: 0.52),
            val(.exciteGain, fallback: 0.90),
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
                    sayr_dream_body_process(k, inL, inR, outL, outR, nFrames)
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
