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
    private var isSetup = false
    /// Per-channel pitch bend in cents (MPE supports up to ±48 semitones; standard ±200 cents)
    private var channelBendCents = Array(repeating: 0.0, count: 16)
    private var channelPressure = Array(repeating: 0.0, count: 16)
    private var channelSlideCC74 = Array(repeating: 0.5, count: 16)
    public var mpeEnabled: Bool = true {
        didSet {
            pitchBendRangeCents = mpeEnabled ? 4800.0 : 200.0
        }
    }
    public var pitchBendRangeCents: Double = 4800.0
    public var getA4Hz: () -> Double = { 440.0 }

    public var onDevicesChanged: (([String]) -> Void)?
    public var onNoteOn: ((MidiNoteEvent) -> Void)?
    public var onPitchBend: ((Int, Double) -> Void)?
    public var onExpression: ((Int, Double, Double) -> Void)?

    public init() {
        setup()
    }

    deinit {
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
        isSetup = true
        reconnectAllSources()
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
        let numPackets = Int(eventListPtr.pointee.numPackets)
        guard numPackets > 0 else { return }
        var packet = eventListPtr.pointee.packet
        for _ in 0..<numPackets {
            let wordCount = Int(packet.wordCount)
            if wordCount >= 1 {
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

        if cmd == 0xE0 {
            // 14-bit Pitch Bend (MPE ±48st or standard ±2st)
            let raw14 = (Int(data2) << 7) | Int(data1)
            let norm = Double(raw14 - 8192) / 8192.0
            let bend = norm * pitchBendRangeCents
            channelBendCents[ch] = bend
            DispatchQueue.main.async { [weak self] in
                self?.onPitchBend?(ch + 1, bend)
            }
        } else if cmd == 0xD0 {
            // Channel Pressure (Aftertouch)
            let pressure = Double(data1) / 127.0
            channelPressure[ch] = pressure
            let slide = channelSlideCC74[ch]
            DispatchQueue.main.async { [weak self] in
                self?.onExpression?(ch + 1, pressure, slide)
            }
        } else if cmd == 0xB0 && data1 == 74 {
            // MPE CC74 Slide (Y-axis -> Risha brightness / bow pressure)
            let slide = Double(data2) / 127.0
            channelSlideCC74[ch] = slide
            let pressure = channelPressure[ch]
            DispatchQueue.main.async { [weak self] in
                self?.onExpression?(ch + 1, pressure, slide)
            }
        } else if cmd == 0x90 && data2 > 0 {
            // Note On
            let midiNote = Int(data1)
            let vel = Double(data2) / 127.0
            let bend = channelBendCents[ch]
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
