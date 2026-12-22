import CoreMIDI
import Foundation

/// ADR-003 Fase B/C + v48.0.0: Ponte Audio-to-MPE em tempo real via CoreMIDI Virtual Source.
/// Cria a porta virtual "Sayr Audio-to-MPE Out" visível diretamente em Logic Pro, Ableton Live,
/// Reaper e Cubase, enviando MPE Lower Zone (Ch 2..15, ±48 st padrão), Pitch Bend 14-bit,
/// CC74 (brilho/posição da risha), Channel Pressure, Bordão no Ch 15 e MTS Bulk Dump SysEx.
public final class SayrAudioToMPEBridge {
    public enum QuantizeMode: Int, CaseIterable, Codable, Sendable {
        case continuous = 0
        case gravityAssist = 1
        case snapScale = 2

        public var label: String {
            switch self {
            case .continuous: return "Contínuo (Fretless/Oud)"
            case .gravityAssist: return "Gravity Assist (Atração Modal)"
            case .snapScale: return "Snap 24-TET / Scala"
            }
        }
    }

    public enum InputCalibrationProfile: Int, CaseIterable, Codable, Sendable {
        case piezoBlend = 0
        case acousticMic = 1
        case electricGuitar = 2
        case linePreamp = 3

        public var label: String {
            switch self {
            case .piezoBlend: return "Oud Piezo / Fishman Blend"
            case .acousticMic: return "Oud Mic Condensador"
            case .electricGuitar: return "Guitarra Elétrica (Magnet/Pedalboard)"
            case .linePreamp: return "Linha / Pré-amp Direto"
            }
        }
    }

    public static let virtualPortName = "Sayr Audio-to-MPE Out"

    private var midiClient: MIDIClientRef = 0
    private var virtualSource: MIDIEndpointRef = 0
    public private(set) var isPortActive: Bool = false
    public private(set) var eventsSentCount: Int = 0
    public private(set) var sysExSentCount: Int = 0
    public private(set) var activeDroneNote: UInt8? = nil
    public var bendRangeSemitones: Float = 48.0

    public init() {}

    deinit {
        stopVirtualPort()
    }

    @discardableResult
    public func startVirtualPort() -> Bool {
        if isPortActive { return true }
        let clientStatus = MIDIClientCreate("SayrAudioToMPEClient" as CFString, nil, nil, &midiClient)
        guard clientStatus == noErr else { return false }
        let srcStatus = MIDISourceCreate(midiClient, Self.virtualPortName as CFString, &virtualSource)
        guard srcStatus == noErr else {
            MIDIClientDispose(midiClient)
            midiClient = 0
            return false
        }
        isPortActive = true
        sendMpeLowerZoneConfiguration(memberChannels: 14, bendRangeSemitones: Int(round(bendRangeSemitones)))
        return true
    }

    public func stopVirtualPort() {
        if virtualSource != 0 {
            MIDIEndpointDispose(virtualSource)
            virtualSource = 0
        }
        if midiClient != 0 {
            MIDIClientDispose(midiClient)
            midiClient = 0
        }
        isPortActive = false
    }

    /// Envia configuração oficial MPE Lower Zone (RPN 00 06 no Master Ch 1 + Pitch Bend Range RPN 00 00).
    public func sendMpeLowerZoneConfiguration(memberChannels: Int = 14, bendRangeSemitones: Int = 48) {
        let clampedMembers = UInt8(max(1, min(14, memberChannels)))
        let clampedBend = UInt8(max(2, min(48, bendRangeSemitones)))
        // Master Channel 0 (MIDI Ch 1): MCM RPN 00 06 -> memberChannels
        sendRawMidi([0xB0, 101, 0])
        sendRawMidi([0xB0, 100, 6])
        sendRawMidi([0xB0, 6, clampedMembers])
        // Member Channels 1..14 (MIDI Ch 2..15): Pitch Bend Sensitivity RPN 00 00 -> ±bendRangeSemitones
        for ch in UInt8(1)...clampedMembers {
            sendRawMidi([0xB0 | ch, 101, 0])
            sendRawMidi([0xB0 | ch, 100, 0])
            sendRawMidi([0xB0 | ch, 6, clampedBend])
            sendRawMidi([0xB0 | ch, 38, 0])
        }
    }

    /// Codifica um evento MPE (NoteOn/NoteOff/PitchBend/CC74/Pressure) em bytes MIDI 1.0 padrão.
    public static func encodeMpeBytes(
        kind: UInt8,
        channel: UInt8,
        data1: UInt8,
        data2: UInt8,
        bend14: UInt16
    ) -> [UInt8] {
        let ch = channel & 0x0F
        switch kind {
        case 0: // NoteOn
            return [0x90 | ch, data1 & 0x7F, max(1, data2 & 0x7F)]
        case 1: // NoteOff
            return [0x80 | ch, data1 & 0x7F, 0]
        case 2: // 14-bit Pitch Bend
            return [0xE0 | ch, UInt8(bend14 & 0x7F), UInt8((bend14 >> 7) & 0x7F)]
        case 3: // CC74 Slide
            return [0xB0 | ch, 74, data1 & 0x7F]
        case 4: // Channel Pressure
            return [0xD0 | ch, data1 & 0x7F]
        default:
            return []
        }
    }

    /// Calcula nota MIDI 12-TET mais próxima e valor Pitch Bend 14-bit para uma frequência em Hz.
    public static func computeMpeNoteAndBend(
        frequencyHz: Double,
        bendRangeSemitones: Double = 48.0
    ) -> (note: UInt8, bend14: UInt16, centsOffset: Double) {
        guard frequencyHz > 16.0, frequencyHz.isFinite else { return (60, 8192, 0.0) }
        let safeRange = max(2.0, min(48.0, bendRangeSemitones))
        let midiFloat = 69.0 + 12.0 * log2(frequencyHz / 440.0)
        let nearest = max(0, min(127, Int(round(midiFloat))))
        let diffSemitones = midiFloat - Double(nearest)
        let norm = max(-1.0, min(1.0, diffSemitones / safeRange))
        let bend14 = UInt16(max(0, min(16383, Int(round(8192.0 + norm * 8191.0)))))
        return (UInt8(nearest), bend14, diffSemitones * 100.0)
    }

    public func emitMpeEvent(kind: UInt8, channel: UInt8, data1: UInt8, data2: UInt8, bend14: UInt16) {
        let bytes = Self.encodeMpeBytes(kind: kind, channel: channel, data1: data1, data2: data2, bend14: bend14)
        guard !bytes.isEmpty else { return }
        sendRawMidi(bytes)
    }

    /// Emite ou encerra um bordão (drone) no canal MPE 15 (0-based 14), liberando Ch 2..14 para melodia.
    public func setDroneNote(midiNote: UInt8, active: Bool, velocity: UInt8 = 72, bend14: UInt16 = 8192) {
        let droneChannel: UInt8 = 14
        if let current = activeDroneNote {
            emitMpeEvent(kind: 1, channel: droneChannel, data1: current, data2: 0, bend14: 8192)
            activeDroneNote = nil
        }
        if active {
            emitMpeEvent(kind: 2, channel: droneChannel, data1: 0, data2: 0, bend14: bend14)
            emitMpeEvent(kind: 0, channel: droneChannel, data1: midiNote & 0x7F, data2: max(1, velocity & 0x7F), bend14: bend14)
            activeDroneNote = midiNote & 0x7F
        }
    }

    /// Envia pacote SysEx arbitrário (ex.: MTS Bulk Tuning Dump de 408 bytes) pela porta virtual CoreMIDI.
    public func sendSysEx(_ data: Data) {
        guard isPortActive, virtualSource != 0, data.count >= 3, data.first == 0xF0, data.last == 0xF7 else { return }
        let bytes = [UInt8](data)
        let bufferSize = max(512, bytes.count + 64)
        let rawBuffer = UnsafeMutableRawPointer.allocate(byteCount: bufferSize, alignment: MemoryLayout<MIDIPacketList>.alignment)
        defer { rawBuffer.deallocate() }
        let packetListPtr = rawBuffer.assumingMemoryBound(to: MIDIPacketList.self)
        let packet = MIDIPacketListInit(packetListPtr)
        _ = MIDIPacketListAdd(packetListPtr, bufferSize, packet, 0, bytes.count, bytes)
        MIDIReceived(virtualSource, packetListPtr)
        sysExSentCount += 1
    }

    public func sendRawMidi(_ bytes: [UInt8]) {
        guard isPortActive, virtualSource != 0, !bytes.isEmpty, bytes.count <= 3 else { return }
        var packetList = MIDIPacketList()
        let packet = MIDIPacketListInit(&packetList)
        _ = MIDIPacketListAdd(&packetList, MemoryLayout<MIDIPacketList>.size, packet, 0, bytes.count, bytes)
        MIDIReceived(virtualSource, &packetList)
        eventsSentCount += 1
    }
}
