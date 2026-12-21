import Accelerate
import AVFoundation
import CoreAudio
import Foundation
import os

extension SayrAudioEngine {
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

    static func encodeStereoWav(left: [Float], right: [Float], sampleRate: Int) -> Data {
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

    static func configureOfflineKernel(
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
        // Phase 7B FX v2 + Modulation parity in offline 24-bit render
        sayr_dsp_set_fx_rack_v2(
            k,
            Int32(max(0, min(3, config.fxRack.svfMode))),
            max(45.0, min(18000.0, config.fxRack.svfCutoffHz)),
            max(0.5, min(8.5, config.fxRack.svfResonance)),
            max(0.0, min(1.0, config.fxRack.phaserMix)),
            max(0.0, min(1.0, config.fxRack.tremoloDepth)),
            max(0.2, min(16.0, config.fxRack.tremoloRateHz)),
            max(0.0, min(1.0, config.fxRack.springMix))
        )
        sayr_dsp_set_modulation(
            k,
            max(0.05, min(12.0, config.fxRack.lfoRateHz)),
            max(-1.0, min(1.0, config.fxRack.lfoToFilter)),
            max(-1.0, min(1.0, config.fxRack.envToFilter)),
            max(0.0, min(1.0, config.fxRack.tremoloStereoSpread)),
            max(0.0, min(1.0, config.fxRack.duckShimmer))
        )
        // Phase 8B Microtonal FX + Mod Matrix + Stage 2D parity
        sayr_dsp_set_harmonizer(
            k,
            max(0.0, min(1.0, config.fxPhase8.harmonizerMix)),
            max(-2400.0, min(2400.0, config.fxPhase8.harmonizerVoice1Cents)),
            max(-2400.0, min(2400.0, config.fxPhase8.harmonizerVoice2Cents))
        )
        sayr_dsp_set_granular(
            k,
            max(0.0, min(1.0, config.fxPhase8.granularMix)),
            max(20.0, min(280.0, config.fxPhase8.granularGrainMs)),
            max(-2400.0, min(2400.0, config.fxPhase8.granularPitchCents)),
            max(0.0, min(1.0, config.fxPhase8.granularSpray))
        )
        sayr_dsp_set_tape_echo(
            k,
            max(0.0, min(1.0, config.fxPhase8.tapeEchoMix)),
            max(40.0, min(1750.0, config.fxPhase8.tapeEchoTimeMs)),
            max(0.0, min(0.90, config.fxPhase8.tapeEchoFeedback)),
            max(0.0, min(1.0, config.fxPhase8.tapeEchoWowFlutter))
        )
        sayr_dsp_set_mid_side(
            k,
            max(0.0, min(2.0, config.fxPhase8.midSideWidth)),
            max(0.0, min(350.0, config.fxPhase8.bassMonoHz))
        )
        sayr_dsp_set_stage_2d(
            k,
            max(-1.0, min(1.0, config.fxPhase8.stageAzimuth)),
            max(0.0, min(1.0, config.fxPhase8.stageDistance))
        )
        for (slotIdx, slot) in config.fxPhase8.modSlots.prefix(6).enumerated() {
            sayr_dsp_set_mod_slot(
                k,
                Int32(slotIdx),
                Int32(max(0, min(5, slot.sourceId))),
                Int32(max(0, min(6, slot.destId))),
                max(-1.0, min(1.0, slot.amount))
            )
        }
        // Phase 9C Micro-Realism + Mic/Preamp parity
        sayr_dsp_set_micro_realism(
            k,
            max(0.0, min(1.0, config.microRealism.amount)),
            max(0.0, min(1.0, config.microRealism.fretNoise)),
            max(0.0, min(1.0, config.microRealism.keyRelease)),
            max(0.0, min(1.0, config.microRealism.breathNoise))
        )
        sayr_dsp_set_mic_preamp(
            k,
            Int32(max(0, min(4, config.micPreamp.profile.rawValue))),
            max(0.0, min(1.0, config.micPreamp.drive)),
            max(0.0, min(1.0, config.micPreamp.color))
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
