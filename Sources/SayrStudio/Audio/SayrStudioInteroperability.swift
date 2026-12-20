import Foundation

// MARK: - v40.0.0 · ODDSound MTS-ESP Compatible Microtonal Table & Ableton Link-Style Phase Sync

/// 128-note microtonal frequency table compatible with ODDSound MTS-ESP IPC & MIDI Tuning Standard (MTS) Bulk Dump.
public struct SayrMTSESPTuningTable: Sendable, Equatable {
    public let name: String
    public let a4Hz: Double
    public let frequenciesHz: [Double] // exactly 128 entries (MIDI 0..127)

    public init(name: String, a4Hz: Double = 440.0, centsByPitchClass24: [Double]? = nil, quarterToneOffsets: [Int: Double] = [:]) {
        self.name = String(name.prefix(16))
        self.a4Hz = max(400.0, min(480.0, a4Hz.isFinite ? a4Hz : 440.0))
        var freqs = [Double](repeating: 440.0, count: 128)
        for note in 0..<128 {
            let baseSemis = Double(note - 69)
            var extraCents = 0.0
            if let table = centsByPitchClass24, table.count >= 12 {
                let pc = note % 12
                let idx = table.count == 24 ? (pc * 2) : pc
                extraCents = table[idx].isFinite ? table[idx] : 0.0
            }
            if let qOffset = quarterToneOffsets[note % 12], qOffset.isFinite {
                extraCents += qOffset
            }
            let totalSemis = baseSemis + (extraCents / 100.0)
            freqs[note] = max(8.1757989156, min(13289.75, self.a4Hz * pow(2.0, totalSemis / 12.0)))
        }
        self.frequenciesHz = freqs
    }

    public func frequency(forMidiNote note: Int) -> Double {
        let idx = max(0, min(127, note))
        return frequenciesHz[idx]
    }

    public func centsDeviationFrom12TET(forMidiNote note: Int) -> Double {
        let idx = max(0, min(127, note))
        let f12 = a4Hz * pow(2.0, Double(idx - 69) / 12.0)
        guard f12 > 0, frequenciesHz[idx] > 0 else { return 0.0 }
        return 1200.0 * log2(frequenciesHz[idx] / f12)
    }

    /// Encodes a standard 408-byte MIDI Tuning Standard (MTS) Bulk Tuning Dump SysEx (F0 7E 7F 08 01 ... F7).
    public func encodeMTSBulkDumpSysEx(programNumber: UInt8 = 0) -> Data {
        var bytes: [UInt8] = [0xF0, 0x7E, 0x7F, 0x08, 0x01, programNumber & 0x7F]
        let paddedName = name.padding(toLength: 16, withPad: " ", startingAt: 0)
        for ch in paddedName.utf8.prefix(16) {
            bytes.append(ch & 0x7F)
        }
        for note in 0..<128 {
            let freq = frequency(forMidiNote: note)
            let midiFloat = max(0.0, min(127.9999, 69.0 + 12.0 * log2(freq / 440.0)))
            let semitone = UInt8(floor(midiFloat)) & 0x7F
            let frac = midiFloat - floor(midiFloat)
            let ticks14 = min(16383, max(0, Int(round(frac * 16384.0))))
            let msb = UInt8((ticks14 >> 7) & 0x7F)
            let lsb = UInt8(ticks14 & 0x7F)
            bytes.append(semitone)
            bytes.append(msb)
            bytes.append(lsb)
        }
        var checksum: UInt8 = 0
        for b in bytes.dropFirst() {
            checksum ^= b
        }
        bytes.append(checksum & 0x7F)
        bytes.append(0xF7)
        return Data(bytes)
    }
}

/// Thread-safe MTS-ESP master state container for live DAW / synth retuning.
public final class SayrMTSESPMasterBridge: @unchecked Sendable {
    private let lock = NSLock()
    private var activeTable: SayrMTSESPTuningTable

    public init(initialTable: SayrMTSESPTuningTable = SayrMTSESPTuningTable(name: "Sayr 24-TET")) {
        self.activeTable = initialTable
    }

    public func publish(_ table: SayrMTSESPTuningTable) {
        lock.lock()
        activeTable = table
        lock.unlock()
    }

    public func currentTable() -> SayrMTSESPTuningTable {
        lock.lock()
        defer { lock.unlock() }
        return activeTable
    }

    public func retuneNote(_ midiNote: Int) -> Double {
        currentTable().frequency(forMidiNote: midiNote)
    }
}

/// Ableton Link-compatible continuous beat/phase timeline supporting asymmetric Iqa' quantums (4, 7, 9, 10).
public struct SayrTempoPhaseLink: Sendable, Equatable {
    public private(set) var tempoBPM: Double
    public private(set) var quantum: Double
    private var anchorTimeSec: Double
    private var anchorBeat: Double

    public init(tempoBPM: Double = 96.0, quantum: Double = 4.0, anchorTimeSec: Double = 0.0, anchorBeat: Double = 0.0) {
        self.tempoBPM = max(30.0, min(260.0, tempoBPM.isFinite ? tempoBPM : 96.0))
        self.quantum = max(1.0, min(32.0, quantum.isFinite ? quantum : 4.0))
        self.anchorTimeSec = anchorTimeSec.isFinite ? anchorTimeSec : 0.0
        self.anchorBeat = anchorBeat.isFinite ? anchorBeat : 0.0
    }

    public func beat(atTime timeSec: Double) -> Double {
        let elapsed = max(0.0, timeSec - anchorTimeSec)
        return anchorBeat + elapsed * (tempoBPM / 60.0)
    }

    public func phase(atTime timeSec: Double) -> Double {
        let b = beat(atTime: timeSec)
        let rem = b.truncatingRemainder(dividingBy: quantum)
        return rem < 0 ? rem + quantum : rem
    }

    public mutating func setTempo(_ nextBPM: Double, atTime timeSec: Double) {
        let current = beat(atTime: timeSec)
        anchorBeat = current
        anchorTimeSec = timeSec
        tempoBPM = max(30.0, min(260.0, nextBPM.isFinite ? nextBPM : tempoBPM))
    }

    public mutating func setQuantum(_ nextQuantum: Double) {
        quantum = max(1.0, min(32.0, nextQuantum.isFinite ? nextQuantum : quantum))
    }

    /// Encodes a compact UDP Link-style peer sync beacon (`SAYR_LINK_V1|bpm|quantum|beat`).
    public func encodeBeacon(atTime timeSec: Double) -> Data {
        let payload = String(format: "SAYR_LINK_V1|%.3f|%.2f|%.6f", tempoBPM, quantum, beat(atTime: timeSec))
        return Data(payload.utf8)
    }

    public static func decodeBeacon(_ data: Data) -> (tempoBPM: Double, quantum: Double, beat: Double)? {
        guard let text = String(data: data, encoding: .utf8) else { return nil }
        let parts = text.split(separator: "|")
        guard parts.count == 4, parts[0] == "SAYR_LINK_V1",
              let bpm = Double(parts[1]), bpm.isFinite, bpm >= 30.0, bpm <= 260.0,
              let q = Double(parts[2]), q.isFinite, q >= 1.0, q <= 32.0,
              let b = Double(parts[3]), b.isFinite, b >= 0.0 else {
            return nil
        }
        return (bpm, q, b)
    }
}
