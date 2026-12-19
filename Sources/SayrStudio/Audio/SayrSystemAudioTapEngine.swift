import AppKit
import AudioToolbox
import CoreAudio
import Foundation

/// Represents an audio-capable macOS application that can be targeted by the Core Audio Process Tap.
public struct SystemAudioTargetApp: Identifiable, Hashable {
    public let id: AudioObjectID
    public let pid: pid_t
    public let name: String
    public let bundleID: String
    public let isRunningOutput: Bool
}

/// Native macOS 14.2+ Core Audio Process Tap Engine (zero virtual driver required).
/// Captures either a specific application's audio (Spotify, Safari/YouTube, Apple Music, DAW)
/// or all system audio while automatically excluding Sayr Studio's own PID to prevent feedback loops.
@MainActor
public final class SayrSystemAudioTapEngine: ObservableObject {
    @Published public var isCapturing: Bool = false
    @Published public var availableApps: [SystemAudioTargetApp] = []
    @Published public var selectedTarget: SystemAudioTargetApp? = nil // nil = Todo o Sistema (exceto Sayr Studio)
    @Published public var activeSampleRate: Double = 48000.0
    @Published public var liveLevel: Float = 0.0
    @Published public var statusMessage: String = "Pronto (Core Audio Process Tap)"
    @Published public var lastErrorMessage: String? = nil

    /// Fired on the CoreAudio IO queue with 2048-frame mono Float32 windows + native sample rate.
    public var onAnalysisFrame: (([Float], Double) -> Void)?

    private var tapObjectID: AudioObjectID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateDeviceID: AudioObjectID = AudioObjectID(kAudioObjectUnknown)
    private var ioProcID: AudioDeviceIOProcID? = nil
    private let ioQueue = DispatchQueue(label: "labs.sayraudio.system.tap.io", qos: .userInteractive)

    /// Window accumulator accessed exclusively on `ioQueue`.
    private final class TapAccumulator {
        var ring: [Float] = []
        let windowSize = 2048
        let hopSize = 512
        var sampleRate: Double = 48000.0
        var onFrame: (([Float], Double) -> Void)?
        var onPeak: ((Float) -> Void)?
        var frameCounter: Int = 0

        func ingest(mono: [Float]) {
            guard !mono.isEmpty else { return }
            ring.append(contentsOf: mono)
            var peak: Float = 0.0
            for s in mono {
                let a = abs(s)
                if a > peak { peak = a }
            }
            frameCounter += 1
            if frameCounter % 3 == 0 {
                onPeak?(min(1.0, peak))
            }
            while ring.count >= windowSize {
                let window = Array(ring.prefix(windowSize))
                ring.removeFirst(hopSize)
                onFrame?(window, sampleRate)
            }
        }
    }

    private var accumulator: TapAccumulator? = nil

    public static var isSupported: Bool {
        if #available(macOS 14.2, *) { return true }
        return false
    }

    public init() {
        refreshAudioApps()
    }

    deinit {
        let tapID = tapObjectID
        let aggID = aggregateDeviceID
        let procID = ioProcID
        if aggID != AudioObjectID(kAudioObjectUnknown) {
            if let proc = procID {
                AudioDeviceStop(aggID, proc)
                AudioDeviceDestroyIOProcID(aggID, proc)
            }
            AudioHardwareDestroyAggregateDevice(aggID)
        }
        if tapID != AudioObjectID(kAudioObjectUnknown) {
            if #available(macOS 14.2, *) {
                AudioHardwareDestroyProcessTap(tapID)
            }
        }
    }

    // MARK: - Process Discovery (CoreAudio Process Object List)

    public func refreshAudioApps() {
        guard Self.isSupported else {
            availableApps = []
            statusMessage = "Requer macOS 14.2+ (use BlackHole/Loopback)"
            return
        }

        let myPID = ProcessInfo.processInfo.processIdentifier
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &addr,
            0,
            nil,
            &dataSize
        ) == noErr, dataSize > 0 else {
            availableApps = []
            return
        }

        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        var processIDs = [AudioObjectID](repeating: AudioObjectID(kAudioObjectUnknown), count: count)
        guard AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &addr,
            0,
            nil,
            &dataSize,
            &processIDs
        ) == noErr else {
            availableApps = []
            return
        }

        var found: [SystemAudioTargetApp] = []
        var seenPIDs = Set<pid_t>()

        for procObj in processIDs {
            var pid: pid_t = 0
            var pidSize = UInt32(MemoryLayout<pid_t>.size)
            var pidAddr = AudioObjectPropertyAddress(
                mSelector: kAudioProcessPropertyPID,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            guard AudioObjectGetPropertyData(procObj, &pidAddr, 0, nil, &pidSize, &pid) == noErr,
                  pid > 0, pid != myPID, !seenPIDs.contains(pid) else {
                continue
            }

            var isOutput: UInt32 = 0
            var outSize = UInt32(MemoryLayout<UInt32>.size)
            var outAddr = AudioObjectPropertyAddress(
                mSelector: kAudioProcessPropertyIsRunningOutput,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            _ = AudioObjectGetPropertyData(procObj, &outAddr, 0, nil, &outSize, &isOutput)

            var cfBundle: Unmanaged<CFString>? = nil
            var bSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
            var bAddr = AudioObjectPropertyAddress(
                mSelector: kAudioProcessPropertyBundleID,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            var bundleID = ""
            if AudioObjectGetPropertyData(procObj, &bAddr, 0, nil, &bSize, &cfBundle) == noErr,
               let cf = cfBundle?.takeRetainedValue() {
                bundleID = cf as String
            }

            let runningApp = NSRunningApplication(processIdentifier: pid)
            let appName = runningApp?.localizedName
                ?? (bundleID.split(separator: ".").last.map(String.init))
                ?? "Processo \(pid)"

            // Skip background daemons with no GUI unless they are actively outputting audio
            if runningApp == nil && isOutput == 0 { continue }

            seenPIDs.insert(pid)
            found.append(SystemAudioTargetApp(
                id: procObj,
                pid: pid,
                name: appName,
                bundleID: bundleID,
                isRunningOutput: isOutput != 0
            ))
        }

        found.sort { lhs, rhs in
            if lhs.isRunningOutput != rhs.isRunningOutput { return lhs.isRunningOutput }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
        availableApps = found

        if let sel = selectedTarget, !found.contains(where: { $0.pid == sel.pid }) {
            selectedTarget = nil
        }
    }

    // MARK: - Start / Stop Native Core Audio Process Tap

    public func toggleCapture() {
        if isCapturing {
            stop()
        } else {
            start()
        }
    }

    public func selectTarget(_ target: SystemAudioTargetApp?) {
        let wasCapturing = isCapturing
        selectedTarget = target
        if wasCapturing {
            stop()
            start()
        }
    }

    public func start() {
        stop()
        lastErrorMessage = nil

        guard #available(macOS 14.2, *) else {
            let msg = "Process Tap nativo requer macOS 14.2 ou superior"
            lastErrorMessage = msg
            statusMessage = msg
            return
        }

        // 1. Build CATapDescription (either target app OR full system excluding Sayr Studio)
        let tapDesc: CATapDescription
        let targetLabel: String
        if let target = selectedTarget {
            tapDesc = CATapDescription(monoMixdownOfProcesses: [target.id])
            targetLabel = target.name
        } else {
            var excluded: [AudioObjectID] = []
            if let myObj = translatePIDToAudioObjectID(ProcessInfo.processInfo.processIdentifier) {
                excluded.append(myObj)
            }
            tapDesc = CATapDescription(monoGlobalTapButExcludeProcesses: excluded)
            targetLabel = "Sistema (sem Sayr)"
        }

        tapDesc.name = "Sayr Melograph System Tap"
        tapDesc.isPrivate = true
        tapDesc.muteBehavior = .unmuted

        // 2. Create Process Tap
        var newTapID = AudioObjectID(kAudioObjectUnknown)
        let tapStatus = AudioHardwareCreateProcessTap(tapDesc, &newTapID)
        guard tapStatus == noErr, newTapID != AudioObjectID(kAudioObjectUnknown) else {
            let msg = "Permissão de Áudio do Sistema negada ou indisponível (OSStatus \(tapStatus)). Verifique Ajustes do Sistema → Privacidade → Áudio do Sistema."
            lastErrorMessage = msg
            statusMessage = "Permissão necessária (OSStatus \(tapStatus))"
            return
        }
        self.tapObjectID = newTapID

        // 3. Query Tap UID & Native Format (sampleRate)
        guard let tapUID = readTapUID(tapID: newTapID) else {
            cleanupCoreAudioResources()
            lastErrorMessage = "Falha ao obter UID do Process Tap"
            statusMessage = "Erro ao iniciar Tap"
            return
        }
        let detectedSR = readTapSampleRate(tapID: newTapID) ?? 48000.0
        self.activeSampleRate = detectedSR

        // 4. Create Private Aggregate Device hosting the Tap
        let aggUID = "labs.sayraudio.melograph.tap.\(UUID().uuidString)"
        let tapEntry: [String: Any] = [
            kAudioSubTapUIDKey: tapUID,
            kAudioSubTapDriftCompensationKey: true
        ]
        let aggDesc: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Sayr Melograph Loopback",
            kAudioAggregateDeviceUIDKey: aggUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [tapEntry]
        ]

        var newAggID = AudioObjectID(kAudioObjectUnknown)
        let aggStatus = AudioHardwareCreateAggregateDevice(aggDesc as CFDictionary, &newAggID)
        guard aggStatus == noErr, newAggID != AudioObjectID(kAudioObjectUnknown) else {
            cleanupCoreAudioResources()
            let msg = "Falha ao criar dispositivo agregado privado (OSStatus \(aggStatus))"
            lastErrorMessage = msg
            statusMessage = "Erro CoreAudio (\(aggStatus))"
            return
        }
        self.aggregateDeviceID = newAggID

        // 5. Prepare accumulator & IOProc block
        let acc = TapAccumulator()
        acc.sampleRate = detectedSR
        acc.onFrame = self.onAnalysisFrame
        acc.onPeak = { [weak self] peak in
            Task { @MainActor [weak self] in
                self?.liveLevel = peak
            }
        }
        self.accumulator = acc

        var procID: AudioDeviceIOProcID? = nil
        let ioStatus = AudioDeviceCreateIOProcIDWithBlock(&procID, newAggID, ioQueue) { _, inInputData, _, _, _ in
            let abl = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inInputData))
            guard let firstBuf = abl.first, let mData = firstBuf.mData else { return }
            let channels = max(1, Int(firstBuf.mNumberChannels))
            let totalFloats = Int(firstBuf.mDataByteSize) / MemoryLayout<Float>.size
            let frameCount = totalFloats / channels
            guard frameCount > 0 else { return }

            let ptr = mData.assumingMemoryBound(to: Float.self)
            var mono = [Float](repeating: 0, count: frameCount)
            if channels == 1 {
                for i in 0..<frameCount {
                    mono[i] = ptr[i]
                }
            } else {
                let invCh = 1.0 / Float(channels)
                for i in 0..<frameCount {
                    var sum: Float = 0
                    let base = i * channels
                    for c in 0..<channels {
                        sum += ptr[base + c]
                    }
                    mono[i] = sum * invCh
                }
            }
            acc.ingest(mono: mono)
        }

        guard ioStatus == noErr, let validProcID = procID else {
            cleanupCoreAudioResources()
            let msg = "Falha ao registrar IOProc de captura (OSStatus \(ioStatus))"
            lastErrorMessage = msg
            statusMessage = "Erro IOProc (\(ioStatus))"
            return
        }
        self.ioProcID = validProcID

        // 6. Start CoreAudio capture
        let startStatus = AudioDeviceStart(newAggID, validProcID)
        guard startStatus == noErr else {
            cleanupCoreAudioResources()
            let msg = "Falha ao iniciar captura do sistema (OSStatus \(startStatus))"
            lastErrorMessage = msg
            statusMessage = "Erro ao iniciar (\(startStatus))"
            return
        }

        self.isCapturing = true
        self.statusMessage = "Capturando: \(targetLabel) · \(Int(detectedSR)) Hz"
    }

    public func stop() {
        cleanupCoreAudioResources()
        isCapturing = false
        liveLevel = 0.0
        if lastErrorMessage == nil {
            statusMessage = "Pronto (Core Audio Process Tap)"
        }
    }

    // MARK: - CoreAudio Helpers

    private func cleanupCoreAudioResources() {
        if aggregateDeviceID != AudioObjectID(kAudioObjectUnknown) {
            if let proc = ioProcID {
                AudioDeviceStop(aggregateDeviceID, proc)
                AudioDeviceDestroyIOProcID(aggregateDeviceID, proc)
                ioProcID = nil
            }
            AudioHardwareDestroyAggregateDevice(aggregateDeviceID)
            aggregateDeviceID = AudioObjectID(kAudioObjectUnknown)
        }
        if tapObjectID != AudioObjectID(kAudioObjectUnknown) {
            if #available(macOS 14.2, *) {
                AudioHardwareDestroyProcessTap(tapObjectID)
            }
            tapObjectID = AudioObjectID(kAudioObjectUnknown)
        }
        accumulator = nil
    }

    private func translatePIDToAudioObjectID(_ pid: pid_t) -> AudioObjectID? {
        var mutablePID = pid
        var procObj = AudioObjectID(kAudioObjectUnknown)
        var outSize = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &addr,
            UInt32(MemoryLayout<pid_t>.size),
            &mutablePID,
            &outSize,
            &procObj
        )
        guard status == noErr, procObj != AudioObjectID(kAudioObjectUnknown) else { return nil }
        return procObj
    }

    private func readTapUID(tapID: AudioObjectID) -> String? {
        var cfUID: Unmanaged<CFString>? = nil
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyUID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectGetPropertyData(tapID, &addr, 0, nil, &size, &cfUID) == noErr,
              let uid = cfUID?.takeRetainedValue() else {
            return nil
        }
        return uid as String
    }

    private func readTapSampleRate(tapID: AudioObjectID) -> Double? {
        var asbd = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyFormat,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectGetPropertyData(tapID, &addr, 0, nil, &size, &asbd) == noErr,
              asbd.mSampleRate.isFinite, asbd.mSampleRate >= 8000.0 else {
            return nil
        }
        return asbd.mSampleRate
    }
}
