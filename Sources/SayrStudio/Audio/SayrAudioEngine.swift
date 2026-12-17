import AVFoundation
import CoreAudio
import Foundation
import os

public struct PitchSample: Identifiable {
    public let id = UUID()
    public let timestamp: TimeInterval
    public let frequencyHz: Double
    public let quarterTone: Double
    public let centsDeviation: Double
    public let noteLabel: String
}

public struct RecordedTake {
    public let sampleRate: Int
    public let durationSec: Double
    public let wavData: Data
    public let markers: [Double]
}

private struct DrumVoice {
    var kind: IqaBeatKind
    var age: Double
    var phase: Double
    var active: Bool
}

private struct SynthRenderState {
    var sampleRate: Double = 48000.0
    var timbre: AcousticTimbre = .oud
    var rishaPosition: Double = 0.35
    var roomAmbience: Double = 0.32
    var droneEnabled: Bool = false
    var droneGain: Double = 0.0
    var droneTargetGain: Double = 0.22
    var droneRootHz: Double = 130.81
    var dronePhase1: Double = 0.0
    var dronePhase2: Double = 0.0
    var dronePhase3: Double = 0.0
    var voices: [KarplusStrongVoice] = []
    var bodyResonator: AcousticBodyResonator = AcousticBodyResonator(sampleRate: 48000.0)
    var chamberReverb: AtelierChamberReverb = AtelierChamberReverb(sampleRate: 48000.0)
    var drums: [DrumVoice] = []
    var rngState: UInt64 = 0x5A72_A0D1_0123_4567
    var isRecording: Bool = false
    var recordedSamples: [Int16] = []
    var recordingMarkers: [Double] = []
}

public final class SayrAudioEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let renderState = OSAllocatedUnfairLock(initialState: SynthRenderState())
    private var isStarted = false
    private var micTapInstalled = false

    public var onMicPitch: ((PitchSample) -> Void)?

    public init() {
        setupAudioGraph()
    }

    private func setupAudioGraph() {
        let outputFormat = engine.outputNode.outputFormat(forBus: 0)
        let sr = outputFormat.sampleRate > 8000 ? outputFormat.sampleRate : 48000.0
        renderState.withLock {
            $0.sampleRate = sr
            $0.bodyResonator = AcousticBodyResonator(sampleRate: sr)
            $0.chamberReverb = AtelierChamberReverb(sampleRate: sr)
        }

        guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) else {
            return
        }

        let lock = renderState
        let node = AVAudioSourceNode(format: renderFormat) { _, _, frameCount, audioBufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let leftPtr = ablPointer[0].mData?.assumingMemoryBound(to: Float.self)
            let rightPtr = ablPointer.count > 1 ? ablPointer[1].mData?.assumingMemoryBound(to: Float.self) : leftPtr

            lock.withLock { st in
                let sr = st.sampleRate
                let invSr = 1.0 / sr
                let twoPi = 2.0 * Double.pi
                let maxRecSamples = Int(sr * 600.0)

                for frame in 0..<Int(frameCount) {
                    var stringSum = 0.0

                    // 1. Polyphonic Physical-Modeling Karplus-Strong Voices
                    if !st.voices.isEmpty {
                        var idx = st.voices.count - 1
                        while idx >= 0 {
                            let s = st.voices[idx].nextSample()
                            stringSum += s
                            if !st.voices[idx].active {
                                st.voices.remove(at: idx)
                            }
                            idx -= 1
                        }
                    }

                    // Pass plucked strings through 3-mode Biquad Acoustic Body Resonator
                    var sample = st.bodyResonator.process(stringSum)

                    // 2. Warm 3:2 Master Drone (Tonic + Perfect 5th + Soft Octave)
                    let target = st.droneEnabled ? st.droneTargetGain : 0.0
                    st.droneGain += (target - st.droneGain) * 0.0018
                    if st.droneGain > 0.0001 {
                        let f1 = st.droneRootHz
                        let f2 = f1 * 1.5
                        let f3 = f1 * 2.0
                        st.dronePhase1 = (st.dronePhase1 + twoPi * f1 * invSr).truncatingRemainder(dividingBy: twoPi)
                        st.dronePhase2 = (st.dronePhase2 + twoPi * f2 * invSr).truncatingRemainder(dividingBy: twoPi)
                        st.dronePhase3 = (st.dronePhase3 + twoPi * f3 * invSr).truncatingRemainder(dividingBy: twoPi)
                        let d = 0.52 * sin(st.dronePhase1)
                            + 0.24 * sin(st.dronePhase1 * 2.0)
                            + 0.30 * sin(st.dronePhase2)
                            + 0.14 * sin(st.dronePhase3)
                        sample += d * st.droneGain * 0.42
                    }

                    // 3. Iqa' Percussion Synth (Dum / Tak / Ka)
                    if !st.drums.isEmpty {
                        var idx = st.drums.count - 1
                        while idx >= 0 {
                            var d = st.drums[idx]
                            let t = d.age
                            switch d.kind {
                            case .dum:
                                let pitch = 68.0 + 78.0 * exp(-t * 28.0)
                                d.phase += twoPi * pitch * invSr
                                let env = exp(-t * 7.5)
                                sample += sin(d.phase) * env * 0.55
                                if t > 0.42 { d.active = false }
                            case .tak:
                                st.rngState = st.rngState &* 6364136223846793005 &+ 1442695040888963407
                                let noise = Double(Int64(bitPattern: st.rngState) >> 33) / Double(1 << 30)
                                d.phase += twoPi * 460.0 * invSr
                                let env = exp(-t * 36.0)
                                sample += (0.55 * sin(d.phase) + 0.45 * noise) * env * 0.36
                                if t > 0.16 { d.active = false }
                            case .ka:
                                st.rngState = st.rngState &* 6364136223846793005 &+ 1442695040888963407
                                let noise = Double(Int64(bitPattern: st.rngState) >> 33) / Double(1 << 30)
                                d.phase += twoPi * 680.0 * invSr
                                let env = exp(-t * 52.0)
                                sample += (0.4 * sin(d.phase) + 0.6 * noise) * env * 0.24
                                if t > 0.10 { d.active = false }
                            case .rest:
                                d.active = false
                            }
                            d.age += invSr
                            if !d.active {
                                st.drums.remove(at: idx)
                            } else {
                                st.drums[idx] = d
                            }
                            idx -= 1
                        }
                    }

                    // 4. Stereo Atelier Chamber Reverb + Soft-Clip Limiter
                    let (wetL, wetR) = st.chamberReverb.process(sample, wet: st.roomAmbience)
                    let outL = Float(tanh(wetL))
                    let outR = Float(tanh(wetR))
                    leftPtr?[frame] = outL
                    rightPtr?[frame] = outR

                    if st.isRecording && st.recordedSamples.count < maxRecSamples {
                        let mono = max(-1.0, min(1.0, Double(outL + outR) * 0.5))
                        st.recordedSamples.append(Int16(mono * 32767.0))
                    }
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

    public func updateAcousticModel(timbre: AcousticTimbre, rishaPosition: Double, roomAmbience: Double) {
        renderState.withLock { st in
            st.timbre = timbre
            st.rishaPosition = max(0.0, min(1.0, rishaPosition))
            st.roomAmbience = max(0.0, min(1.0, roomAmbience))
            st.bodyResonator.setTimbre(timbre)
        }
    }

    public func playPluck(frequencyHz: Double, velocity: Double = 0.85) {
        ensureStarted()
        guard frequencyHz > 35.0 && frequencyHz < 3800.0 else { return }
        renderState.withLock { st in
            let sr = st.sampleRate
            let vel = max(0.1, min(1.0, velocity))
            if st.voices.count >= 20 {
                st.voices.removeFirst(2)
            }
            // Primary waveguide string
            let v1 = KarplusStrongVoice(
                frequencyHz: frequencyHz,
                sampleRate: sr,
                velocity: vel,
                timbre: st.timbre,
                rishaPosition: st.rishaPosition,
                rng: &st.rngState
            )
            st.voices.append(v1)

            // Double-course sympathetic string for Oud & Qanun (organic chorus shimmer)
            if st.timbre == .oud || st.timbre == .qanun {
                let detuneFactor = st.timbre == .qanun ? 1.0018 : 1.0011
                let v2 = KarplusStrongVoice(
                    frequencyHz: frequencyHz * detuneFactor,
                    sampleRate: sr,
                    velocity: vel * 0.78,
                    timbre: st.timbre,
                    rishaPosition: min(1.0, st.rishaPosition + 0.08),
                    rng: &st.rngState
                )
                st.voices.append(v2)
            }
        }
    }

    public func triggerDrum(_ kind: IqaBeatKind) {
        guard kind != .rest else { return }
        ensureStarted()
        renderState.withLock { st in
            if st.drums.count >= 8 { st.drums.removeFirst() }
            st.drums.append(DrumVoice(kind: kind, age: 0.0, phase: 0.0, active: true))
        }
    }

    public func setDrone(enabled: Bool, rootQ: Int, a4Hz: Double, volume: Double) {
        if enabled { ensureStarted() }
        let droneQ = 96.0 + Double(rootQ)
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: droneQ, a4Hz: a4Hz)
        renderState.withLock { st in
            st.droneEnabled = enabled
            st.droneRootHz = hz
            st.droneTargetGain = max(0.0, min(1.0, volume)) * 0.42
        }
    }

    public func panicStopAll() {
        renderState.withLock { st in
            st.droneEnabled = false
            st.droneGain = 0.0
            st.voices.removeAll()
            st.drums.removeAll()
        }
    }

    // MARK: - Real-Time PCM 16-bit WAV Session Recorder

    public func startRecording() {
        ensureStarted()
        renderState.withLock { st in
            st.recordedSamples.removeAll(keepingCapacity: true)
            st.recordedSamples.reserveCapacity(Int(st.sampleRate * 30.0))
            st.recordingMarkers.removeAll()
            st.isRecording = true
        }
    }

    public func addRecordingMarker() -> Double {
        return renderState.withLock { st in
            guard st.isRecording else { return 0.0 }
            let sec = Double(st.recordedSamples.count) / max(1.0, st.sampleRate)
            st.recordingMarkers.append(sec)
            return sec
        }
    }

    public func stopRecording() -> RecordedTake? {
        let snapshot: (samples: [Int16], sr: Int, markers: [Double]) = renderState.withLock { st in
            st.isRecording = false
            let out = (st.recordedSamples, Int(st.sampleRate), st.recordingMarkers)
            st.recordedSamples.removeAll()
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

    // MARK: - High-Precision YIN Pitch Detector (CMNDF + Parabolic Interpolation)

    public func setMicrophoneListening(_ enabled: Bool, getA4Hz: @escaping () -> Double) {
        if enabled {
            guard !micTapInstalled else { return }
            let inputNode = engine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 8000, format.channelCount > 0 else { return }

            inputNode.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
                guard let self, let ch = buffer.floatChannelData?[0] else { return }
                let count = Int(buffer.frameLength)
                guard count >= 1024 else { return }

                var energy: Float = 0
                for i in 0..<count { energy += ch[i] * ch[i] }
                let rms = sqrt(energy / Float(count))
                guard rms > 0.012 else { return }

                let sr = format.sampleRate
                let half = min(count / 2, Int(sr / 65.0))
                let minTau = max(16, Int(sr / 1200.0))
                guard minTau + 2 < half else { return }

                var diff = [Float](repeating: 0, count: half)
                for tau in 1..<half {
                    var sum: Float = 0
                    for i in 0..<half {
                        let d = ch[i] - ch[i + tau]
                        sum += d * d
                    }
                    diff[tau] = sum
                }

                var cmndf = [Float](repeating: 1.0, count: half)
                var runningSum: Float = 0
                for tau in 1..<half {
                    runningSum += diff[tau]
                    cmndf[tau] = runningSum > 1e-8 ? diff[tau] * Float(tau) / runningSum : 1.0
                }

                var bestTau = -1
                for tau in minTau..<(half - 1) {
                    if cmndf[tau] < 0.14 {
                        var t = tau
                        while t + 1 < half && cmndf[t + 1] < cmndf[t] {
                            t += 1
                        }
                        bestTau = t
                        break
                    }
                }
                guard bestTau > 0 else { return }

                let s0 = cmndf[bestTau - 1]
                let s1 = cmndf[bestTau]
                let s2 = cmndf[bestTau + 1]
                let denom = 2.0 * Double(s0 - 2.0 * s1 + s2)
                let shift = abs(denom) > 1e-6 ? Double(s0 - s2) / denom : 0.0
                let refinedTau = Double(bestTau) + max(-0.5, min(0.5, shift))
                guard refinedTau > 1.0 else { return }

                let freq = sr / refinedTau
                let a4 = getA4Hz()
                let qCont = MicrotonalTheory.quarterTone(fromHz: freq, a4Hz: a4)
                let qNearest = round(qCont)
                let centsDev = (qCont - qNearest) * 50.0
                let sample = PitchSample(
                    timestamp: Date().timeIntervalSince1970,
                    frequencyHz: freq,
                    quarterTone: qCont,
                    centsDeviation: centsDev,
                    noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: Int(qNearest))
                )
                DispatchQueue.main.async {
                    self.onMicPitch?(sample)
                }
            }
            micTapInstalled = true
            ensureStarted()
        } else {
            guard micTapInstalled else { return }
            engine.inputNode.removeTap(onBus: 0)
            micTapInstalled = false
        }
    }
}
