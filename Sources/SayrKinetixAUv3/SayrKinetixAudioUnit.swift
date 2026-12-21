import AudioToolbox
import AVFoundation
import Foundation

/// Etapa 4 (ADR-002 Pilar 2): Sayr Kinetix AUv3 MIDI FX (`aumi` / `sknx` / `Sayr`).
/// Gerador físico determinístico (Euler Semi-Implícito 120 Hz, 3 cenas: Pêndulo, Órbita, Colisor)
/// que emite eventos MIDI MPE microtonais 24-TET (Pitch Bend 14-bit + CC74 Slide + Note-On/Off)
/// para qualquer sintetizador ou sampler na DAW.
public final class SayrKinetixAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case scene = 0
        case gravity = 1
        case energy = 2
        case rootPitchClass = 3
        case maqamIndex = 4
        case running = 5
    }

    public static let sceneLabels = ["Pêndulo", "Órbita", "Colisor"]
    public static let maqamLabels = [
        "Livre (12-TET)", "Rast", "Bayati", "Hijaz", "Saba", "Nahawand", "Kurd"
    ]
    public static let rootLabels = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    private var kernel: OpaquePointer?
    private var outputBus: AUAudioUnitBus?
    private var outputBusArray: AUAudioUnitBusArray?
    private var _parameterTree: AUParameterTree?
    private var _currentPreset: AUAudioUnitPreset?

    private var cachedRunning: Bool = true
    private var cachedSampleRate: Double = 48000.0
    private var lastNoteByChannel: [UInt8] = Array(repeating: 255, count: 16)

    private static let _factoryPresets: [AUAudioUnitPreset] = [
        (0, "Pêndulo Rast (C) · Meditativo"),
        (1, "Órbita Bayati (D) · Flutuante"),
        (2, "Colisor Hijaz (D) · Percussivo"),
        (3, "Órbita Saba (D) · Microtonal Profundo")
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
        case 0:
            set(.scene, 0); set(.gravity, 0.85); set(.energy, 0.72)
            set(.rootPitchClass, 0); set(.maqamIndex, 1); set(.running, 1)
        case 1:
            set(.scene, 1); set(.gravity, 0.65); set(.energy, 0.80)
            set(.rootPitchClass, 2); set(.maqamIndex, 2); set(.running, 1)
        case 2:
            set(.scene, 2); set(.gravity, 1.35); set(.energy, 0.92)
            set(.rootPitchClass, 2); set(.maqamIndex, 3); set(.running, 1)
        case 3:
            set(.scene, 1); set(.gravity, 0.55); set(.energy, 0.68)
            set(.rootPitchClass, 2); set(.maqamIndex, 4); set(.running, 1)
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
            state["sayrKinetixParameters"] = paramsDict
            return state
        }
        set {
            super.fullState = newValue
            if let paramsDict = newValue?["sayrKinetixParameters"] as? [String: Double],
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
            throw NSError(domain: "labs.sayraudio.kinetix.auv3", code: -10868, userInfo: [NSLocalizedDescriptionKey: "Falha ao criar AVAudioFormat estéreo 48 kHz"])
        }
        let outBus = try AUAudioUnitBus(format: format)
        outputBus = outBus
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pScene = AUParameterTree.createParameter(withIdentifier: "scene", name: "Physics Scene", address: ParameterAddress.scene.rawValue, min: 0, max: Float(Self.sceneLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.sceneLabels, dependentParameters: nil)
        let pGravity = AUParameterTree.createParameter(withIdentifier: "gravity", name: "Gravity", address: ParameterAddress.gravity.rawValue, min: 0.1, max: 3.0, unit: .generic, unitName: "g", flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pEnergy = AUParameterTree.createParameter(withIdentifier: "energy", name: "Kinetic Energy", address: ParameterAddress.energy.rawValue, min: 0.1, max: 1.0, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable, .flag_CanRamp], valueStrings: nil, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "rootPitchClass", name: "Tonic Root", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.rootLabels, dependentParameters: nil)
        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqamIndex", name: "24-TET Maqam", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: Float(Self.maqamLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: Self.maqamLabels, dependentParameters: nil)
        let pRunning = AUParameterTree.createParameter(withIdentifier: "running", name: "Simulation Active", address: ParameterAddress.running.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)

        pScene.value = 0
        pGravity.value = 1.0
        pEnergy.value = 0.78
        pRoot.value = 0
        pMaqam.value = 1
        pRunning.value = 1

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pScene, pGravity, pEnergy, pRoot, pMaqam, pRunning
        ])

        _parameterTree?.implementorValueObserver = { [weak self] _, _ in
            self?.pushAllParametersToKernel()
        }
    }

    public func resetSimulation() {
        if let k = kernel {
            sayr_dream_kinetix_reset(k)
        }
    }

    private func pushAllParametersToKernel() {
        func val(_ addr: ParameterAddress, fallback: Float = 0) -> Float {
            _parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        cachedRunning = val(.running, fallback: 1.0) >= 0.5
        guard let k = kernel else { return }
        sayr_dream_kinetix_set_params(
            k,
            Int32(round(val(.scene))),
            val(.gravity, fallback: 1.0),
            val(.energy, fallback: 0.78),
            Int32(round(val(.rootPitchClass))),
            Int32(round(val(.maqamIndex, fallback: 1)))
        )
    }

    public override var outputBusses: AUAudioUnitBusArray {
        outputBusArray ?? AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [])
    }
    public override var parameterTree: AUParameterTree? {
        get { _parameterTree }
        set { _parameterTree = newValue }
    }
    public override var midiOutputNames: [String] { ["Sayr Kinetix 24-TET MPE Out"] }

    public override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        let sr = outputBus?.format.sampleRate ?? 48000.0
        cachedSampleRate = sr > 8000 ? sr : 48000.0
        if let existing = kernel {
            sayr_dream_destroy(existing)
        }
        kernel = sayr_dream_create(cachedSampleRate)
        lastNoteByChannel = Array(repeating: 255, count: 16)
        pushAllParametersToKernel()
    }

    public override func deallocateRenderResources() {
        if let existing = kernel {
            sayr_dream_destroy(existing)
            kernel = nil
        }
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] _, timestamp, frameCount, _, _, realtimeEventListHead, _ in
            guard let self, let k = self.kernel, let midiOut = self.midiOutputEventBlock else { return noErr }

            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                let evType = ev.pointee.head.eventType
                if evType == .parameter || evType == .parameterRamp {
                    let pEv = ev.pointee.parameter
                    self._parameterTree?.parameter(withAddress: pEv.parameterAddress)?.setValue(pEv.value, originator: nil)
                } else if evType == .MIDI {
                    let midi = ev.pointee.MIDI
                    var raw: [UInt8] = [midi.data.0, midi.data.1, midi.data.2]
                    _ = midiOut(midi.eventSampleTime, 0, Int(midi.length), &raw)
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }

            guard self.cachedRunning else { return noErr }

            let deltaSec = Double(frameCount) / self.cachedSampleRate
            var kEv = SayrDreamKinetixEvent(midiNote: 60, velocity: 0, pitchBend14: 8192, slideCC74: 64, mpeChannel: 1)
            let fired = sayr_dream_kinetix_step(k, deltaSec, &kEv)
            if fired != 0 {
                let ch = kEv.mpeChannel & 0x0F
                let sampleTime = Int64(timestamp.pointee.mSampleTime)

                // Release previous note on this MPE member channel
                let prevNote = self.lastNoteByChannel[Int(ch)]
                if prevNote <= 127 {
                    var noteOff: [UInt8] = [0x80 | ch, prevNote, 0]
                    _ = midiOut(sampleTime, 0, 3, &noteOff)
                }

                // 14-bit Pitch Bend (24-TET microtonal quantization)
                let lsb = UInt8(kEv.pitchBend14 & 0x7F)
                let msb = UInt8((kEv.pitchBend14 >> 7) & 0x7F)
                var pbMsg: [UInt8] = [0xE0 | ch, lsb, msb]
                _ = midiOut(sampleTime, 0, 3, &pbMsg)

                // MPE CC74 Timbre / Slide
                var cc74: [UInt8] = [0xB0 | ch, 74, kEv.slideCC74 & 0x7F]
                _ = midiOut(sampleTime, 0, 3, &cc74)

                // Note On
                let note = min(UInt8(127), kEv.midiNote)
                let vel = max(UInt8(1), min(UInt8(127), kEv.velocity))
                var noteOn: [UInt8] = [0x90 | ch, note, vel]
                _ = midiOut(sampleTime, 0, 3, &noteOn)
                self.lastNoteByChannel[Int(ch)] = note
            }

            return noErr
        }
    }
}
