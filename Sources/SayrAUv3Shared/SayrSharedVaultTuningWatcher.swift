import Foundation

// MARK: - Ciclo 9 (Frente A) · SharedVault MTS-ESP Live Tuning Watcher para os 8 AUv3s
//
// Permite que todos os 8 plugins AUv3 do Sayr Studio macOS acompanhem em tempo real
// as mudanças de Maqam, tônica e passo de trilha .sayrpack/v3 publicadas pelo app
// principal em `SayrSharedVault/mts-esp-active.json` (sem bloquear a audio thread).

public struct SayrSharedVaultTuningSnapshot: Sendable, Equatable {
    public let schema: String
    public let name: String
    public let a4Hz: Double
    public let frequenciesHz: [Double]
    public let updatedAt: String

    public init(schema: String, name: String, a4Hz: Double, frequenciesHz: [Double], updatedAt: String) {
        self.schema = schema
        self.name = name
        self.a4Hz = a4Hz
        self.frequenciesHz = frequenciesHz
        self.updatedAt = updatedAt
    }

    /// Deriva uma tabela Scala de 12 graus em cents relativa a `rootMidi` (padrão C4 = 60),
    /// permitindo que AUv3s baseados em cents/Scala (Retuner, Resonator, etc.) consumam
    /// fielmente o snapshot MTS-ESP de 128 notas.
    public func derivedScalaCents(rootMidi: Int = 60) -> [Double] {
        guard frequenciesHz.count == 128 else { return [] }
        let baseIdx = max(0, min(115, rootMidi))
        let f0 = frequenciesHz[baseIdx]
        guard f0.isFinite && f0 > 0 else { return [] }
        var cents: [Double] = []
        cents.reserveCapacity(12)
        for step in 1...12 {
            let f = frequenciesHz[baseIdx + step]
            if f.isFinite && f > 0 {
                let c = 1200.0 * log2(f / f0)
                cents.append(c > 0 ? c : Double(step) * 100.0)
            } else {
                cents.append(Double(step) * 100.0)
            }
        }
        return cents
    }
}

public final class SayrSharedVaultTuningWatcher: @unchecked Sendable {
    public static let appGroupID = "group.labs.sayraudio.studio.shared"
    public static let fileName = "mts-esp-active.json"

    private let queue = DispatchQueue(label: "labs.sayraudio.auv3.mtsesp.watcher", qos: .utility)
    private let lock = NSLock()
    private var timer: DispatchSourceTimer?
    private var lastModificationDate: Date?
    private var lastLoadedURL: URL?
    private var customDirectoryOverride: URL?
    private var _isEnabled: Bool = true
    private var _latestSnapshot: SayrSharedVaultTuningSnapshot?
    private var _onUpdate: ((SayrSharedVaultTuningSnapshot) -> Void)?

    public var isEnabled: Bool {
        get { lock.lock(); defer { lock.unlock() }; return _isEnabled }
        set {
            lock.lock()
            let changed = _isEnabled != newValue
            _isEnabled = newValue
            let cached = _latestSnapshot
            let cb = _onUpdate
            lock.unlock()
            if changed && newValue {
                if let snap = pollNow() ?? cached {
                    DispatchQueue.main.async { cb?(snap) }
                }
            }
        }
    }

    public var latestSnapshot: SayrSharedVaultTuningSnapshot? {
        lock.lock(); defer { lock.unlock() }
        return _latestSnapshot
    }

    public init(directoryOverride: URL? = nil, onUpdate: ((SayrSharedVaultTuningSnapshot) -> Void)? = nil) {
        self.customDirectoryOverride = directoryOverride
        self._onUpdate = onUpdate
    }

    deinit {
        stop()
    }

    public static func candidateSnapshotURLs(directoryOverride: URL? = nil) -> [URL] {
        if let override = directoryOverride {
            return [override.appendingPathComponent(fileName)]
        }
        var urls: [URL] = []
        if let grp = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            urls.append(grp.appendingPathComponent("SayrSharedVault", isDirectory: true).appendingPathComponent(fileName))
        }
        if let appSup = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            urls.append(appSup.appendingPathComponent("SayrAudioLabs/SharedVault", isDirectory: true).appendingPathComponent(fileName))
            urls.append(appSup.appendingPathComponent("SayrAudioLabs/SayrSharedVault", isDirectory: true).appendingPathComponent(fileName))
        }
        return urls
    }

    public static func loadSnapshot(from url: URL) -> SayrSharedVaultTuningSnapshot? {
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let freqsAny = json["frequenciesHz"] as? [NSNumber],
              freqsAny.count == 128 else {
            return nil
        }
        let freqs = freqsAny.map { $0.doubleValue }
        guard freqs.allSatisfy({ $0.isFinite && $0 > 0.0 && $0 < 30000.0 }) else {
            return nil
        }
        let schema = (json["schema"] as? String) ?? "sayr-mts-esp/1.0"
        let name = (json["name"] as? String) ?? "Sayr Studio MTS-ESP"
        let a4Hz = (json["a4Hz"] as? NSNumber)?.doubleValue ?? 440.0
        let updatedAt = (json["updatedAt"] as? String) ?? ""
        return SayrSharedVaultTuningSnapshot(
            schema: schema,
            name: name,
            a4Hz: a4Hz.isFinite && a4Hz > 200.0 ? a4Hz : 440.0,
            frequenciesHz: freqs,
            updatedAt: updatedAt
        )
    }

    public func start(intervalSeconds: TimeInterval = 0.5) {
        queue.async { [weak self] in
            guard let self else { return }
            self.timer?.cancel()
            let t = DispatchSource.makeTimerSource(queue: self.queue)
            let ms = max(150, Int(intervalSeconds * 1000.0))
            t.schedule(deadline: .now(), repeating: .milliseconds(ms), leeway: .milliseconds(80))
            t.setEventHandler { [weak self] in
                guard let self else { return }
                guard self.isEnabled else { return }
                if let snap = self.checkForUpdateOnQueue() {
                    self.lock.lock()
                    let cb = self._onUpdate
                    self.lock.unlock()
                    DispatchQueue.main.async { cb?(snap) }
                }
            }
            self.timer = t
            t.resume()
        }
    }

    public func stop() {
        queue.async { [weak self] in
            self?.timer?.cancel()
            self?.timer = nil
        }
    }

    /// Verifica sincronamente se há novo snapshot no SharedVault (útil para inicialização e QA).
    @discardableResult
    public func pollNow(force: Bool = false) -> SayrSharedVaultTuningSnapshot? {
        guard isEnabled || force else { return nil }
        return checkForUpdateOnQueue(force: force)
    }

    private func checkForUpdateOnQueue(force: Bool = false) -> SayrSharedVaultTuningSnapshot? {
        let fm = FileManager.default
        let candidates = Self.candidateSnapshotURLs(directoryOverride: customDirectoryOverride)
        var newestURL: URL?
        var newestDate: Date?

        for url in candidates {
            guard fm.fileExists(atPath: url.path),
                  let attrs = try? fm.attributesOfItem(atPath: url.path),
                  let mdate = attrs[.modificationDate] as? Date else {
                continue
            }
            if newestDate == nil || mdate > newestDate! {
                newestDate = mdate
                newestURL = url
            }
        }

        guard let targetURL = newestURL, let targetDate = newestDate else { return nil }

        lock.lock()
        let unchanged = !force && lastLoadedURL == targetURL && lastModificationDate == targetDate
        lock.unlock()
        if unchanged { return nil }

        guard let snap = Self.loadSnapshot(from: targetURL) else { return nil }

        lock.lock()
        lastLoadedURL = targetURL
        lastModificationDate = targetDate
        _latestSnapshot = snap
        lock.unlock()
        return snap
    }
}
