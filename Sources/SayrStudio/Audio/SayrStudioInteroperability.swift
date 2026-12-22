import Darwin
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

/// v48.0.0 · Thread-safe ODDSound MTS-ESP Master Bridge.
/// Carrega dinamicamente `/Library/Application Support/MTS-ESP/libMTS.dylib` se instalada no macOS
/// (zero dependência obrigatória de linkagem), publica tabela de 128 notas em tempo real para synths
/// MTS-ESP na DAW (Vital, Surge XT, etc.), persiste snapshot no SharedVault e suporta broadcast MTS SysEx.
public final class SayrMTSESPMasterBridge: @unchecked Sendable {
    private typealias FnRegisterMaster = @convention(c) () -> Void
    private typealias FnDeregisterMaster = @convention(c) () -> Void
    private typealias FnSetNoteTunings = @convention(c) (UnsafePointer<Double>) -> Void
    private typealias FnSetScaleName = @convention(c) (UnsafePointer<CChar>) -> Void
    private typealias FnGetNumClients = @convention(c) () -> Int32

    private let lock = NSLock()
    private var activeTable: SayrMTSESPTuningTable
    private var dylibHandle: UnsafeMutableRawPointer? = nil
    private var fnRegister: FnRegisterMaster? = nil
    private var fnDeregister: FnDeregisterMaster? = nil
    private var fnSetTunings: FnSetNoteTunings? = nil
    private var fnSetScaleName: FnSetScaleName? = nil
    private var fnGetNumClients: FnGetNumClients? = nil

    public private(set) var isLibMTSLoaded: Bool = false
    public private(set) var isMasterRegistered: Bool = false
    public private(set) var publishCount: Int = 0

    public init(initialTable: SayrMTSESPTuningTable = SayrMTSESPTuningTable(name: "Sayr 24-TET")) {
        self.activeTable = initialTable
    }

    deinit {
        deregisterMaster()
    }

    /// Tenta carregar `libMTS.dylib` do sistema (ODDSound MTS-ESP) e registrar o Sayr Studio como Master.
    @discardableResult
    public func registerMasterIfAvailable() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if isMasterRegistered { return true }

        let candidatePaths = [
            "/Library/Application Support/MTS-ESP/libMTS.dylib",
            (NSHomeDirectory() as NSString).appendingPathComponent("Library/Application Support/MTS-ESP/libMTS.dylib")
        ]
        for path in candidatePaths where FileManager.default.fileExists(atPath: path) {
            if let handle = dlopen(path, RTLD_NOW | RTLD_LOCAL) {
                dylibHandle = handle
                if let symReg = dlsym(handle, "MTS_RegisterMaster") {
                    fnRegister = unsafeBitCast(symReg, to: FnRegisterMaster.self)
                }
                if let symDereg = dlsym(handle, "MTS_DeregisterMaster") {
                    fnDeregister = unsafeBitCast(symDereg, to: FnDeregisterMaster.self)
                }
                if let symSet = dlsym(handle, "MTS_SetNoteTunings") {
                    fnSetTunings = unsafeBitCast(symSet, to: FnSetNoteTunings.self)
                }
                if let symName = dlsym(handle, "MTS_SetScaleName") {
                    fnSetScaleName = unsafeBitCast(symName, to: FnSetScaleName.self)
                }
                if let symCli = dlsym(handle, "MTS_GetNumClients") {
                    fnGetNumClients = unsafeBitCast(symCli, to: FnGetNumClients.self)
                }
                isLibMTSLoaded = (fnRegister != nil && fnSetTunings != nil)
                if isLibMTSLoaded {
                    fnRegister?()
                    isMasterRegistered = true
                    pushCurrentTableToLibMTSLocked()
                    return true
                }
            }
        }
        return false
    }

    public func deregisterMaster() {
        lock.lock()
        defer { lock.unlock() }
        if isMasterRegistered {
            fnDeregister?()
            isMasterRegistered = false
        }
        if let h = dylibHandle {
            dlclose(h)
            dylibHandle = nil
        }
        isLibMTSLoaded = false
    }

    public func connectedClientsCount() -> Int {
        lock.lock()
        defer { lock.unlock() }
        guard isMasterRegistered, let fn = fnGetNumClients else { return 0 }
        return max(0, Int(fn()))
    }

    public func publish(_ table: SayrMTSESPTuningTable, midiBridge: SayrAudioToMPEBridge? = nil) {
        lock.lock()
        activeTable = table
        publishCount += 1
        if isMasterRegistered {
            pushCurrentTableToLibMTSLocked()
        }
        lock.unlock()

        persistSnapshotToSharedVault(table)
        if let bridge = midiBridge, bridge.isPortActive {
            bridge.sendSysEx(table.encodeMTSBulkDumpSysEx())
        }
    }

    /// Constrói e publica uma tabela 128-notas MTS-ESP a partir de um Maqam 24-TET (7 graus em passos de quarto de tom).
    public func publishMaqam(
        name: String,
        rootPitchClass: Int,
        maqamSteps24: [Int],
        a4Hz: Double = 440.0,
        midiBridge: SayrAudioToMPEBridge? = nil
    ) -> SayrMTSESPTuningTable {
        let root = ((rootPitchClass % 12) + 12) % 12
        var offsets: [Int: Double] = [:]
        for step in maqamSteps24 {
            let semi = ((step / 2) % 12 + 12) % 12
            let quarterRemainder = step % 2
            let pc = (root + semi) % 12
            offsets[pc] = (quarterRemainder != 0) ? 50.0 : 0.0
        }
        let table = SayrMTSESPTuningTable(name: name, a4Hz: a4Hz, quarterToneOffsets: offsets)
        publish(table, midiBridge: midiBridge)
        return table
    }

    public func currentTable() -> SayrMTSESPTuningTable {
        lock.lock()
        defer { lock.unlock() }
        return activeTable
    }

    public func retuneNote(_ midiNote: Int) -> Double {
        currentTable().frequency(forMidiNote: midiNote)
    }

    private func pushCurrentTableToLibMTSLocked() {
        let freqs = activeTable.frequenciesHz
        if freqs.count == 128 {
            freqs.withUnsafeBufferPointer { ptr in
                if let base = ptr.baseAddress {
                    fnSetTunings?(base)
                }
            }
        }
        activeTable.name.withCString { cstr in
            fnSetScaleName?(cstr)
        }
    }

    private func persistSnapshotToSharedVault(_ table: SayrMTSESPTuningTable) {
        let dir: URL
        if let grp = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.labs.sayraudio.studio.shared") {
            dir = grp.appendingPathComponent("SayrSharedVault", isDirectory: true)
        } else if let appSup = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            dir = appSup.appendingPathComponent("SayrAudioLabs/SayrSharedVault", isDirectory: true)
        } else {
            return
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let payload: [String: Any] = [
            "schema": "sayr-mts-esp/1.0",
            "name": table.name,
            "a4Hz": table.a4Hz,
            "frequenciesHz": table.frequenciesHz,
            "updatedAt": ISO8601DateFormatter().string(from: Date())
        ]
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]) {
            try? data.write(to: dir.appendingPathComponent("mts-esp-active.json"), options: .atomic)
        }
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
