import Foundation
import Network

// MARK: - SayrSync Local Session & Transport Clock Bridge (Bonjour / UDP Link-Style)

public struct SayrSyncPayload: Codable, Equatable, Sendable {
    public let senderId: String
    public let bpm: Int
    public let maqamId: String
    public let rootQ: Int
    public let iqaId: String
    public let transportPlaying: Bool
    public let timestamp: TimeInterval
    public let portalKind: String?
    public let ensembleBarIndex: Int?
    public let ensembleBarCount: Int?
    public let ensembleTitle: String?
    public let bassTuningId: String?
    public let lastNoteQ: Int?

    public init(
        senderId: String,
        bpm: Int,
        maqamId: String,
        rootQ: Int,
        iqaId: String,
        transportPlaying: Bool,
        timestamp: TimeInterval = Date().timeIntervalSinceReferenceDate,
        portalKind: String? = nil,
        ensembleBarIndex: Int? = nil,
        ensembleBarCount: Int? = nil,
        ensembleTitle: String? = nil,
        bassTuningId: String? = nil,
        lastNoteQ: Int? = nil
    ) {
        self.senderId = senderId
        self.bpm = bpm
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.iqaId = iqaId
        self.transportPlaying = transportPlaying
        self.timestamp = timestamp
        self.portalKind = portalKind
        self.ensembleBarIndex = ensembleBarIndex
        self.ensembleBarCount = ensembleBarCount
        self.ensembleTitle = ensembleTitle
        self.bassTuningId = bassTuningId
        self.lastNoteQ = lastNoteQ
    }
}

public final class SayrSyncBridge: @unchecked Sendable {
    public static let serviceType = "_sayrsync._udp"
    public let peerId: String = UUID().uuidString.prefix(8).lowercased()

    private let queue = DispatchQueue(label: "labs.sayraudio.sync.bonjour", qos: .utility)
    private var listener: NWListener?
    private var browser: NWBrowser?
    private var activeConnections: [NWConnection] = []
    private var isRunning = false

    public var onRemoteSync: (@Sendable (SayrSyncPayload) -> Void)?
    public var onPeerCountChanged: (@Sendable (Int) -> Void)?

    public init() {}

    public func start() {
        queue.async { [weak self] in
            guard let self, !self.isRunning else { return }
            self.isRunning = true

            // 1. Advertise local Sayr Studio session via Bonjour UDP
            let params = NWParameters.udp
            params.includePeerToPeer = true
            if let listener = try? NWListener(using: params) {
                listener.service = NWListener.Service(name: "SayrStudio-\(self.peerId)", type: Self.serviceType)
                listener.newConnectionHandler = { [weak self] conn in
                    self?.acceptConnection(conn)
                }
                listener.start(queue: self.queue)
                self.listener = listener
            }

            // 2. Browse peer Sayr Studio instances on LAN
            let browser = NWBrowser(for: .bonjour(type: Self.serviceType, domain: nil), using: params)
            browser.browseResultsChangedHandler = { [weak self] results, _ in
                guard let self else { return }
                let peerCount = max(0, results.count - 1)
                self.onPeerCountChanged?(peerCount)
                for result in results {
                    if case let .service(name, _, _, _) = result.endpoint, name.contains(self.peerId) {
                        continue
                    }
                    let conn = NWConnection(to: result.endpoint, using: params)
                    self.acceptConnection(conn)
                }
            }
            browser.start(queue: self.queue)
            self.browser = browser
        }
    }

    public func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            self.isRunning = false
            self.listener?.cancel()
            self.listener = nil
            self.browser?.cancel()
            self.browser = nil
            for conn in self.activeConnections { conn.cancel() }
            self.activeConnections.removeAll()
            self.onPeerCountChanged?(0)
        }
    }

    public func broadcast(_ payload: SayrSyncPayload) {
        queue.async { [weak self] in
            guard let self, self.isRunning, !self.activeConnections.isEmpty else { return }
            guard let data = try? JSONEncoder().encode(payload) else { return }
            for conn in self.activeConnections where conn.state == .ready {
                conn.send(content: data, completion: .contentProcessed { _ in })
            }
        }
    }

    private func acceptConnection(_ conn: NWConnection) {
        if activeConnections.count >= 8 { return }
        activeConnections.append(conn)
        conn.stateUpdateHandler = { [weak self] state in
            if case .cancelled = state {
                self?.activeConnections.removeAll { $0 === conn }
            }
        }
        receiveLoop(on: conn)
        conn.start(queue: queue)
    }

    private func receiveLoop(on conn: NWConnection) {
        conn.receiveMessage { [weak self] data, _, _, error in
            guard let self else { return }
            if let data, !data.isEmpty,
               let payload = try? JSONDecoder().decode(SayrSyncPayload.self, from: data),
               payload.senderId != self.peerId {
                self.onRemoteSync?(payload)
            }
            if error == nil && self.isRunning {
                self.receiveLoop(on: conn)
            }
        }
    }
}
