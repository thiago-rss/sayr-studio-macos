import AppKit
import AudioToolbox
import CoreAudio
import CoreMedia
import Foundation
import ScreenCaptureKit

/// Capture backend for native macOS System Audio Loopback.
public enum LoopbackCaptureBackend: String, CaseIterable, Identifiable {
    case screenCaptureKit
    case coreAudioProcessTap

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .screenCaptureKit: return "ScreenCaptureKit"
        case .coreAudioProcessTap: return "Process Tap"
        }
    }
}

/// Represents a grouped macOS application (including multi-process helpers such as Google Chrome Helper).
public struct SystemAudioTargetApp: Identifiable, Hashable {
    public let id: String            // base bundleID or fallback key
    public let name: String
    public let bundleID: String
    public let objectIDs: [AudioObjectID]
    public let pids: [pid_t]
    public let isRunningOutput: Bool
}

/// Dual-Backend Native macOS System Audio Loopback Engine (zero virtual driver required).
/// - Backend 1 (Default): `ScreenCaptureKit` (`SCStream` audio-only, macOS 13+) — handles multi-process browsers
///   like Google Chrome, Safari, Edge, Brave, Spotify, and DAWs with automatic PID-independent exclusion of Sayr Studio.
/// - Backend 2: Core Audio Process Tap (`CATapDescription` + `AudioHardwareCreateProcessTap`, macOS 14.2+) with
///   multi-process bundle grouping (so Chrome Helper Audio Service is included automatically).
@MainActor
public final class SayrSystemAudioTapEngine: ObservableObject {
    @Published public var backend: LoopbackCaptureBackend = .screenCaptureKit
    @Published public var isCapturing: Bool = false
    @Published public var availableApps: [SystemAudioTargetApp] = []
    @Published public var selectedTarget: SystemAudioTargetApp? = nil // nil = Todo o Sistema (exceto Sayr Studio)
    @Published public var activeSampleRate: Double = 48000.0
    @Published public var liveLevel: Float = 0.0
    @Published public var statusMessage: String = "Pronto (ScreenCaptureKit · Chrome/YouTube)"
    @Published public var lastErrorMessage: String? = nil
    @Published public var needsPermissionHint: Bool = false

    /// Fired on the audio IO queue with 2048-frame mono Float32 windows + sample rate + peak RMS.
    public var onAnalysisFrame: (([Float], Double) -> Void)?

    // CoreAudio Process Tap handles
    private var tapObjectID: AudioObjectID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateDeviceID: AudioObjectID = AudioObjectID(kAudioObjectUnknown)
    private var ioProcID: AudioDeviceIOProcID? = nil

    // ScreenCaptureKit handles
    private var scStream: SCStream? = nil
    private var scOutputDelegate: SCAudioStreamOutputHandler? = nil

    private let ioQueue = DispatchQueue(label: "labs.sayraudio.system.tap.io", qos: .userInteractive)
    private var silenceWatchdogTask: Task<Void, Never>? = nil

    /// Window accumulator accessed exclusively on `ioQueue`.
    fileprivate final class TapAccumulator {
        var ring: [Float] = []
        let windowSize = 2048
        let hopSize = 512
        var sampleRate: Double = 48000.0
        var onFrame: (([Float], Double) -> Void)?
        var onPeak: ((Float, Int) -> Void)?
        var callbackCount: Int = 0
        var nonZeroCallbacks: Int = 0

        func ingest(mono: [Float]) {
            guard !mono.isEmpty else { return }
            callbackCount += 1
            var peak: Float = 0.0
            for s in mono {
                let a = abs(s)
                if a > peak { peak = a }
            }
            if peak > 1e-6 {
                nonZeroCallbacks += 1
            }
            ring.append(contentsOf: mono)
            if callbackCount % 3 == 0 {
                onPeak?(min(1.0, peak), nonZeroCallbacks)
            }
            while ring.count >= windowSize {
                let window = Array(ring.prefix(windowSize))
                ring.removeFirst(hopSize)
                onFrame?(window, sampleRate)
            }
        }
    }

    /// NSObject delegate receiving `CMSampleBuffer` audio packets from `SCStream`.
    fileprivate final class SCAudioStreamOutputHandler: NSObject, SCStreamOutput, SCStreamDelegate {
        let accumulator: TapAccumulator
        var onStreamError: ((String) -> Void)?

        init(accumulator: TapAccumulator) {
            self.accumulator = accumulator
        }

        func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
            guard type == .audio, CMSampleBufferIsValid(sampleBuffer) else { return }
            guard let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
                  let asbdPtr = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc) else {
                return
            }
            let asbd = asbdPtr.pointee
            let sr = asbd.mSampleRate
            if sr.isFinite && sr >= 8000.0 {
                accumulator.sampleRate = sr
            }

            let numFrames = CMSampleBufferGetNumSamples(sampleBuffer)
            guard numFrames > 0 else { return }

            var neededSize: Int = 0
            let sizeStatus = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
                sampleBuffer,
                bufferListSizeNeededOut: &neededSize,
                bufferListOut: nil,
                bufferListSize: 0,
                blockBufferAllocator: nil,
                blockBufferMemoryAllocator: nil,
                flags: 0,
                blockBufferOut: nil
            )
            guard sizeStatus == noErr, neededSize > 0 else { return }

            let rawBuf = UnsafeMutableRawPointer.allocate(byteCount: neededSize, alignment: MemoryLayout<AudioBufferList>.alignment)
            defer { rawBuf.deallocate() }
            let ablPtr = rawBuf.bindMemory(to: AudioBufferList.self, capacity: 1)
            var blockBuffer: CMBlockBuffer? = nil

            let status = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
                sampleBuffer,
                bufferListSizeNeededOut: nil,
                bufferListOut: ablPtr,
                bufferListSize: neededSize,
                blockBufferAllocator: nil,
                blockBufferMemoryAllocator: nil,
                flags: kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment,
                blockBufferOut: &blockBuffer
            )
            guard status == noErr else { return }

            let abl = UnsafeMutableAudioBufferListPointer(ablPtr)
            let isFloat = (asbd.mFormatFlags & kAudioFormatFlagIsFloat) != 0
            let isInt16 = !isFloat && asbd.mBitsPerChannel == 16
            var mono = [Float](repeating: 0, count: numFrames)
            var weight: Float = 0.0

            for buf in abl {
                guard let mData = buf.mData, buf.mDataByteSize > 0 else { continue }
                let ch = max(1, Int(buf.mNumberChannels))
                if isFloat {
                    let floats = Int(buf.mDataByteSize) / MemoryLayout<Float>.size
                    let frames = min(numFrames, floats / ch)
                    guard frames > 0 else { continue }
                    let ptr = mData.assumingMemoryBound(to: Float.self)
                    if ch == 1 {
                        for i in 0..<frames { mono[i] += ptr[i] }
                        weight += 1.0
                    } else {
                        for i in 0..<frames {
                            let base = i * ch
                            var s: Float = 0
                            for c in 0..<ch { s += ptr[base + c] }
                            mono[i] += s
                        }
                        weight += Float(ch)
                    }
                } else if isInt16 {
                    let samples = Int(buf.mDataByteSize) / MemoryLayout<Int16>.size
                    let frames = min(numFrames, samples / ch)
                    guard frames > 0 else { continue }
                    let ptr = mData.assumingMemoryBound(to: Int16.self)
                    let scale: Float = 1.0 / 32768.0
                    if ch == 1 {
                        for i in 0..<frames { mono[i] += Float(ptr[i]) * scale }
                        weight += 1.0
                    } else {
                        for i in 0..<frames {
                            let base = i * ch
                            var s: Float = 0
                            for c in 0..<ch { s += Float(ptr[base + c]) * scale }
                            mono[i] += s
                        }
                        weight += Float(ch)
                    }
                }
            }

            if weight > 1.0 {
                let inv = 1.0 / weight
                for i in 0..<numFrames { mono[i] *= inv }
            }
            accumulator.ingest(mono: mono)
        }

        func stream(_ stream: SCStream, didStopWithError error: Error) {
            onStreamError?(error.localizedDescription)
        }
    }

    private var accumulator: TapAccumulator? = nil

    public static var isSupported: Bool {
        return true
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

    public func openSystemAudioPrivacySettings() {
        let urlStr = (backend == .screenCaptureKit)
            ? "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
            : "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture"
        if let url = URL(string: urlStr) {
            NSWorkspace.shared.open(url)
        }
    }

    public func setBackend(_ newBackend: LoopbackCaptureBackend) {
        let wasCapturing = isCapturing
        if wasCapturing { stop() }
        backend = newBackend
        statusMessage = (newBackend == .screenCaptureKit)
            ? "Pronto (ScreenCaptureKit · Chrome/YouTube)"
            : "Pronto (Core Audio Process Tap)"
        if wasCapturing { start() }
    }

    // MARK: - Multi-Process App Discovery (Groups Chrome Helper under Google Chrome!)

    private static func normalizeBaseBundleID(_ raw: String) -> String {
        let lower = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if lower.isEmpty { return "" }
        // Group Chromium / Browser helper subprocesses under their parent browser bundle ID
        let helperSuffixes = [
            ".helper.renderer", ".helper.gpu", ".helper.plugin", ".helper.alerts",
            ".helper", ".renderer", ".gpu", ".audio"
        ]
        for suffix in helperSuffixes {
            if lower.lowercased().hasSuffix(suffix) {
                return String(lower.dropLast(suffix.count))
            }
        }
        if lower.hasPrefix("com.apple.WebKit") {
            return "com.apple.Safari"
        }
        return lower
    }

    public func refreshAudioApps() {
        let myPID = ProcessInfo.processInfo.processIdentifier
        let myBundle = Bundle.main.bundleIdentifier ?? "labs.sayraudio.studio.macos"

        struct GroupBucket {
            var name: String
            var bundleID: String
            var objectIDs: [AudioObjectID] = []
            var pids: [pid_t] = []
            var isRunningOutput: Bool = false
        }
        var groups: [String: GroupBucket] = [:]

        // 1. Query CoreAudio Process Objects (captures exact helper PIDs + isRunningOutput status)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        if AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize) == noErr,
           dataSize > 0 {
            let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
            var processIDs = [AudioObjectID](repeating: AudioObjectID(kAudioObjectUnknown), count: count)
            if AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize, &processIDs) == noErr {
                for procObj in processIDs {
                    var pid: pid_t = 0
                    var pidSize = UInt32(MemoryLayout<pid_t>.size)
                    var pidAddr = AudioObjectPropertyAddress(
                        mSelector: kAudioProcessPropertyPID,
                        mScope: kAudioObjectPropertyScopeGlobal,
                        mElement: kAudioObjectPropertyElementMain
                    )
                    guard AudioObjectGetPropertyData(procObj, &pidAddr, 0, nil, &pidSize, &pid) == noErr,
                          pid > 0, pid != myPID else { continue }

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
                    var rawBundle = ""
                    if AudioObjectGetPropertyData(procObj, &bAddr, 0, nil, &bSize, &cfBundle) == noErr,
                       let cf = cfBundle?.takeRetainedValue() {
                        rawBundle = cf as String
                    }

                    let baseBundle = Self.normalizeBaseBundleID(rawBundle)
                    if baseBundle == myBundle { continue }

                    let runningApp = NSRunningApplication(processIdentifier: pid)
                    let key = !baseBundle.isEmpty ? baseBundle : "pid_\(pid)"

                    // Resolve clean display name from parent app if possible
                    let parentApp = !baseBundle.isEmpty
                        ? NSRunningApplication.runningApplications(withBundleIdentifier: baseBundle).first
                        : runningApp
                    let displayName = parentApp?.localizedName
                        ?? runningApp?.localizedName
                        ?? (baseBundle.split(separator: ".").last.map(String.init))
                        ?? "Processo \(pid)"

                    if parentApp == nil && runningApp == nil && isOutput == 0 { continue }

                    var bucket = groups[key] ?? GroupBucket(name: displayName, bundleID: baseBundle)
                    if !bucket.objectIDs.contains(procObj) { bucket.objectIDs.append(procObj) }
                    if !bucket.pids.contains(pid) { bucket.pids.append(pid) }
                    if isOutput != 0 { bucket.isRunningOutput = true }
                    groups[key] = bucket
                }
            }
        }

        // 2. Also include visible user apps (Chrome, Safari, Spotify, Apple Music, DAWs) even before they start audio
        let commonAudioApps = NSWorkspace.shared.runningApplications.filter { app in
            app.activationPolicy == .regular
                && app.processIdentifier != myPID
                && app.bundleIdentifier != myBundle
        }
        for app in commonAudioApps {
            guard let bid = app.bundleIdentifier, !bid.isEmpty else { continue }
            let key = Self.normalizeBaseBundleID(bid)
            if groups[key] == nil {
                groups[key] = GroupBucket(
                    name: app.localizedName ?? bid,
                    bundleID: key,
                    objectIDs: [],
                    pids: [app.processIdentifier],
                    isRunningOutput: false
                )
            } else if !groups[key]!.pids.contains(app.processIdentifier) {
                groups[key]!.pids.append(app.processIdentifier)
            }
        }

        var found = groups.map { key, b in
            SystemAudioTargetApp(
                id: key,
                name: b.name,
                bundleID: b.bundleID,
                objectIDs: b.objectIDs,
                pids: b.pids,
                isRunningOutput: b.isRunningOutput
            )
        }

        found.sort { lhs, rhs in
            if lhs.isRunningOutput != rhs.isRunningOutput { return lhs.isRunningOutput }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
        availableApps = found

        if let sel = selectedTarget, let updated = found.first(where: { $0.id == sel.id }) {
            selectedTarget = updated
        } else if selectedTarget != nil {
            selectedTarget = nil
        }
    }

    // MARK: - Start / Stop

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
        needsPermissionHint = false
        refreshAudioApps()

        switch backend {
        case .screenCaptureKit:
            startScreenCaptureKit()
        case .coreAudioProcessTap:
            startCoreAudioProcessTap()
        }
    }

    public func stop() {
        silenceWatchdogTask?.cancel()
        silenceWatchdogTask = nil

        if let stream = scStream {
            scStream = nil
            scOutputDelegate = nil
            Task {
                try? await stream.stopCapture()
            }
        }

        cleanupCoreAudioResources()
        isCapturing = false
        liveLevel = 0.0
        needsPermissionHint = false
        if lastErrorMessage == nil {
            statusMessage = (backend == .screenCaptureKit)
                ? "Pronto (ScreenCaptureKit · Chrome/YouTube)"
                : "Pronto (Core Audio Process Tap)"
        }
    }

    // MARK: - Backend 1: ScreenCaptureKit Audio-Only Capture (Bulletproof for Google Chrome)

    private func startScreenCaptureKit() {
        let targetApp = selectedTarget
        let targetLabel = targetApp?.name ?? "Sistema (sem Sayr)"
        statusMessage = "Iniciando ScreenCaptureKit..."

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
                guard let display = content.displays.first else {
                    self.lastErrorMessage = "Nenhum display disponível para ScreenCaptureKit"
                    self.statusMessage = "Display indisponível"
                    return
                }

                let myPID = ProcessInfo.processInfo.processIdentifier
                let filter: SCContentFilter
                if let target = targetApp, !target.bundleID.isEmpty {
                    let matchedApps = content.applications.filter { app in
                        let norm = Self.normalizeBaseBundleID(app.bundleIdentifier)
                        return norm == target.bundleID || app.bundleIdentifier.hasPrefix(target.bundleID)
                    }
                    if !matchedApps.isEmpty {
                        filter = SCContentFilter(display: display, including: matchedApps, exceptingWindows: [])
                    } else {
                        let excludedSelf = content.applications.filter { $0.processID == myPID }
                        filter = SCContentFilter(display: display, excludingApplications: excludedSelf, exceptingWindows: [])
                    }
                } else {
                    let excludedSelf = content.applications.filter { $0.processID == myPID }
                    filter = SCContentFilter(display: display, excludingApplications: excludedSelf, exceptingWindows: [])
                }

                let config = SCStreamConfiguration()
                config.capturesAudio = true
                config.excludesCurrentProcessAudio = true
                config.sampleRate = 48000
                config.channelCount = 2
                // Minimal video settings (ScreenCaptureKit requires valid dimensions even for audio-only)
                config.width = 2
                config.height = 2
                config.minimumFrameInterval = CMTime(value: 1, timescale: 1)

                let acc = TapAccumulator()
                acc.sampleRate = 48000.0
                acc.onFrame = self.onAnalysisFrame
                acc.onPeak = { [weak self] peak, nonZeroCount in
                    Task { @MainActor [weak self] in
                        guard let self, self.isCapturing else { return }
                        self.liveLevel = peak
                        if nonZeroCount > 0 {
                            self.needsPermissionHint = false
                            let db = peak > 1e-5 ? Int(round(20.0 * log10(Double(peak)))) : -60
                            self.statusMessage = "SCK Ativo: \(targetLabel) · \(db) dB"
                        }
                    }
                }
                self.accumulator = acc

                let handler = SCAudioStreamOutputHandler(accumulator: acc)
                handler.onStreamError = { [weak self] errMsg in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        self.lastErrorMessage = "ScreenCaptureKit parou: \(errMsg)"
                        self.needsPermissionHint = true
                        self.stop()
                    }
                }
                self.scOutputDelegate = handler

                let stream = SCStream(filter: filter, configuration: config, delegate: handler)
                try stream.addStreamOutput(handler, type: .audio, sampleHandlerQueue: self.ioQueue)
                try await stream.startCapture()

                self.scStream = stream
                self.activeSampleRate = 48000.0
                self.isCapturing = true
                self.statusMessage = "SCK Aguardando som: \(targetLabel)"
                self.startSilenceWatchdog()
            } catch {
                self.lastErrorMessage = "Permissão de Gravação de Tela & Áudio necessária (\(error.localizedDescription))"
                self.needsPermissionHint = true
                self.statusMessage = "Autorize em Ajustes → Gravação de Tela & Áudio"
                self.isCapturing = false
            }
        }
    }

    // MARK: - Backend 2: Core Audio Process Tap (macOS 14.2+ with Multi-Process Grouping)

    private func startCoreAudioProcessTap() {
        guard #available(macOS 14.2, *) else {
            let msg = "Process Tap requer macOS 14.2+ (use ScreenCaptureKit)"
            lastErrorMessage = msg
            statusMessage = msg
            return
        }

        guard let outputUID = readDefaultOutputDeviceUID() else {
            let msg = "Nenhum dispositivo de saída padrão encontrado"
            lastErrorMessage = msg
            statusMessage = msg
            return
        }

        let tapDesc: CATapDescription
        let targetLabel: String
        if let target = selectedTarget, !target.objectIDs.isEmpty {
            tapDesc = CATapDescription(stereoMixdownOfProcesses: target.objectIDs)
            targetLabel = target.name
        } else {
            var excluded: [AudioObjectID] = []
            if let myObj = translatePIDToAudioObjectID(ProcessInfo.processInfo.processIdentifier) {
                excluded.append(myObj)
            }
            tapDesc = CATapDescription(stereoGlobalTapButExcludeProcesses: excluded)
            targetLabel = "Sistema (sem Sayr)"
        }

        let explicitUUID = UUID()
        tapDesc.uuid = explicitUUID
        tapDesc.name = "Sayr Melograph System Tap"
        tapDesc.isPrivate = true
        tapDesc.muteBehavior = .unmuted

        var newTapID = AudioObjectID(kAudioObjectUnknown)
        let tapStatus = AudioHardwareCreateProcessTap(tapDesc, &newTapID)
        guard tapStatus == noErr, newTapID != AudioObjectID(kAudioObjectUnknown) else {
            let msg = "Permissão de Áudio do Sistema necessária (OSStatus \(tapStatus))"
            lastErrorMessage = msg
            needsPermissionHint = true
            statusMessage = msg
            return
        }
        self.tapObjectID = newTapID

        let tapUID = readTapUID(tapID: newTapID) ?? explicitUUID.uuidString
        let detectedSR = readTapSampleRate(tapID: newTapID) ?? 48000.0
        self.activeSampleRate = detectedSR

        let aggUID = "labs.sayraudio.melograph.tap.\(UUID().uuidString)"
        let tapEntry: [String: Any] = [
            kAudioSubTapUIDKey: tapUID,
            kAudioSubTapDriftCompensationKey: true
        ]
        let outputSubDevice: [String: Any] = [
            kAudioSubDeviceUIDKey: outputUID
        ]
        let aggDesc: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Sayr Melograph Loopback",
            kAudioAggregateDeviceUIDKey: aggUID,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceClockDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [outputSubDevice],
            kAudioAggregateDeviceTapListKey: [tapEntry]
        ]

        var newAggID = AudioObjectID(kAudioObjectUnknown)
        let aggStatus = AudioHardwareCreateAggregateDevice(aggDesc as CFDictionary, &newAggID)
        guard aggStatus == noErr, newAggID != AudioObjectID(kAudioObjectUnknown) else {
            cleanupCoreAudioResources()
            let msg = "Erro dispositivo agregado CoreAudio (OSStatus \(aggStatus))"
            lastErrorMessage = msg
            statusMessage = msg
            return
        }
        self.aggregateDeviceID = newAggID

        let acc = TapAccumulator()
        acc.sampleRate = detectedSR
        acc.onFrame = self.onAnalysisFrame
        acc.onPeak = { [weak self] peak, nonZeroCount in
            Task { @MainActor [weak self] in
                guard let self, self.isCapturing else { return }
                self.liveLevel = peak
                if nonZeroCount > 0 {
                    self.needsPermissionHint = false
                    let db = peak > 1e-5 ? Int(round(20.0 * log10(Double(peak)))) : -60
                    self.statusMessage = "Tap Ativo: \(targetLabel) · \(db) dB"
                }
            }
        }
        self.accumulator = acc

        var procID: AudioDeviceIOProcID? = nil
        let ioStatus = AudioDeviceCreateIOProcIDWithBlock(&procID, newAggID, ioQueue) { _, inInputData, _, _, _ in
            let abl = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inInputData))
            guard !abl.isEmpty else { return }

            var frameCount = 0
            for buf in abl {
                guard buf.mData != nil, buf.mDataByteSize > 0 else { continue }
                let ch = max(1, Int(buf.mNumberChannels))
                let floats = Int(buf.mDataByteSize) / MemoryLayout<Float>.size
                let frames = floats / ch
                if frames > 0 {
                    frameCount = frames
                    break
                }
            }
            guard frameCount > 0 else { return }

            var mono = [Float](repeating: 0, count: frameCount)
            var totalWeight: Float = 0.0
            for buf in abl {
                guard let raw = buf.mData, buf.mDataByteSize > 0 else { continue }
                let ch = max(1, Int(buf.mNumberChannels))
                let floats = Int(buf.mDataByteSize) / MemoryLayout<Float>.size
                let frames = min(frameCount, floats / ch)
                guard frames > 0 else { continue }
                let ptr = raw.assumingMemoryBound(to: Float.self)
                if ch == 1 {
                    for i in 0..<frames { mono[i] += ptr[i] }
                    totalWeight += 1.0
                } else {
                    for i in 0..<frames {
                        let base = i * ch
                        var s: Float = 0
                        for c in 0..<ch { s += ptr[base + c] }
                        mono[i] += s
                    }
                    totalWeight += Float(ch)
                }
            }
            if totalWeight > 1.0 {
                let inv = 1.0 / totalWeight
                for i in 0..<frameCount { mono[i] *= inv }
            }
            acc.ingest(mono: mono)
        }

        guard ioStatus == noErr, let validProcID = procID else {
            cleanupCoreAudioResources()
            let msg = "Erro IOProc (OSStatus \(ioStatus))"
            lastErrorMessage = msg
            statusMessage = msg
            return
        }
        self.ioProcID = validProcID

        let startStatus = AudioDeviceStart(newAggID, validProcID)
        guard startStatus == noErr else {
            cleanupCoreAudioResources()
            let msg = "Erro ao iniciar captura (OSStatus \(startStatus))"
            lastErrorMessage = msg
            needsPermissionHint = true
            statusMessage = msg
            return
        }

        self.isCapturing = true
        self.statusMessage = "Tap Aguardando som: \(targetLabel)"
        startSilenceWatchdog()
    }

    private func startSilenceWatchdog() {
        silenceWatchdogTask?.cancel()
        silenceWatchdogTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard let self, self.isCapturing, !Task.isCancelled else { return }
            if self.liveLevel < 0.0001 {
                self.needsPermissionHint = true
                self.statusMessage = (self.backend == .screenCaptureKit)
                    ? "Sem sinal — toque áudio no Chrome ou autorize em Ajustes"
                    : "Sem sinal — tente alternar para ScreenCaptureKit ou verifique Ajustes"
            }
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

    private func readDefaultOutputDeviceUID() -> String? {
        for selector in [kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDefaultSystemOutputDevice] {
            var devID = AudioObjectID(kAudioObjectUnknown)
            var size = UInt32(MemoryLayout<AudioObjectID>.size)
            var addr = AudioObjectPropertyAddress(
                mSelector: selector,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            if AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &devID) == noErr,
               devID != AudioObjectID(kAudioObjectUnknown) {
                var cfUID: Unmanaged<CFString>? = nil
                var uidSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
                var uidAddr = AudioObjectPropertyAddress(
                    mSelector: kAudioDevicePropertyDeviceUID,
                    mScope: kAudioObjectPropertyScopeGlobal,
                    mElement: kAudioObjectPropertyElementMain
                )
                if AudioObjectGetPropertyData(devID, &uidAddr, 0, nil, &uidSize, &cfUID) == noErr,
                   let uid = cfUID?.takeRetainedValue() {
                    return uid as String
                }
            }
        }
        return nil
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
