import CoreMIDI
import Foundation

public struct MidiNoteEvent {
    public let midiNote: Int
    public let velocity: Double
    public let channel: Int
    public let bendCents: Double
    public let quarterTone: Double
    public let frequencyHz: Double
    public let noteLabel: String
}

/// Native macOS CoreMIDI + MPE 14-bit Pitch Bend / Aftertouch / CC74 Slide engine
public final class SayrMidiEngine {
    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()
    private var virtualSource = MIDIEndpointRef()
    private var isSetup = false
    private let stateLock = NSLock()
    private var nextOutChannel: Int = 1
    /// Per-channel pitch bend in cents (MPE supports up to ±48 semitones; standard ±200 cents)
    private var channelBendCents = Array(repeating: 0.0, count: 16)
    private var channelPressure = Array(repeating: 0.0, count: 16)
    private var channelSlideCC74 = Array(repeating: 0.5, count: 16)
    public var mpeEnabled: Bool = true {
        didSet {
            pitchBendRangeCents = mpeEnabled ? 4800.0 : 200.0
        }
    }
    public var virtualOutEnabled: Bool = false
    public var midiClockOutEnabled: Bool = false
    public var pitchBendRangeCents: Double = 4800.0
    public var getA4Hz: () -> Double = { 440.0 }
    private var clockTimer: DispatchSourceTimer?
    private let clockQueue = DispatchQueue(label: "labs.sayraudio.midiclock", qos: .userInteractive)

    public var onDevicesChanged: (([String]) -> Void)?
    public var onNoteOn: ((MidiNoteEvent) -> Void)?
    public var onNoteOff: ((Int, Double) -> Void)?
    public var onSustainPedal: ((Bool) -> Void)?
    public var onPitchBend: ((Int, Double) -> Void)?
    public var onExpression: ((Int, Double, Double) -> Void)?
    public var onControlChange: ((Int, Int, Int) -> Void)?

    public init() {
        setup()
    }

    deinit {
        stopMidiClock()
        if virtualSource != 0 { MIDIEndpointDispose(virtualSource) }
        if inputPort != 0 { MIDIPortDispose(inputPort) }
        if client != 0 { MIDIClientDispose(client) }
    }

    public func setup() {
        guard !isSetup else { return }
        let clientStatus = MIDIClientCreateWithBlock("SayrStudioMIDI" as CFString, &client) { [weak self] notification in
            let msgId = notification.pointee.messageID
            if msgId == .msgSetupChanged || msgId == .msgObjectAdded || msgId == .msgObjectRemoved {
                DispatchQueue.main.async {
                    self?.reconnectAllSources()
                }
            }
        }
        guard clientStatus == noErr else { return }

        let portStatus = MIDIInputPortCreateWithProtocol(
            client,
            "SayrStudioMIDIIn" as CFString,
            ._1_0,
            &inputPort
        ) { [weak self] eventListPtr, _ in
            self?.handleEventList(eventListPtr)
        }
        guard portStatus == noErr else { return }
        _ = MIDISourceCreateWithProtocol(client, "Sayr Studio Virtual Out" as CFString, ._1_0, &virtualSource)
        isSetup = true
        reconnectAllSources()
    }

    /// Sends a live 14-bit microtonal Pitch Bend + Note On/Off over the CoreMIDI Virtual Output port
    public func sendMicrotonalNote(quarterTone q: Double, velocity: Double, durationSec: Double = 0.45) {
        guard virtualOutEnabled, virtualSource != 0 else { return }
        let midiNote = max(0, min(127, Int(round(q / 2.0))))
        let remCents = (q - Double(midiNote) * 2.0) * 50.0
        let range = max(50.0, pitchBendRangeCents)
        let bendVal = max(0, min(16383, 8192 + Int(round((remCents / range) * 8192.0))))
        let ch: UInt8
        if mpeEnabled {
            ch = UInt8(nextOutChannel)
            nextOutChannel = (nextOutChannel % 14) + 1 // Channels 2..15 (1..14 zero-based)
        } else {
            ch = 0
        }
        let vel7 = UInt8(max(1, min(127, Int(round(velocity * 127.0)))))
        let lsb = UInt8(bendVal & 0x7F)
        let msb = UInt8((bendVal >> 7) & 0x7F)

        sendUMPWord(status: 0xE0 | ch, data1: lsb, data2: msb)
        sendUMPWord(status: 0x90 | ch, data1: UInt8(midiNote), data2: vel7)
        let src = virtualSource
        DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + max(0.08, durationSec)) {
            guard src != 0 else { return }
            var list = MIDIEventList()
            let packet = MIDIEventListInit(&list, ._1_0)
            let word: UInt32 = (0x2 << 28) | (UInt32(0x80 | ch) << 16) | (UInt32(midiNote) << 8)
            _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, packet, 0, 1, [word])
            MIDIReceivedEventList(src, &list)
        }
    }

    private func sendUMPWord(status: UInt8, data1: UInt8, data2: UInt8) {
        guard virtualSource != 0 else { return }
        var list = MIDIEventList()
        let packet = MIDIEventListInit(&list, ._1_0)
        let word: UInt32 = (0x2 << 28) | (UInt32(status) << 16) | (UInt32(data1) << 8) | UInt32(data2)
        _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, packet, 0, 1, [word])
        MIDIReceivedEventList(virtualSource, &list)
    }

    private func sendRealtimeByte(_ byte: UInt8) {
        guard virtualSource != 0 else { return }
        var list = MIDIEventList()
        let packet = MIDIEventListInit(&list, ._1_0)
        let word: UInt32 = (0x1 << 28) | (UInt32(byte) << 16)
        _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, packet, 0, 1, [word])
        MIDIReceivedEventList(virtualSource, &list)
    }

    /// Starts 24 PPQN MIDI Clock Master output (0xFA Start + 0xF8 Clock ticks) over CoreMIDI Virtual Out
    public func startMidiClock(bpm: Int) {
        stopMidiClock(sendStopByte: false)
        guard midiClockOutEnabled, virtualSource != 0 else { return }
        sendRealtimeByte(0xFA)
        scheduleMidiClockTimer(bpm: bpm)
    }

    public func updateMidiClock(bpm: Int) {
        guard midiClockOutEnabled, clockTimer != nil else { return }
        scheduleMidiClockTimer(bpm: bpm)
    }

    public func stopMidiClock(sendStopByte: Bool = true) {
        clockTimer?.cancel()
        clockTimer = nil
        if sendStopByte && midiClockOutEnabled && virtualSource != 0 {
            sendRealtimeByte(0xFC)
        }
    }

    private func scheduleMidiClockTimer(bpm: Int) {
        clockTimer?.cancel()
        let safeBpm = Double(max(40, min(240, bpm)))
        let tickSec = 60.0 / (safeBpm * 24.0)
        let timer = DispatchSource.makeTimerSource(queue: clockQueue)
        timer.schedule(deadline: .now(), repeating: tickSec, leeway: .microseconds(400))
        timer.setEventHandler { [weak self] in
            self?.sendRealtimeByte(0xF8)
        }
        timer.resume()
        clockTimer = timer
    }

    /// Generates a 408-byte MIDI Tuning Standard (MTS) Bulk Tuning Dump (.syx) with 0.0061-cent resolution
    public static func buildMTSBulkTuningSysEx(
        name: String,
        steps24: [Int],
        rootQ: Int,
        temperament: TemperamentProfile,
        a4Hz: Double
    ) -> Data {
        var payload: [UInt8] = [0x7E, 0x7F, 0x08, 0x01, 0x00]
        let padded = name.padding(toLength: 16, withPad: " ", startingAt: 0)
        for b in padded.utf8.prefix(16) {
            payload.append(b & 0x7F)
        }
        let safeSteps = steps24.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : steps24
        let count = safeSteps.count
        for midiKey in 0..<128 {
            let degOffset = midiKey - 60
            let oct = Int(floor(Double(degOffset) / Double(count)))
            let degIdx = ((degOffset % count) + count) % count
            let qAbs = 120 + rootQ + oct * 24 + safeSteps[degIdx]
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(qAbs), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
            let midiFloat = max(0.0, min(127.9999, 69.0 + 12.0 * log2(max(8.1758, hz) / 440.0)))
            let semi = UInt8(Int(floor(midiFloat)) & 0x7F)
            let frac = midiFloat - floor(midiFloat)
            let frac14 = max(0, min(16383, Int(round(frac * 16384.0))))
            let msb = UInt8((frac14 >> 7) & 0x7F)
            let lsb = UInt8(frac14 & 0x7F)
            payload.append(semi)
            payload.append(msb)
            payload.append(lsb)
        }
        var xorSum: UInt8 = 0
        for b in payload { xorSum ^= b }
        var sysex: [UInt8] = [0xF0]
        sysex.append(contentsOf: payload)
        sysex.append(xorSum & 0x7F)
        sysex.append(0xF7)
        return Data(sysex)
    }

    public func reconnectAllSources() {
        guard isSetup else { return }
        let count = MIDIGetNumberOfSources()
        var names: [String] = []
        for idx in 0..<count {
            let src = MIDIGetSource(idx)
            if src != 0 {
                MIDIPortConnectSource(inputPort, src, nil)
                var cfName: Unmanaged<CFString>?
                if MIDIObjectGetStringProperty(src, kMIDIPropertyDisplayName, &cfName) == noErr,
                   let name = cfName?.takeRetainedValue() as String? {
                    names.append(name)
                } else {
                    names.append("MIDI Input \(idx + 1)")
                }
            }
        }
        DispatchQueue.main.async { [weak self] in
            self?.onDevicesChanged?(names)
        }
    }

    private func handleEventList(_ eventListPtr: UnsafePointer<MIDIEventList>) {
        let numPackets = min(256, Int(eventListPtr.pointee.numPackets))
        guard numPackets > 0 else { return }
        var packet = eventListPtr.pointee.packet
        for _ in 0..<numPackets {
            let wordCount = Int(packet.wordCount)
            if wordCount >= 1 && wordCount <= 64 {
                let word = packet.words.0
                let msgType = (word >> 28) & 0xF
                // MIDI 1.0 Channel Voice Message in UMP (msgType == 0x2)
                if msgType == 0x2 {
                    let status = UInt8((word >> 16) & 0xFF)
                    let data1 = UInt8((word >> 8) & 0xFF)
                    let data2 = UInt8(word & 0xFF)
                    processMidi1Message(status: status, data1: data1, data2: data2)
                }
            }
            let nextPtr = MIDIEventPacketNext(&packet)
            packet = nextPtr.pointee
        }
    }

    private func processMidi1Message(status: UInt8, data1: UInt8, data2: UInt8) {
        let cmd = status & 0xF0
        let ch = Int(status & 0x0F)
        guard ch >= 0 && ch < 16 else { return }

        if cmd == 0xE0 {
            // 14-bit Pitch Bend (MPE ±48st or standard ±2st)
            let raw14 = (Int(data2) << 7) | Int(data1)
            let norm = Double(raw14 - 8192) / 8192.0
            let bend = norm * pitchBendRangeCents
            stateLock.lock()
            channelBendCents[ch] = bend
            stateLock.unlock()
            DispatchQueue.main.async { [weak self] in
                self?.onPitchBend?(ch + 1, bend)
            }
        } else if cmd == 0xD0 {
            // Channel Pressure (Aftertouch)
            let pressure = Double(data1) / 127.0
            stateLock.lock()
            channelPressure[ch] = pressure
            let slide = channelSlideCC74[ch]
            stateLock.unlock()
            DispatchQueue.main.async { [weak self] in
                self?.onExpression?(ch + 1, pressure, slide)
            }
        } else if cmd == 0xB0 {
            let ccNum = Int(data1)
            let ccVal = Int(data2)
            if data1 == 64 {
                // MIDI CC64 Sustain Pedal
                let isDown = data2 >= 64
                DispatchQueue.main.async { [weak self] in
                    self?.onSustainPedal?(isDown)
                }
            } else if data1 == 74 {
                // MPE CC74 Slide (Y-axis -> Risha brightness / bow pressure)
                let slide = Double(data2) / 127.0
                stateLock.lock()
                channelSlideCC74[ch] = slide
                let pressure = channelPressure[ch]
                stateLock.unlock()
                DispatchQueue.main.async { [weak self] in
                    self?.onExpression?(ch + 1, pressure, slide)
                }
            }
            DispatchQueue.main.async { [weak self] in
                self?.onControlChange?(ch + 1, ccNum, ccVal)
            }
        } else if cmd == 0x80 || (cmd == 0x90 && data2 == 0) {
            // Note Off
            let midiNote = Int(data1)
            stateLock.lock()
            let bend = channelBendCents[ch]
            stateLock.unlock()
            let qCont = Double(midiNote) * 2.0 + (bend / 50.0)
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: qCont, a4Hz: getA4Hz())
            DispatchQueue.main.async { [weak self] in
                self?.onNoteOff?(midiNote, hz)
            }
        } else if cmd == 0x90 && data2 > 0 {
            // Note On
            let midiNote = Int(data1)
            let vel = Double(data2) / 127.0
            stateLock.lock()
            let bend = channelBendCents[ch]
            stateLock.unlock()
            // Convert MIDI note + cents bend to continuous 24-TET quarter-tone index (A4 = MIDI 69 = q 138)
            let qCont = Double(midiNote) * 2.0 + (bend / 50.0)
            let a4 = getA4Hz()
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: qCont, a4Hz: a4)
            let label = MicrotonalTheory.noteLabel(forQuarterTone: Int(round(qCont)))
            let evt = MidiNoteEvent(
                midiNote: midiNote,
                velocity: vel,
                channel: ch + 1,
                bendCents: bend,
                quarterTone: qCont,
                frequencyHz: hz,
                noteLabel: label
            )
            DispatchQueue.main.async { [weak self] in
                self?.onNoteOn?(evt)
            }
        }
    }
}
