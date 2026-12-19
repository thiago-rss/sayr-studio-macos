import AVFoundation
import CoreAudio
import Foundation
import SwiftUI

/// Describes a detected virtual loopback input device (e.g. BlackHole 2ch, Loopback, Soundflower).
public struct LoopbackInputDevice: Identifiable, Hashable {
    public let id: AudioDeviceID
    public let name: String
    public let channelCount: Int
}

/// Plays local reference audio files (.mp3, .wav, .m4a, .aiff) with pitch-preserving time-stretch (0.5x..1.0x),
/// interactive Loop A-B markers, and a live PCM tap that feeds Melograph's microtonal pitch analyzer.
@MainActor
public final class SayrReferenceAudioEngine: ObservableObject {
    @Published public var loadedFileName: String? = nil
    @Published public var loadedFileURL: URL? = nil
    @Published public var isPrecomputingAnalysis: Bool = false
    @Published public var isPlaying: Bool = false
    @Published public var playbackRate: Double = 1.0 // 0.50 ... 1.00
    @Published public var durationSec: Double = 0.0
    @Published public var currentTimeSec: Double = 0.0
    @Published public var loopEnabled: Bool = false
    @Published public var loopStartFrac: Double = 0.0
    @Published public var loopEndFrac: Double = 1.0
    @Published public var detectedLoopbackDevices: [LoopbackInputDevice] = []
    @Published public var statusMessage: String = "Nenhum áudio de referência carregado"

    /// Called on an audio tap thread with mono float samples + sampleRate for live YIN/CQT analysis.
    public var onAnalysisFrame: (([Float], Double) -> Void)?

    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var timePitchNode: AVAudioUnitTimePitch?
    private var audioFile: AVAudioFile?
    private var progressTimer: DispatchSourceTimer?
    private let progressQueue = DispatchQueue(label: "labs.sayraudio.refaudio.clock", qos: .userInteractive)
    private var segmentStartSec: Double = 0.0
    private var segmentStartedAt: CFAbsoluteTime = 0.0

    public init() {
        refreshLoopbackDevices()
    }

    public static var supportsNativeProcessTap: Bool {
        if #available(macOS 14.2, *) { return true }
        return false
    }

    public func refreshLoopbackDevices() {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize) == noErr,
              dataSize > 0 else {
            detectedLoopbackDevices = []
            return
        }
        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var ids = [AudioDeviceID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize, &ids) == noErr else {
            detectedLoopbackDevices = []
            return
        }
        let keywords = ["blackhole", "loopback", "soundflower", "vb-cable", "virtual", "aggregate", "multi-output", "sayr"]
        var found: [LoopbackInputDevice] = []
        for devId in ids {
            var nameAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyDeviceNameCFString,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            var cfName: CFString = "" as CFString
            var nameSize = UInt32(MemoryLayout<CFString>.size)
            let nameStatus = withUnsafeMutablePointer(to: &cfName) { ptr in
                AudioObjectGetPropertyData(devId, &nameAddr, 0, nil, &nameSize, ptr)
            }
            guard nameStatus == noErr else { continue }
            let name = cfName as String
            let lower = name.lowercased()
            guard keywords.contains(where: { lower.contains($0) }) else { continue }
            // Check input stream channels
            var inAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyStreamConfiguration,
                mScope: kAudioDevicePropertyScopeInput,
                mElement: kAudioObjectPropertyElementMain
            )
            var bufSize: UInt32 = 0
            guard AudioObjectGetPropertyDataSize(devId, &inAddr, 0, nil, &bufSize) == noErr, bufSize > 0 else { continue }
            let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(bufSize), alignment: MemoryLayout<AudioBufferList>.alignment)
            defer { raw.deallocate() }
            if AudioObjectGetPropertyData(devId, &inAddr, 0, nil, &bufSize, raw) == noErr {
                let abl = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
                let ch = abl.reduce(0) { $0 + Int($1.mNumberChannels) }
                if ch > 0 {
                    found.append(LoopbackInputDevice(id: devId, name: name, channelCount: ch))
                }
            }
        }
        detectedLoopbackDevices = found
    }

    public func loadAudioFile(url: URL) {
        stop()
        do {
            if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
               let size = attrs[.size] as? Int, size > 250_000_000 {
                statusMessage = "Arquivo excede limite de 250 MB"
                return
            }
            let file = try AVAudioFile(forReading: url)
            let sr = file.processingFormat.sampleRate
            guard sr > 0 else { return }
            audioFile = file
            loadedFileURL = url
            durationSec = Double(file.length) / sr
            currentTimeSec = 0.0
            loopStartFrac = 0.0
            loopEndFrac = 1.0
            loadedFileName = url.lastPathComponent
            statusMessage = "Carregado: \(url.lastPathComponent) (\(String(format: "%.1fs", durationSec)))"
        } catch {
            statusMessage = "Erro ao abrir áudio: \(error.localizedDescription)"
        }
    }

    public func setRate(_ rate: Double) {
        let clamped = max(0.50, min(1.00, rate))
        playbackRate = clamped
        timePitchNode?.rate = Float(clamped)
    }

    public func setLoopBounds(startFrac: Double, endFrac: Double) {
        let a = max(0.0, min(0.95, startFrac))
        let b = max(a + 0.05, min(1.0, endFrac))
        loopStartFrac = a
        loopEndFrac = b
    }

    /// Frente 2: Direct interactive timeline seek (seamless restart if playing).
    public func seek(toSec sec: Double) {
        guard durationSec > 0 else { return }
        let clamped = max(0.0, min(max(0.0, durationSec - 0.05), sec))
        if isPlaying {
            play(fromSec: clamped)
        } else {
            currentTimeSec = clamped
        }
    }

    public func togglePlay() {
        if isPlaying {
            stop()
        } else {
            play(fromSec: currentTimeSec >= durationSec - 0.1 ? (loopEnabled ? loopStartFrac * durationSec : 0.0) : currentTimeSec)
        }
    }

    public func play(fromSec startSec: Double) {
        guard let file = audioFile else { return }
        stop()
        let eng = AVAudioEngine()
        let player = AVAudioPlayerNode()
        let timePitch = AVAudioUnitTimePitch()
        timePitch.rate = Float(playbackRate)
        timePitch.pitch = 0.0 // Pitch-preserving microtonal slowdown

        eng.attach(player)
        eng.attach(timePitch)
        eng.connect(player, to: timePitch, format: file.processingFormat)
        eng.connect(timePitch, to: eng.mainMixerNode, format: file.processingFormat)

        let tapCallback = onAnalysisFrame
        let tapFormat = eng.mainMixerNode.outputFormat(forBus: 0)
        eng.mainMixerNode.installTap(onBus: 0, bufferSize: 2048, format: tapFormat) { buffer, _ in
            guard let ch0 = buffer.floatChannelData?[0] else { return }
            let n = Int(buffer.frameLength)
            guard n > 0 else { return }
            let samples = Array(UnsafeBufferPointer(start: ch0, count: n))
            tapCallback?(samples, tapFormat.sampleRate)
        }

        do {
            try eng.start()
        } catch {
            statusMessage = "Falha no motor de áudio de referência: \(error.localizedDescription)"
            return
        }

        let sr = file.processingFormat.sampleRate
        let clampedStart = max(0.0, min(max(0.0, durationSec - 0.05), startSec))
        let startFrame = AVAudioFramePosition(clampedStart * sr)
        let endSec = loopEnabled ? max(clampedStart + 0.1, loopEndFrac * durationSec) : durationSec
        let frameCount = AVAudioFrameCount(max(1, Int64((endSec - clampedStart) * sr)))

        player.scheduleSegment(file, startingFrame: startFrame, frameCount: frameCount, at: nil, completionHandler: nil)
        player.play()

        engine = eng
        playerNode = player
        timePitchNode = timePitch
        segmentStartSec = clampedStart
        segmentStartedAt = CFAbsoluteTimeGetCurrent()
        currentTimeSec = clampedStart
        isPlaying = true

        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: progressQueue)
        timer.schedule(deadline: .now() + 0.05, repeating: 0.05, leeway: .milliseconds(5))
        timer.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.isPlaying else { return }
                let elapsed = (CFAbsoluteTimeGetCurrent() - self.segmentStartedAt) * self.playbackRate
                let pos = self.segmentStartSec + elapsed
                let limit = self.loopEnabled ? (self.loopEndFrac * self.durationSec) : self.durationSec
                if pos >= limit {
                    if self.loopEnabled {
                        self.play(fromSec: self.loopStartFrac * self.durationSec)
                    } else {
                        self.currentTimeSec = self.durationSec
                        self.stop()
                    }
                } else {
                    self.currentTimeSec = pos
                }
            }
        }
        timer.resume()
        progressTimer = timer
    }

    public func stop() {
        progressTimer?.cancel()
        progressTimer = nil
        playerNode?.stop()
        engine?.mainMixerNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        playerNode = nil
        timePitchNode = nil
        isPlaying = false
    }

    deinit {
        progressTimer?.cancel()
    }
}
