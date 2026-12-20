import AppKit
import CoreGraphics
import Foundation

// MARK: - Sayr Ensemble Export Suite (Tier 2 #5 & Tier 4 #15)
// 1. Multitrack Microtonal MIDI (SMF Format 1 + 14-bit Pitch Bend + DAW Drag-and-Drop)
// 2. Offline 24-bit Stereo WAV Master Mix + Individual Instrument Stems via SayrDSPKernel C++20
// 3. Full MusicXML 4.0 (Polyphony <chord/>, Ties, Real Meter, Modulations, Sections, Percussion)
// 4. Printable Vector PDF Traditional Microtonal Staff Score

public enum EnsembleExporter {

    // MARK: - 1. Multitrack Microtonal MIDI (SMF Format 1)

    public static func exportMIDI(
        title: String,
        bpm: Int,
        timeSignature: EnsembleTimeSignature,
        subdivision: EnsembleSubdivision,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        allMaqamat: [MaqamDefinition],
        temperament: TemperamentProfile
    ) -> Data {
        let ppq: UInt16 = 480
        let spb = max(1, subdivision.stepsPerBar(for: timeSignature))
        let stepQuarterBeats = subdivision.stepQuarterBeats(for: timeSignature)
        let stepTicks = UInt32(max(60, Int(round(stepQuarterBeats * Double(ppq)))))
        let totalSteps = bars.count * spb

        func appendVLQ(_ value: UInt32, to data: inout Data) {
            var v = value
            var bytes: [UInt8] = [UInt8(v & 0x7F)]
            v >>= 7
            while v > 0 {
                bytes.insert(UInt8((v & 0x7F) | 0x80), at: 0)
                v >>= 7
            }
            data.append(contentsOf: bytes)
        }

        func wrapMTrk(_ body: Data) -> Data {
            var out = Data()
            out.append(contentsOf: "MTrk".utf8)
            let len = UInt32(body.count)
            out.append(contentsOf: [
                UInt8((len >> 24) & 0xFF),
                UInt8((len >> 16) & 0xFF),
                UInt8((len >> 8) & 0xFF),
                UInt8(len & 0xFF)
            ])
            out.append(body)
            return out
        }

        var midiTracks: [Data] = []

        // Track 0: Conductor (Title + Time Signature + Tempo)
        var conductor = Data()
        let titleBytes = Array("Sayr Ensemble - \(title)".utf8)
        appendVLQ(0, to: &conductor)
        conductor.append(contentsOf: [0xFF, 0x03])
        appendVLQ(UInt32(titleBytes.count), to: &conductor)
        conductor.append(contentsOf: titleBytes)

        // Time signature meta-event FF 58 04 nn dd cc bb
        let denomPow: UInt8 = timeSignature.beatUnit == 8 ? 3 : 2
        appendVLQ(0, to: &conductor)
        conductor.append(contentsOf: [0xFF, 0x58, 0x04, UInt8(timeSignature.beatsPerBar), denomPow, 24, 8])

        // Tempo meta-event
        let usPerBeat = UInt32(60_000_000 / max(40, min(220, bpm)))
        appendVLQ(0, to: &conductor)
        conductor.append(contentsOf: [
            0xFF, 0x51, 0x03,
            UInt8((usPerBeat >> 16) & 0xFF),
            UInt8((usPerBeat >> 8) & 0xFF),
            UInt8(usPerBeat & 0xFF)
        ])

        // Bar markers for modulations / sections
        var lastMarkerTick: UInt32 = 0
        for (bIdx, bar) in bars.enumerated() {
            let isMod = bIdx == 0 || bars[bIdx - 1].maqamId != bar.maqamId || bars[bIdx - 1].rootQ != bar.rootQ || bar.section != .none
            guard isMod else { continue }
            let tick = UInt32(bIdx * spb) * stepTicks
            let delta = tick >= lastMarkerTick ? (tick - lastMarkerTick) : 0
            let secPrefix = bar.section != .none ? "[\(bar.section.shortLabel)] " : ""
            let markerBytes = Array("\(secPrefix)\(bar.label)".utf8)
            appendVLQ(delta, to: &conductor)
            conductor.append(contentsOf: [0xFF, 0x06])
            appendVLQ(UInt32(markerBytes.count), to: &conductor)
            conductor.append(contentsOf: markerBytes)
            lastMarkerTick = tick
        }

        appendVLQ(0, to: &conductor)
        conductor.append(contentsOf: [0xFF, 0x2F, 0x00])
        midiTracks.append(wrapMTrk(conductor))

        // Active tracks respecting Mute/Solo
        let hasSolo = tracks.contains { $0.solo }
        let activeTracks = tracks.filter { !$0.muted && (!hasSolo || $0.solo) }
        var melodicChannelCursor: UInt8 = 0

        for tr in activeTracks {
            var body = Data()
            let tName = Array(tr.displayName.utf8)
            appendVLQ(0, to: &body)
            body.append(contentsOf: [0xFF, 0x03])
            appendVLQ(UInt32(tName.count), to: &body)
            body.append(contentsOf: tName)

            let ch: UInt8
            if tr.isPercussion {
                ch = 9 // MIDI Channel 10
            } else {
                if melodicChannelCursor == 9 { melodicChannelCursor = 10 }
                ch = min(15, melodicChannelCursor)
                melodicChannelCursor += 1
            }

            // Pan CC10 & Reverb Depth CC91 + GM Program Change
            let panCC = UInt8(max(0, min(127, Int(round((tr.pan + 1.0) * 63.5)))))
            let revCC = UInt8(max(0, min(127, Int(round(tr.depth * 110.0)))))
            if !tr.isPercussion {
                appendVLQ(0, to: &body)
                body.append(contentsOf: [0xC0 | ch, gmProgram(for: tr.timbre)])
            }
            appendVLQ(0, to: &body)
            body.append(contentsOf: [0xB0 | ch, 10, panCC])
            appendVLQ(0, to: &body)
            body.append(contentsOf: [0xB0 | ch, 91, revCC])

            struct TimedMidiEvent {
                let tick: UInt32
                let order: Int
                let bytes: [UInt8]
            }
            var timed: [TimedMidiEvent] = []

            for sIdx in 0..<totalSteps {
                let events = tr.notes(at: sIdx)
                guard !events.isEmpty else { continue }
                let barIdx = min(bars.count - 1, sIdx / spb)
                let bar = bars[barIdx]
                let tick = UInt32(sIdx) * stepTicks

                if tr.isPercussion {
                    for ev in events where ev.articulation != .tied {
                        let note: UInt8 = (ev.degree == 0) ? 64 : (ev.degree == 1 ? 60 : 76)
                        let vel = UInt8(max(18, min(127, Int(round(tr.volume * ev.velocity * ev.articulation.velocityMultiplier * 118.0)))))
                        let gate = max(UInt32(60), stepTicks / 2)
                        timed.append(TimedMidiEvent(tick: tick, order: 1, bytes: [0x99, note, vel]))
                        timed.append(TimedMidiEvent(tick: tick + gate, order: 0, bytes: [0x89, note, 0]))
                    }
                    continue
                }

                let maqam = allMaqamat.first(where: { $0.id == bar.maqamId }) ?? allMaqamat[0]
                let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24

                for ev in events where ev.articulation != .tied {
                    let relQ = steps24[ev.degree % steps24.count]
                    let absQ = tr.effectiveOctaveBaseQ + bar.rootQ + relQ
                    let extraCents = temperament.centsOffset(forRelativeQ: relQ) + ev.centsOffset
                    let totalSemis = (Double(absQ) / 2.0) + (extraCents / 100.0)
                    let midiNote = UInt8(max(24, min(108, Int(round(totalSemis)))))
                    let bendSemis = totalSemis - Double(midiNote)
                    let bendVal = max(0, min(16383, Int(round(8192.0 + (bendSemis / 2.0) * 8192.0))))
                    let lsb = UInt8(bendVal & 0x7F)
                    let msb = UInt8((bendVal >> 7) & 0x7F)
                    let vel = UInt8(max(18, min(127, Int(round(tr.volume * ev.velocity * ev.articulation.velocityMultiplier * 116.0)))))
                    let durTicks = max(UInt32(60), UInt32(max(1, ev.durationSteps)) * stepTicks - 15)

                    timed.append(TimedMidiEvent(tick: tick, order: 0, bytes: [0xE0 | ch, lsb, msb]))
                    timed.append(TimedMidiEvent(tick: tick, order: 1, bytes: [0x90 | ch, midiNote, vel]))
                    timed.append(TimedMidiEvent(tick: tick + durTicks, order: 0, bytes: [0x80 | ch, midiNote, 0]))
                }
            }

            timed.sort { ($0.tick, $0.order) < ($1.tick, $1.order) }
            var lastTick: UInt32 = 0
            for item in timed {
                let delta = item.tick >= lastTick ? (item.tick - lastTick) : 0
                appendVLQ(delta, to: &body)
                body.append(contentsOf: item.bytes)
                lastTick = item.tick
            }
            appendVLQ(0, to: &body)
            body.append(contentsOf: [0xFF, 0x2F, 0x00])
            midiTracks.append(wrapMTrk(body))
        }

        var file = Data()
        file.append(contentsOf: "MThd".utf8)
        let tc = UInt16(midiTracks.count)
        file.append(contentsOf: [
            0x00, 0x00, 0x00, 0x06,
            0x00, 0x01,
            UInt8((tc >> 8) & 0xFF), UInt8(tc & 0xFF),
            UInt8((ppq >> 8) & 0xFF), UInt8(ppq & 0xFF)
        ])
        for mt in midiTracks {
            file.append(mt)
        }
        return file
    }

    public static func writeTempMIDIForDrag(
        title: String,
        bpm: Int,
        timeSignature: EnsembleTimeSignature,
        subdivision: EnsembleSubdivision,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        allMaqamat: [MaqamDefinition],
        temperament: TemperamentProfile
    ) -> URL? {
        let data = exportMIDI(
            title: title,
            bpm: bpm,
            timeSignature: timeSignature,
            subdivision: subdivision,
            bars: bars,
            tracks: tracks,
            allMaqamat: allMaqamat,
            temperament: temperament
        )
        let safe = title.lowercased().replacingOccurrences(of: " ", with: "-").filter { $0.isLetter || $0.isNumber || $0 == "-" }
        let fileName = "sayr-ensemble-\(safe.isEmpty ? "arranjo" : safe)-\(bpm)bpm.mid"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func gmProgram(for timbre: AcousticTimbre) -> UInt8 {
        switch timbre {
        case .oud, .nylonGuitar, .tar, .setar, .tanbur: return 24 // Acoustic Nylon
        case .guitar: return 25 // Acoustic Steel
        case .electricGuitar: return 26 // Electric Jazz Clean
        case .baglama, .sarod: return 105 // Banjo/Sitar-like plucked
        case .fretlessBass: return 35
        case .electricBass: return 33
        case .acousticBass, .uprightArco: return 32
        case .ney, .persianNey: return 73 // Flute
        case .duduk: return 68 // Oboe / Reed
        case .modalVoice: return 52 // Choir Aahs
        case .kamancheh, .bowed: return 40 // Violin / Bowed
        case .qanun, .santur: return 15 // Dulcimer / Cimbalom
        case .concertPiano: return 0
        case .electricPiano: return 4
        case .harpsichord: return 6
        case .pipeOrgan: return 19
        case .clavichord: return 7
        case .celesta: return 8
        case .harmonium: return 20
        }
    }

    // MARK: - 2. Offline 24-bit Stereo WAV Master Mix + Individual Stems via SayrDSPKernel C++20

    public static func renderWavMasterAndStems24Bit(
        bpm: Int,
        timeSignature: EnsembleTimeSignature,
        subdivision: EnsembleSubdivision,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        allMaqamat: [MaqamDefinition],
        temperament: TemperamentProfile,
        a4Hz: Double,
        globalHumanize: Double = 0.15,
        sampleRate: Int = 48000
    ) -> [String: Data] {
        let hasSolo = tracks.contains { $0.solo }
        let activeTracks = tracks.filter { !$0.muted && (!hasSolo || $0.solo) }
        guard !activeTracks.isEmpty else { return [:] }

        let sr = Double(sampleRate)
        let spb = max(1, subdivision.stepsPerBar(for: timeSignature))
        let stepQuarterBeats = subdivision.stepQuarterBeats(for: timeSignature)
        let stepSec = max(0.06, (60.0 / Double(max(40, min(220, bpm)))) * stepQuarterBeats)
        let totalSteps = bars.count * spb
        let totalMusicSec = Double(totalSteps) * stepSec
        let totalFrames = Int((totalMusicSec + 2.2) * sr)
        let blockSize = 512

        var masterL = [Float](repeating: 0.0, count: totalFrames)
        var masterR = [Float](repeating: 0.0, count: totalFrames)
        var output: [String: Data] = [:]

        for (tOrder, tr) in activeTracks.enumerated() {
            guard let kernel = sayr_dsp_create(sr) else { continue }
            defer { sayr_dsp_destroy(kernel) }

            let room = max(0.08, min(0.85, 0.14 + tr.depth * 0.65))
            let irMix = max(0.20, min(0.88, 0.25 + tr.depth * 0.55))
            sayr_dsp_set_acoustic_model(kernel, dspTimbreID(for: tr.timbre), 0.46, room, irMix)
            sayr_dsp_set_stereo_stage(kernel, max(0.0, min(1.0, 0.5 + tr.pan * 0.45)), 1.05)
            sayr_dsp_set_mixer(kernel, tr.isPercussion ? 0.0 : tr.volume, 0.0, tr.isPercussion ? tr.volume : 0.0)
            sayr_dsp_set_drum_mix(kernel, 1.0, 0.92, 0.84, 0.78)

            struct ScheduledDSP {
                let frame: Int
                let isDrum: Bool
                let drumCode: Int32
                let hz: Double
                let vel: Double
                let glideMs: Double
            }
            var evList: [ScheduledDSP] = []
            let effHum = max(0.0, min(1.0, (globalHumanize + tr.humanizeAmount) * 0.5))

            for sIdx in 0..<totalSteps {
                let notes = tr.notes(at: sIdx)
                guard !notes.isEmpty else { continue }
                let barIdx = min(bars.count - 1, sIdx / spb)
                let bar = bars[barIdx]
                let baseSec = Double(sIdx) * stepSec

                // Deterministic lightweight pseudo-random humanization for clean reproducible exports
                let hashSeed = Double(((sIdx * 37 + tOrder * 17) % 100)) / 100.0
                let jitterSec = effHum * tr.family.organicTimingSpreadSec * hashSeed

                if tr.isPercussion {
                    let kit = PercussionKitProfile(rawValue: tr.drumKitRaw) ?? .egyptianDarbuka
                    for ev in notes where ev.articulation != .tied {
                        let vel = max(0.14, min(1.0, ev.velocity * ev.articulation.velocityMultiplier))
                        let code = offlineDrumCode(kit: kit, degree: ev.degree)
                        let fIdx = min(totalFrames - 1, max(0, Int((baseSec + jitterSec) * sr)))
                        evList.append(ScheduledDSP(frame: fIdx, isDrum: true, drumCode: code, hz: 0, vel: vel, glideMs: 0))
                        if ev.articulation == .tremolo || ev.articulation == .trill {
                            let f2 = min(totalFrames - 1, fIdx + Int(0.065 * sr))
                            evList.append(ScheduledDSP(frame: f2, isDrum: true, drumCode: code, hz: 0, vel: vel * 0.65, glideMs: 0))
                        }
                    }
                    continue
                }

                let maqam = allMaqamat.first(where: { $0.id == bar.maqamId }) ?? allMaqamat[0]
                let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24

                for (nIdx, ev) in notes.enumerated() where ev.articulation != .tied {
                    let relQ = steps24[ev.degree % steps24.count]
                    let absQ = Double(tr.effectiveOctaveBaseQ + bar.rootQ + relQ)
                    let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: absQ, rootQ: bar.rootQ, temperament: temperament, a4Hz: a4Hz)
                    let hz = abs(ev.centsOffset) > 0.25 ? baseHz * pow(2.0, ev.centsOffset / 1200.0) : baseHz
                    let vel = max(0.14, min(1.0, ev.velocity * ev.articulation.velocityMultiplier))
                    let fIdx = min(totalFrames - 1, max(0, Int((baseSec + jitterSec + Double(nIdx) * 0.005) * sr)))
                    let glide = ev.articulation == .glissando ? 90.0 : 0.0
                    evList.append(ScheduledDSP(frame: fIdx, isDrum: false, drumCode: 0, hz: hz, vel: vel, glideMs: glide))

                    if ev.articulation == .tremolo {
                        let f2 = min(totalFrames - 1, fIdx + Int(0.075 * sr))
                        let f3 = min(totalFrames - 1, fIdx + Int(0.150 * sr))
                        evList.append(ScheduledDSP(frame: f2, isDrum: false, drumCode: 0, hz: hz, vel: vel * 0.62, glideMs: 0))
                        evList.append(ScheduledDSP(frame: f3, isDrum: false, drumCode: 0, hz: hz, vel: vel * 0.50, glideMs: 0))
                    } else if ev.articulation == .trill {
                        let upperDeg = min(steps24.count - 1, (ev.degree + 1) % steps24.count)
                        let upperQ = Double(tr.effectiveOctaveBaseQ + bar.rootQ + steps24[upperDeg])
                        let upperHz = MicrotonalTheory.frequencyHz(forQuarterTone: upperQ, rootQ: bar.rootQ, temperament: temperament, a4Hz: a4Hz)
                        let f2 = min(totalFrames - 1, fIdx + Int(0.065 * sr))
                        let f3 = min(totalFrames - 1, fIdx + Int(0.130 * sr))
                        evList.append(ScheduledDSP(frame: f2, isDrum: false, drumCode: 0, hz: upperHz, vel: vel * 0.72, glideMs: 0))
                        evList.append(ScheduledDSP(frame: f3, isDrum: false, drumCode: 0, hz: hz, vel: vel * 0.68, glideMs: 0))
                    }
                }
            }

            evList.sort { $0.frame < $1.frame }
            var stemL = [Float](repeating: 0.0, count: totalFrames)
            var stemR = [Float](repeating: 0.0, count: totalFrames)
            var cursor = 0
            var frame = 0
            while frame < totalFrames {
                let count = min(blockSize, totalFrames - frame)
                while cursor < evList.count && evList[cursor].frame < frame + count {
                    let e = evList[cursor]
                    if e.isDrum {
                        sayr_dsp_enqueue_drum(kernel, e.drumCode, e.vel)
                    } else {
                        sayr_dsp_set_portamento(kernel, e.glideMs)
                        sayr_dsp_enqueue_pluck(kernel, e.hz, e.vel)
                    }
                    cursor += 1
                }
                stemL.withUnsafeMutableBufferPointer { lBuf in
                    stemR.withUnsafeMutableBufferPointer { rBuf in
                        guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                        sayr_dsp_render(kernel, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(count))
                    }
                }
                frame += count
            }

            // Constant-power stereo pan law
            let pan = max(-1.0, min(1.0, tr.pan))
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

            let safeTrackName = tr.displayName
                .replacingOccurrences(of: " ", with: "-")
                .filter { $0.isLetter || $0.isNumber || $0 == "-" }
            let stemFile = String(format: "%02d-%@-24bit.wav", tOrder + 1, safeTrackName.isEmpty ? "Voz" : safeTrackName)
            output[stemFile] = SayrAudioEngine.encodeStereoWav24Bit(left: stemL, right: stemR, sampleRate: sampleRate)
        }

        // Master bus soft-clip headroom protection
        var peak: Float = 0.0
        for i in 0..<totalFrames {
            peak = max(peak, max(abs(masterL[i]), abs(masterR[i])))
        }
        if peak > 0.94 {
            let norm = 0.94 / peak
            for i in 0..<totalFrames {
                masterL[i] = tanh(masterL[i] * norm * 1.12) * 0.94
                masterR[i] = tanh(masterR[i] * norm * 1.12) * 0.94
            }
        }
        output["00-Sayr-Ensemble-Master-24bit.wav"] = SayrAudioEngine.encodeStereoWav24Bit(left: masterL, right: masterR, sampleRate: sampleRate)
        return output
    }

    private static func offlineDrumCode(kit: PercussionKitProfile, degree: Int) -> Int32 {
        switch kit {
        case .drumLabAcoustic, .drumLabJazzBrush, .drumLabFunkDry, .drumLabElectronic, .cajonPalmas:
            if degree == 0 { return Int32(SAYR_DRUM_DRUMLAB_KICK.rawValue) }
            if degree == 1 { return Int32(SAYR_DRUM_DRUMLAB_SNARE.rawValue) }
            return Int32(SAYR_DRUM_DRUMLAB_HAT.rawValue)
        case .sufiBendirDaf:
            return degree == 0 ? Int32(SAYR_DRUM_BENDIR.rawValue) : Int32(SAYR_DRUM_DAF.rawValue)
        case .classicRiqq:
            return degree == 0 ? Int32(SAYR_DRUM_DUM.rawValue) : Int32(SAYR_DRUM_RIQQ.rawValue)
        case .turkishDarbuka, .tablaBaya:
            if degree == 0 { return Int32(SAYR_DRUM_DUM.rawValue) }
            if degree == 1 { return Int32(SAYR_DRUM_DARBUKA_SLAP.rawValue) }
            return Int32(SAYR_DRUM_KA.rawValue)
        default:
            if degree == 0 { return Int32(SAYR_DRUM_DUM.rawValue) }
            if degree == 1 { return Int32(SAYR_DRUM_TAK.rawValue) }
            return Int32(SAYR_DRUM_KA.rawValue)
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
        case .nylonGuitar: return Int32(SAYR_TIMBRE_NYLON_GUITAR.rawValue)
        case .electricGuitar: return Int32(SAYR_TIMBRE_ELECTRIC_GUITAR.rawValue)
        case .electricPiano: return Int32(SAYR_TIMBRE_ELECTRIC_PIANO.rawValue)
        }
    }

    // MARK: - 3. Full MusicXML 4.0 Exporter (Polyphony, Ties, Meter, Modulations, Sections, Percussion)

    public static func exportMusicXML(
        title: String,
        bpm: Int,
        timeSignature: EnsembleTimeSignature,
        subdivision: EnsembleSubdivision,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        allMaqamat: [MaqamDefinition]
    ) -> String {
        let spb = max(1, subdivision.stepsPerBar(for: timeSignature))
        let divisions = 4 // 4 divisions per quarter note
        let stepQuarter = subdivision.stepQuarterBeats(for: timeSignature)
        let stepDiv = max(1, Int(round(stepQuarter * Double(divisions))))

        let pitchMap: [(step: String, alter: Double, acc: String?)] = [
            ("C", 0.0, nil), ("C", 0.5, "quarter-sharp"), ("C", 1.0, "sharp"),
            ("D", -0.5, "quarter-flat"), ("D", 0.0, nil), ("D", 0.5, "quarter-sharp"),
            ("E", -1.0, "flat"), ("E", -0.5, "quarter-flat"), ("E", 0.0, nil), ("E", 0.5, "quarter-sharp"),
            ("F", 0.0, nil), ("F", 0.5, "quarter-sharp"), ("F", 1.0, "sharp"),
            ("G", -0.5, "quarter-flat"), ("G", 0.0, nil), ("G", 0.5, "quarter-sharp"),
            ("A", -1.0, "flat"), ("A", -0.5, "quarter-flat"), ("A", 0.0, nil), ("A", 0.5, "quarter-sharp"),
            ("B", -1.0, "flat"), ("B", -0.5, "quarter-flat"), ("B", 0.0, nil), ("B", 0.5, "quarter-sharp")
        ]

        func xmlEscape(_ s: String) -> String {
            s.replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
        }

        func noteType(forDiv d: Int) -> String {
            if d <= 1 { return "16th" }
            if d <= 2 { return "eighth" }
            if d <= 4 { return "quarter" }
            if d <= 8 { return "half" }
            return "whole"
        }

        var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        xml += "<!DOCTYPE score-partwise PUBLIC \"-//Recordare//DTD MusicXML 4.0 Partwise//EN\" \"http://www.musicxml.org/dtds/partwise.dtd\">\n"
        xml += "<score-partwise version=\"4.0\">\n"
        xml += "  <work><work-title>Sayr Ensemble — \(xmlEscape(title))</work-title></work>\n"
        xml += "  <identification><creator type=\"composer\">Sayr Studio macOS</creator></identification>\n"
        xml += "  <part-list>\n"
        for (idx, tr) in tracks.enumerated() {
            xml += "    <score-part id=\"P\(idx + 1)\"><part-name>\(xmlEscape(tr.displayName))</part-name></score-part>\n"
        }
        xml += "  </part-list>\n"

        for (tIdx, tr) in tracks.enumerated() {
            xml += "  <part id=\"P\(tIdx + 1)\">\n"
            for (barIdx, bar) in bars.enumerated() {
                let maqam = allMaqamat.first(where: { $0.id == bar.maqamId }) ?? allMaqamat[0]
                let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
                xml += "    <measure number=\"\(barIdx + 1)\">\n"

                if barIdx == 0 {
                    xml += "      <attributes>\n"
                    xml += "        <divisions>\(divisions)</divisions>\n"
                    xml += "        <key><fifths>0</fifths></key>\n"
                    xml += "        <time><beats>\(timeSignature.beatsPerBar)</beats><beat-type>\(timeSignature.beatUnit)</beat-type></time>\n"
                    if tr.isPercussion {
                        xml += "        <clef><sign>percussion</sign><line>2</line></clef>\n"
                    } else if tr.family == .bass {
                        xml += "        <clef><sign>F</sign><line>4</line></clef>\n"
                    } else {
                        xml += "        <clef><sign>G</sign><line>2</line></clef>\n"
                    }
                    xml += "      </attributes>\n"
                    xml += "      <direction placement=\"above\"><sound tempo=\"\(bpm)\"/></direction>\n"
                }

                // Section rehearsal box & modulation direction on first part
                if tIdx == 0 {
                    if bar.section != .none {
                        xml += "      <direction placement=\"above\"><direction-type><rehearsal>\(xmlEscape(bar.section.shortLabel))</rehearsal></direction-type></direction>\n"
                    }
                    let isMod = barIdx == 0 || bars[barIdx - 1].maqamId != bar.maqamId || bars[barIdx - 1].rootQ != bar.rootQ
                    if isMod {
                        xml += "      <direction placement=\"above\"><direction-type><words font-style=\"italic\">\(xmlEscape(bar.label))</words></direction-type></direction>\n"
                    }
                }

                for localStep in 0..<spb {
                    let sIdx = barIdx * spb + localStep
                    let notes = tr.notes(at: sIdx)
                    if notes.isEmpty {
                        xml += "      <note><rest/><duration>\(stepDiv)</duration><type>\(noteType(forDiv: stepDiv))</type></note>\n"
                    } else {
                        for (nIdx, ev) in notes.enumerated() {
                            xml += "      <note>\n"
                            if nIdx > 0 {
                                xml += "        <chord/>\n"
                            }
                            if tr.isPercussion {
                                let dStep = ev.degree == 0 ? "F" : (ev.degree == 1 ? "C" : "E")
                                let dOct = ev.degree == 0 ? 4 : 5
                                xml += "        <unpitched><display-step>\(dStep)</display-step><display-octave>\(dOct)</display-octave></unpitched>\n"
                            } else {
                                let absQ = tr.effectiveOctaveBaseQ + bar.rootQ + steps24[ev.degree % steps24.count]
                                let pc = ((absQ % 24) + 24) % 24
                                let oct = max(1, (absQ / 24) - 1)
                                let mapped = pitchMap[pc]
                                xml += "        <pitch><step>\(mapped.step)</step>"
                                if abs(mapped.alter) > 0.01 {
                                    xml += "<alter>\(mapped.alter)</alter>"
                                }
                                xml += "<octave>\(oct)</octave></pitch>\n"
                                if let acc = mapped.acc {
                                    xml += "        <accidental>\(acc)</accidental>\n"
                                }
                            }
                            let dur = stepDiv * max(1, min(spb - localStep, ev.durationSteps))
                            xml += "        <duration>\(dur)</duration>\n"
                            xml += "        <type>\(noteType(forDiv: dur))</type>\n"
                            if ev.articulation == .tied {
                                xml += "        <tie type=\"stop\"/>\n"
                            } else if ev.durationSteps > 1 {
                                xml += "        <tie type=\"start\"/>\n"
                            }
                            if ev.articulation == .accent || ev.articulation == .trill || ev.articulation == .tremolo {
                                xml += "        <notations>"
                                if ev.articulation == .accent { xml += "<articulations><accent/></articulations>" }
                                if ev.articulation == .trill { xml += "<ornaments><trill-mark/></ornaments>" }
                                if ev.articulation == .tremolo { xml += "<ornaments><tremolo type=\"single\">2</tremolo></ornaments>" }
                                xml += "</notations>\n"
                            }
                            xml += "      </note>\n"
                        }
                    }
                }
                xml += "    </measure>\n"
            }
            xml += "  </part>\n"
        }

        xml += "</score-partwise>\n"
        return xml
    }

    // MARK: - 3B. MusicXML 4.0 24-TET Importer for Sayr Ensemble (XXE-Safe, 10 MB Guard)

    public static func importMusicXML(
        _ xmlString: String,
        defaultMaqamId: String = "bayati",
        defaultRootQ: Int = 4,
        allMaqamat: [MaqamDefinition] = MicrotonalTheory.maqamat
    ) -> EnsembleProjectDocument? {
        guard !xmlString.isEmpty, xmlString.utf8.count <= 10_000_000,
              let data = xmlString.data(using: .utf8) else {
            return nil
        }

        final class EnsembleMusicXMLDelegate: NSObject, XMLParserDelegate {
            struct RawNote {
                var isChord: Bool = false
                var isRest: Bool = false
                var isUnpitched: Bool = false
                var isTieStop: Bool = false
                var step: String = "C"
                var alter: Double = 0.0
                var octave: Int = 4
                var displayStep: String = "F"
                var duration: Int = 4
            }
            struct RawMeasure {
                var notes: [RawNote] = []
            }
            struct RawPart {
                var id: String
                var name: String
                var clefSign: String = "G"
                var measures: [RawMeasure] = []
            }

            var workTitle: String = ""
            var partNames: [String: String] = [:]
            var parts: [RawPart] = []
            var bpm: Int = 96
            var divisions: Int = 4
            var timeBeats: Int = 4
            var timeBeatType: Int = 4

            private var currentElement: String = ""
            private var textBuf: String = ""
            private var currentScorePartId: String? = nil
            private var currentPartIdx: Int? = nil
            private var currentMeasure: RawMeasure? = nil
            private var currentNote: RawNote? = nil
            private var inNote: Bool = false
            private var inAttributes: Bool = false
            private var inTime: Bool = false
            private var inClef: Bool = false

            func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
                currentElement = elementName
                textBuf = ""
                switch elementName {
                case "score-part":
                    currentScorePartId = attributeDict["id"]
                case "part":
                    let pid = attributeDict["id"] ?? "P\(parts.count + 1)"
                    let name = partNames[pid] ?? "Voz \(parts.count + 1)"
                    parts.append(RawPart(id: pid, name: name))
                    currentPartIdx = parts.count - 1
                case "measure":
                    currentMeasure = RawMeasure()
                case "attributes":
                    inAttributes = true
                case "time":
                    if inAttributes { inTime = true }
                case "clef":
                    if inAttributes { inClef = true }
                case "sound":
                    if let tStr = attributeDict["tempo"], let tVal = Double(tStr), tVal.isFinite {
                        bpm = max(48, min(180, Int(round(tVal))))
                    }
                case "note":
                    inNote = true
                    currentNote = RawNote(duration: max(1, divisions))
                case "chord":
                    if inNote { currentNote?.isChord = true }
                case "rest":
                    if inNote { currentNote?.isRest = true }
                case "unpitched":
                    if inNote { currentNote?.isUnpitched = true }
                case "tie":
                    if inNote, attributeDict["type"] == "stop" {
                        currentNote?.isTieStop = true
                    }
                default:
                    break
                }
            }

            func parser(_ parser: XMLParser, foundCharacters string: String) {
                textBuf += string
            }

            func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
                let trimmed = textBuf.trimmingCharacters(in: .whitespacesAndNewlines)
                switch elementName {
                case "work-title":
                    if !trimmed.isEmpty { workTitle = trimmed }
                case "part-name":
                    if let spid = currentScorePartId, !trimmed.isEmpty {
                        partNames[spid] = trimmed
                    }
                case "score-part":
                    currentScorePartId = nil
                case "divisions":
                    if inAttributes, let d = Int(trimmed), d > 0 { divisions = min(64, d) }
                case "beats":
                    if inTime, let b = Int(trimmed), b > 0 { timeBeats = b }
                case "beat-type":
                    if inTime, let bt = Int(trimmed), bt > 0 { timeBeatType = bt }
                case "sign":
                    if inClef, let pIdx = currentPartIdx, !trimmed.isEmpty {
                        parts[pIdx].clefSign = trimmed
                    }
                case "time":
                    inTime = false
                case "clef":
                    inClef = false
                case "attributes":
                    inAttributes = false
                case "step":
                    if inNote, !trimmed.isEmpty { currentNote?.step = trimmed.uppercased() }
                case "alter":
                    if inNote, let a = Double(trimmed), a.isFinite { currentNote?.alter = a }
                case "octave":
                    if inNote, let o = Int(trimmed) { currentNote?.octave = max(1, min(7, o)) }
                case "display-step":
                    if inNote, !trimmed.isEmpty { currentNote?.displayStep = trimmed.uppercased() }
                case "duration":
                    if inNote, let d = Int(trimmed), d > 0 { currentNote?.duration = d }
                case "note":
                    if let n = currentNote {
                        currentMeasure?.notes.append(n)
                    }
                    currentNote = nil
                    inNote = false
                case "measure":
                    if let pIdx = currentPartIdx, let m = currentMeasure {
                        parts[pIdx].measures.append(m)
                    }
                    currentMeasure = nil
                case "part":
                    currentPartIdx = nil
                default:
                    break
                }
                textBuf = ""
            }
        }

        let delegate = EnsembleMusicXMLDelegate()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = delegate
        guard parser.parse(), !delegate.parts.isEmpty else {
            return nil
        }

        let matchedMeter: EnsembleTimeSignature = {
            if let exact = EnsembleTimeSignature.allCases.first(where: { $0.beatsPerBar == delegate.timeBeats && $0.beatUnit == delegate.timeBeatType }) {
                return exact
            }
            return .fourFour
        }()

        let maxMeasures = delegate.parts.map { $0.measures.count }.max() ?? 4
        let barCount = max(4, min(16, maxMeasures))
        let subdivision: EnsembleSubdivision = .quarter
        let spb = max(1, subdivision.stepsPerBar(for: matchedMeter))
        let totalSteps = barCount * spb
        let stepQuarter = subdivision.stepQuarterBeats(for: matchedMeter)
        let stepDiv = max(1, Int(round(stepQuarter * Double(max(1, delegate.divisions)))))

        let maqam = allMaqamat.first(where: { $0.id == defaultMaqamId }) ?? allMaqamat[0]
        let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24
        let rootName = MicrotonalTheory.roots.first(where: { $0.id == defaultRootQ })?.label ?? "D"
        let barLabel = "\(maqam.name) \(rootName)"
        let bars: [TakhtBarIntiqal] = (0..<barCount).map {
            TakhtBarIntiqal(id: $0, maqamId: maqam.id, rootQ: defaultRootQ, label: barLabel, section: $0 == 0 ? .a : .none)
        }

        let stepBasePC: [String: Int] = ["C": 0, "D": 4, "E": 8, "F": 10, "G": 14, "A": 18, "B": 22]
        let panSlots: [Double] = [-0.42, 0.42, 0.0, -0.72, 0.72, -0.20, 0.20, 0.0]

        var importedTracks: [TakhtTrack] = []
        for (idx, part) in delegate.parts.prefix(8).enumerated() {
            let lowerName = part.name.lowercased()
            let hasUnpitched = part.measures.contains { m in m.notes.contains { $0.isUnpitched } }
            let isPerc = part.clefSign.lowercased() == "percussion" || hasUnpitched || lowerName.contains("darbuka") || lowerName.contains("perc") || lowerName.contains("riq")
            let isBass = !isPerc && (part.clefSign.uppercased() == "F" || lowerName.contains("bass") || lowerName.contains("baixo"))

            let role: TakhtTrackRole = isPerc ? .iqa : (isBass ? .bass : (lowerName.contains("ney") ? .ney : (lowerName.contains("viol") || lowerName.contains("kaman") || lowerName.contains("arco") ? .bowed : .oud)))
            let timbre: AcousticTimbre = isBass ? .fretlessBass : (lowerName.contains("ney") ? .ney : (lowerName.contains("qanun") ? .qanun : (lowerName.contains("viol") || lowerName.contains("kaman") ? .bowed : .oud)))
            let pan = panSlots[idx % panSlots.count]

            var stepNotes: [[EnsembleNoteEvent]] = Array(repeating: [], count: totalSteps)
            for bIdx in 0..<min(barCount, part.measures.count) {
                let measure = part.measures[bIdx]
                var cursorDiv = 0
                var lastNoteStep = bIdx * spb
                for raw in measure.notes {
                    let localStep = min(spb - 1, cursorDiv / stepDiv)
                    let targetStep = raw.isChord ? lastNoteStep : (bIdx * spb + localStep)
                    if !raw.isChord {
                        lastNoteStep = targetStep
                        cursorDiv += max(1, raw.duration)
                    }
                    guard !raw.isRest, targetStep >= 0, targetStep < totalSteps else { continue }

                    let durSteps = max(1, min(spb, Int(round(Double(raw.duration) / Double(stepDiv)))))
                    let art: EnsembleArticulation = raw.isTieStop ? .tied : .normal

                    if isPerc {
                        let deg = raw.displayStep == "F" ? 0 : (raw.displayStep == "C" ? 1 : 2)
                        stepNotes[targetStep].append(EnsembleNoteEvent(degree: deg, durationSteps: 1, velocity: 0.85, articulation: art))
                    } else {
                        let basePC = stepBasePC[raw.step] ?? 0
                        let alterQ = Int(round(raw.alter * 2.0))
                        let absQ = (raw.octave + 1) * 24 + basePC + alterQ
                        let relQ = ((absQ - defaultRootQ) % 24 + 24) % 24
                        var bestDeg = 0
                        var bestDeltaQ = 999
                        for (degIdx, stepQ) in steps24.enumerated() {
                            let rawDiff = relQ - stepQ
                            let wrapped = rawDiff > 12 ? rawDiff - 24 : (rawDiff < -12 ? rawDiff + 24 : rawDiff)
                            if abs(wrapped) < abs(bestDeltaQ) {
                                bestDeltaQ = wrapped
                                bestDeg = degIdx
                            }
                        }
                        let residualCents = max(-100.0, min(100.0, Double(bestDeltaQ) * 50.0))
                        let ev = EnsembleNoteEvent(
                            degree: bestDeg,
                            durationSteps: durSteps,
                            velocity: 0.85,
                            articulation: art,
                            centsOffset: abs(residualCents) >= 1.5 ? residualCents : 0.0
                        )
                        if !stepNotes[targetStep].contains(where: { $0.degree == bestDeg }) {
                            stepNotes[targetStep].append(ev)
                        }
                    }
                }
            }

            let stepDegrees: [Int?] = stepNotes.map { $0.first?.degree }
            let track = TakhtTrack(
                id: "xml_\(idx)_\(UUID().uuidString.prefix(5))",
                role: role,
                timbre: timbre,
                customName: part.name,
                octaveOffset: 0,
                volume: isPerc ? 0.84 : 0.86,
                pan: pan,
                depth: isPerc ? 0.50 : 0.35,
                humanizeAmount: 0.16,
                drumKitRaw: PercussionKitProfile.egyptianDarbuka.rawValue,
                muted: false,
                solo: false,
                stepDegrees: stepDegrees,
                stepNotes: stepNotes
            )
            importedTracks.append(track)
        }

        let cleanTitle = delegate.workTitle
            .replacingOccurrences(of: "Sayr Ensemble — ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return EnsembleProjectDocument(
            title: cleanTitle.isEmpty ? "Importado MusicXML" : cleanTitle,
            selectedPresetId: "musicxml_import",
            bpm: delegate.bpm,
            timeSignature: matchedMeter,
            subdivision: subdivision,
            barCount: barCount,
            loopEnabled: false,
            loopStartBar: 0,
            loopEndBar: max(0, barCount - 1),
            globalHumanize: 0.16,
            bars: bars,
            tracks: importedTracks
        )
    }

    // MARK: - 4. Printable Vector PDF Traditional Microtonal Staff Score (Tier 4 #15)

    public static func renderMicrotonalStaffPDF(
        title: String,
        bpm: Int,
        timeSignature: EnsembleTimeSignature,
        subdivision: EnsembleSubdivision,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        allMaqamat: [MaqamDefinition]
    ) -> Data? {
        guard !tracks.isEmpty, !bars.isEmpty else { return nil }
        let pageW: CGFloat = 842.0 // A4 Landscape
        let pageH: CGFloat = 595.0
        var mediaBox = CGRect(x: 0, y: 0, width: pageW, height: pageH)

        let pdfData = NSMutableData()
        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }

        drawMicrotonalStaffPages(
            into: ctx,
            title: title,
            bpm: bpm,
            timeSignature: timeSignature,
            subdivision: subdivision,
            bars: bars,
            tracks: tracks,
            allMaqamat: allMaqamat
        )

        ctx.closePDF()
        return pdfData as Data
    }

    /// Shared landscape A4 microtonal staff page renderer reused by both standalone PDF score and Unified Study Workbook PDF.
    public static func drawMicrotonalStaffPages(
        into ctx: CGContext,
        title: String,
        bpm: Int,
        timeSignature: EnsembleTimeSignature,
        subdivision: EnsembleSubdivision,
        bars: [TakhtBarIntiqal],
        tracks: [TakhtTrack],
        allMaqamat: [MaqamDefinition]
    ) {
        guard !tracks.isEmpty, !bars.isEmpty else { return }
        let pageW: CGFloat = 842.0 // A4 Landscape
        let pageH: CGFloat = 595.0
        let pageBox = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let pageInfo: CFDictionary = [
            kCGPDFContextMediaBox as String: NSValue(rect: NSRect(origin: pageBox.origin, size: pageBox.size))
        ] as CFDictionary

        let spb = max(1, subdivision.stepsPerBar(for: timeSignature))
        let barsPerPage = 4
        let totalPages = max(1, Int(ceil(Double(bars.count) / Double(barsPerPage))))

        let marginX: CGFloat = 44.0
        let leftHeaderW: CGFloat = 92.0
        let scoreW = pageW - marginX * 2 - leftHeaderW

        for page in 0..<totalPages {
            let startBar = page * barsPerPage
            let endBar = min(bars.count, startBar + barsPerPage)
            let visibleBars = endBar - startBar

            ctx.beginPDFPage(pageInfo)
            let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: true)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = nsCtx

            // Flip coordinate system to top-down for clean typography
            ctx.saveGState()
            ctx.translateBy(x: 0, y: pageH)
            ctx.scaleBy(x: 1, y: -1)

            // Warm paper background
            NSColor(calibratedRed: 0.99, green: 0.985, blue: 0.97, alpha: 1.0).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: pageW, height: pageH))

            // Title Header
            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: NSFont(name: "Georgia-Bold", size: 17) ?? NSFont.boldSystemFont(ofSize: 17),
                .foregroundColor: NSColor(calibratedWhite: 0.12, alpha: 1.0)
            ]
            let subAttr: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 9.5, weight: .medium),
                .foregroundColor: NSColor(calibratedWhite: 0.36, alpha: 1.0)
            ]
            NSString(string: "Sayr Ensemble · \(title)").draw(at: CGPoint(x: marginX, y: 26), withAttributes: titleAttr)
            NSString(string: "\(timeSignature.rawValue) · \(bpm) BPM · 24-TET · Compassos \(startBar + 1)–\(endBar) de \(bars.count) (Pág. \(page + 1)/\(totalPages))")
                .draw(at: CGPoint(x: marginX, y: 48), withAttributes: subAttr)

            // Bar headers (Section + Maqam)
            let barW = scoreW / CGFloat(max(1, visibleBars))
            for localB in 0..<visibleBars {
                let bIdx = startBar + localB
                let bar = bars[bIdx]
                let bx = marginX + leftHeaderW + CGFloat(localB) * barW
                let secTag = bar.section != .none ? "[\(bar.section.shortLabel)] " : ""
                let hdr = "\(secTag)C\(bIdx + 1) · \(bar.label)"
                NSString(string: hdr).draw(
                    at: CGPoint(x: bx + 4, y: 74),
                    withAttributes: [
                        .font: NSFont.systemFont(ofSize: 9.5, weight: .semibold),
                        .foregroundColor: NSColor(calibratedRed: 0.45, green: 0.30, blue: 0.10, alpha: 1.0)
                    ]
                )
            }

            // Staff systems per track
            let topStart: CGFloat = 104.0
            let availH = pageH - topStart - 36.0
            let rowH = min(84.0, availH / CGFloat(max(1, tracks.count)))

            for (tIdx, tr) in tracks.enumerated() {
                let yTop = topStart + CGFloat(tIdx) * rowH
                let staffTop = yTop + 14.0
                let lineGap: CGFloat = 6.5

                // Track Name + Clef indicator
                let nameAttr: [NSAttributedString.Key: Any] = [
                    .font: NSFont.systemFont(ofSize: 9.5, weight: .bold),
                    .foregroundColor: NSColor(calibratedWhite: 0.14, alpha: 1.0)
                ]
                NSString(string: tr.displayName).draw(
                    in: CGRect(x: marginX, y: staffTop + 4, width: leftHeaderW - 8, height: 24),
                    withAttributes: nameAttr
                )
                let clefStr = tr.isPercussion ? "Perc" : (tr.family == .bass ? "Clave Fá" : "Clave Sol")
                NSString(string: clefStr).draw(
                    at: CGPoint(x: marginX, y: staffTop + 20),
                    withAttributes: [
                        .font: NSFont.monospacedSystemFont(ofSize: 7.5, weight: .regular),
                        .foregroundColor: NSColor(calibratedWhite: 0.45, alpha: 1.0)
                    ]
                )

                // Draw 5 staff lines
                NSColor(calibratedWhite: 0.25, alpha: 0.72).setStroke()
                ctx.setLineWidth(0.7)
                for l in 0..<5 {
                    let ly = staffTop + CGFloat(l) * lineGap
                    ctx.move(to: CGPoint(x: marginX + leftHeaderW, y: ly))
                    ctx.addLine(to: CGPoint(x: marginX + leftHeaderW + scoreW, y: ly))
                }
                ctx.strokePath()

                // Draw barlines & notes
                for localB in 0..<visibleBars {
                    let bIdx = startBar + localB
                    let bar = bars[bIdx]
                    let bx = marginX + leftHeaderW + CGFloat(localB) * barW
                    let maqam = allMaqamat.first(where: { $0.id == bar.maqamId }) ?? allMaqamat[0]
                    let steps24 = maqam.steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : maqam.steps24

                    // Barline
                    NSColor(calibratedWhite: 0.2, alpha: 0.85).setStroke()
                    ctx.setLineWidth(0.9)
                    ctx.move(to: CGPoint(x: bx, y: staffTop))
                    ctx.addLine(to: CGPoint(x: bx, y: staffTop + lineGap * 4))
                    ctx.strokePath()

                    let stepW = barW / CGFloat(spb)
                    for localS in 0..<spb {
                        let sIdx = bIdx * spb + localS
                        let notes = tr.notes(at: sIdx)
                        guard !notes.isEmpty else { continue }
                        let nx = bx + (CGFloat(localS) + 0.5) * stepW

                        for ev in notes {
                            let ny: CGFloat
                            let accGlyph: String
                            if tr.isPercussion {
                                ny = staffTop + CGFloat(3 - min(2, ev.degree)) * lineGap
                                accGlyph = ev.degree == 0 ? "D" : (ev.degree == 1 ? "T" : "K")
                            } else {
                                let absQ = tr.effectiveOctaveBaseQ + bar.rootQ + steps24[ev.degree % steps24.count]
                                let diatonicPos = staffDiatonicOffset(absQ: absQ, isBassClef: tr.family == .bass)
                                // Middle line (line 2) is offset 0
                                ny = staffTop + 2 * lineGap - CGFloat(diatonicPos) * (lineGap * 0.5)
                                accGlyph = quarterToneAccidentalGlyph(absQ: absQ)
                            }
                            let clampedY = max(staffTop - 10, min(staffTop + lineGap * 4 + 10, ny))

                            // Notehead
                            NSColor(calibratedWhite: 0.1, alpha: 1.0).setFill()
                            ctx.fillEllipse(in: CGRect(x: nx - 3.6, y: clampedY - 2.6, width: 7.2, height: 5.2))

                            // Stem
                            NSColor(calibratedWhite: 0.1, alpha: 1.0).setStroke()
                            ctx.setLineWidth(0.85)
                            ctx.move(to: CGPoint(x: nx + 3.2, y: clampedY))
                            ctx.addLine(to: CGPoint(x: nx + 3.2, y: clampedY - 16.0))
                            ctx.strokePath()

                            // Accidental / Stroke glyph
                            if !accGlyph.isEmpty {
                                NSString(string: accGlyph).draw(
                                    at: CGPoint(x: nx - 12.5, y: clampedY - 6.0),
                                    withAttributes: [
                                        .font: NSFont.systemFont(ofSize: 8.5, weight: .bold),
                                        .foregroundColor: accGlyph == "d" || accGlyph == "‡"
                                            ? NSColor(calibratedRed: 0.72, green: 0.22, blue: 0.18, alpha: 1.0)
                                            : NSColor(calibratedWhite: 0.15, alpha: 1.0)
                                    ]
                                )
                            }

                            // Articulation glyph
                            if !ev.articulation.glyph.isEmpty {
                                NSString(string: ev.articulation.glyph).draw(
                                    at: CGPoint(x: nx - 3, y: clampedY - 25.0),
                                    withAttributes: [
                                        .font: NSFont.systemFont(ofSize: 8.0, weight: .bold),
                                        .foregroundColor: NSColor(calibratedRed: 0.45, green: 0.30, blue: 0.10, alpha: 1.0)
                                    ]
                                )
                            }
                        }
                    }
                }

                // Closing barline
                let rightX = marginX + leftHeaderW + scoreW
                ctx.setLineWidth(1.4)
                ctx.move(to: CGPoint(x: rightX, y: staffTop))
                ctx.addLine(to: CGPoint(x: rightX, y: staffTop + lineGap * 4))
                ctx.strokePath()
            }

            ctx.restoreGState()
            NSGraphicsContext.restoreGraphicsState()
            ctx.endPDFPage()
        }
    }

    /// Maps a 24-TET quarter-tone to diatonic staff steps relative to the middle line (B4 for treble, D3 for bass).
    public static func staffDiatonicOffset(absQ: Int, isBassClef: Bool) -> Int {
        let diatonicPC: [Int] = [0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 6]
        let pc = ((absQ % 24) + 24) % 24
        let octave = (absQ / 24) - 1
        let absDiatonic = octave * 7 + diatonicPC[pc]
        let centerDiatonic = isBassClef ? (3 * 7 + 1) : (4 * 7 + 6) // D3 or B4
        return absDiatonic - centerDiatonic
    }

    public static func quarterToneAccidentalGlyph(absQ: Int) -> String {
        let pc = ((absQ % 24) + 24) % 24
        switch pc {
        case 1, 5, 9, 11, 15, 19, 23: return "‡" // quarter-sharp
        case 3, 7, 13, 17, 21: return "d"        // half-flat (koron/sika)
        case 2, 12: return "♯"
        case 6, 16, 20: return "♭"
        default: return ""
        }
    }
}
