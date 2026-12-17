import AudioToolbox
import AVFoundation
import Foundation

/// v29.0: Audio Unit v3 (AUv3) Instrument & Effect bridge directly backed by the lock-free C++20 SayrDSPKernel.
/// Exposes microtonal 24-TET/MPE synthesis, acoustic body IRs, vibrato, portamento, hybrid soundboard resonance,
/// and soft-knee compression to macOS DAWs (Logic Pro, Ableton Live, Reaper, MainStage).
public final class SayrAUv3AudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case timbreId = 0
        case rishaPosition = 1
        case roomAmbience = 2
        case irMix = 3
        case sympathetic = 4
        case vibratoRateHz = 5
        case vibratoDepthCents = 6
        case portamentoMs = 7
        case compThresholdDb = 8
        case compRatio = 9
        case hybridPickAttack = 10
        case hybridBodyResonance = 11
    }

    private var kernel: OpaquePointer?
    private var outputBus: AUAudioUnitBus!
    private var outputBusArray: AUAudioUnitBusArray!
    private var _parameterTree: AUParameterTree!
    private var cachedA4Hz: Double = 440.0
    private var cachedMpeRangeSemitones: Double = 48.0

    public override init(
        componentDescription: AudioComponentDescription,
        options: AudioComponentInstantiationOptions = []
    ) throws {
        try super.init(componentDescription: componentDescription, options: options)

        let format = AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2)!
        outputBus = try AUAudioUnitBus(format: format)
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])

        let pTimbre = AUParameterTree.createParameter(withIdentifier: "timbre", name: "Acoustic Timbre", address: ParameterAddress.timbreId.rawValue, min: 0, max: 13, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pRisha = AUParameterTree.createParameter(withIdentifier: "risha", name: "Risha Position", address: ParameterAddress.rishaPosition.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pRoom = AUParameterTree.createParameter(withIdentifier: "room", name: "Room Ambience", address: ParameterAddress.roomAmbience.rawValue, min: 0, max: 0.85, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pIR = AUParameterTree.createParameter(withIdentifier: "irMix", name: "Acoustic Body IR Mix", address: ParameterAddress.irMix.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pSymp = AUParameterTree.createParameter(withIdentifier: "sympathetic", name: "Sympathetic Resonance", address: ParameterAddress.sympathetic.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pVibRate = AUParameterTree.createParameter(withIdentifier: "vibRate", name: "Vibrato Rate", address: ParameterAddress.vibratoRateHz.rawValue, min: 0.5, max: 12, unit: .hertz, unitName: "Hz", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pVibDepth = AUParameterTree.createParameter(withIdentifier: "vibDepth", name: "Vibrato Depth", address: ParameterAddress.vibratoDepthCents.rawValue, min: 0, max: 65, unit: .cents, unitName: "¢", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPort = AUParameterTree.createParameter(withIdentifier: "portamento", name: "Portamento Glide", address: ParameterAddress.portamentoMs.rawValue, min: 0, max: 260, unit: .milliseconds, unitName: "ms", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pCompThr = AUParameterTree.createParameter(withIdentifier: "compThr", name: "Compressor Threshold", address: ParameterAddress.compThresholdDb.rawValue, min: -24, max: -1, unit: .decibels, unitName: "dB", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pCompRat = AUParameterTree.createParameter(withIdentifier: "compRatio", name: "Compressor Ratio", address: ParameterAddress.compRatio.rawValue, min: 1, max: 12, unit: .ratio, unitName: ":1", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPick = AUParameterTree.createParameter(withIdentifier: "hybridPick", name: "Hybrid Pick Attack", address: ParameterAddress.hybridPickAttack.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pPlate = AUParameterTree.createParameter(withIdentifier: "hybridBody", name: "Soundboard Modal Resonance", address: ParameterAddress.hybridBodyResonance.rawValue, min: 0, max: 1, unit: .generic, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)

        pRisha.value = 0.42
        pRoom.value = 0.24
        pIR.value = 0.58
        pSymp.value = 0.32
        pVibRate.value = 5.2
        pVibDepth.value = 0.0
        pPort.value = 0.0
        pCompThr.value = -8.0
        pCompRat.value = 2.4
        pPick.value = 0.32
        pPlate.value = 0.38

        _parameterTree = AUParameterTree.createTree(withChildren: [
            pTimbre, pRisha, pRoom, pIR, pSymp, pVibRate, pVibDepth, pPort, pCompThr, pCompRat, pPick, pPlate
        ])

        _parameterTree.implementorValueObserver = { [weak self] param, value in
            guard let self, let k = self.kernel else { return }
            switch ParameterAddress(rawValue: param.address) {
            case .timbreId, .rishaPosition, .roomAmbience, .irMix:
                sayr_dsp_set_acoustic_model(
                    k,
                    Int32(pTimbre.value),
                    Double(pRisha.value),
                    Double(pRoom.value),
                    Double(pIR.value)
                )
            case .sympathetic:
                sayr_dsp_set_sympathetic(k, Double(value))
            case .vibratoRateHz, .vibratoDepthCents:
                sayr_dsp_set_vibrato(k, Double(pVibRate.value), Double(pVibDepth.value))
            case .portamentoMs:
                sayr_dsp_set_portamento(k, Double(value))
            case .compThresholdDb, .compRatio:
                sayr_dsp_set_compressor(k, Double(pCompThr.value), Double(pCompRat.value), 0.0)
            case .hybridPickAttack, .hybridBodyResonance:
                sayr_dsp_set_hybrid_body(k, Double(pPick.value), Double(pPlate.value))
            case .none:
                break
            }
        }
    }

    public override var outputBusses: AUAudioUnitBusArray { outputBusArray }
    public override var parameterTree: AUParameterTree? {
        get { _parameterTree }
        set { _parameterTree = newValue }
    }

    public override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        let sr = outputBus.format.sampleRate
        if let existing = kernel {
            sayr_dsp_destroy(existing)
        }
        kernel = sayr_dsp_create(sr > 8000 ? sr : 48000.0)
    }

    public override func deallocateRenderResources() {
        if let existing = kernel {
            sayr_dsp_destroy(existing)
            kernel = nil
        }
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] _, _, frameCount, _, outputData, realtimeEventListHead, _ in
            guard let self, let k = self.kernel else { return noErr }

            // Handle incoming MIDI / MPE events from DAW host
            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                if ev.pointee.head.eventType == .MIDI {
                    let midi = ev.pointee.MIDI
                    let status = midi.data.0 & 0xF0
                    let d1 = midi.data.1
                    let d2 = midi.data.2
                    if status == 0x90 && d2 > 0 {
                        let hz = self.cachedA4Hz * pow(2.0, (Double(d1) - 69.0) / 12.0)
                        sayr_dsp_enqueue_pluck(k, hz, Double(d2) / 127.0)
                    } else if status == 0xE0 {
                        let val14 = (Int(d2) << 7) | Int(d1)
                        let norm = (Double(val14) - 8192.0) / 8192.0
                        sayr_dsp_set_pitch_bend(k, norm * self.cachedMpeRangeSemitones * 100.0)
                    }
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }

            let abl = UnsafeMutableAudioBufferListPointer(outputData)
            let nFrames = Int32(frameCount)
            if abl.count >= 2,
               let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
               let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) {
                sayr_dsp_render(k, outL, outR, nFrames)
            } else if abl.count == 1,
                      let outL = abl[0].mData?.assumingMemoryBound(to: Float.self) {
                sayr_dsp_render(k, outL, nil, nFrames)
            }
            return noErr
        }
    }
}
