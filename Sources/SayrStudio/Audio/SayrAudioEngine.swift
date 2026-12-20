import Accelerate
import AVFoundation
import CoreAudio
import Foundation
import os

// PitchSample is declared in Models/ProStudioModules.swift so standalone Model tests can access it.

public struct RecordedTake: Sendable {
    public let sampleRate: Int
    public let durationSec: Double
    public let wavData: Data
    public let markers: [Double]
}

public struct OfflinePitchAnalysis: Sendable {
    public let fileName: String
    public let durationSec: Double
    public let samples: [PitchSample]
    public let waveformEnvelope: [Float]
    public let estimatedA4Hz: Double
    public let detectedModulations: [MaqamTimelineSegment]
    public let transcribedNotes: [TranscribedMicrotonalNote]

    public init(
        fileName: String,
        durationSec: Double,
        samples: [PitchSample],
        waveformEnvelope: [Float] = [],
        estimatedA4Hz: Double = 440.0,
        detectedModulations: [MaqamTimelineSegment] = [],
        transcribedNotes: [TranscribedMicrotonalNote] = []
    ) {
        self.fileName = fileName
        self.durationSec = durationSec
        self.samples = samples
        self.waveformEnvelope = waveformEnvelope
        self.estimatedA4Hz = estimatedA4Hz
        self.detectedModulations = detectedModulations
        self.transcribedNotes = transcribedNotes
    }
}

/// Full studio snapshot for Frente 1 offline 24-bit Stereo Master Mix + Stems renderer
public struct SayrStudioRenderConfig: Sendable {
    public let timbre: AcousticTimbre
    public let rishaPosition: Double
    public let roomAmbience: Double
    public let irMix: Double
    public let sympatheticResonance: Double
    public let stereoMicPosition: Double
    public let stereoWidth: Double
    public let eqLowDb: Double
    public let eqMidDb: Double
    public let eqHighDb: Double
    public let droneEnabled: Bool
    public let droneRootHz: Double
    public let droneVolume: Double
    public let droneTimbre: DroneTimbre
    public let instrumentGain: Double
    public let droneBusGain: Double
    public let percussionGain: Double
    public let dumGain: Double
    public let takGain: Double
    public let kaGain: Double
    public let riqqGain: Double
    public let fxRack: SayrFXRackSettings
    public let rootQ: Int
    public let a4Hz: Double
    public let temperament: TemperamentProfile
    public let bpm: Int
    public let polyrhythmLayer: Int
    public let swingAmount: Double
    public let irPresetId: Int

    public init(
        timbre: AcousticTimbre = .oud,
        rishaPosition: Double = 0.42,
        roomAmbience: Double = 0.24,
        irMix: Double = 0.58,
        sympatheticResonance: Double = 0.32,
        stereoMicPosition: Double = 0.35,
        stereoWidth: Double = 1.0,
        eqLowDb: Double = 0.0,
        eqMidDb: Double = 0.0,
        eqHighDb: Double = 0.0,
        droneEnabled: Bool = false,
        droneRootHz: Double = 130.81,
        droneVolume: Double = 0.45,
        droneTimbre: DroneTimbre = .bourdon,
        instrumentGain: Double = 1.0,
        droneBusGain: Double = 1.0,
        percussionGain: Double = 1.0,
        dumGain: Double = 1.0,
        takGain: Double = 1.0,
        kaGain: Double = 0.90,
        riqqGain: Double = 0.85,
        fxRack: SayrFXRackSettings = SayrFXRackSettings(),
        rootQ: Int = 0,
        a4Hz: Double = 440.0,
        temperament: TemperamentProfile = .tet24,
        bpm: Int = 96,
        polyrhythmLayer: Int = 0,
        swingAmount: Double = 0.0,
        irPresetId: Int = 0
    ) {
        self.timbre = timbre
        self.rishaPosition = rishaPosition
        self.roomAmbience = roomAmbience
        self.irMix = irMix
        self.sympatheticResonance = sympatheticResonance
        self.stereoMicPosition = stereoMicPosition
        self.stereoWidth = stereoWidth
        self.eqLowDb = eqLowDb
        self.eqMidDb = eqMidDb
        self.eqHighDb = eqHighDb
        self.droneEnabled = droneEnabled
        self.droneRootHz = droneRootHz
        self.droneVolume = droneVolume
        self.droneTimbre = droneTimbre
        self.instrumentGain = instrumentGain
        self.droneBusGain = droneBusGain
        self.percussionGain = percussionGain
        self.dumGain = dumGain
        self.takGain = takGain
        self.kaGain = kaGain
        self.riqqGain = riqqGain
        self.fxRack = fxRack
        self.rootQ = rootQ
        self.a4Hz = a4Hz
        self.temperament = temperament
        self.bpm = bpm
        self.polyrhythmLayer = polyrhythmLayer
        self.swingAmount = swingAmount
        self.irPresetId = irPresetId
    }
}

private struct MicAudioRecorderState {
    var isRecording: Bool = false
    var sampleRate: Double = 48000.0
    var samples: [Float] = []
}

private final class TakePlayerDelegate: NSObject, AVAudioPlayerDelegate {
    var onFinish: (@Sendable () -> Void)?
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onFinish?()
    }
}

private struct RecorderState {
    var sampleRate: Double = 48000.0
    var isRecording: Bool = false
    var recordedSamples: [Int16] = []
    var recordingMarkers: [Double] = []
}

/// Pre-allocated ring buffer for real-time CoreAudio microphone capture (zero heap allocation in RT callback).
private struct MicCaptureRingState {
    static let windowSize: Int = 1536 // 32 ms @ 48 kHz (covers down to ~62.5 Hz, below C2 on Oud/Guitar)
    static let hopSize: Int = 512     // 10.6 ms hop -> ~94 Hz pitch tracking rate
    var ring: [Float] = [Float](repeating: 0.0, count: 2048)
    var scratch: [Float] = [Float](repeating: 0.0, count: 1536)
    var writePos: Int = 0
    var totalWritten: Int = 0
    var framesSinceLastHop: Int = 0
    var analysisInFlight: Bool = false
    var sampleRate: Double = 48000.0
    var hwInputLatencyMs: Double = 5.3
    // v35–v36: Pre-processing (HPF + Noise Gate + Channel Mode) & 3-frame median filter
    var preprocess: MicInputPreprocessConfig = MicInputPreprocessConfig()
    var hpf: BiquadHighpass = BiquadHighpass()
    var medianWindow: [Double] = []
    var selectedInputDeviceID: AudioDeviceID? = nil

    mutating func reset(sampleRate sr: Double, hwLatencyMs: Double) {
        for i in 0..<ring.count { ring[i] = 0.0 }
        writePos = 0
        totalWritten = 0
        framesSinceLastHop = 0
        analysisInFlight = false
        sampleRate = sr
        hwInputLatencyMs = hwLatencyMs
        hpf.configure(cutoffHz: preprocess.hpfCutoffHz, sampleRate: sr)
        hpf.reset()
        medianWindow.removeAll(keepingCapacity: true)
    }
}

/// Real-Time CoreAudio Engine powered by SayrDSP Core (C++20 Lock-Free SPSC + Accelerate vDSP Convolution)
public final class SayrAudioEngine {
    private let engine = AVAudioEngine()
    private var micEngine: AVAudioEngine?
    private var micSinkNode: AVAudioSinkNode?
    private var sourceNode: AVAudioSourceNode?
    private var dspKernel: OpaquePointer?
    private var micRing: OpaquePointer?
    private let recorderLock = OSAllocatedUnfairLock(initialState: RecorderState())
    private let micRingLock = OSAllocatedUnfairLock(initialState: MicCaptureRingState())
    private let micAudioRecorderLock = OSAllocatedUnfairLock(initialState: MicAudioRecorderState())
    private let micAnalysisQueue = DispatchQueue(label: "labs.sayraudio.melograph.yin", qos: .userInteractive)
    private let micLock = NSLock()
    private var micConfigObserver: NSObjectProtocol?
    private var takeAudioPlayer: AVAudioPlayer?
    private var takePlayerDelegate: TakePlayerDelegate?
    private var isStarted = false
    private var micTapInstalled = false
    private var micUsingSinkNode = false

    public var onMicPitch: ((PitchSample) -> Void)?
    public var onMicOnset: ((Double, Float) -> Void)?
    public var onMicError: ((String) -> Void)?
    public var onMicStateChanged: ((Bool) -> Void)?
    public var onMicLatencyUpdated: ((Double) -> Void)?
    public var onMicLevelUpdated: ((Float, Float, Bool) -> Void)?
    public var onMicSpectrumUpdated: (([Float]) -> Void)?

    private static func channelModeCode(_ mode: MicInputChannelMode) -> Int32 {
        switch mode {
        case .monoCh1: return 0
        case .monoCh2: return 1
        case .stereoSum: return 2
        }
    }

    public func updateMicPreprocess(_ config: MicInputPreprocessConfig) {
        let sr: Double = micRingLock.withLock { st in
            let cutoffChanged = abs(st.preprocess.hpfCutoffHz - config.hpfCutoffHz) > 0.5
            st.preprocess = config
            if cutoffChanged {
                st.hpf.configure(cutoffHz: config.hpfCutoffHz, sampleRate: st.sampleRate)
            }
            return st.sampleRate
        }
        if let ring = micRing {
            sayr_mic_ring_configure(
                ring,
                sr,
                config.hpfCutoffHz,
                config.hpfEnabled ? 1 : 0,
                Self.channelModeCode(config.channelMode)
            )
        }
    }

    public func setSelectedInputDevice(_ deviceID: AudioDeviceID?) {
        micRingLock.withLock { st in
            st.selectedInputDeviceID = deviceID
        }
    }

    public init() {
        micRing = sayr_mic_ring_create()
        setupAudioGraph()
    }

    deinit {
        stopMicrophoneInternal()
        if let ring = micRing {
            sayr_mic_ring_destroy(ring)
        }
        if let k = dspKernel {
            sayr_dsp_destroy(k)
        }
    }

    private func setupAudioGraph() {
        let outputFormat = engine.outputNode.outputFormat(forBus: 0)
        let sr = outputFormat.sampleRate > 8000 ? outputFormat.sampleRate : 48000.0

        let kernel = sayr_dsp_create(sr)
        self.dspKernel = kernel
        recorderLock.withLock { $0.sampleRate = sr }

        guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) else {
            return
        }

        let recLock = recorderLock
        let node = AVAudioSourceNode(format: renderFormat) { _, _, frameCount, audioBufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let leftPtr = ablPointer[0].mData?.assumingMemoryBound(to: Float.self)
            let rightPtr = ablPointer.count > 1 ? ablPointer[1].mData?.assumingMemoryBound(to: Float.self) : leftPtr

            if let k = kernel {
                sayr_dsp_render(k, leftPtr, rightPtr, Int32(frameCount))
            }

            recLock.withLock { rec in
                guard rec.isRecording, let l = leftPtr else { return }
                let maxRecSamples = Int(rec.sampleRate * 600.0)
                guard rec.recordedSamples.count < maxRecSamples else { return }
                let r = rightPtr ?? l
                let n = min(Int(frameCount), maxRecSamples - rec.recordedSamples.count)
                for i in 0..<n {
                    let mono = max(-1.0, min(1.0, Double(l[i] + r[i]) * 0.5))
                    rec.recordedSamples.append(Int16(mono * 32767.0))
                }
            }
            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: renderFormat)
    }

    public func ensureStarted() {
        guard !isStarted else { return }
        do {
            try engine.start()
            isStarted = true
        } catch {
            // Audio device unavailable or suspended
        }
    }

    private static func dspTimbreID(for timbre: AcousticTimbre) -> Int32 {
        switch timbre {
        case .oud: return Int32(SAYR_TIMBRE_OUD.rawValue)
        case .guitar: return Int32(SAYR_TIMBRE_GUITAR.rawValue)
        case .qanun: return Int32(SAYR_TIMBRE_QANUN.rawValue)
        case .ney: return Int32(SAYR_TIMBRE_NEY.rawValue)
        case .bowed: return Int32(SAYR_TIMBRE_BOWED.rawValue)
        case .baglama: return Int32(SAYR_TIMBRE_BAGLAMA.rawValue)
        case .santur: return Int32(SAYR_TIMBRE_SANTUR.rawValue)
        case .kamancheh: return Int32(SAYR_TIMBRE_KAMANCHEH.rawValue)
        case .tar: return Int32(SAYR_TIMBRE_TAR.rawValue)
        case .setar: return Int32(SAYR_TIMBRE_SETAR.rawValue)
        case .sarod: return Int32(SAYR_TIMBRE_SAROD.rawValue)
        case .tanbur: return Int32(SAYR_TIMBRE_TANBUR.rawValue)
        case .duduk: return Int32(SAYR_TIMBRE_DUDUK.rawValue)
        case .persianNey: return Int32(SAYR_TIMBRE_PERSIAN_NEY.rawValue)
        case .concertPiano: return Int32(SAYR_TIMBRE_CONCERT_PIANO.rawValue)
        case .harpsichord: return Int32(SAYR_TIMBRE_HARPSICHORD.rawValue)
        case .pipeOrgan: return Int32(SAYR_TIMBRE_PIPE_ORGAN.rawValue)
        case .clavichord: return Int32(SAYR_TIMBRE_CLAVICHORD.rawValue)
        case .celesta: return Int32(SAYR_TIMBRE_CELESTA.rawValue)
        case .harmonium: return Int32(SAYR_TIMBRE_HARMONIUM.rawValue)
        case .acousticBass: return Int32(SAYR_TIMBRE_ACOUSTIC_BASS.rawValue)
        case .modalVoice: return Int32(SAYR_TIMBRE_MODAL_VOICE.rawValue)
        case .electricBass: return Int32(SAYR_TIMBRE_ELECTRIC_BASS.rawValue)
        case .fretlessBass: return Int32(SAYR_TIMBRE_FRETLESS_BASS.rawValue)
        case .uprightArco: return Int32(SAYR_TIMBRE_UPRIGHT_ARCO.rawValue)
        }
    }

    public func updateAcousticModel(timbre: AcousticTimbre, rishaPosition: Double, roomAmbience: Double, irMix: Double = 0.55) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_acoustic_model(k, Self.dspTimbreID(for: timbre), rishaPosition, roomAmbience, irMix)
    }

    public func updateSympatheticResonance(_ amount: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_sympathetic(k, max(0.0, min(1.0, amount)))
    }

    public func updateDroneTimbre(_ timbre: DroneTimbre) {
        guard let k = dspKernel else { return }
        let id: Int32
        switch timbre {
        case .bourdon: id = Int32(SAYR_DRONE_BOURDON.rawValue)
        case .tanpura: id = Int32(SAYR_DRONE_TANPURA.rawValue)
        case .pad: id = Int32(SAYR_DRONE_PAD.rawValue)
        }
        sayr_dsp_set_drone_timbre(k, id)
    }

    public func updateMixer(instrumentGain: Double, droneGain: Double, percussionGain: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_mixer(k, instrumentGain, droneGain, percussionGain)
    }

    public func updateDrumMix(dum: Double, tak: Double, ka: Double, riqq: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_drum_mix(k, dum, tak, ka, riqq)
    }

    public func updateMasterEQ(lowDb: Double, midDb: Double, highDb: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_master_eq(k, lowDb, midDb, highDb)
    }

    public func updateSympatheticScale(frequenciesHz: [Double]) {
        guard let k = dspKernel, !frequenciesHz.isEmpty else { return }
        frequenciesHz.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress {
                sayr_dsp_set_sympathetic_scale(k, base, Int32(frequenciesHz.count))
            }
        }
    }

    public func updateCompressor(thresholdDb: Double, ratio: Double, makeupDb: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_compressor(k, thresholdDb, ratio, makeupDb)
    }

    public func updateVibrato(rateHz: Double, depthCents: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_vibrato(k, rateHz, depthCents)
    }

    public func updatePortamento(glideMs: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_portamento(k, glideMs)
    }

    public func updateHybridBody(pickAttack: Double, bodyResonance: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_hybrid_body(k, max(0.0, min(1.0, pickAttack)), max(0.0, min(1.0, bodyResonance)))
    }

    /// Loads an external .wav/.aiff/.caf impulse response file into the C++20 vDSP convolver (up to 8192 taps)
    public func loadCustomImpulseResponse(from url: URL) -> Int? {
        guard let k = dspKernel else { return nil }
        do {
            let file = try AVAudioFile(forReading: url)
            let totalFrames = AVAudioFrameCount(min(file.length, 8192))
            guard totalFrames > 0,
                  let format = AVAudioFormat(standardFormatWithSampleRate: file.processingFormat.sampleRate, channels: 1),
                  let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalFrames) else {
                return nil
            }
            // Read mono or downmix
            let readBuf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: totalFrames)
            guard let rb = readBuf else { return nil }
            try file.read(into: rb, frameCount: totalFrames)
            let count = Int(rb.frameLength)
            guard count > 0, let ch0 = rb.floatChannelData?[0] else { return nil }
            var mono = [Float](repeating: 0, count: count)
            if rb.format.channelCount > 1, let ch1 = rb.floatChannelData?[1] {
                for i in 0..<count { mono[i] = 0.5 * (ch0[i] + ch1[i]) }
            } else {
                for i in 0..<count { mono[i] = ch0[i] }
            }
            _ = buffer // silence unused warning
            let loaded = mono.withUnsafeBufferPointer { ptr -> Int32 in
                guard let base = ptr.baseAddress else { return 0 }
                return sayr_dsp_load_custom_ir(k, base, Int32(count))
            }
            return loaded > 0 ? Int(loaded) : nil
        } catch {
            return nil
        }
    }

    public func loadIRPreset(_ presetId: Int) -> Int {
        guard let k = dspKernel else { return 192 }
        return Int(sayr_dsp_load_ir_preset(k, Int32(presetId)))
    }

    public func resetImpulseResponse() {
        guard let k = dspKernel else { return }
        sayr_dsp_reset_ir(k)
    }

    public func playPluck(frequencyHz: Double, velocity: Double = 0.85) {
        ensureStarted()
        guard let k = dspKernel, frequencyHz > 28.0 && frequencyHz < 3800.0 else { return }
        sayr_dsp_enqueue_pluck(k, frequencyHz, max(0.1, min(1.0, velocity)))
    }

    public func noteOff(frequencyHz: Double) {
        guard let k = dspKernel, frequencyHz > 20.0 else { return }
        sayr_dsp_enqueue_note_off(k, frequencyHz)
    }

    public func setFXRack(
        delayMix: Double,
        delayTimeMs: Double,
        delayFeedback: Double,
        chorusMix: Double,
        saturationDrive: Double,
        shimmerMix: Double
    ) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_fx_rack(
            k,
            max(0.0, min(1.0, delayMix)),
            max(35.0, min(900.0, delayTimeMs)),
            max(0.0, min(0.88, delayFeedback)),
            max(0.0, min(1.0, chorusMix)),
            max(0.0, min(1.0, saturationDrive)),
            max(0.0, min(1.0, shimmerMix))
        )
    }

    public func setPitchBend(cents: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_pitch_bend(k, max(-4800.0, min(4800.0, cents)))
    }

    public func setExpression(pressure: Double, slide: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_expression(k, max(0.0, min(1.0, pressure)), max(0.0, min(1.0, slide)))
    }

    public func setSustain(_ enabled: Bool) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_sustain(k, enabled ? 1 : 0)
    }

    public func updateArticulation(courseDetuneCents: Double, exciter: ExciterProfile, humanize: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_articulation(k, max(0.0, min(8.0, courseDetuneCents)), Int32(exciter.rawValue), max(0.0, min(1.0, humanize)))
    }

    public func updateStereoStage(micPosition: Double, stereoWidth: Double) {
        guard let k = dspKernel else { return }
        sayr_dsp_set_stereo_stage(k, max(0.0, min(1.0, micPosition)), max(0.0, min(1.8, stereoWidth)))
    }

    public func triggerDrum(_ kind: IqaBeatKind, velocity: Double = 0.92) {
        guard kind != .rest, let k = dspKernel else { return }
        ensureStarted()
        let code: Int32
        switch kind {
        case .dum: code = Int32(SAYR_DRUM_DUM.rawValue)
        case .tak: code = Int32(SAYR_DRUM_TAK.rawValue)
        case .ka: code = Int32(SAYR_DRUM_KA.rawValue)
        case .rest: code = Int32(SAYR_DRUM_REST.rawValue)
        }
        sayr_dsp_enqueue_drum(k, code, velocity)
    }

    public func triggerRiqq(velocity: Double = 0.72) {
        guard let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_RIQQ.rawValue), velocity)
    }

    public func triggerBendir(velocity: Double = 0.88) {
        guard let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_BENDIR.rawValue), velocity)
    }

    public func triggerDarbukaSlap(velocity: Double = 0.90) {
        guard let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_DARBUKA_SLAP.rawValue), velocity)
    }

    public func triggerDaf(velocity: Double = 0.85) {
        guard let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_DAF.rawValue), velocity)
    }

    public func triggerDrumLabKick(velocity: Double = 0.92) {
        guard let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_DRUMLAB_KICK.rawValue), velocity)
    }

    public func triggerDrumLabSnare(velocity: Double = 0.88) {
        guard let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_DRUMLAB_SNARE.rawValue), velocity)
    }

    public func triggerDrumLabHat(velocity: Double = 0.72) {
        guard let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_DRUMLAB_HAT.rawValue), velocity)
    }

    /// Dispara qualquer um dos 28 timbres percussivos C++20 por código `SayrDrumKind` (1...28).
    public func triggerDrumCode(_ code: Int32, velocity: Double = 0.88) {
        guard code > 0, let k = dspKernel else { return }
        ensureStarted()
        sayr_dsp_enqueue_drum(k, code, max(0.05, min(1.0, velocity)))
    }

    public func setDrone(enabled: Bool, rootQ: Int, a4Hz: Double, volume: Double) {
        if enabled { ensureStarted() }
        guard let k = dspKernel else { return }
        let droneQ = 96.0 + Double(rootQ)
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: droneQ, a4Hz: a4Hz)
        sayr_dsp_set_drone(k, enabled ? 1 : 0, hz, max(0.0, min(1.0, volume)))
    }

    public func panicStopAll() {
        guard let k = dspKernel else { return }
        sayr_dsp_panic(k)
    }

    public func dspTelemetry() -> SayrDSPTelemetry {
        guard let k = dspKernel else {
            return SayrDSPTelemetry(activeVoices: 0, peakLevel: 0, rmsLevel: 0, cpuLoadEstimate: 0, irLengthTaps: 192, isCustomIR: 0, gainReductionDb: 0, lufsMomentary: -70.0)
        }
        return sayr_dsp_get_telemetry(k)
    }

    public func copyWaveform(count: Int = 128) -> [Float] {
        guard let k = dspKernel, count > 0 else { return [Float](repeating: 0, count: max(1, count)) }
        var buf = [Float](repeating: 0, count: count)
        buf.withUnsafeMutableBufferPointer { ptr in
            if let base = ptr.baseAddress {
                _ = sayr_dsp_copy_waveform(k, base, Int32(count))
            }
        }
        return buf
    }

    public func copySpectrum(bins: Int = 32) -> [Float] {
        guard let k = dspKernel, bins > 0 else { return [Float](repeating: 0, count: max(1, bins)) }
        var buf = [Float](repeating: 0, count: bins)
        buf.withUnsafeMutableBufferPointer { ptr in
            if let base = ptr.baseAddress {
                _ = sayr_dsp_copy_spectrum(k, base, Int32(bins))
            }
        }
        return buf
    }

    // MARK: - Offline Audio File Pitch Analysis (Melograph: .wav / .mp3 / .m4a)

    public static func analyzeAudioFile(
        url: URL,
        a4Hz: Double,
        catalog: [MaqamDefinition] = MicrotonalTheory.maqamat,
        defaultRootQ: Int = 0
    ) -> OfflinePitchAnalysis? {
        do {
            let file = try AVAudioFile(forReading: url)
            let sr = file.processingFormat.sampleRate
            let maxFrames = min(Int(file.length), Int(sr * 180.0)) // up to 3 minutes
            guard maxFrames >= 2048,
                  let buf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(maxFrames)) else {
                return nil
            }
            try file.read(into: buf, frameCount: AVAudioFrameCount(maxFrames))
            let total = Int(buf.frameLength)
            guard total >= 2048, let ch0 = buf.floatChannelData?[0] else { return nil }

            var mono = [Float](repeating: 0, count: total)
            if buf.format.channelCount > 1, let ch1 = buf.floatChannelData?[1] {
                for i in 0..<total { mono[i] = 0.5 * (ch0[i] + ch1[i]) }
            } else {
                for i in 0..<total { mono[i] = ch0[i] }
            }

            let dur = Double(total) / max(1.0, sr)
            let envelope = ReferenceAcousticAnalyzer.computeWaveformEnvelope(mono: mono, bins: 240)
            let samples = extractYinTrack(mono: mono, sampleRate: sr, a4Hz: a4Hz)
            let estA4 = ReferenceAcousticAnalyzer.estimateReferenceA4(samples: samples, currentA4Hz: a4Hz)
            let mods = ReferenceAcousticAnalyzer.segmentMaqamTimeline(
                samples: samples,
                durationSec: dur,
                catalog: catalog,
                defaultRootQ: defaultRootQ
            )
            let notes = MicrotonalTranscriptionEngine.transcribe(samples: samples)
            return OfflinePitchAnalysis(
                fileName: url.lastPathComponent,
                durationSec: dur,
                samples: samples,
                waveformEnvelope: envelope,
                estimatedA4Hz: estA4,
                detectedModulations: mods,
                transcribedNotes: notes
            )
        } catch {
            return nil
        }
    }

    public static func analyzeRecordedTake(
        _ take: RecordedTake,
        a4Hz: Double,
        catalog: [MaqamDefinition] = MicrotonalTheory.maqamat,
        defaultRootQ: Int = 0
    ) -> OfflinePitchAnalysis? {
        guard take.wavData.count > 44 else { return nil }
        let pcmData = take.wavData.dropFirst(44)
        let count = pcmData.count / 2
        guard count >= 2048 else { return nil }
        var mono = [Float](repeating: 0, count: count)
        pcmData.withUnsafeBytes { raw in
            let ptr = raw.bindMemory(to: Int16.self)
            for i in 0..<min(count, ptr.count) {
                mono[i] = Float(ptr[i]) / 32768.0
            }
        }
        let envelope = ReferenceAcousticAnalyzer.computeWaveformEnvelope(mono: mono, bins: 240)
        let samples = extractYinTrack(mono: mono, sampleRate: Double(take.sampleRate), a4Hz: a4Hz)
        let estA4 = ReferenceAcousticAnalyzer.estimateReferenceA4(samples: samples, currentA4Hz: a4Hz)
        let mods = ReferenceAcousticAnalyzer.segmentMaqamTimeline(
            samples: samples,
            durationSec: take.durationSec,
            catalog: catalog,
            defaultRootQ: defaultRootQ
        )
        let notes = MicrotonalTranscriptionEngine.transcribe(samples: samples)
        return OfflinePitchAnalysis(
            fileName: "Take Gravado (\(String(format: "%.1fs", take.durationSec)))",
            durationSec: take.durationSec,
            samples: samples,
            waveformEnvelope: envelope,
            estimatedA4Hz: estA4,
            detectedModulations: mods,
            transcribedNotes: notes
        )
    }

    private static func extractYinTrack(mono: [Float], sampleRate sr: Double, a4Hz: Double) -> [PitchSample] {
        let winSize = 1536
        let hopSize = max(512, Int(sr * 0.032)) // ~31 Hz frame rate
        guard mono.count >= winSize, sr >= 8000.0 else { return [] }

        var results: [PitchSample] = []
        results.reserveCapacity(mono.count / hopSize)
        mono.withUnsafeBufferPointer { fullBuf in
            guard let base = fullBuf.baseAddress else { return }
            var offset = 0
            while offset + winSize <= mono.count {
                let slice = UnsafeBufferPointer(start: base.advanced(by: offset), count: winSize)
                if let p = detectYinPitch(samples: slice, sampleRate: sr, a4Hz: a4Hz, rmsThreshold: 0.015, cmndfThreshold: 0.16) {
                    results.append(PitchSample(
                        timestamp: Double(offset) / sr,
                        frequencyHz: p.frequencyHz,
                        quarterTone: p.quarterTone,
                        centsDeviation: p.centsDeviation,
                        noteLabel: p.noteLabel
                    ))
                }
                offset += hopSize
            }
        }
        return results
    }

    // MARK: - Real-Time PCM 16-bit WAV Session Recorder

    public func startRecording() {
        ensureStarted()
        recorderLock.withLock { rec in
            rec.recordedSamples.removeAll(keepingCapacity: true)
            rec.recordedSamples.reserveCapacity(Int(rec.sampleRate * 30.0))
            rec.recordingMarkers.removeAll()
            rec.isRecording = true
        }
    }

    public func addRecordingMarker() -> Double {
        return recorderLock.withLock { rec in
            guard rec.isRecording else { return 0.0 }
            let sec = Double(rec.recordedSamples.count) / max(1.0, rec.sampleRate)
            rec.recordingMarkers.append(sec)
            return sec
        }
    }

    public func stopRecording() -> RecordedTake? {
        let snapshot: (samples: [Int16], sr: Int, markers: [Double]) = recorderLock.withLock { rec in
            rec.isRecording = false
            let out = (rec.recordedSamples, Int(rec.sampleRate), rec.recordingMarkers)
            rec.recordedSamples.removeAll()
            return out
        }
        guard !snapshot.samples.isEmpty else { return nil }
        let wav = Self.encodeMono16BitWav(samples: snapshot.samples, sampleRate: snapshot.sr)
        let dur = Double(snapshot.samples.count) / Double(max(1, snapshot.sr))
        return RecordedTake(sampleRate: snapshot.sr, durationSec: dur, wavData: wav, markers: snapshot.markers)
    }

    private static func encodeMono16BitWav(samples: [Int16], sampleRate: Int) -> Data {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate: UInt32 = UInt32(sampleRate) * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign: UInt16 = numChannels * (bitsPerSample / 8)
        let dataSize: UInt32 = UInt32(samples.count * 2)
        let chunkSize: UInt32 = 36 + dataSize

        var data = Data(capacity: 44 + Int(dataSize))
        func appendLE<T: FixedWidthInteger>(_ value: T) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        appendLE(chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1))
        appendLE(numChannels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)
        samples.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress {
                data.append(UnsafeBufferPointer(start: UnsafeRawPointer(base).assumingMemoryBound(to: UInt8.self), count: Int(dataSize)))
            }
        }
        return data
    }

    // MARK: - High-Precision YIN Pitch Detector (Accelerate vDSP SIMD + Low-Latency AVAudioSinkNode)

    /// Pure, bounds-checked, NaN-safe & Accelerate-vDSP-accelerated YIN pitch estimator.
    /// Uses exact algebraic identity d(tau) = E_0 + E_tau - 2 * dot(x[0..<W], x[tau..<tau+W])
    /// with prefix-sum energies + SIMD vDSP_dotpr (~20x faster than scalar O(N^2) loops).
    public static func detectYinPitch(
        samples: UnsafeBufferPointer<Float>,
        sampleRate sr: Double,
        a4Hz: Double,
        rmsThreshold: Float = 0.012,
        cmndfThreshold: Float = 0.14
    ) -> PitchSample? {
        let count = samples.count
        guard count >= 1024, let base = samples.baseAddress,
              sr.isFinite, sr >= 8000.0, sr <= 384000.0,
              a4Hz.isFinite, a4Hz >= 200.0, a4Hz <= 880.0 else {
            return nil
        }

        var sumSq: Float = 0.0
        vDSP_svesq(base, 1, &sumSq, vDSP_Length(count))
        guard sumSq.isFinite else { return nil }
        let rms = sqrt(sumSq / Float(count))
        guard rms.isFinite, rms > rmsThreshold else { return nil }

        let half = min(count / 2, Int(sr / 62.0))
        let minTau = max(16, Int(sr / 1200.0))
        guard half >= 4, minTau >= 1, minTau + 2 < half else { return nil }

        var prefixSq = [Double](repeating: 0.0, count: count + 1)
        var acc: Double = 0.0
        for i in 0..<count {
            let v = base[i]
            if !v.isFinite { return nil }
            let d = Double(v)
            acc += d * d
            prefixSq[i + 1] = acc
        }
        let energy0 = prefixSq[half]

        var diff = [Float](repeating: 0.0, count: half)
        let wLen = vDSP_Length(half)
        for tau in 1..<half {
            var dot: Float = 0.0
            vDSP_dotpr(base, 1, base.advanced(by: tau), 1, &dot, wLen)
            let energyTau = prefixSq[tau + half] - prefixSq[tau]
            let dVal = energy0 + energyTau - 2.0 * Double(dot)
            diff[tau] = (dVal.isFinite && dVal > 0.0) ? Float(dVal) : 0.0
        }

        var cmndf = [Float](repeating: 1.0, count: half)
        var runningSum: Float = 0.0
        for tau in 1..<half {
            runningSum += diff[tau]
            cmndf[tau] = runningSum > 1e-8 ? diff[tau] * Float(tau) / runningSum : 1.0
        }

        var bestTau = -1
        for tau in minTau..<(half - 1) {
            if cmndf[tau] < cmndfThreshold {
                var t = tau
                while t + 1 < half && cmndf[t + 1] < cmndf[t] {
                    t += 1
                }
                bestTau = t
                break
            }
        }
        guard bestTau >= 1 && (bestTau + 1) < half else { return nil }

        let s0 = cmndf[bestTau - 1]
        let s1 = cmndf[bestTau]
        let s2 = cmndf[bestTau + 1]
        let denom = 2.0 * Double(s0 - 2.0 * s1 + s2)
        let shift = abs(denom) > 1e-6 ? Double(s0 - s2) / denom : 0.0
        let refinedTau = Double(bestTau) + max(-0.5, min(0.5, shift))
        guard refinedTau.isFinite && refinedTau > 1.0 else { return nil }

        let freq = sr / refinedTau
        guard freq.isFinite && freq >= 30.0 && freq <= 3500.0 else { return nil }
        let qCont = MicrotonalTheory.quarterTone(fromHz: freq, a4Hz: a4Hz)
        guard qCont.isFinite else { return nil }
        let qNearest = round(qCont)
        let centsDev = (qCont - qNearest) * 50.0
        let conf = max(0.0, min(1.0, 1.0 - Double(cmndf[bestTau]) / Double(max(0.01, cmndfThreshold))))
        return PitchSample(
            timestamp: Date().timeIntervalSince1970,
            frequencyHz: freq,
            quarterTone: qCont,
            centsDeviation: centsDev,
            noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: Int(qNearest)),
            confidence: conf
        )
    }

    /// Lightweight 32-band harmonic magnitude estimator (80 Hz .. 2800 Hz log-spaced) for Melograph Pro spectrogram.
    private static func computeHarmonicBands(_ samples: [Float], sampleRate sr: Double, bands: Int = 32) -> [Float] {
        let n = min(samples.count, 512)
        guard n >= 128, sr >= 8000.0 else { return [Float](repeating: 0.0, count: bands) }
        let offset = samples.count - n
        var out = [Float](repeating: 0.0, count: bands)
        let fMin = 80.0
        let fMax = min(2800.0, sr * 0.42)
        let ratio = pow(fMax / fMin, 1.0 / Double(max(1, bands - 1)))
        let twoPi = 2.0 * Double.pi
        var maxVal: Float = 1e-5
        for b in 0..<bands {
            let freq = fMin * pow(ratio, Double(b))
            let omega = twoPi * freq / sr
            let coeff = Float(2.0 * cos(omega))
            var s1: Float = 0.0
            var s2: Float = 0.0
            for i in 0..<n {
                let s0 = samples[offset + i] + coeff * s1 - s2
                s2 = s1
                s1 = s0
            }
            let power = max(0.0, s1 * s1 + s2 * s2 - coeff * s1 * s2)
            let mag = sqrt(power) / Float(n)
            out[b] = mag
            if mag > maxVal { maxVal = mag }
        }
        let norm = max(0.02, maxVal)
        for b in 0..<bands {
            out[b] = min(1.0, out[b] / norm)
        }
        return out
    }

    public func setMicrophoneListening(_ enabled: Bool, getA4Hz: @escaping () -> Double) {
        if !enabled {
            stopMicrophoneInternal()
            DispatchQueue.main.async { [weak self] in
                self?.onMicStateChanged?(false)
            }
            return
        }

        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        switch status {
        case .authorized:
            startMicrophoneIsolated(getA4Hz: getA4Hz)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                guard let self else { return }
                if granted {
                    DispatchQueue.main.async {
                        self.startMicrophoneIsolated(getA4Hz: getA4Hz)
                    }
                } else {
                    DispatchQueue.main.async {
                        self.onMicStateChanged?(false)
                        self.onMicError?("Permissão de microfone negada no macOS (Ajustes do Sistema → Privacidade → Microfone)")
                    }
                }
            }
        case .denied, .restricted:
            DispatchQueue.main.async { [weak self] in
                self?.onMicStateChanged?(false)
                self?.onMicError?("Microfone bloqueado pelo macOS. Libere o acesso em Ajustes do Sistema → Privacidade → Microfone.")
            }
        @unknown default:
            DispatchQueue.main.async { [weak self] in
                self?.onMicStateChanged?(false)
                self?.onMicError?("Dispositivo de microfone indisponível")
            }
        }
    }

    /// Lock-free SPSC ingestion on CoreAudio HAL RT thread: zero locks, zero allocations. Triggers vDSP YIN + onset read every 512-frame hop.
    private func ingestRealTimeMicSamples(_ ch0: UnsafePointer<Float>, ch1: UnsafePointer<Float>?, frameCount: Int, getA4Hz: @escaping () -> Double) {
        guard frameCount > 0, let ring = micRing else { return }
        let hopReady = sayr_mic_ring_push_rt(ring, ch0, ch1, Int32(frameCount))
        guard hopReady != 0 else { return }

        micAnalysisQueue.async { [weak self] in
            guard let self, let activeRing = self.micRing else { return }
            let t0 = CFAbsoluteTimeGetCurrent()
            let meta: (sr: Double, hwLatMs: Double, cfg: MicInputPreprocessConfig) = self.micRingLock.withLock { st in
                (st.sampleRate, st.hwInputLatencyMs, st.preprocess)
            }
            let analysisSR = meta.sr
            let hwLatMs = meta.hwLatMs
            let cfg = meta.cfg

            var windowCopy = [Float](repeating: 0, count: MicCaptureRingState.windowSize)
            var onsetStrength: Float = 0.0
            var isOnset: Int32 = 0
            let readCount: Int32 = windowCopy.withUnsafeMutableBufferPointer { buf in
                guard let base = buf.baseAddress else { return 0 }
                return sayr_mic_ring_read_window(activeRing, base, Int32(buf.count), &onsetStrength, &isOnset)
            }
            guard readCount >= Int32(MicCaptureRingState.windowSize) else { return }
            let immutableWindow = windowCopy

            // Non-RT microphone audio capture (appends only non-overlapping hopSize samples)
            let hopCount = min(MicCaptureRingState.hopSize, immutableWindow.count)
            if hopCount > 0 {
                self.micAudioRecorderLock.withLock { rec in
                    guard rec.isRecording else { return }
                    rec.sampleRate = analysisSR
                    let maxSamples = Int(analysisSR * 600.0)
                    if rec.samples.count + hopCount <= maxSamples {
                        rec.samples.append(contentsOf: immutableWindow.suffix(hopCount))
                    }
                }
            }
            var peak: Float = 0.0
            var sumSq: Float = 0.0
            windowCopy.withUnsafeBufferPointer { ptr in
                guard let base = ptr.baseAddress else { return }
                vDSP_maxmgv(base, 1, &peak, vDSP_Length(ptr.count))
                vDSP_svesq(base, 1, &sumSq, vDSP_Length(ptr.count))
            }
            let rms = sqrt(max(0.0, sumSq) / Float(max(1, windowCopy.count)))
            let clipped = peak >= 0.98
            let rmsDb = 20.0 * log10(Double(max(1e-6, rms)))

            let spectrumBands = Self.computeHarmonicBands(windowCopy, sampleRate: analysisSR, bands: 32)

            var finalSample: PitchSample? = nil
            if !cfg.noiseGateEnabled || rmsDb >= cfg.noiseGateThresholdDb {
                let a4 = getA4Hz()
                if let rawSample = windowCopy.withUnsafeBufferPointer({ ptr in
                    Self.detectYinPitch(
                        samples: ptr,
                        sampleRate: analysisSR,
                        a4Hz: a4,
                        rmsThreshold: cfg.yinRmsThreshold,
                        cmndfThreshold: cfg.yinCmndfThreshold
                    )
                }) {
                    // 3-frame temporal median filter on quarterTone to suppress octave glitches on risha/pick attacks
                    let smoothedQ: Double = self.micRingLock.withLock { st in
                        st.medianWindow.append(rawSample.quarterTone)
                        if st.medianWindow.count > 3 { st.medianWindow.removeFirst() }
                        if st.medianWindow.count == 3 {
                            let sorted = st.medianWindow.sorted()
                            return sorted[1]
                        }
                        return rawSample.quarterTone
                    }
                    if abs(smoothedQ - rawSample.quarterTone) > 6.0 {
                        let qNearest = round(smoothedQ)
                        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: smoothedQ, a4Hz: a4)
                        finalSample = PitchSample(
                            timestamp: rawSample.timestamp,
                            frequencyHz: hz,
                            quarterTone: smoothedQ,
                            centsDeviation: (smoothedQ - qNearest) * 50.0,
                            noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: Int(qNearest)),
                            confidence: rawSample.confidence * 0.85
                        )
                    } else {
                        finalSample = rawSample
                    }
                }
            } else {
                self.micRingLock.withLock { $0.medianWindow.removeAll(keepingCapacity: true) }
            }

            let computeMs = (CFAbsoluteTimeGetCurrent() - t0) * 1000.0
            let hopMs = (Double(MicCaptureRingState.hopSize) / max(8000.0, analysisSR)) * 1000.0
            let totalEstMs = hwLatMs + hopMs + computeMs
            let onsetDetected = isOnset != 0
            let onsetTime = Date().timeIntervalSinceReferenceDate

            DispatchQueue.main.async { [weak self] in
                self?.onMicLevelUpdated?(peak, rms, clipped)
                self?.onMicSpectrumUpdated?(spectrumBands)
                if onsetDetected {
                    self?.onMicOnset?(onsetTime, onsetStrength)
                }
                if let finalSample {
                    self?.onMicLatencyUpdated?(totalEstMs)
                    self?.onMicPitch?(finalSample)
                }
            }
        }
    }

    private func startMicrophoneIsolated(getA4Hz: @escaping () -> Double) {
        micLock.lock()
        if micTapInstalled {
            micLock.unlock()
            return
        }

        let chosenDevID = micRingLock.withLock { $0.selectedInputDeviceID }

        // Request low-latency 256-frame hardware I/O buffer (~5.3 ms @ 48 kHz) on selected CoreAudio input device.
        let hwInput = CoreAudioHAL.setInputBufferFrames(256, deviceID: chosenDevID)

        // Dedicated AVAudioEngine for microphone input prevents mutating the running playback graph
        // and eliminates AVFAudio sample-rate/channel mismatch NSExceptions on Bluetooth/DAC devices.
        let captureEngine = AVAudioEngine()
        let inputNode = captureEngine.inputNode

        // v35: Bind explicit CoreAudio Input Device when selected by user
        if var devID = chosenDevID, devID != kAudioObjectUnknown, let au = inputNode.audioUnit {
            _ = AudioUnitSetProperty(
                au,
                kAudioOutputUnitProperty_CurrentDevice,
                kAudioUnitScope_Global,
                0,
                &devID,
                UInt32(MemoryLayout<AudioDeviceID>.size)
            )
        }

        let hwFormat = inputNode.inputFormat(forBus: 0)
        guard hwFormat.sampleRate >= 8000.0, hwFormat.sampleRate <= 384000.0, hwFormat.channelCount > 0 else {
            micLock.unlock()
            DispatchQueue.main.async { [weak self] in
                self?.onMicStateChanged?(false)
                self?.onMicError?("Nenhuma entrada de microfone ativa detectada no CoreAudio.")
            }
            return
        }

        let cfg: MicInputPreprocessConfig = micRingLock.withLock { st in
            st.reset(sampleRate: hwFormat.sampleRate, hwLatencyMs: hwInput.latencyMs)
            return st.preprocess
        }
        if let ring = micRing {
            sayr_mic_ring_reset(
                ring,
                hwFormat.sampleRate,
                cfg.hpfCutoffHz,
                cfg.hpfEnabled ? 1 : 0,
                Self.channelModeCode(cfg.channelMode)
            )
        }

        // Primary path: direct real-time AVAudioSinkNode connected to inputNode.
        // Unlike installTap (which buffers 100-400 ms internally on macOS), AVAudioSinkNode runs
        // directly on the CoreAudio HAL render callback at the hardware buffer size (~5.3 ms).
        let sink = AVAudioSinkNode { [weak self] _, frameCount, audioBufferList -> OSStatus in
            guard let self, frameCount > 0 else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: audioBufferList))
            guard let firstBuf = abl.first, let rawData = firstBuf.mData else { return noErr }
            let ch0 = UnsafePointer(rawData.assumingMemoryBound(to: Float.self))
            let ch1: UnsafePointer<Float>? = abl.count > 1 ? abl[1].mData.map { UnsafePointer($0.assumingMemoryBound(to: Float.self)) } : nil
            self.ingestRealTimeMicSamples(ch0, ch1: ch1, frameCount: Int(frameCount), getA4Hz: getA4Hz)
            return noErr
        }

        captureEngine.attach(sink)
        captureEngine.connect(inputNode, to: sink, format: hwFormat)
        captureEngine.prepare()

        var started = false
        var usedSink = true
        var lastErr: Error? = nil

        do {
            try captureEngine.start()
            started = true
        } catch {
            lastErr = error
            captureEngine.stop()
            captureEngine.disconnectNodeInput(sink)
            captureEngine.detach(sink)
            usedSink = false
        }

        // Safe fallback if a virtual/aggregate input device rejects direct AVAudioSinkNode graph start
        if !started {
            inputNode.installTap(onBus: 0, bufferSize: 512, format: nil) { [weak self] buffer, _ in
                guard let self, let channelData = buffer.floatChannelData else { return }
                let ch0 = UnsafePointer(channelData[0])
                let ch1: UnsafePointer<Float>? = buffer.format.channelCount > 1 ? UnsafePointer(channelData[1]) : nil
                let count = Int(buffer.frameLength)
                self.ingestRealTimeMicSamples(ch0, ch1: ch1, frameCount: count, getA4Hz: getA4Hz)
            }
            captureEngine.prepare()
            do {
                try captureEngine.start()
                started = true
            } catch {
                lastErr = error
                inputNode.removeTap(onBus: 0)
                captureEngine.stop()
            }
        }

        if started {
            micEngine = captureEngine
            micSinkNode = usedSink ? sink : nil
            micUsingSinkNode = usedSink
            micTapInstalled = true
            micConfigObserver = NotificationCenter.default.addObserver(
                forName: .AVAudioEngineConfigurationChange,
                object: captureEngine,
                queue: .main
            ) { [weak self] _ in
                guard let self else { return }
                self.stopMicrophoneInternal()
                self.onMicStateChanged?(false)
                self.onMicError?("Hardware de áudio alterado — microfone pausado com segurança.")
            }
            let initLatMs = hwInput.latencyMs + (Double(MicCaptureRingState.hopSize) / hwFormat.sampleRate) * 1000.0
            micLock.unlock()
            DispatchQueue.main.async { [weak self] in
                self?.onMicLatencyUpdated?(initLatMs)
                self?.onMicStateChanged?(true)
            }
        } else {
            micLock.unlock()
            let msg = lastErr?.localizedDescription ?? "Falha ao inicializar CoreAudio"
            DispatchQueue.main.async { [weak self] in
                self?.onMicStateChanged?(false)
                self?.onMicError?("Não foi possível iniciar o microfone: \(msg)")
            }
        }
    }

    private func stopMicrophoneInternal() {
        micLock.lock()
        if let obs = micConfigObserver {
            NotificationCenter.default.removeObserver(obs)
            micConfigObserver = nil
        }
        if let captureEngine = micEngine {
            if micTapInstalled && !micUsingSinkNode {
                captureEngine.inputNode.removeTap(onBus: 0)
            }
            captureEngine.stop()
            if let sink = micSinkNode {
                captureEngine.disconnectNodeInput(sink)
                captureEngine.detach(sink)
                micSinkNode = nil
            }
            micEngine = nil
        }
        micTapInstalled = false
        micUsingSinkNode = false
        micLock.unlock()
    }

    // MARK: - Offline Multi-Track Iqa' WAV Stem Renderer (Fase 4 / v13.0)

    public static func renderIqaStems(
        beats: [IqaBeatKind],
        bpm: Int,
        polyrhythmLayer: Int,
        swingAmount: Double,
        rootHz: Double,
        includeDrone: Bool,
        cycles: Int = 4,
        sampleRate: Int = 48000
    ) -> [String: Data] {
        guard !beats.isEmpty else { return [:] }
        let sr = Double(sampleRate)
        let stepSec = max(0.08, 60.0 / Double(max(40, min(220, bpm))) / 2.0)
        let totalSteps = beats.count * max(1, cycles)
        let tailSec = 1.15
        let totalFrames = Int((Double(totalSteps) * stepSec + tailSec) * sr)

        func renderSingleTrack(label: String, triggerFn: (OpaquePointer, Int, IqaBeatKind) -> Void, enableDrone: Bool = false) -> Data? {
            guard let kernel = sayr_dsp_create(sr) else { return nil }
            defer { sayr_dsp_destroy(kernel) }
            sayr_dsp_set_mixer(kernel, 1.0, 1.0, 1.0)
            sayr_dsp_set_drum_mix(kernel, 1.0, 1.0, 1.0, 1.0)
            if enableDrone {
                sayr_dsp_set_drone(kernel, 1, rootHz, 0.28)
            }

            var outL = [Float](repeating: 0, count: totalFrames)
            var outR = [Float](repeating: 0, count: totalFrames)
            var stepEvents: [(frame: Int, stepIdx: Int, kind: IqaBeatKind)] = []
            for s in 0..<totalSteps {
                let idx = s % beats.count
                let swingOffset = (idx % 2 == 1 && swingAmount > 0.01) ? (stepSec * swingAmount) : 0.0
                let frame = min(totalFrames - 1, Int((Double(s) * stepSec + swingOffset) * sr))
                stepEvents.append((frame, idx, beats[idx]))
            }

            let blockSize = 512
            var evCursor = 0
            var frame = 0
            while frame < totalFrames {
                let count = min(blockSize, totalFrames - frame)
                while evCursor < stepEvents.count && stepEvents[evCursor].frame < frame + count {
                    let ev = stepEvents[evCursor]
                    triggerFn(kernel, ev.stepIdx, ev.kind)
                    evCursor += 1
                }
                outL.withUnsafeMutableBufferPointer { lBuf in
                    outR.withUnsafeMutableBufferPointer { rBuf in
                        guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                        sayr_dsp_render(kernel, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(count))
                    }
                }
                frame += count
            }
            return encodeStereoWav(left: outL, right: outR, sampleRate: sampleRate)
        }

        var stems: [String: Data] = [:]
        if let d = renderSingleTrack(label: "Dum", triggerFn: { k, _, kind in
            if kind == .dum { sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_DUM.rawValue), 1.0) }
        }) { stems["01-Dum.wav"] = d }

        if let t = renderSingleTrack(label: "Tak", triggerFn: { k, _, kind in
            if kind == .tak { sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_TAK.rawValue), 1.0) }
        }) { stems["02-Tak.wav"] = t }

        if let ka = renderSingleTrack(label: "Ka", triggerFn: { k, _, kind in
            if kind == .ka { sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_KA.rawValue), 1.0) }
        }) { stems["03-Ka.wav"] = ka }

        if let rq = renderSingleTrack(label: "Riqq", triggerFn: { k, idx, _ in
            let play = (polyrhythmLayer == 1) || (polyrhythmLayer == 2 && idx % 2 == 1) || (polyrhythmLayer == 3 && idx % 3 == 0) || (polyrhythmLayer == 0 && idx % 2 == 0)
            if play { sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_RIQQ.rawValue), idx == 0 ? 0.85 : 0.62) }
        }) { stems["04-Riqq.wav"] = rq }

        if includeDrone, let dr = renderSingleTrack(label: "Drone", triggerFn: { _, _, _ in }, enableDrone: true) {
            stems["05-Drone.wav"] = dr
        }
        return stems
    }

    /// Offline 4-Channel Multitrack WAV Session Exporter (Fase 19 / v19.0):
    /// 01-Instrumento-Solo.wav, 02-Takht-Ostinato.wav, 03-Drone-Bourdon.wav, 04-Percussao-Iqa.wav
    public static func renderMultitrackSession(
        maqamSteps: [Int],
        rootQ: Int,
        a4Hz: Double,
        temperament: TemperamentProfile,
        timbre: AcousticTimbre,
        beats: [IqaBeatKind],
        bpm: Int,
        polyrhythmLayer: Int,
        swingAmount: Double,
        cycles: Int = 4,
        sampleRate: Int = 48000
    ) -> [String: Data] {
        guard !beats.isEmpty else { return [:] }
        let sr = Double(sampleRate)
        let stepSec = max(0.08, 60.0 / Double(max(40, min(220, bpm))) / 2.0)
        let totalSteps = beats.count * max(1, cycles)
        let tailSec = 1.4
        let totalFrames = Int((Double(totalSteps) * stepSec + tailSec) * sr)
        let baseQ = 96 + rootQ
        let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)

        let tid = Self.dspTimbreID(for: timbre)

        func renderTrack(
            trackTimbre: Int32,
            enableDrone: Bool,
            triggerFn: (OpaquePointer, Int, Int, IqaBeatKind) -> Void
        ) -> Data? {
            guard let kernel = sayr_dsp_create(sr) else { return nil }
            defer { sayr_dsp_destroy(kernel) }
            sayr_dsp_set_acoustic_model(kernel, trackTimbre, 0.45, 0.22, 0.52)
            sayr_dsp_set_mixer(kernel, 1.0, 1.0, 1.0)
            sayr_dsp_set_drum_mix(kernel, 1.0, 1.0, 0.9, 0.85)
            if enableDrone {
                sayr_dsp_set_drone(kernel, 1, rootHz, 0.30)
            }

            var outL = [Float](repeating: 0, count: totalFrames)
            var outR = [Float](repeating: 0, count: totalFrames)
            var stepEvents: [(frame: Int, absStep: Int, stepIdx: Int, kind: IqaBeatKind)] = []
            for s in 0..<totalSteps {
                let idx = s % beats.count
                let swingOffset = (idx % 2 == 1 && swingAmount > 0.01) ? (stepSec * swingAmount) : 0.0
                let frame = min(totalFrames - 1, Int((Double(s) * stepSec + swingOffset) * sr))
                stepEvents.append((frame, s, idx, beats[idx]))
            }

            let blockSize = 512
            var evCursor = 0
            var frame = 0
            while frame < totalFrames {
                let count = min(blockSize, totalFrames - frame)
                while evCursor < stepEvents.count && stepEvents[evCursor].frame < frame + count {
                    let ev = stepEvents[evCursor]
                    triggerFn(kernel, ev.absStep, ev.stepIdx, ev.kind)
                    evCursor += 1
                }
                outL.withUnsafeMutableBufferPointer { lBuf in
                    outR.withUnsafeMutableBufferPointer { rBuf in
                        guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                        sayr_dsp_render(kernel, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(count))
                    }
                }
                frame += count
            }
            return encodeStereoWav(left: outL, right: outR, sampleRate: sampleRate)
        }

        let steps = maqamSteps.isEmpty ? [0, 4, 8, 10, 14] : maqamSteps
        var stems: [String: Data] = [:]

        if let solo = renderTrack(trackTimbre: tid, enableDrone: false, triggerFn: { k, absStep, _, kind in
            guard kind != .rest || absStep % 2 == 0 else { return }
            let deg = steps[absStep % steps.count]
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ + deg), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
            sayr_dsp_enqueue_pluck(k, hz, kind == .dum ? 0.92 : 0.72)
        }) {
            stems["01-Instrumento-Solo.wav"] = solo
        }

        let ghammaz = steps.count > 3 ? steps[3] : (steps.last ?? 14)
        if let takht = renderTrack(trackTimbre: Int32(SAYR_TIMBRE_QANUN.rawValue), enableDrone: false, triggerFn: { k, _, stepIdx, kind in
            if kind == .dum {
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                sayr_dsp_enqueue_pluck(k, hz, 0.72)
            } else if kind == .tak {
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ + ghammaz), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                sayr_dsp_enqueue_pluck(k, hz, 0.56)
            } else if stepIdx % 4 == 2, steps.count > 2 {
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ + steps[2]), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                sayr_dsp_enqueue_pluck(k, hz, 0.44)
            }
        }) {
            stems["02-Takht-Ostinato.wav"] = takht
        }

        if let drone = renderTrack(trackTimbre: tid, enableDrone: true, triggerFn: { _, _, _, _ in }) {
            stems["03-Drone-Bourdon.wav"] = drone
        }

        if let perc = renderTrack(trackTimbre: tid, enableDrone: false, triggerFn: { k, _, stepIdx, kind in
            switch kind {
            case .dum: sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_DUM.rawValue), 0.98)
            case .tak: sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_TAK.rawValue), 0.90)
            case .ka: sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_KA.rawValue), 0.80)
            case .rest: break
            }
            let playRiqq = (polyrhythmLayer == 1) || (polyrhythmLayer == 2 && stepIdx % 2 == 1) || (polyrhythmLayer == 3 && stepIdx % 3 == 0)
            if playRiqq {
                sayr_dsp_enqueue_drum(k, Int32(SAYR_DRUM_RIQQ.rawValue), stepIdx == 0 ? 0.80 : 0.58)
            }
        }) {
            stems["04-Percussao-Iqa.wav"] = perc
        }

        return stems
    }

    private static func encodeStereoWav(left: [Float], right: [Float], sampleRate: Int) -> Data {
        let frames = min(left.count, right.count)
        let channels: UInt16 = 2
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate) * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(frames) * UInt32(blockAlign)
        let riffSize = 36 + dataSize

        var data = Data(capacity: Int(44 + dataSize))
        func appendLE<T: FixedWidthInteger>(_ value: T) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        appendLE(riffSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1)) // PCM
        appendLE(channels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)

        for i in 0..<frames {
            let l = Int16(max(-1.0, min(1.0, left[i])) * 32767.0)
            let r = Int16(max(-1.0, min(1.0, right[i])) * 32767.0)
            appendLE(l)
            appendLE(r)
        }
        return data
    }

    /// True 24-bit Stereo PCM WAV Encoder (v28.0 DAW-grade export)
    public static func encodeStereoWav24Bit(left: [Float], right: [Float], sampleRate: Int = 48000) -> Data {
        let frames = min(left.count, right.count)
        let channels: UInt16 = 2
        let bitsPerSample: UInt16 = 24
        let bytesPerSample: UInt16 = 3
        let blockAlign = channels * bytesPerSample
        let byteRate = UInt32(sampleRate) * UInt32(blockAlign)
        let dataSize = UInt32(frames) * UInt32(blockAlign)
        let riffSize = 36 + dataSize

        var data = Data(capacity: Int(44 + dataSize))
        func appendLE<T: FixedWidthInteger>(_ value: T) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        appendLE(riffSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1)) // PCM
        appendLE(channels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)

        let scale: Double = 8388607.0 // 2^23 - 1
        for i in 0..<frames {
            let li = Int32(max(-1.0, min(1.0, Double(left[i]))) * scale)
            let ri = Int32(max(-1.0, min(1.0, Double(right[i]))) * scale)
            data.append(UInt8(li & 0xFF))
            data.append(UInt8((li >> 8) & 0xFF))
            data.append(UInt8((li >> 16) & 0xFF))
            data.append(UInt8(ri & 0xFF))
            data.append(UInt8((ri >> 8) & 0xFF))
            data.append(UInt8((ri >> 16) & 0xFF))
        }
        return data
    }

    /// Renders any sequence of microtonal notes (etude or repertoire piece) + optional drone offline to 24-bit PCM WAV
    public static func renderSequenceWav24Bit(
        notes: [(quarterTone: Int, durationBeats: Double, velocity: Double)],
        bpm: Int,
        rootQ: Int,
        a4Hz: Double,
        temperament: TemperamentProfile,
        timbre: AcousticTimbre,
        includeDrone: Bool = true,
        sampleRate: Int = 48000
    ) -> Data? {
        guard !notes.isEmpty else { return nil }
        let sr = Double(sampleRate)
        guard let kernel = sayr_dsp_create(sr) else { return nil }
        defer { sayr_dsp_destroy(kernel) }

        let tid = Self.dspTimbreID(for: timbre)
        sayr_dsp_set_acoustic_model(kernel, tid, 0.45, 0.26, 0.55)
        sayr_dsp_set_mixer(kernel, 1.0, 0.85, 0.90)
        if includeDrone {
            let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(96 + rootQ), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
            sayr_dsp_set_drone(kernel, 1, rootHz, 0.24)
        }

        let beatSec = 60.0 / Double(max(40, min(220, bpm)))
        var events: [(frame: Int, hz: Double, vel: Double)] = []
        var cursorSec = 0.0
        for n in notes {
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(n.quarterTone), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
            events.append((Int(cursorSec * sr), hz, n.velocity))
            cursorSec += max(0.125, n.durationBeats) * beatSec
        }
        let totalFrames = Int((cursorSec + 1.8) * sr)
        var outL = [Float](repeating: 0, count: totalFrames)
        var outR = [Float](repeating: 0, count: totalFrames)

        let blockSize = 512
        var evIdx = 0
        var frame = 0
        while frame < totalFrames {
            let count = min(blockSize, totalFrames - frame)
            while evIdx < events.count && events[evIdx].frame < frame + count {
                let ev = events[evIdx]
                sayr_dsp_enqueue_pluck(kernel, ev.hz, ev.vel)
                evIdx += 1
            }
            outL.withUnsafeMutableBufferPointer { lBuf in
                outR.withUnsafeMutableBufferPointer { rBuf in
                    guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                    sayr_dsp_render(kernel, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(count))
                }
            }
            frame += count
        }
        return encodeStereoWav24Bit(left: outL, right: outR, sampleRate: sampleRate)
    }

    // MARK: - Frente 1: Direct Microphone Audio Recording & TakeLab Playback

    public var isMicAudioRecording: Bool {
        micAudioRecorderLock.withLock { $0.isRecording }
    }

    public func startMicAudioRecording() {
        let sr = micRingLock.withLock { $0.sampleRate }
        micAudioRecorderLock.withLock { rec in
            rec.sampleRate = sr > 8000 ? sr : 48000.0
            rec.samples.removeAll(keepingCapacity: true)
            rec.samples.reserveCapacity(Int(rec.sampleRate * 30.0))
            rec.isRecording = true
        }
    }

    public func stopMicAudioRecording() -> (wavData: Data, sampleRate: Int, durationSec: Double)? {
        let snap: (samples: [Float], sr: Double) = micAudioRecorderLock.withLock { rec in
            rec.isRecording = false
            let out = rec.samples
            let sr = rec.sampleRate
            rec.samples.removeAll(keepingCapacity: false)
            return (out, sr)
        }
        guard !snap.samples.isEmpty else { return nil }
        let srInt = max(8000, Int(snap.sr.rounded()))
        let wav = Self.encodeMono24BitWav(samples: snap.samples, sampleRate: srInt)
        let dur = Double(snap.samples.count) / Double(srInt)
        return (wav, srInt, dur)
    }

    @discardableResult
    public func playTakeAudio(url: URL, onFinish: @escaping @Sendable () -> Void) -> Bool {
        stopTakeAudio()
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            let delegate = TakePlayerDelegate()
            delegate.onFinish = onFinish
            player.delegate = delegate
            player.prepareToPlay()
            let started = player.play()
            if started {
                takeAudioPlayer = player
                takePlayerDelegate = delegate
            }
            return started
        } catch {
            return false
        }
    }

    public func stopTakeAudio() {
        takeAudioPlayer?.stop()
        takeAudioPlayer = nil
        takePlayerDelegate = nil
    }

    /// True 24-bit Mono PCM WAV Encoder for TakeLab Microphone Recordings
    public static func encodeMono24BitWav(samples: [Float], sampleRate: Int = 48000) -> Data {
        let frames = samples.count
        let channels: UInt16 = 1
        let bitsPerSample: UInt16 = 24
        let bytesPerSample: UInt16 = 3
        let blockAlign = channels * bytesPerSample
        let byteRate = UInt32(sampleRate) * UInt32(blockAlign)
        let dataSize = UInt32(frames) * UInt32(blockAlign)
        let riffSize = 36 + dataSize

        var data = Data(capacity: Int(44 + dataSize))
        func appendLE<T: FixedWidthInteger>(_ value: T) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        appendLE(riffSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1))
        appendLE(channels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)

        let scale: Double = 8388607.0
        for s in samples {
            let v = Int32(max(-1.0, min(1.0, Double(s))) * scale)
            data.append(UInt8(v & 0xFF))
            data.append(UInt8((v >> 8) & 0xFF))
            data.append(UInt8((v >> 16) & 0xFF))
        }
        return data
    }

    // MARK: - Frente 1: Complete Offline 24-bit Stereo WAV Master Mix + Stems Renderer

    private static func configureOfflineKernel(
        _ k: OpaquePointer,
        config: SayrStudioRenderConfig,
        timbre: AcousticTimbre,
        instGain: Double,
        droneGain: Double,
        percGain: Double,
        enableDrone: Bool
    ) {
        sayr_dsp_set_acoustic_model(k, Self.dspTimbreID(for: timbre), config.rishaPosition, config.roomAmbience, config.irMix)
        sayr_dsp_set_sympathetic(k, max(0.0, min(1.0, config.sympatheticResonance)))
        sayr_dsp_set_stereo_stage(k, max(0.0, min(1.0, config.stereoMicPosition)), max(0.0, min(1.8, config.stereoWidth)))
        sayr_dsp_set_master_eq(k, config.eqLowDb, config.eqMidDb, config.eqHighDb)
        sayr_dsp_set_fx_rack(
            k,
            max(0.0, min(1.0, config.fxRack.delayMix)),
            max(35.0, min(900.0, config.fxRack.delayTimeMs)),
            max(0.0, min(0.88, config.fxRack.delayFeedback)),
            max(0.0, min(1.0, config.fxRack.chorusMix)),
            max(0.0, min(1.0, config.fxRack.saturationDrive)),
            max(0.0, min(1.0, config.fxRack.shimmerMix))
        )
        if config.irPresetId > 0 {
            _ = sayr_dsp_load_ir_preset(k, Int32(config.irPresetId))
        }
        sayr_dsp_set_mixer(k, instGain, droneGain, percGain)
        sayr_dsp_set_drum_mix(k, config.dumGain, config.takGain, config.kaGain, config.riqqGain)
        let droneTid: Int32
        switch config.droneTimbre {
        case .bourdon: droneTid = Int32(SAYR_DRONE_BOURDON.rawValue)
        case .tanpura: droneTid = Int32(SAYR_DRONE_TANPURA.rawValue)
        case .pad: droneTid = Int32(SAYR_DRONE_PAD.rawValue)
        }
        sayr_dsp_set_drone_timbre(k, droneTid)
        if enableDrone {
            sayr_dsp_set_drone(k, 1, config.droneRootHz, max(0.0, min(1.0, config.droneVolume)))
        } else {
            sayr_dsp_set_drone(k, 0, config.droneRootHz, 0.0)
        }
    }

    /// Renders a complete offline 24-bit stereo WAV Master Mix plus individual stems
    /// (Looper tracks, Drone, and Iqa' Percussion) with full EQ/FX Rack/IR/Stereo Stage/Sympathetic state.
    public static func renderCompleteStudioMixAndStems24Bit(
        config: SayrStudioRenderConfig,
        looperTracks: [LooperTrack],
        beats: [IqaBeatKind],
        cycles: Int = 4,
        sampleRate: Int = 48000
    ) -> [String: Data] {
        let sr = Double(sampleRate)
        let safeCycles = max(1, cycles)
        let stepsPerCycle = max(1, beats.isEmpty ? 8 : beats.count)
        let stepSec = (60.0 / Double(max(40, min(220, config.bpm)))) * 0.5
        let totalMusicSec = Double(stepsPerCycle * safeCycles) * stepSec
        let totalFrames = Int((totalMusicSec + 1.8) * sr)
        let blockSize = 512

        var masterL = [Float](repeating: 0.0, count: totalFrames)
        var masterR = [Float](repeating: 0.0, count: totalFrames)
        var results: [String: Data] = [:]

        let anySolo = looperTracks.contains { $0.isSolo }

        // 1. Looper Tracks Stems
        for track in looperTracks {
            let active = !track.events.isEmpty && !track.isMuted && (!anySolo || track.isSolo)
            guard active, let k = sayr_dsp_create(sr) else { continue }
            defer { sayr_dsp_destroy(k) }

            let trackTimbre = AcousticTimbre(rawValue: track.timbreId) ?? config.timbre
            configureOfflineKernel(
                k,
                config: config,
                timbre: trackTimbre,
                instGain: config.instrumentGain * track.volume,
                droneGain: 0.0,
                percGain: 0.0,
                enableDrone: false
            )

            var evs: [(frame: Int, hz: Double, vel: Double)] = []
            for cyc in 0..<safeCycles {
                for ev in track.events {
                    let step = max(0, min(stepsPerCycle - 1, ev.stepIndex % stepsPerCycle))
                    let swingOff = (step % 2 == 1) ? (config.swingAmount * stepSec * 0.32) : 0.0
                    let tSec = Double(cyc * stepsPerCycle + step) * stepSec + swingOff
                    let hz = MicrotonalTheory.frequencyHz(
                        forQuarterTone: Double(ev.quarterTone),
                        rootQ: config.rootQ,
                        temperament: config.temperament,
                        a4Hz: config.a4Hz
                    )
                    evs.append((Int(tSec * sr), hz, max(0.15, min(1.0, ev.velocity))))
                }
            }
            evs.sort { $0.frame < $1.frame }

            var stemL = [Float](repeating: 0.0, count: totalFrames)
            var stemR = [Float](repeating: 0.0, count: totalFrames)
            var idx = 0
            var frame = 0
            while frame < totalFrames {
                let count = min(blockSize, totalFrames - frame)
                while idx < evs.count && evs[idx].frame < frame + count {
                    sayr_dsp_enqueue_pluck(k, evs[idx].hz, evs[idx].vel)
                    idx += 1
                }
                stemL.withUnsafeMutableBufferPointer { lBuf in
                    stemR.withUnsafeMutableBufferPointer { rBuf in
                        guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                        sayr_dsp_render(k, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(count))
                    }
                }
                frame += count
            }

            let pan = max(-1.0, min(1.0, track.pan))
            let gL = Float(cos((pan + 1.0) * Double.pi * 0.25))
            let gR = Float(sin((pan + 1.0) * Double.pi * 0.25))
            for i in 0..<totalFrames {
                let sl = stemL[i] * gL
                let srS = stemR[i] * gR
                stemL[i] = sl
                stemR[i] = srS
                masterL[i] += sl
                masterR[i] += srS
            }
            results["01-Looper-Pista-\(track.id + 1)-24bit.wav"] = encodeStereoWav24Bit(left: stemL, right: stemR, sampleRate: sampleRate)
        }

        // 2. Drone Stem
        if config.droneEnabled, let k = sayr_dsp_create(sr) {
            defer { sayr_dsp_destroy(k) }
            configureOfflineKernel(
                k,
                config: config,
                timbre: config.timbre,
                instGain: 0.0,
                droneGain: config.droneBusGain,
                percGain: 0.0,
                enableDrone: true
            )
            var stemL = [Float](repeating: 0.0, count: totalFrames)
            var stemR = [Float](repeating: 0.0, count: totalFrames)
            let fadeStartFrame = Int(totalMusicSec * sr)
            var frame = 0
            while frame < totalFrames {
                let count = min(blockSize, totalFrames - frame)
                if frame >= fadeStartFrame {
                    sayr_dsp_set_drone(k, 0, config.droneRootHz, 0.0)
                }
                stemL.withUnsafeMutableBufferPointer { lBuf in
                    stemR.withUnsafeMutableBufferPointer { rBuf in
                        guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                        sayr_dsp_render(k, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(count))
                    }
                }
                frame += count
            }
            for i in 0..<totalFrames {
                masterL[i] += stemL[i]
                masterR[i] += stemR[i]
            }
            results["02-Drone-24bit.wav"] = encodeStereoWav24Bit(left: stemL, right: stemR, sampleRate: sampleRate)
        }

        // 3. Iqa' Percussion Stem
        if !beats.isEmpty, let k = sayr_dsp_create(sr) {
            defer { sayr_dsp_destroy(k) }
            configureOfflineKernel(
                k,
                config: config,
                timbre: config.timbre,
                instGain: 0.0,
                droneGain: 0.0,
                percGain: config.percussionGain,
                enableDrone: false
            )
            var drumEvs: [(frame: Int, code: Int32, vel: Double)] = []
            for cyc in 0..<safeCycles {
                for (step, kind) in beats.enumerated() {
                    let swingOff = (step % 2 == 1) ? (config.swingAmount * stepSec * 0.32) : 0.0
                    let tSec = Double(cyc * stepsPerCycle + step) * stepSec + swingOff
                    let fIdx = Int(tSec * sr)
                    switch kind {
                    case .dum:
                        drumEvs.append((fIdx, Int32(SAYR_DRUM_DUM.rawValue), 1.0))
                    case .tak:
                        drumEvs.append((fIdx, Int32(SAYR_DRUM_TAK.rawValue), 0.92))
                    case .ka:
                        drumEvs.append((fIdx, Int32(SAYR_DRUM_KA.rawValue), 0.78))
                    case .rest:
                        break
                    }
                    if config.polyrhythmLayer > 0 && (step % max(1, config.polyrhythmLayer) == 0) {
                        drumEvs.append((fIdx, Int32(SAYR_DRUM_RIQQ.rawValue), 0.65))
                    }
                }
            }
            drumEvs.sort { $0.frame < $1.frame }

            var stemL = [Float](repeating: 0.0, count: totalFrames)
            var stemR = [Float](repeating: 0.0, count: totalFrames)
            var idx = 0
            var frame = 0
            while frame < totalFrames {
                let count = min(blockSize, totalFrames - frame)
                while idx < drumEvs.count && drumEvs[idx].frame < frame + count {
                    sayr_dsp_enqueue_drum(k, drumEvs[idx].code, drumEvs[idx].vel)
                    idx += 1
                }
                stemL.withUnsafeMutableBufferPointer { lBuf in
                    stemR.withUnsafeMutableBufferPointer { rBuf in
                        guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                        sayr_dsp_render(k, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(count))
                    }
                }
                frame += count
            }
            for i in 0..<totalFrames {
                masterL[i] += stemL[i]
                masterR[i] += stemR[i]
            }
            results["03-Percussao-Iqa-24bit.wav"] = encodeStereoWav24Bit(left: stemL, right: stemR, sampleRate: sampleRate)
        }

        // 4. Master Bus Soft-Clip Protection & 24-bit Encode
        var peak: Float = 0.0
        for i in 0..<totalFrames {
            peak = max(peak, max(abs(masterL[i]), abs(masterR[i])))
        }
        if peak > 0.96 {
            let norm = 0.96 / peak
            for i in 0..<totalFrames {
                masterL[i] = tanh(masterL[i] * norm * 1.15) * 0.96
                masterR[i] = tanh(masterR[i] * norm * 1.15) * 0.96
            }
        }
        results["00-Master-Mix-24bit.wav"] = encodeStereoWav24Bit(left: masterL, right: masterR, sampleRate: sampleRate)
        return results
    }
}
