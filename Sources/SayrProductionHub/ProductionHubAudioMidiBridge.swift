import AVFoundation
import CoreMIDI
import Darwin
import Foundation

// MARK: - 1. ODDSound MTS-ESP Master (Dynamic dlopen, zero link dependency)

final class HubMTSESPMaster: @unchecked Sendable {
    private typealias FnRegisterMaster = @convention(c) () -> Void
    private typealias FnDeregisterMaster = @convention(c) () -> Void
    private typealias FnSetNoteTunings = @convention(c) (UnsafePointer<Double>) -> Void
    private typealias FnSetScaleName = @convention(c) (UnsafePointer<CChar>) -> Void
    private typealias FnGetNumClients = @convention(c) () -> Int32

    private let lock = NSLock()
    private var dylibHandle: UnsafeMutableRawPointer?
    private var fnRegister: FnRegisterMaster?
    private var fnDeregister: FnDeregisterMaster?
    private var fnSetTunings: FnSetNoteTunings?
    private var fnSetScaleName: FnSetScaleName?
    private var fnGetNumClients: FnGetNumClients?

    private(set) var isLibMTSLoaded = false
    private(set) var isMasterRegistered = false

    deinit {
        deregister()
    }

    @discardableResult
    func registerIfAvailable() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if isMasterRegistered { return true }

        let paths = [
            "/Library/Application Support/MTS-ESP/libMTS.dylib",
            (NSHomeDirectory() as NSString).appendingPathComponent("Library/Application Support/MTS-ESP/libMTS.dylib")
        ]
        for path in paths where FileManager.default.fileExists(atPath: path) {
            if let handle = dlopen(path, RTLD_NOW | RTLD_LOCAL) {
                dylibHandle = handle
                if let s = dlsym(handle, "MTS_RegisterMaster") { fnRegister = unsafeBitCast(s, to: FnRegisterMaster.self) }
                if let s = dlsym(handle, "MTS_DeregisterMaster") { fnDeregister = unsafeBitCast(s, to: FnDeregisterMaster.self) }
                if let s = dlsym(handle, "MTS_SetNoteTunings") { fnSetTunings = unsafeBitCast(s, to: FnSetNoteTunings.self) }
                if let s = dlsym(handle, "MTS_SetScaleName") { fnSetScaleName = unsafeBitCast(s, to: FnSetScaleName.self) }
                if let s = dlsym(handle, "MTS_GetNumClients") { fnGetNumClients = unsafeBitCast(s, to: FnGetNumClients.self) }
                isLibMTSLoaded = (fnRegister != nil && fnSetTunings != nil)
                if isLibMTSLoaded {
                    fnRegister?()
                    isMasterRegistered = true
                    return true
                }
            }
        }
        return false
    }

    func deregister() {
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

    func push(name: String, frequenciesHz: [Double]) {
        lock.lock()
        defer { lock.unlock() }
        guard isMasterRegistered, frequenciesHz.count == 128 else { return }
        frequenciesHz.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress { fnSetTunings?(base) }
        }
        name.withCString { cstr in fnSetScaleName?(cstr) }
    }

    func connectedClients() -> Int {
        lock.lock()
        defer { lock.unlock() }
        guard isMasterRegistered, let fn = fnGetNumClients else { return 0 }
        return max(0, Int(fn()))
    }
}

// MARK: - 2. CoreMIDI Live Output & MTS Bulk Dump SysEx Broadcast

struct HubMIDIDestination: Identifiable, Hashable {
    let id: Int
    let name: String
    let endpoint: MIDIEndpointRef
}

final class HubCoreMIDISender {
    private var client = MIDIClientRef()
    private var outPort = MIDIPortRef()
    private var isReady = false

    init() {
        let s1 = MIDIClientCreate("SayrProductionHub" as CFString, nil, nil, &client)
        if s1 == noErr {
            let s2 = MIDIOutputPortCreate(client, "SayrProductionHubOut" as CFString, &outPort)
            isReady = (s2 == noErr)
        }
    }

    deinit {
        if outPort != 0 { MIDIPortDispose(outPort) }
        if client != 0 { MIDIClientDispose(client) }
    }

    func listDestinations() -> [HubMIDIDestination] {
        let count = MIDIGetNumberOfDestinations()
        var result: [HubMIDIDestination] = []
        for idx in 0..<count {
            let ep = MIDIGetDestination(idx)
            var cfName: Unmanaged<CFString>?
            MIDIObjectGetStringProperty(ep, kMIDIPropertyDisplayName, &cfName)
            let name = (cfName?.takeRetainedValue() as String?) ?? "MIDI Output \(idx + 1)"
            result.append(HubMIDIDestination(id: idx, name: name, endpoint: ep))
        }
        return result
    }

    static func encodeMTSBulkDumpSysEx(name: String, frequenciesHz: [Double], programNumber: UInt8 = 0) -> Data {
        var bytes: [UInt8] = [0xF0, 0x7E, 0x7F, 0x08, 0x01, programNumber & 0x7F]
        let padded = String(name.prefix(16)).padding(toLength: 16, withPad: " ", startingAt: 0)
        for ch in padded.utf8.prefix(16) {
            bytes.append(ch & 0x7F)
        }
        for i in 0..<128 {
            let f = i < frequenciesHz.count ? frequenciesHz[i] : 440.0
            let midiFloat = max(0.0, min(127.9999, 69.0 + 12.0 * log2(max(8.0, f) / 440.0)))
            let semi = UInt8(floor(midiFloat)) & 0x7F
            let frac = midiFloat - floor(midiFloat)
            let ticks = min(16383, max(0, Int(round(frac * 16384.0))))
            bytes.append(semi)
            bytes.append(UInt8((ticks >> 7) & 0x7F))
            bytes.append(UInt8(ticks & 0x7F))
        }
        var checksum: UInt8 = 0
        for b in bytes.dropFirst() { checksum ^= b }
        bytes.append(checksum & 0x7F)
        bytes.append(0xF7)
        return Data(bytes)
    }

    @discardableResult
    func sendSysEx(_ data: Data, to destination: HubMIDIDestination) -> Bool {
        guard isReady, !data.isEmpty else { return false }
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: data.count)
        data.copyBytes(to: buf, count: data.count)

        let req = UnsafeMutablePointer<MIDISysexSendRequest>.allocate(capacity: 1)
        req.pointee = MIDISysexSendRequest(
            destination: destination.endpoint,
            data: buf,
            bytesToSend: UInt32(data.count),
            complete: false,
            reserved: (0, 0, 0),
            completionProc: { reqPtr in
                reqPtr.pointee.data.deallocate()
                reqPtr.deallocate()
            },
            completionRefCon: nil
        )
        let status = MIDISendSysex(req)
        if status != noErr {
            buf.deallocate()
            req.deallocate()
            return false
        }
        return true
    }
}

// MARK: - 3. Lightweight Native Modal Drone & Microtonal Audition Engine

final class HubDroneAndPreviewEngine: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let lock = NSLock()

    private var sampleRate: Double = 48000.0
    private var droneEnabled: Bool = false
    private var droneGain: Double = 0.22
    private var droneRootHz: Double = 130.81278 // C3
    private var dronePhase1: Double = 0.0
    private var dronePhase2: Double = 0.0
    private var dronePhase3: Double = 0.0

    private var previewHz: Double = 261.62556
    private var previewPhase: Double = 0.0
    private var previewEnv: Double = 0.0
    private var latestPeak: Double = 0.0
    private var scopeRing = [Float](repeating: 0, count: 64)
    private var scopeWriteIdx: Int = 0

    private var isStarted = false

    func startIfNeeded() {
        guard !isStarted else { return }
        let outputFormat = engine.outputNode.outputFormat(forBus: 0)
        sampleRate = outputFormat.sampleRate > 8000 ? outputFormat.sampleRate : 48000.0
        guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }

        let node = AVAudioSourceNode(format: renderFormat) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let frames = Int(frameCount)
            guard abl.count >= 2,
                  let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
                  let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }

            self.lock.lock()
            let dOn = self.droneEnabled
            let dGain = self.droneGain
            let dHz = self.droneRootHz
            var dp1 = self.dronePhase1
            var dp2 = self.dronePhase2
            var dp3 = self.dronePhase3
            let pHz = self.previewHz
            var pp = self.previewPhase
            var pEnv = self.previewEnv
            let sr = self.sampleRate
            self.lock.unlock()

            let twoPi = 2.0 * Double.pi
            let inc1 = twoPi * dHz / sr
            let inc2 = twoPi * (dHz * 1.5) / sr       // Perfect 5th
            let inc3 = twoPi * (dHz * 2.0) / sr       // Octave warmth
            let pInc = twoPi * pHz / sr
            let decay = exp(-3.4 / sr)
            var blockPeak = 0.0
            let strideStep = max(1, frames / 16)
            var localSamples: [Float] = []
            localSamples.reserveCapacity(16)

            for i in 0..<frames {
                var s = 0.0
                if dOn {
                    let drone = 0.58 * sin(dp1) + 0.28 * sin(dp2) + 0.14 * sin(dp3)
                    s += drone * dGain
                    dp1 += inc1; if dp1 >= twoPi { dp1 -= twoPi }
                    dp2 += inc2; if dp2 >= twoPi { dp2 -= twoPi }
                    dp3 += inc3; if dp3 >= twoPi { dp3 -= twoPi }
                }
                if pEnv > 0.0002 {
                    let pluck = (0.72 * sin(pp) + 0.22 * sin(pp * 2.0) + 0.06 * sin(pp * 3.0)) * pEnv
                    s += pluck * 0.36
                    pp += pInc; if pp >= twoPi { pp -= twoPi }
                    pEnv *= decay
                }
                let clamped = Float(max(-0.85, min(0.85, s)))
                outL[i] = clamped
                outR[i] = clamped
                let absS = abs(Double(clamped))
                if absS > blockPeak { blockPeak = absS }
                if i % strideStep == 0 && localSamples.count < 16 {
                    localSamples.append(clamped)
                }
            }

            self.lock.lock()
            self.dronePhase1 = dp1
            self.dronePhase2 = dp2
            self.dronePhase3 = dp3
            self.previewPhase = pp
            self.previewEnv = pEnv
            self.latestPeak = max(blockPeak, self.latestPeak * 0.86)
            for sample in localSamples {
                self.scopeRing[self.scopeWriteIdx] = sample
                self.scopeWriteIdx = (self.scopeWriteIdx + 1) % self.scopeRing.count
            }
            self.lock.unlock()
            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: renderFormat)
        do {
            try engine.start()
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    func telemetrySnapshot() -> (peak: Double, samples: [Float]) {
        lock.lock()
        defer { lock.unlock() }
        var ordered = [Float](repeating: 0, count: scopeRing.count)
        for i in 0..<scopeRing.count {
            ordered[i] = scopeRing[(scopeWriteIdx + i) % scopeRing.count]
        }
        return (latestPeak, ordered)
    }

    func setDrone(enabled: Bool, rootHz: Double, gain: Double) {
        if enabled { startIfNeeded() }
        lock.lock()
        droneEnabled = enabled
        droneRootHz = max(40.0, min(600.0, rootHz))
        droneGain = max(0.0, min(0.5, gain))
        lock.unlock()
    }

    func pluckPreview(hz: Double) {
        startIfNeeded()
        lock.lock()
        previewHz = max(40.0, min(4000.0, hz))
        previewEnv = 1.0
        lock.unlock()
    }

    func stop() {
        lock.lock()
        droneEnabled = false
        previewEnv = 0.0
        latestPeak = 0.0
        lock.unlock()
        if isStarted {
            engine.stop()
            isStarted = false
        }
    }
}
