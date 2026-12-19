import AppKit
import Foundation

// MARK: - 1. iCloud Key-Value Sync Engine (graceful local fallback)

public final class SayrCloudSyncEngine {
    public static let shared = SayrCloudSyncEngine()
    private let cloudKey = "labs.sayraudio.studio.cloud.snapshot.v1"

    public struct CloudSyncSnapshot: Codable, Equatable {
        public let updatedAt: Double
        public let maqamId: String
        public let rootQ: Int
        public let bpm: Int
        public let iqaId: String
        public let themeId: String
        public let completedLessonIds: [String]
    }

    public func pushSnapshot(_ snap: CloudSyncSnapshot) -> String {
        guard let data = try? JSONEncoder().encode(snap) else {
            return "Erro ao codificar snapshot iCloud"
        }
        let store = NSUbiquitousKeyValueStore.default
        store.set(data, forKey: cloudKey)
        let synced = store.synchronize()
        UserDefaults.standard.set(data, forKey: cloudKey)
        return synced
            ? "iCloud sincronizado (\(snap.completedLessonIds.count) lições, \(snap.maqamId))"
            : "Snapshot salvo localmente (iCloud indisponível nesta conta)"
    }

    public func pullSnapshot() -> CloudSyncSnapshot? {
        let store = NSUbiquitousKeyValueStore.default
        store.synchronize()
        if let data = store.data(forKey: cloudKey),
           let snap = try? JSONDecoder().decode(CloudSyncSnapshot.self, from: data) {
            return snap
        }
        if let local = UserDefaults.standard.data(forKey: cloudKey),
           let snap = try? JSONDecoder().decode(CloudSyncSnapshot.self, from: local) {
            return snap
        }
        return nil
    }
}

// MARK: - 2. Lightweight Version & Update Status Helper

public enum SayrUpdateChecker {
    public static var currentVersion: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "35.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "35.0.0"
        return "v\(short) (\(build))"
    }

    public static var updateStatusSummary: String {
        "Sayr Studio \(currentVersion) · Canal estável macOS arm64"
    }
}

// MARK: - 3. Modal 24-TET Backing Track Engine

public enum SayrModalBackingTrackEngine {
    /// Computes the modal bass/pad quarter-tone offset for a 4-cycle modal cadence:
    /// Cycles 0-1: Qarar (0), Cycle 2: Ghammaz (ghammazQ), Cycle 3: Cadential return to Qarar (0).
    public static func bassQuarterToneOffset(cycleIndex: Int, stepIndex: Int, totalSteps: Int, ghammazQ: Int) -> Int? {
        guard stepIndex == 0 || (totalSteps >= 8 && stepIndex == totalSteps / 2) else { return nil }
        let bar = cycleIndex % 4
        if bar == 2 {
            return ghammazQ
        }
        if bar == 3 && stepIndex > 0 {
            return max(0, ghammazQ - 4)
        }
        return 0
    }
}
