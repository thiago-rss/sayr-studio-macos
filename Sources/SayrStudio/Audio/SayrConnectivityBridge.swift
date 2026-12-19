import Foundation
import CoreBluetooth
import Network

// MARK: - Pillar 4: Native BLE-MIDI (CoreBluetooth) & OSC 1.0 UDP Bridge (Network.framework)

public struct OSCMessage: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let address: String
    public let arguments: [String]
    public let timestamp: Date
    public let direction: String // "IN" or "OUT"

    public init(id: UUID = UUID(), address: String, arguments: [String], timestamp: Date = Date(), direction: String = "OUT") {
        self.id = id
        self.address = address
        self.arguments = arguments
        self.timestamp = timestamp
        self.direction = direction
    }
}

public enum OSCPacketCodec {
    /// Encodes a standard OSC 1.0 binary packet (address + type tags + 4-byte padded arguments).
    public static func encode(address: String, floatArgs: [Float] = [], stringArgs: [String] = [], intArgs: [Int32] = []) -> Data {
        var data = Data()
        appendPaddedString(address.hasPrefix("/") ? address : "/\(address)", to: &data)
        var typeTag = ","
        for _ in floatArgs { typeTag.append("f") }
        for _ in intArgs { typeTag.append("i") }
        for _ in stringArgs { typeTag.append("s") }
        appendPaddedString(typeTag, to: &data)
        for f in floatArgs {
            var big = f.bitPattern.bigEndian
            withUnsafeBytes(of: &big) { data.append(contentsOf: $0) }
        }
        for i in intArgs {
            var big = i.bigEndian
            withUnsafeBytes(of: &big) { data.append(contentsOf: $0) }
        }
        for s in stringArgs {
            appendPaddedString(s, to: &data)
        }
        return data
    }

    /// Decodes a standard OSC 1.0 binary packet into address and stringified arguments.
    public static func decode(_ data: Data) -> (address: String, arguments: [String])? {
        var offset = 0
        guard let address = readPaddedString(from: data, offset: &offset), address.hasPrefix("/") else {
            return nil
        }
        guard let typeTag = readPaddedString(from: data, offset: &offset), typeTag.hasPrefix(",") else {
            return (address, [])
        }
        var args: [String] = []
        for tag in typeTag.dropFirst() {
            switch tag {
            case "f":
                guard offset + 4 <= data.count else { break }
                let raw = data.subdata(in: offset..<(offset + 4)).withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }
                offset += 4
                args.append(String(format: "%.3f", Float(bitPattern: raw)))
            case "i":
                guard offset + 4 <= data.count else { break }
                let raw = data.subdata(in: offset..<(offset + 4)).withUnsafeBytes { $0.load(as: Int32.self).bigEndian }
                offset += 4
                args.append("\(raw)")
            case "s":
                if let s = readPaddedString(from: data, offset: &offset) {
                    args.append(s)
                }
            default:
                break
            }
        }
        return (address, args)
    }

    private static func appendPaddedString(_ str: String, to data: inout Data) {
        let bytes = Array(str.utf8)
        data.append(contentsOf: bytes)
        data.append(0)
        while data.count % 4 != 0 {
            data.append(0)
        }
    }

    private static func readPaddedString(from data: Data, offset: inout Int) -> String? {
        guard offset < data.count else { return nil }
        var end = offset
        while end < data.count && data[end] != 0 {
            end += 1
        }
        let str = String(decoding: data[offset..<end], as: UTF8.self)
        offset = end + 1
        while offset % 4 != 0 && offset < data.count {
            offset += 1
        }
        return str
    }
}

public final class SayrOSCBridge: ObservableObject {
    @Published public var isListening: Bool = false
    @Published public var allowLanConnections: Bool = false
    @Published public var remoteHost: String = "127.0.0.1"
    @Published public var remotePort: UInt16 = 9000
    @Published public var listenPort: UInt16 = 9001
    @Published public var statusText: String = "OSC inativo"
    @Published public var recentMessages: [OSCMessage] = []

    public var onReceiveOSC: ((String, [String]) -> Void)?

    private var listener: NWListener?
    private var connection: NWConnection?
    private let queue = DispatchQueue(label: "labs.sayraudio.osc", qos: .userInteractive)
    private var rateWindowStart: CFAbsoluteTime = 0
    private var rateWindowCount: Int = 0

    public static let maxIncomingPacketBytes: Int = 4096
    public static let maxMessagesPerSecond: Int = 120

    public init() {}

    /// Validates incoming OSC datagram size, address prefix, and finite numeric arguments.
    public static func validateIncomingPacket(_ data: Data) -> (address: String, arguments: [String])? {
        guard !data.isEmpty, data.count <= maxIncomingPacketBytes else { return nil }
        guard let decoded = OSCPacketCodec.decode(data) else { return nil }
        guard decoded.address.hasPrefix("/"), decoded.address.count <= 128 else { return nil }
        let safeArgs = decoded.arguments.prefix(16).filter { arg in
            if let d = Double(arg) { return d.isFinite }
            let lower = arg.lowercased()
            return lower != "nan" && lower != "inf" && lower != "-inf" && lower != "infinity"
        }
        return (decoded.address, Array(safeArgs))
    }

    public func start() {
        stop()
        do {
            let port = NWEndpoint.Port(rawValue: listenPort) ?? NWEndpoint.Port(integerLiteral: 9001)
            let params = NWParameters.udp
            if !allowLanConnections {
                params.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: port)
            }
            let newListener = try NWListener(using: params, on: port)
            newListener.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    switch state {
                    case .ready:
                        self?.isListening = true
                        let scope = (self?.allowLanConnections == true) ? "LAN" : "127.0.0.1"
                        self?.statusText = "OSC UDP ativo (\(scope) :\(self?.listenPort ?? 9001) → \(self?.remoteHost ?? "127.0.0.1"):\(self?.remotePort ?? 9000))"
                    case .failed(let err):
                        self?.isListening = false
                        self?.statusText = "OSC falhou: \(err.localizedDescription)"
                    default:
                        break
                    }
                }
            }
            newListener.newConnectionHandler = { [weak self] incoming in
                incoming.start(queue: self?.queue ?? .global())
                self?.receiveLoop(on: incoming)
            }
            newListener.start(queue: queue)
            listener = newListener

            let outPort = NWEndpoint.Port(rawValue: remotePort) ?? NWEndpoint.Port(integerLiteral: 9000)
            let conn = NWConnection(host: NWEndpoint.Host(remoteHost), port: outPort, using: .udp)
            conn.start(queue: queue)
            connection = conn
        } catch {
            statusText = "Erro OSC: \(error.localizedDescription)"
        }
    }

    public func stop() {
        listener?.cancel()
        listener = nil
        connection?.cancel()
        connection = nil
        isListening = false
        statusText = "OSC parado"
    }

    public func send(address: String, floats: [Float] = [], ints: [Int32] = [], strings: [String] = []) {
        let payload = OSCPacketCodec.encode(address: address, floatArgs: floats, stringArgs: strings, intArgs: ints)
        if connection == nil {
            let outPort = NWEndpoint.Port(rawValue: remotePort) ?? NWEndpoint.Port(integerLiteral: 9000)
            let conn = NWConnection(host: NWEndpoint.Host(remoteHost), port: outPort, using: .udp)
            conn.start(queue: queue)
            connection = conn
        }
        connection?.send(content: payload, completion: .contentProcessed { _ in })
        let argSummary = floats.map { String(format: "%.2f", $0) } + ints.map(String.init) + strings
        let msg = OSCMessage(address: address, arguments: argSummary, direction: "OUT")
        DispatchQueue.main.async {
            self.recentMessages.insert(msg, at: 0)
            if self.recentMessages.count > 24 { self.recentMessages.removeLast() }
        }
    }

    private func receiveLoop(on conn: NWConnection) {
        conn.receiveMessage { [weak self] content, _, _, error in
            guard let self else { return }
            let now = CFAbsoluteTimeGetCurrent()
            if now - self.rateWindowStart >= 1.0 {
                self.rateWindowStart = now
                self.rateWindowCount = 0
            }
            if self.rateWindowCount < Self.maxMessagesPerSecond,
               let data = content,
               let decoded = Self.validateIncomingPacket(data) {
                self.rateWindowCount += 1
                let msg = OSCMessage(address: decoded.address, arguments: decoded.arguments, direction: "IN")
                DispatchQueue.main.async {
                    self.recentMessages.insert(msg, at: 0)
                    if self.recentMessages.count > 24 { self.recentMessages.removeLast() }
                    self.onReceiveOSC?(decoded.address, decoded.arguments)
                }
            }
            if error == nil {
                self.receiveLoop(on: conn)
            }
        }
    }
}

// MARK: - BLE-MIDI Parser & CoreBluetooth Manager

public struct BLEMidiDeviceInfo: Identifiable, Hashable {
    public let id: UUID
    public let name: String
    public let rssi: Int
    public let isConnected: Bool
}

public enum BLEMidiPacketParser {
    public static let serviceUUID = CBUUID(string: "03B80E5A-EDE8-4B33-A751-6CE34EC4C700")
    public static let characteristicUUID = CBUUID(string: "7772E5DB-3868-4112-A1A9-F2669D106BF3")

    /// Decodes a BLE-MIDI GATT packet into standard MIDI 3-byte tuples (status, data1, data2).
    public static func decodePacket(_ data: Data) -> [(status: UInt8, d1: UInt8, d2: UInt8)] {
        let bytes = Array(data)
        guard bytes.count >= 4, (bytes[0] & 0x80) != 0 else { return [] }
        var out: [(UInt8, UInt8, UInt8)] = []
        var i = 1
        var runningStatus: UInt8 = 0
        while i < bytes.count {
            // Skip timestamp byte if high bit set and next byte is status
            if (bytes[i] & 0x80) != 0 {
                if i + 1 < bytes.count && (bytes[i + 1] & 0x80) != 0 {
                    runningStatus = bytes[i + 1]
                    i += 2
                } else {
                    i += 1
                    continue
                }
            }
            let cmd = runningStatus & 0xF0
            if cmd == 0x80 || cmd == 0x90 || cmd == 0xB0 || cmd == 0xE0 {
                guard i + 1 < bytes.count else { break }
                out.append((runningStatus, bytes[i], bytes[i + 1]))
                i += 2
            } else if cmd == 0xC0 || cmd == 0xD0 {
                guard i < bytes.count else { break }
                out.append((runningStatus, bytes[i], 0))
                i += 1
            } else {
                i += 1
            }
        }
        return out
    }

    /// Encodes a single 3-byte MIDI event into a BLE-MIDI GATT packet with 13-bit millisecond timestamp.
    public static func encodePacket(status: UInt8, d1: UInt8, d2: UInt8, timestampMs: UInt16 = 0) -> Data {
        let header: UInt8 = 0x80 | UInt8((timestampMs >> 7) & 0x3F)
        let tsLow: UInt8 = 0x80 | UInt8(timestampMs & 0x7F)
        return Data([header, tsLow, status, d1, d2])
    }
}

public final class SayrBLEMidiManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    @Published public var bluetoothStateText: String = "Bluetooth ocioso"
    @Published public var isScanning: Bool = false
    @Published public var discoveredDevices: [BLEMidiDeviceInfo] = []
    @Published public var connectedDeviceName: String? = nil

    public var onReceiveMidiMessage: ((UInt8, UInt8, UInt8) -> Void)?

    private var central: CBCentralManager?
    private var peripherals: [UUID: CBPeripheral] = [:]
    private var connectedPeripheral: CBPeripheral?
    private var midiCharacteristic: CBCharacteristic?

    public override init() {
        super.init()
    }

    public func startScan() {
        if central == nil {
            central = CBCentralManager(delegate: self, queue: .main)
        }
        guard let central else { return }
        if central.state == .poweredOn {
            isScanning = true
            bluetoothStateText = "Buscando dispositivos BLE-MIDI..."
            central.scanForPeripherals(withServices: [BLEMidiPacketParser.serviceUUID], options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        } else {
            bluetoothStateText = "Aguardando Bluetooth ficar pronto..."
        }
    }

    public func stopScan() {
        central?.stopScan()
        isScanning = false
        bluetoothStateText = connectedDeviceName != nil ? "Conectado a \(connectedDeviceName!)" : "Scan BLE-MIDI pausado"
    }

    public func connect(deviceId: UUID) {
        guard let p = peripherals[deviceId] else { return }
        central?.stopScan()
        isScanning = false
        connectedPeripheral = p
        p.delegate = self
        central?.connect(p, options: nil)
        bluetoothStateText = "Conectando a \(p.name ?? "BLE-MIDI")..."
    }

    public func disconnect() {
        if let p = connectedPeripheral {
            central?.cancelPeripheralConnection(p)
        }
        connectedPeripheral = nil
        midiCharacteristic = nil
        connectedDeviceName = nil
        bluetoothStateText = "BLE-MIDI desconectado"
    }

    public func sendMidi(status: UInt8, d1: UInt8, d2: UInt8) {
        guard let p = connectedPeripheral, let char = midiCharacteristic else { return }
        let ts = UInt16(Date().timeIntervalSince1970 * 1000.0) & 0x1FFF
        let packet = BLEMidiPacketParser.encodePacket(status: status, d1: d1, d2: d2, timestampMs: ts)
        p.writeValue(packet, for: char, type: .withoutResponse)
    }

    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            bluetoothStateText = "Bluetooth pronto para BLE-MIDI"
            if isScanning {
                central.scanForPeripherals(withServices: [BLEMidiPacketParser.serviceUUID], options: nil)
            }
        case .poweredOff:
            bluetoothStateText = "Bluetooth desligado no macOS"
            isScanning = false
        case .unauthorized:
            bluetoothStateText = "Permissão de Bluetooth necessária"
            isScanning = false
        default:
            bluetoothStateText = "Bluetooth indisponível"
            isScanning = false
        }
    }

    public func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        peripherals[peripheral.identifier] = peripheral
        let info = BLEMidiDeviceInfo(
            id: peripheral.identifier,
            name: peripheral.name ?? "Controlador BLE-MIDI",
            rssi: RSSI.intValue,
            isConnected: connectedPeripheral?.identifier == peripheral.identifier
        )
        if let idx = discoveredDevices.firstIndex(where: { $0.id == info.id }) {
            discoveredDevices[idx] = info
        } else {
            discoveredDevices.append(info)
        }
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        let deviceName = peripheral.name ?? "BLE-MIDI"
        connectedDeviceName = deviceName
        bluetoothStateText = "Conectado: \(deviceName)"
        peripheral.discoverServices([BLEMidiPacketParser.serviceUUID])
    }

    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for s in services where s.uuid == BLEMidiPacketParser.serviceUUID {
            peripheral.discoverCharacteristics([BLEMidiPacketParser.characteristicUUID], for: s)
        }
    }

    public func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let chars = service.characteristics else { return }
        for c in chars where c.uuid == BLEMidiPacketParser.characteristicUUID {
            midiCharacteristic = c
            peripheral.setNotifyValue(true, for: c)
        }
    }

    public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        let msgs = BLEMidiPacketParser.decodePacket(data)
        for m in msgs {
            onReceiveMidiMessage?(m.status, m.d1, m.d2)
        }
    }
}
