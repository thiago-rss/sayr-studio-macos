import Foundation

public struct MotifStep: Identifiable, Codable, Hashable {
    public let id: UUID
    /// Quarter-tone offset relative to current rootQ (can be negative or >24)
    public var offsetQ: Int
    /// Beat duration (0.5 = eighth, 1.0 = quarter, 1.5 = dotted quarter, 2.0 = half)
    public var beats: Double
    public var velocity: Double

    public init(offsetQ: Int, beats: Double = 1.0, velocity: Double = 0.85) {
        self.id = UUID()
        self.offsetQ = offsetQ
        self.beats = beats
        self.velocity = velocity
    }

    public var durationGlyph: String {
        if beats <= 0.55 { return "♪" }
        if beats <= 1.15 { return "♩" }
        if beats <= 1.65 { return "♩." }
        return "𝅗𝅥"
    }
}

/// Standard MIDI File (SMF Format 0) with 14-bit Microtonal Pitch Bend + MusicXML 4.0 Quarter-Tone Exporter
public enum MotifExporter {

    // MARK: - Standard MIDI File (.mid) with ±2 Semitone Microtonal Pitch Bend

    public static func exportMIDI(
        steps: [MotifStep],
        rootQ: Int,
        bpm: Int,
        temperament: TemperamentProfile,
        title: String
    ) -> Data {
        let ppq: UInt16 = 480
        var track = Data()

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

        // Track name meta-event
        let nameBytes = Array(title.utf8)
        appendVLQ(0, to: &track)
        track.append(contentsOf: [0xFF, 0x03])
        appendVLQ(UInt32(nameBytes.count), to: &track)
        track.append(contentsOf: nameBytes)

        // Tempo meta-event (microseconds per quarter note)
        let usPerBeat = UInt32(60_000_000 / max(40, min(220, bpm)))
        appendVLQ(0, to: &track)
        track.append(contentsOf: [
            0xFF, 0x51, 0x03,
            UInt8((usPerBeat >> 16) & 0xFF),
            UInt8((usPerBeat >> 8) & 0xFF),
            UInt8(usPerBeat & 0xFF)
        ])

        // Program Change: Acoustic Guitar / Oud-like nylon (GM 24)
        appendVLQ(0, to: &track)
        track.append(contentsOf: [0xC0, 24])

        let baseQ = 120 + rootQ // C4 = 120 (MIDI 60 * 2)
        for step in steps {
            let absQ = baseQ + step.offsetQ
            let extraCents = temperament.centsOffset(forRelativeQ: step.offsetQ)
            let totalSemitones = (Double(absQ) / 2.0) + (extraCents / 100.0)
            let midiNote = UInt8(max(24, min(108, Int(round(totalSemitones)))))
            let bendSemitones = totalSemitones - Double(midiNote) // -0.5 .. +0.5 typically
            // Standard GM pitch bend range is ±2 semitones (8192 = center)
            let bendVal = max(0, min(16383, Int(round(8192.0 + (bendSemitones / 2.0) * 8192.0))))
            let lsb = UInt8(bendVal & 0x7F)
            let msb = UInt8((bendVal >> 7) & 0x7F)
            let vel = UInt8(max(20, min(127, Int(round(step.velocity * 120.0)))))
            let durTicks = UInt32(max(60, Int(round(step.beats * Double(ppq)))))

            // Pitch Bend before Note On
            appendVLQ(0, to: &track)
            track.append(contentsOf: [0xE0, lsb, msb])

            // Note On
            appendVLQ(0, to: &track)
            track.append(contentsOf: [0x90, midiNote, vel])

            // Note Off
            appendVLQ(durTicks, to: &track)
            track.append(contentsOf: [0x80, midiNote, 0])
        }

        // End of Track
        appendVLQ(0, to: &track)
        track.append(contentsOf: [0xFF, 0x2F, 0x00])

        // Assemble SMF Header + MTrk
        var file = Data()
        file.append(contentsOf: "MThd".utf8)
        file.append(contentsOf: [0x00, 0x00, 0x00, 0x06]) // Header length = 6
        file.append(contentsOf: [0x00, 0x00])             // Format 0
        file.append(contentsOf: [0x00, 0x01])             // 1 track
        file.append(contentsOf: [UInt8((ppq >> 8) & 0xFF), UInt8(ppq & 0xFF)])

        file.append(contentsOf: "MTrk".utf8)
        let len = UInt32(track.count)
        file.append(contentsOf: [
            UInt8((len >> 24) & 0xFF),
            UInt8((len >> 16) & 0xFF),
            UInt8((len >> 8) & 0xFF),
            UInt8(len & 0xFF)
        ])
        file.append(track)
        return file
    }

    // MARK: - MusicXML 4.0 (.musicxml) with Quarter-Tone Microtonal <alter>

    public static func exportMusicXML(
        steps: [MotifStep],
        rootQ: Int,
        bpm: Int,
        title: String,
        maqamName: String
    ) -> String {
        let baseQ = 120 + rootQ
        let divisions = 4 // 1 quarter note = 4 divisions

        // Map 24-TET pitch class to (step, alter, accidental)
        let pitchMap: [(step: String, alter: Double, acc: String?)] = [
            ("C", 0.0, nil),
            ("C", 0.5, "quarter-sharp"),
            ("C", 1.0, "sharp"),
            ("D", -0.5, "quarter-flat"),
            ("D", 0.0, nil),
            ("D", 0.5, "quarter-sharp"),
            ("E", -1.0, "flat"),
            ("E", -0.5, "quarter-flat"),
            ("E", 0.0, nil),
            ("E", 0.5, "quarter-sharp"),
            ("F", 0.0, nil),
            ("F", 0.5, "quarter-sharp"),
            ("F", 1.0, "sharp"),
            ("G", -0.5, "quarter-flat"),
            ("G", 0.0, nil),
            ("G", 0.5, "quarter-sharp"),
            ("A", -1.0, "flat"),
            ("A", -0.5, "quarter-flat"),
            ("A", 0.0, nil),
            ("A", 0.5, "quarter-sharp"),
            ("B", -1.0, "flat"),
            ("B", -0.5, "quarter-flat"),
            ("B", 0.0, nil),
            ("B", 0.5, "quarter-sharp")
        ]

        var notesXML = ""
        for step in steps {
            let absQ = baseQ + step.offsetQ
            let pc = ((absQ % 24) + 24) % 24
            let octave = (absQ / 24) - 1
            let mapped = pitchMap[pc]
            let durDiv = max(1, Int(round(step.beats * Double(divisions))))
            let typeStr = step.beats <= 0.6 ? "eighth" : (step.beats <= 1.4 ? "quarter" : "half")

            notesXML += "      <note>\n"
            notesXML += "        <pitch>\n"
            notesXML += "          <step>\(mapped.step)</step>\n"
            if abs(mapped.alter) > 0.01 {
                notesXML += "          <alter>\(mapped.alter)</alter>\n"
            }
            notesXML += "          <octave>\(octave)</octave>\n"
            notesXML += "        </pitch>\n"
            notesXML += "        <duration>\(durDiv)</duration>\n"
            notesXML += "        <type>\(typeStr)</type>\n"
            if let acc = mapped.acc {
                notesXML += "        <accidental>\(acc)</accidental>\n"
            }
            notesXML += "      </note>\n"
        }

        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE score-partwise PUBLIC "-//Recordare//DTD MusicXML 4.0 Partwise//EN"
          "http://www.musicxml.org/dtds/partwise.dtd">
        <score-partwise version="4.0">
          <work>
            <work-title>\(title) — Maqam \(maqamName)</work-title>
          </work>
          <identification>
            <creator type="composer">Sayr Studio macOS</creator>
          </identification>
          <part-list>
            <score-part id="P1">
              <part-name>Oud / 24-TET</part-name>
            </score-part>
          </part-list>
          <part id="P1">
            <measure number="1">
              <attributes>
                <divisions>\(divisions)</divisions>
                <key><fifths>0</fifths></key>
                <time><beats>4</beats><beat-type>4</beat-type></time>
                <clef><sign>G</sign><line>2</line></clef>
              </attributes>
              <direction placement="above">
                <sound tempo="\(bpm)"/>
              </direction>
        \(notesXML)    </measure>
          </part>
        </score-partwise>
        """
    }

    // MARK: - General MIDI Percussion Export (Channel 10) for Iqa' Studio

    public static func exportIqaMIDI(
        beats: [IqaBeatKind],
        polyrhythmLayer: Int,
        bpm: Int,
        bars: Int = 4,
        title: String
    ) -> Data {
        let ppq: UInt16 = 480
        let stepTicks: UInt32 = 240
        var track = Data()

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

        let nameBytes = Array(title.utf8)
        appendVLQ(0, to: &track)
        track.append(contentsOf: [0xFF, 0x03])
        appendVLQ(UInt32(nameBytes.count), to: &track)
        track.append(contentsOf: nameBytes)

        let usPerBeat = UInt32(60_000_000 / max(40, min(220, bpm)))
        appendVLQ(0, to: &track)
        track.append(contentsOf: [
            0xFF, 0x51, 0x03,
            UInt8((usPerBeat >> 16) & 0xFF),
            UInt8((usPerBeat >> 8) & 0xFF),
            UInt8(usPerBeat & 0xFF)
        ])

        var pendingDelta: UInt32 = 0
        for _ in 0..<max(1, bars) {
            for (idx, kind) in beats.enumerated() {
                let note: UInt8?
                let vel: UInt8
                switch kind {
                case .dum: note = 64; vel = 112
                case .tak: note = 60; vel = 96
                case .ka: note = 76; vel = 82
                case .rest: note = nil; vel = 0
                }

                let playRiqq = (polyrhythmLayer == 1)
                    || (polyrhythmLayer == 2 && idx % 2 == 1)
                    || (polyrhythmLayer == 3 && idx % 3 == 0)

                if let n = note {
                    appendVLQ(pendingDelta, to: &track)
                    track.append(contentsOf: [0x99, n, vel])
                    pendingDelta = 0
                }
                if playRiqq {
                    appendVLQ(pendingDelta, to: &track)
                    track.append(contentsOf: [0x99, 54, 74])
                    pendingDelta = 0
                }

                let gate: UInt32 = 120
                if let n = note {
                    appendVLQ(gate, to: &track)
                    track.append(contentsOf: [0x89, n, 0])
                    if playRiqq {
                        appendVLQ(0, to: &track)
                        track.append(contentsOf: [0x89, 54, 0])
                    }
                    pendingDelta = stepTicks - gate
                } else if playRiqq {
                    appendVLQ(gate, to: &track)
                    track.append(contentsOf: [0x89, 54, 0])
                    pendingDelta = stepTicks - gate
                } else {
                    pendingDelta += stepTicks
                }
            }
        }

        appendVLQ(pendingDelta, to: &track)
        track.append(contentsOf: [0xFF, 0x2F, 0x00])

        var file = Data()
        file.append(contentsOf: "MThd".utf8)
        file.append(contentsOf: [0x00, 0x00, 0x00, 0x06, 0x00, 0x00, 0x00, 0x01, UInt8((ppq >> 8) & 0xFF), UInt8(ppq & 0xFF)])
        file.append(contentsOf: "MTrk".utf8)
        let len = UInt32(track.count)
        file.append(contentsOf: [UInt8((len >> 24) & 0xFF), UInt8((len >> 16) & 0xFF), UInt8((len >> 8) & 0xFF), UInt8(len & 0xFF)])
        file.append(track)
        return file
    }

    // MARK: - Frente 5: Multi-Track Standard MIDI File (SMF Format 1) Session Export (Tempo + Iqa' Ch10 + Microtonal Looper Tracks)

    public static func exportStudioSessionMIDI(
        looperTracks: [LooperTrack],
        beats: [IqaBeatKind],
        polyrhythmLayer: Int,
        rootQ: Int,
        bpm: Int,
        temperament: TemperamentProfile,
        cycles: Int = 4,
        title: String
    ) -> Data {
        let ppq: UInt16 = 480
        let stepTicks: UInt32 = 240
        let gate: UInt32 = 120
        let totalCycles = max(1, cycles)
        let cycleSteps = max(4, beats.count)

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

        var tracks: [Data] = []

        // Track 0: Conductor (Title + Tempo)
        var conductor = Data()
        let titleBytes = Array(title.utf8)
        appendVLQ(0, to: &conductor)
        conductor.append(contentsOf: [0xFF, 0x03])
        appendVLQ(UInt32(titleBytes.count), to: &conductor)
        conductor.append(contentsOf: titleBytes)
        let usPerBeat = UInt32(60_000_000 / max(40, min(220, bpm)))
        appendVLQ(0, to: &conductor)
        conductor.append(contentsOf: [
            0xFF, 0x51, 0x03,
            UInt8((usPerBeat >> 16) & 0xFF),
            UInt8((usPerBeat >> 8) & 0xFF),
            UInt8(usPerBeat & 0xFF)
        ])
        appendVLQ(0, to: &conductor)
        conductor.append(contentsOf: [0xFF, 0x2F, 0x00])
        tracks.append(wrapMTrk(conductor))

        // Track 1: Iqa' Percussion on Channel 10 (0x99 / 0x89)
        var perc = Data()
        let percName = Array("Iqa' Percussion".utf8)
        appendVLQ(0, to: &perc)
        perc.append(contentsOf: [0xFF, 0x03])
        appendVLQ(UInt32(percName.count), to: &perc)
        perc.append(contentsOf: percName)

        var pendingDelta: UInt32 = 0
        for _ in 0..<totalCycles {
            for (idx, kind) in beats.enumerated() {
                let note: UInt8?
                let vel: UInt8
                switch kind {
                case .dum: note = 64; vel = 112
                case .tak: note = 60; vel = 96
                case .ka: note = 76; vel = 82
                case .rest: note = nil; vel = 0
                }
                let playRiqq = (polyrhythmLayer == 1)
                    || (polyrhythmLayer == 2 && idx % 2 == 1)
                    || (polyrhythmLayer == 3 && idx % 3 == 0)

                if let n = note {
                    appendVLQ(pendingDelta, to: &perc)
                    perc.append(contentsOf: [0x99, n, vel])
                    pendingDelta = 0
                }
                if playRiqq {
                    appendVLQ(pendingDelta, to: &perc)
                    perc.append(contentsOf: [0x99, 54, 74])
                    pendingDelta = 0
                }

                if let n = note {
                    appendVLQ(gate, to: &perc)
                    perc.append(contentsOf: [0x89, n, 0])
                    if playRiqq {
                        appendVLQ(0, to: &perc)
                        perc.append(contentsOf: [0x89, 54, 0])
                    }
                    pendingDelta = stepTicks - gate
                } else if playRiqq {
                    appendVLQ(gate, to: &perc)
                    perc.append(contentsOf: [0x89, 54, 0])
                    pendingDelta = stepTicks - gate
                } else {
                    pendingDelta += stepTicks
                }
            }
        }
        appendVLQ(pendingDelta, to: &perc)
        perc.append(contentsOf: [0xFF, 0x2F, 0x00])
        tracks.append(wrapMTrk(perc))

        // Tracks 2..N: Microtonal Looper Tracks (14-bit ±2st pitch bend per note, Ch 0..3)
        let anySolo = looperTracks.contains { $0.isSolo }
        let activeTracks = looperTracks.filter { !$0.events.isEmpty && !$0.isMuted && (!anySolo || $0.isSolo) }
        for (chIdx, tr) in activeTracks.enumerated() {
            let ch = UInt8(min(3, chIdx))
            var tData = Data()
            let tName = Array(tr.name.utf8)
            appendVLQ(0, to: &tData)
            tData.append(contentsOf: [0xFF, 0x03])
            appendVLQ(UInt32(tName.count), to: &tData)
            tData.append(contentsOf: tName)

            let gmProg: UInt8
            switch tr.timbreId.lowercased() {
            case "qanun": gmProg = 15
            case "ney": gmProg = 73
            case "sarod", "bass", "acoustic_bass": gmProg = 32
            default: gmProg = 24
            }
            appendVLQ(0, to: &tData)
            tData.append(contentsOf: [0xC0 | ch, gmProg])

            struct TimedMidiEvent {
                let tick: UInt32
                let order: Int
                let bytes: [UInt8]
            }
            var timedEvents: [TimedMidiEvent] = []
            let mult = max(1, tr.cycleMultiplier)
            let totalTrackSteps = cycleSteps * mult

            for c in 0..<totalCycles {
                for step in 0..<cycleSteps {
                    let trackStep = (c % mult) * cycleSteps + step
                    let tick = UInt32(c * cycleSteps + step) * stepTicks
                    for ev in tr.events where (ev.stepIndex % totalTrackSteps) == trackStep {
                        let relQ = ev.quarterTone - (120 + rootQ)
                        let extraCents = temperament.centsOffset(forRelativeQ: relQ)
                        let totalSemitones = (Double(ev.quarterTone) / 2.0) + (extraCents / 100.0)
                        let midiNote = UInt8(max(24, min(108, Int(round(totalSemitones)))))
                        let bendSemitones = totalSemitones - Double(midiNote)
                        let bendVal = max(0, min(16383, Int(round(8192.0 + (bendSemitones / 2.0) * 8192.0))))
                        let lsb = UInt8(bendVal & 0x7F)
                        let msb = UInt8((bendVal >> 7) & 0x7F)
                        let vel = UInt8(max(20, min(127, Int(round(ev.velocity * tr.volume * 118.0)))))
                        let durTicks = UInt32(max(90, Int(round(ev.durationBeats * Double(ppq)))))

                        timedEvents.append(TimedMidiEvent(tick: tick, order: 0, bytes: [0xE0 | ch, lsb, msb]))
                        timedEvents.append(TimedMidiEvent(tick: tick, order: 1, bytes: [0x90 | ch, midiNote, vel]))
                        timedEvents.append(TimedMidiEvent(tick: tick + durTicks, order: 0, bytes: [0x80 | ch, midiNote, 0]))
                    }
                }
            }

            timedEvents.sort { ($0.tick, $0.order) < ($1.tick, $1.order) }
            var lastTick: UInt32 = 0
            for item in timedEvents {
                let delta = item.tick >= lastTick ? (item.tick - lastTick) : 0
                appendVLQ(delta, to: &tData)
                tData.append(contentsOf: item.bytes)
                lastTick = item.tick
            }
            appendVLQ(0, to: &tData)
            tData.append(contentsOf: [0xFF, 0x2F, 0x00])
            tracks.append(wrapMTrk(tData))
        }

        // Assemble SMF Format 1 Header + all MTrk chunks
        let trackCount = UInt16(tracks.count)
        var file = Data()
        file.append(contentsOf: "MThd".utf8)
        file.append(contentsOf: [
            0x00, 0x00, 0x00, 0x06,
            0x00, 0x01, // SMF Format 1
            UInt8((trackCount >> 8) & 0xFF), UInt8(trackCount & 0xFF),
            UInt8((ppq >> 8) & 0xFF), UInt8(ppq & 0xFF)
        ])
        for trk in tracks {
            file.append(trk)
        }
        return file
    }
}
