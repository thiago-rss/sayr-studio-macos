import AVFoundation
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

private struct PluckVoice {
    var frequency: Double
    var phase: Double
    var amplitude: Double
    var decayRate: Double
    var brightness: Double
}

private struct DrumVoice {
    var kind: IqaBeatKind
    var age: Double
    var phase: Double
    var active: Bool
}

private struct SynthRenderState {
    var sampleRate: Double = 48000.0
    var droneEnabled: Bool = false
    var droneGain: Double = 0.0
    var droneTargetGain: Double = 0.22
    var droneRootHz: Double = 130.81
    var dronePhase1: Double = 0.0
    var dronePhase2: Double = 0.0
    var dronePhase3: Double = 0.0
    var plucks: [PluckVoice] = []
    var drums: [DrumVoice] = []
    var rngState: UInt64 = 0x5A72_A0D1_0123_4567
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
        renderState.withLock { $0.sampleRate = sr }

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

                for frame in 0..<Int(frameCount) {
                    var sample = 0.0

                    // 1. Warm 3:2 Master Drone (Tonic + Perfect 5th + Soft Octave)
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
                        sample += d * st.droneGain * 0.45
                    }

                    // 2. Polyphonic 24-TET Plucked String / Oud Voices
                    if !st.plucks.isEmpty {
                        var idx = st.plucks.count - 1
                        while idx >= 0 {
                            var v = st.plucks[idx]
                            v.phase = (v.phase + twoPi * v.frequency * invSr).truncatingRemainder(dividingBy: twoPi)
                            let h1 = sin(v.phase)
                            let h2 = 0.46 * sin(v.phase * 2.0) * v.brightness
                            let h3 = 0.24 * sin(v.phase * 3.0) * v.brightness * v.brightness
                            let h4 = 0.11 * sin(v.phase * 4.0) * v.brightness * v.brightness
                            sample += (h1 + h2 + h3 + h4) * v.amplitude * 0.24
                            v.amplitude *= v.decayRate
                            v.brightness = max(0.22, v.brightness * 0.99993)
                            if v.amplitude < 0.0006 {
                                st.plucks.remove(at: idx)
                            } else {
                                st.plucks[idx] = v
                            }
                            idx -= 1
                        }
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

                    // Soft tanh limiter so audio never clips
                    let limited = Float(tanh(sample))
                    leftPtr?[frame] = limited
                    rightPtr?[frame] = limited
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
            // Audio device unavailable or suspended; fail silently
        }
    }

    public func playPluck(frequencyHz: Double, velocity: Double = 0.85) {
        ensureStarted()
        guard frequencyHz > 30.0 && frequencyHz < 4200.0 else { return }
        renderState.withLock { st in
            let sr = st.sampleRate
            // ~1.4s natural acoustic oud/string decay
            let decayPerSample = pow(0.001, 1.0 / (sr * 1.45))
            if st.plucks.count >= 16 {
                st.plucks.removeFirst()
            }
            st.plucks.append(PluckVoice(
                frequency: frequencyHz,
                phase: 0.0,
                amplitude: max(0.1, min(1.0, velocity)),
                decayRate: decayPerSample,
                brightness: 1.0
            ))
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
        // Place drone in comfortable low-mid octave (C3 = quarterTone 96)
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
            st.plucks.removeAll()
            st.drums.removeAll()
        }
    }

    // MARK: - Live Microphone Pitch Detection (Autocorrelation for Melograph)

    public func setMicrophoneListening(_ enabled: Bool, a4Hz: Double) {
        if enabled {
            guard !micTapInstalled else { return }
            let inputNode = engine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 8000, format.channelCount > 0 else { return }

            inputNode.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
                guard let self, let channelData = buffer.floatChannelData?[0] else { return }
                let count = Int(buffer.frameLength)
                guard count >= 512 else { return }

                // RMS gate
                var energy: Float = 0
                for i in 0..<count {
                    let s = channelData[i]
                    energy += s * s
                }
                let rms = sqrt(energy / Float(count))
                guard rms > 0.015 else { return }

                // Simple autocorrelation in musical range (75 Hz .. 1100 Hz)
                let sr = format.sampleRate
                let minLag = max(16, Int(sr / 1100.0))
                let maxLag = min(count / 2, Int(sr / 75.0))
                guard minLag < maxLag else { return }

                var bestLag = 0
                var bestCorr: Float = 0.0
                for lag in minLag..<maxLag {
                    var sum: Float = 0
                    var normA: Float = 0
                    var normB: Float = 0
                    let limit = count - lag
                    for i in 0..<limit {
                        let a = channelData[i]
                        let b = channelData[i + lag]
                        sum += a * b
                        normA += a * a
                        normB += b * b
                    }
                    let denom = sqrt(normA * normB)
                    if denom > 1e-6 {
                        let corr = sum / denom
                        if corr > bestCorr {
                            bestCorr = corr
                            bestLag = lag
                        }
                    }
                }

                guard bestCorr > 0.72, bestLag > 0 else { return }
                let freq = sr / Double(bestLag)
                let qCont = MicrotonalTheory.quarterTone(fromHz: freq, a4Hz: a4Hz)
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
