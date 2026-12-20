import CoreAudio
import Foundation

// MARK: - SayrDSP Core: Proprietary Physical-Modeling & CoreAudio HAL Engine

public enum AcousticTimbre: String, CaseIterable, Identifiable, Codable, Sendable {
    case oud
    case guitar
    case qanun
    case ney
    case bowed
    case baglama
    case santur
    case kamancheh
    case tar
    case setar
    case sarod
    case tanbur
    case duduk
    case persianNey
    case concertPiano
    case harpsichord
    case pipeOrgan
    case clavichord
    case celesta
    case harmonium
    case acousticBass
    case modalVoice
    case electricBass
    case fretlessBass
    case uprightArco
    case nylonGuitar
    case electricGuitar
    case electricPiano

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .oud: return "Oud (Cordas Duplas)"
        case .guitar: return "Violão Aço (Folk)"
        case .nylonGuitar: return "Violão Nylon (Clássico)"
        case .electricGuitar: return "Guitarra Elétrica (Clean)"
        case .qanun: return "Qanun (Cítara)"
        case .ney: return "Ney Árabe / Turco"
        case .bowed: return "Rabab / Arco"
        case .baglama: return "Bağlama / Saz"
        case .santur: return "Santur (Percutido)"
        case .kamancheh: return "Kamancheh (Persa)"
        case .tar: return "Tar Persa (Mezrab)"
        case .setar: return "Setar Persa"
        case .sarod: return "Sarod (Fretless)"
        case .tanbur: return "Tanbur Turco"
        case .duduk: return "Duduk Armênio"
        case .persianNey: return "Ney Persa (Haft-Band)"
        case .concertPiano: return "Piano de Concerto"
        case .electricPiano: return "Piano Elétrico (Rhodes)"
        case .harpsichord: return "Cravo Barroco (8'+4')"
        case .pipeOrgan: return "Órgão de Tubos"
        case .clavichord: return "Clavicórdio (Tangente)"
        case .celesta: return "Celesta / Cristal"
        case .harmonium: return "Harmônio (Palheta)"
        case .acousticBass: return "Baixo Acústico (Pizzicato)"
        case .modalVoice: return "Voz Modal (Formantes)"
        case .electricBass: return "Baixo Elétrico (J/P)"
        case .fretlessBass: return "Baixo Fretless 24-TET"
        case .uprightArco: return "Contrabaixo Acústico (Arco)"
        }
    }

    public var shortName: String {
        switch self {
        case .oud: return "Oud"
        case .guitar: return "Violão Aço"
        case .nylonGuitar: return "Nylon"
        case .electricGuitar: return "Guitarra"
        case .qanun: return "Qanun"
        case .ney: return "Ney"
        case .bowed: return "Arco"
        case .baglama: return "Bağlama"
        case .santur: return "Santur"
        case .kamancheh: return "Kamancheh"
        case .tar: return "Tar"
        case .setar: return "Setar"
        case .sarod: return "Sarod"
        case .tanbur: return "Tanbur"
        case .duduk: return "Duduk"
        case .persianNey: return "Ney Persa"
        case .concertPiano: return "Piano"
        case .electricPiano: return "Rhodes"
        case .harpsichord: return "Cravo"
        case .pipeOrgan: return "Órgão"
        case .clavichord: return "Clavicórdio"
        case .celesta: return "Celesta"
        case .harmonium: return "Harmônio"
        case .acousticBass: return "Contrabaixo"
        case .modalVoice: return "Voz Modal"
        case .electricBass: return "Baixo Elét."
        case .fretlessBass: return "Fretless"
        case .uprightArco: return "Arco Grave"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .oud: return "guitars"
        case .guitar: return "guitars.fill"
        case .nylonGuitar: return "guitars"
        case .electricGuitar: return "bolt.horizontal"
        case .qanun: return "music.note.list"
        case .ney: return "wind"
        case .bowed: return "waveform.path"
        case .baglama: return "tuningfork"
        case .santur: return "pianokeys"
        case .kamancheh: return "music.mic"
        case .tar: return "music.quarternote.3"
        case .setar: return "sparkles"
        case .sarod: return "waveform.path.ecg"
        case .tanbur: return "waveform"
        case .duduk: return "lungs"
        case .persianNey: return "wind.circle"
        case .concertPiano: return "pianokeys.inverse"
        case .electricPiano: return "pianokeys"
        case .harpsichord: return "pianokeys"
        case .pipeOrgan: return "music.note.house"
        case .clavichord: return "rectangle.split.3x1"
        case .celesta: return "sparkles"
        case .harmonium: return "wind.snow"
        case .acousticBass: return "guitars.fill"
        case .modalVoice: return "waveform.and.mic"
        case .electricBass: return "guitars"
        case .fretlessBass: return "waveform.path.ecg"
        case .uprightArco: return "waveform.path"
        }
    }

    /// Timbres característicos restritos ao Oud Visualizer
    public static let oudTimbres: [AcousticTimbre] = [.oud]

    /// Timbres característicos restritos ao Sayr FretLab (guitarras, violões e cordas trastejadas em primeiro plano)
    public static let fretLabTimbres: [AcousticTimbre] = [.guitar, .nylonGuitar, .electricGuitar, .baglama, .acousticBass]

    /// Timbres característicos dedicados ao Sayr BassLab (baixos elétricos, fretless e acústicos)
    public static let bassLabTimbres: [AcousticTimbre] = [.electricBass, .fretlessBass, .acousticBass, .uprightArco]

    /// Família primária de teclas para o Sayr MicroLab (padrão ao entrar no estúdio)
    public static let microLabPrimaryTimbres: [AcousticTimbre] = [
        .concertPiano, .electricPiano, .harpsichord, .pipeOrgan, .clavichord, .celesta, .harmonium
    ]

    /// Catálogo hierárquico do Sayr MicroLab: teclas no topo, seguidas por referências acústicas secundárias
    public static let microLabTimbres: [AcousticTimbre] = microLabPrimaryTimbres + [
        .oud, .guitar, .nylonGuitar, .electricGuitar, .qanun, .ney, .bowed, .modalVoice, .electricBass, .acousticBass
    ]
}

public enum ExciterProfile: Int, CaseIterable, Identifiable, Codable {
    case risha = 0
    case nail = 1
    case felt = 2
    case bow = 3

    public var id: Int { rawValue }

    public var name: String {
        switch self {
        case .risha: return "Risha (Chifre)"
        case .nail: return "Unha / Dedo"
        case .felt: return "Feltro / Martelo"
        case .bow: return "Arco c/ Breu"
        }
    }
}

public enum DroneTimbre: String, CaseIterable, Identifiable, Codable, Sendable {
    case bourdon
    case tanpura
    case pad

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .bourdon: return "Bourdon 3:2"
        case .tanpura: return "Tanpura"
        case .pad: return "Pad Estéreo"
        }
    }

    public var shortName: String {
        switch self {
        case .bourdon: return "Bourdon"
        case .tanpura: return "Tanpura"
        case .pad: return "Pad"
        }
    }
}

public struct CoreAudioInputDevice: Identifiable, Hashable, Sendable {
    public let id: AudioDeviceID
    public let name: String
    public let channelCount: Int
    public let sampleRate: Double
}

public enum MicInputChannelMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case monoCh1 = "ch1"
    case monoCh2 = "ch2"
    case stereoSum = "stereo_sum"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .monoCh1: return "Mono Ch 1"
        case .monoCh2: return "Mono Ch 2"
        case .stereoSum: return "Soma Estéreo (L+R)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .monoCh1: return "Ch 1"
        case .monoCh2: return "Ch 2"
        case .stereoSum: return "L+R"
        }
    }
}

public enum MicAcousticProfile: String, CaseIterable, Identifiable, Codable, Sendable {
    case oud
    case voice
    case guitar
    case bowedWind

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .oud: return "Oud Acústico"
        case .voice: return "Voz / Canto"
        case .guitar: return "Violão / Guitarra"
        case .bowedWind: return "Arco / Ney"
        }
    }

    public var shortLabel: String {
        switch self {
        case .oud: return "Oud"
        case .voice: return "Voz"
        case .guitar: return "Guitarra"
        case .bowedWind: return "Arco/Ney"
        }
    }

    public var recommendedHpfHz: Double {
        switch self {
        case .oud: return 75.0
        case .voice: return 95.0
        case .guitar: return 70.0
        case .bowedWind: return 110.0
        }
    }

    public var recommendedGateDb: Double {
        switch self {
        case .oud: return -48.0
        case .voice: return -44.0
        case .guitar: return -50.0
        case .bowedWind: return -46.0
        }
    }

    public var yinRmsThreshold: Float {
        switch self {
        case .oud: return 0.011
        case .voice: return 0.015
        case .guitar: return 0.010
        case .bowedWind: return 0.012
        }
    }

    public var yinCmndfThreshold: Float {
        switch self {
        case .oud: return 0.14
        case .voice: return 0.16
        case .guitar: return 0.13
        case .bowedWind: return 0.15
        }
    }
}

public struct MicInputPreprocessConfig: Equatable, Sendable {
    public var profile: MicAcousticProfile = .oud
    public var hpfEnabled: Bool = true
    public var hpfCutoffHz: Double = 75.0
    public var noiseGateEnabled: Bool = true
    public var noiseGateThresholdDb: Double = -48.0
    public var channelMode: MicInputChannelMode = .monoCh1
    public var yinRmsThreshold: Float = 0.011
    public var yinCmndfThreshold: Float = 0.14

    public init(
        profile: MicAcousticProfile = .oud,
        hpfEnabled: Bool = true,
        hpfCutoffHz: Double = 75.0,
        noiseGateEnabled: Bool = true,
        noiseGateThresholdDb: Double = -48.0,
        channelMode: MicInputChannelMode = .monoCh1,
        yinRmsThreshold: Float = 0.011,
        yinCmndfThreshold: Float = 0.14
    ) {
        self.profile = profile
        self.hpfEnabled = hpfEnabled
        self.hpfCutoffHz = hpfCutoffHz
        self.noiseGateEnabled = noiseGateEnabled
        self.noiseGateThresholdDb = noiseGateThresholdDb
        self.channelMode = channelMode
        self.yinRmsThreshold = yinRmsThreshold
        self.yinCmndfThreshold = yinCmndfThreshold
    }

    public mutating func applyProfile(_ newProfile: MicAcousticProfile) {
        self.profile = newProfile
        self.hpfEnabled = true
        self.hpfCutoffHz = newProfile.recommendedHpfHz
        self.noiseGateEnabled = true
        self.noiseGateThresholdDb = newProfile.recommendedGateDb
        self.yinRmsThreshold = newProfile.yinRmsThreshold
        self.yinCmndfThreshold = newProfile.yinCmndfThreshold
    }
}

/// 2nd-Order Butterworth High-Pass Filter (allocation-free real-time mic rumble/AC hum rejection 60–120 Hz)
public struct BiquadHighpass: Sendable {
    private var b0: Double = 1.0
    private var b1: Double = 0.0
    private var b2: Double = 0.0
    private var a1: Double = 0.0
    private var a2: Double = 0.0
    private var z1: Double = 0.0
    private var z2: Double = 0.0
    private var configuredCutoff: Double = 0.0
    private var configuredSR: Double = 0.0

    public init(cutoffHz: Double = 75.0, sampleRate: Double = 48000.0) {
        configure(cutoffHz: cutoffHz, sampleRate: sampleRate)
    }

    public mutating func configure(cutoffHz: Double, sampleRate: Double) {
        let clampedCut = max(20.0, min(400.0, cutoffHz))
        let clampedSR = max(8000.0, sampleRate)
        if abs(clampedCut - configuredCutoff) < 0.25 && abs(clampedSR - configuredSR) < 1.0 {
            return
        }
        configuredCutoff = clampedCut
        configuredSR = clampedSR
        let w0 = 2.0 * Double.pi * clampedCut / clampedSR
        let cosW0 = cos(w0)
        let sinW0 = sin(w0)
        let q = 0.7071067811865476 // Butterworth Q = 1/sqrt(2)
        let alpha = sinW0 / (2.0 * q)
        let a0 = 1.0 + alpha
        b0 = ((1.0 + cosW0) * 0.5) / a0
        b1 = -(1.0 + cosW0) / a0
        b2 = ((1.0 + cosW0) * 0.5) / a0
        a1 = (-2.0 * cosW0) / a0
        a2 = (1.0 - alpha) / a0
    }

    public mutating func reset() {
        z1 = 0.0
        z2 = 0.0
    }

    public mutating func process(_ x: Double) -> Double {
        let y = b0 * x + z1
        z1 = b1 * x - a1 * y + z2
        z2 = b2 * x - a2 * y
        return y
    }
}

public struct CoreAudioHardwareStatus: Equatable {
    public var deviceName: String = "CoreAudio Padrão"
    public var sampleRate: Double = 48000.0
    public var bufferFrames: UInt32 = 256
    public var latencyMs: Double = 5.3
    public var inputBufferFrames: UInt32 = 256
    public var inputLatencyMs: Double = 5.3
}

/// Real-time CoreAudio HAL Inspector & Low-Latency Buffer Controller
public enum CoreAudioHAL {
    public static func defaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID)
        return status == noErr ? deviceID : AudioDeviceID(kAudioObjectUnknown)
    }

    public static func defaultInputDeviceID() -> AudioDeviceID {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID)
        return status == noErr ? deviceID : AudioDeviceID(kAudioObjectUnknown)
    }

    /// Enumerates all CoreAudio devices that expose at least 1 input channel (interfaces USB/Thunderbolt, microfones internos, agregados).
    public static func listInputDevices() -> [CoreAudioInputDevice] {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize) == noErr,
              dataSize > 0 else {
            return []
        }
        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var deviceIDs = [AudioDeviceID](repeating: AudioDeviceID(kAudioObjectUnknown), count: count)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &dataSize, &deviceIDs) == noErr else {
            return []
        }

        var result: [CoreAudioInputDevice] = []
        for devID in deviceIDs where devID != AudioDeviceID(kAudioObjectUnknown) {
            let channels = inputChannelCount(for: devID)
            guard channels > 0 else { continue }
            let name = deviceName(for: devID)
            var sr: Double = 48000.0
            var srSize = UInt32(MemoryLayout<Double>.size)
            var srAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyNominalSampleRate,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            _ = AudioObjectGetPropertyData(devID, &srAddr, 0, nil, &srSize, &sr)
            if !sr.isFinite || sr < 8000.0 { sr = 48000.0 }
            result.append(CoreAudioInputDevice(id: devID, name: name, channelCount: channels, sampleRate: sr))
        }
        return result
    }

    public static func inputChannelCount(for devID: AudioDeviceID) -> Int {
        var streamAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var propSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(devID, &streamAddr, 0, nil, &propSize) == noErr,
              propSize >= UInt32(MemoryLayout<AudioBufferList>.size) else {
            return 0
        }
        let rawBuf = UnsafeMutableRawPointer.allocate(byteCount: Int(propSize), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { rawBuf.deallocate() }
        guard AudioObjectGetPropertyData(devID, &streamAddr, 0, nil, &propSize, rawBuf) == noErr else {
            return 0
        }
        let abl = UnsafeMutableAudioBufferListPointer(rawBuf.assumingMemoryBound(to: AudioBufferList.self))
        var total = 0
        for buf in abl {
            total += Int(buf.mNumberChannels)
        }
        return total
    }

    public static func deviceName(for devID: AudioDeviceID) -> String {
        var unmanagedName: Unmanaged<CFString>? = nil
        var nameSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var nameAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceNameCFString,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = withUnsafeMutablePointer(to: &unmanagedName) { ptr in
            AudioObjectGetPropertyData(devID, &nameAddr, 0, nil, &nameSize, ptr)
        }
        if status == noErr, let cf = unmanagedName?.takeRetainedValue() {
            return cf as String
        }
        return "Dispositivo #\(devID)"
    }

    /// Requests a low-latency I/O buffer size on the specified (or default) CoreAudio input device (clamped to hardware range).
    @discardableResult
    public static func setInputBufferFrames(_ targetFrames: UInt32, deviceID: AudioDeviceID? = nil) -> (frames: UInt32, sampleRate: Double, latencyMs: Double) {
        let devID = (deviceID != nil && deviceID != AudioDeviceID(kAudioObjectUnknown)) ? deviceID! : defaultInputDeviceID()
        guard devID != AudioDeviceID(kAudioObjectUnknown) else {
            return (targetFrames, 48000.0, (Double(targetFrames) / 48000.0) * 1000.0)
        }

        var sr: Double = 48000.0
        var srSize = UInt32(MemoryLayout<Double>.size)
        var srAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        _ = AudioObjectGetPropertyData(devID, &srAddr, 0, nil, &srSize, &sr)
        if !sr.isFinite || sr < 8000.0 { sr = 48000.0 }

        var clampedFrames = targetFrames
        var range = AudioValueRange(mMinimum: 64.0, mMaximum: 4096.0)
        var rangeSize = UInt32(MemoryLayout<AudioValueRange>.size)
        var rangeAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyBufferFrameSizeRange,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectGetPropertyData(devID, &rangeAddr, 0, nil, &rangeSize, &range) == noErr {
            let minF = UInt32(max(32.0, range.mMinimum))
            let maxF = UInt32(min(4096.0, max(range.mMinimum, range.mMaximum)))
            clampedFrames = max(minF, min(maxF, targetFrames))
        }

        var framesToSet = clampedFrames
        let fSize = UInt32(MemoryLayout<UInt32>.size)
        var fAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyBufferFrameSize,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        _ = AudioObjectSetPropertyData(devID, &fAddr, 0, nil, fSize, &framesToSet)

        var actualFrames: UInt32 = clampedFrames
        var actualSize = UInt32(MemoryLayout<UInt32>.size)
        _ = AudioObjectGetPropertyData(devID, &fAddr, 0, nil, &actualSize, &actualFrames)

        var hwLatencyFrames: UInt32 = 0
        var latSize = UInt32(MemoryLayout<UInt32>.size)
        var latAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyLatency,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        _ = AudioObjectGetPropertyData(devID, &latAddr, 0, nil, &latSize, &hwLatencyFrames)

        var safetyFrames: UInt32 = 0
        var safSize = UInt32(MemoryLayout<UInt32>.size)
        var safAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertySafetyOffset,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        _ = AudioObjectGetPropertyData(devID, &safAddr, 0, nil, &safSize, &safetyFrames)

        let totalInputFrames = Double(actualFrames + hwLatencyFrames + safetyFrames)
        let latMs = (totalInputFrames / sr) * 1000.0
        return (actualFrames, sr, latMs)
    }

    public static func queryHardwareStatus() -> CoreAudioHardwareStatus {
        let devID = defaultOutputDeviceID()
        guard devID != AudioDeviceID(kAudioObjectUnknown) else {
            return CoreAudioHardwareStatus()
        }

        var name = "CoreAudio Output"
        var unmanagedName: Unmanaged<CFString>? = nil
        var nameSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var nameAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceNameCFString,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let nameStatus = withUnsafeMutablePointer(to: &unmanagedName) { ptr in
            AudioObjectGetPropertyData(devID, &nameAddr, 0, nil, &nameSize, ptr)
        }
        if nameStatus == noErr, let cf = unmanagedName?.takeRetainedValue() {
            name = cf as String
        }

        var sr: Double = 48000.0
        var srSize = UInt32(MemoryLayout<Double>.size)
        var srAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        _ = AudioObjectGetPropertyData(devID, &srAddr, 0, nil, &srSize, &sr)

        var frames: UInt32 = 256
        var fSize = UInt32(MemoryLayout<UInt32>.size)
        var fAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyBufferFrameSize,
            mScope: kAudioObjectPropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        _ = AudioObjectGetPropertyData(devID, &fAddr, 0, nil, &fSize, &frames)

        var inFrames: UInt32 = frames
        let inDev = defaultInputDeviceID()
        if inDev != AudioDeviceID(kAudioObjectUnknown) {
            var inSize = UInt32(MemoryLayout<UInt32>.size)
            var inAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyBufferFrameSize,
                mScope: kAudioObjectPropertyScopeInput,
                mElement: kAudioObjectPropertyElementMain
            )
            _ = AudioObjectGetPropertyData(inDev, &inAddr, 0, nil, &inSize, &inFrames)
        }

        let safeSr = max(8000.0, sr)
        let latMs = (Double(frames) / safeSr) * 1000.0
        let inLatMs = (Double(inFrames) / safeSr) * 1000.0
        return CoreAudioHardwareStatus(
            deviceName: name,
            sampleRate: sr,
            bufferFrames: frames,
            latencyMs: latMs,
            inputBufferFrames: inFrames,
            inputLatencyMs: inLatMs
        )
    }

    @discardableResult
    public static func setBufferFrames(_ targetFrames: UInt32) -> CoreAudioHardwareStatus {
        let devID = defaultOutputDeviceID()
        if devID != AudioDeviceID(kAudioObjectUnknown) {
            var frames = targetFrames
            let fSize = UInt32(MemoryLayout<UInt32>.size)
            var fAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyBufferFrameSize,
                mScope: kAudioObjectPropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            _ = AudioObjectSetPropertyData(devID, &fAddr, 0, nil, fSize, &frames)
        }
        _ = setInputBufferFrames(targetFrames)
        return queryHardwareStatus()
    }
}

// MARK: - Fractional-Delay Karplus-Strong Waveguide String (Allocation-Free during Render)

public struct KarplusStrongVoice {
    public var buffer: [Double]
    public var delayLength: Double
    public var writeIndex: Int = 0
    public var lpState: Double = 0.0
    public var damping: Double
    public var decayFeedback: Double
    public var gain: Double
    public var ageSamples: Int = 0
    public var maxSamples: Int
    public var active: Bool = true

    public init(
        frequencyHz: Double,
        sampleRate: Double,
        velocity: Double,
        timbre: AcousticTimbre,
        rishaPosition: Double, // 0.0 = Rosette (warm), 1.0 = Bridge (bright)
        rng: inout UInt64
    ) {
        let clampedFreq = max(45.0, min(3600.0, frequencyHz))
        let exactDelay = max(8.0, (sampleRate / clampedFreq) - 0.5)
        let bufLen = Int(ceil(exactDelay)) + 4
        var buf = [Double](repeating: 0.0, count: bufLen)

        // Excitation burst shaped by timbre & Risha/pick position
        let pickFrac = 0.08 + (1.0 - max(0.0, min(1.0, rishaPosition))) * 0.40
        let combOffset = max(1, Int(exactDelay * pickFrac))
        var raw = [Double](repeating: 0.0, count: bufLen)
        var smooth = 0.0
        let excSmooth: Double = timbre == .qanun ? 0.18 : (timbre == .guitar ? 0.36 : 0.48)

        for i in 0..<bufLen {
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            let white = (Double(Int64(bitPattern: rng) >> 33) / Double(1 << 30))
            smooth = smooth * excSmooth + white * (1.0 - excSmooth)
            raw[i] = smooth
        }

        // Comb-filter by Risha plucking point along the string
        for i in 0..<bufLen {
            let delayed = i >= combOffset ? raw[i - combOffset] : 0.0
            buf[i] = (raw[i] - delayed * 0.68) * velocity
        }

        self.buffer = buf
        self.delayLength = exactDelay
        self.damping = timbre == .qanun ? 0.24 : (timbre == .guitar ? 0.38 : 0.46)
        self.decayFeedback = timbre == .qanun ? 0.9968 : (timbre == .guitar ? 0.9962 : 0.9945)
        self.gain = timbre == .qanun ? 0.38 : 0.44
        self.maxSamples = Int(sampleRate * (timbre == .qanun ? 3.2 : 2.6))
    }

    public mutating func nextSample() -> Double {
        let len = buffer.count
        var readPos = Double(writeIndex) - delayLength
        while readPos < 0 { readPos += Double(len) }
        let idx0 = Int(readPos) % len
        let idx1 = (idx0 + 1) % len
        let frac = readPos - floor(readPos)

        // Linear fractional-delay interpolation for sub-cent microtonal precision
        let delayed = buffer[idx0] * (1.0 - frac) + buffer[idx1] * frac

        // One-pole lowpass string damping filter
        lpState = lpState * damping + delayed * (1.0 - damping)
        let nextVal = lpState * decayFeedback

        buffer[writeIndex] = nextVal
        writeIndex += 1
        if writeIndex >= len { writeIndex = 0 }

        ageSamples += 1
        if ageSamples > maxSamples {
            active = false
        }
        return delayed * gain
    }
}

// MARK: - 3-Mode Biquad Acoustic Body Resonator (Oud / Guitar / Qanun Formants)

public struct BiquadBandpass {
    private var b0: Double = 0
    private var b1: Double = 0
    private var b2: Double = 0
    private var a1: Double = 0
    private var a2: Double = 0
    private var z1: Double = 0
    private var z2: Double = 0

    public init(freq: Double, q: Double, sampleRate: Double) {
        configure(freq: freq, q: q, sampleRate: sampleRate)
    }

    public mutating func configure(freq: Double, q: Double, sampleRate: Double) {
        let w0 = 2.0 * Double.pi * max(30.0, min(sampleRate * 0.42, freq)) / max(8000.0, sampleRate)
        let alpha = sin(w0) / (2.0 * max(0.3, q))
        let a0 = 1.0 + alpha
        b0 = alpha / a0
        b1 = 0.0
        b2 = -alpha / a0
        a1 = (-2.0 * cos(w0)) / a0
        a2 = (1.0 - alpha) / a0
    }

    public mutating func process(_ x: Double) -> Double {
        let y = b0 * x + z1
        z1 = b1 * x - a1 * y + z2
        z2 = b2 * x - a2 * y
        return y
    }
}

public struct AcousticBodyResonator {
    private var mode1: BiquadBandpass
    private var mode2: BiquadBandpass
    private var mode3: BiquadBandpass
    private var currentTimbre: AcousticTimbre = .oud
    private var sampleRate: Double

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
        self.mode1 = BiquadBandpass(freq: 105, q: 3.4, sampleRate: sampleRate)
        self.mode2 = BiquadBandpass(freq: 245, q: 4.2, sampleRate: sampleRate)
        self.mode3 = BiquadBandpass(freq: 680, q: 3.0, sampleRate: sampleRate)
    }

    public mutating func setTimbre(_ timbre: AcousticTimbre) {
        guard timbre != currentTimbre else { return }
        currentTimbre = timbre
        switch timbre {
        case .oud:
            mode1.configure(freq: 105, q: 3.4, sampleRate: sampleRate)
            mode2.configure(freq: 245, q: 4.2, sampleRate: sampleRate)
            mode3.configure(freq: 680, q: 3.0, sampleRate: sampleRate)
        case .guitar:
            mode1.configure(freq: 98, q: 3.2, sampleRate: sampleRate)
            mode2.configure(freq: 210, q: 3.8, sampleRate: sampleRate)
            mode3.configure(freq: 1150, q: 2.6, sampleRate: sampleRate)
        case .qanun:
            mode1.configure(freq: 320, q: 2.8, sampleRate: sampleRate)
            mode2.configure(freq: 1450, q: 3.5, sampleRate: sampleRate)
            mode3.configure(freq: 3100, q: 3.2, sampleRate: sampleRate)
        case .ney:
            mode1.configure(freq: 460, q: 3.0, sampleRate: sampleRate)
            mode2.configure(freq: 1180, q: 3.6, sampleRate: sampleRate)
            mode3.configure(freq: 2650, q: 2.8, sampleRate: sampleRate)
        case .bowed:
            mode1.configure(freq: 135, q: 3.2, sampleRate: sampleRate)
            mode2.configure(freq: 310, q: 3.8, sampleRate: sampleRate)
            mode3.configure(freq: 1280, q: 2.8, sampleRate: sampleRate)
        case .baglama:
            mode1.configure(freq: 190, q: 3.5, sampleRate: sampleRate)
            mode2.configure(freq: 640, q: 3.8, sampleRate: sampleRate)
            mode3.configure(freq: 2250, q: 3.2, sampleRate: sampleRate)
        case .santur:
            mode1.configure(freq: 260, q: 2.6, sampleRate: sampleRate)
            mode2.configure(freq: 1220, q: 3.2, sampleRate: sampleRate)
            mode3.configure(freq: 3400, q: 3.0, sampleRate: sampleRate)
        case .kamancheh:
            mode1.configure(freq: 295, q: 4.0, sampleRate: sampleRate)
            mode2.configure(freq: 980, q: 4.2, sampleRate: sampleRate)
            mode3.configure(freq: 2480, q: 3.4, sampleRate: sampleRate)
        case .tar:
            mode1.configure(freq: 165, q: 3.6, sampleRate: sampleRate)
            mode2.configure(freq: 520, q: 3.8, sampleRate: sampleRate)
            mode3.configure(freq: 1950, q: 3.4, sampleRate: sampleRate)
        case .setar:
            mode1.configure(freq: 230, q: 3.4, sampleRate: sampleRate)
            mode2.configure(freq: 780, q: 4.0, sampleRate: sampleRate)
            mode3.configure(freq: 2680, q: 3.0, sampleRate: sampleRate)
        case .sarod:
            mode1.configure(freq: 118, q: 3.2, sampleRate: sampleRate)
            mode2.configure(freq: 340, q: 3.8, sampleRate: sampleRate)
            mode3.configure(freq: 1480, q: 3.0, sampleRate: sampleRate)
        case .tanbur:
            mode1.configure(freq: 185, q: 3.8, sampleRate: sampleRate)
            mode2.configure(freq: 860, q: 4.2, sampleRate: sampleRate)
            mode3.configure(freq: 2920, q: 3.4, sampleRate: sampleRate)
        case .duduk:
            mode1.configure(freq: 360, q: 3.6, sampleRate: sampleRate)
            mode2.configure(freq: 890, q: 4.0, sampleRate: sampleRate)
            mode3.configure(freq: 1820, q: 3.0, sampleRate: sampleRate)
        case .persianNey:
            mode1.configure(freq: 510, q: 3.2, sampleRate: sampleRate)
            mode2.configure(freq: 1340, q: 3.8, sampleRate: sampleRate)
            mode3.configure(freq: 2980, q: 3.0, sampleRate: sampleRate)
        case .concertPiano:
            mode1.configure(freq: 115, q: 2.8, sampleRate: sampleRate)
            mode2.configure(freq: 390, q: 3.0, sampleRate: sampleRate)
            mode3.configure(freq: 1650, q: 2.4, sampleRate: sampleRate)
        case .harpsichord:
            mode1.configure(freq: 280, q: 2.8, sampleRate: sampleRate)
            mode2.configure(freq: 1350, q: 3.4, sampleRate: sampleRate)
            mode3.configure(freq: 3800, q: 3.0, sampleRate: sampleRate)
        case .pipeOrgan:
            mode1.configure(freq: 160, q: 2.4, sampleRate: sampleRate)
            mode2.configure(freq: 680, q: 2.6, sampleRate: sampleRate)
            mode3.configure(freq: 2200, q: 2.4, sampleRate: sampleRate)
        case .clavichord:
            mode1.configure(freq: 210, q: 3.2, sampleRate: sampleRate)
            mode2.configure(freq: 760, q: 3.6, sampleRate: sampleRate)
            mode3.configure(freq: 2450, q: 3.0, sampleRate: sampleRate)
        case .celesta:
            mode1.configure(freq: 420, q: 2.6, sampleRate: sampleRate)
            mode2.configure(freq: 1680, q: 3.0, sampleRate: sampleRate)
            mode3.configure(freq: 4200, q: 2.8, sampleRate: sampleRate)
        case .harmonium:
            mode1.configure(freq: 240, q: 3.0, sampleRate: sampleRate)
            mode2.configure(freq: 820, q: 3.4, sampleRate: sampleRate)
            mode3.configure(freq: 2100, q: 2.8, sampleRate: sampleRate)
        case .acousticBass:
            mode1.configure(freq: 78, q: 3.6, sampleRate: sampleRate)
            mode2.configure(freq: 185, q: 3.4, sampleRate: sampleRate)
            mode3.configure(freq: 520, q: 2.4, sampleRate: sampleRate)
        case .modalVoice:
            mode1.configure(freq: 540, q: 4.4, sampleRate: sampleRate)
            mode2.configure(freq: 1180, q: 4.8, sampleRate: sampleRate)
            mode3.configure(freq: 2680, q: 4.0, sampleRate: sampleRate)
        case .electricBass:
            mode1.configure(freq: 68, q: 2.6, sampleRate: sampleRate)
            mode2.configure(freq: 260, q: 2.8, sampleRate: sampleRate)
            mode3.configure(freq: 1420, q: 2.2, sampleRate: sampleRate)
        case .fretlessBass:
            mode1.configure(freq: 72, q: 3.0, sampleRate: sampleRate)
            mode2.configure(freq: 440, q: 3.4, sampleRate: sampleRate)
            mode3.configure(freq: 1280, q: 2.4, sampleRate: sampleRate)
        case .uprightArco:
            mode1.configure(freq: 62, q: 3.6, sampleRate: sampleRate)
            mode2.configure(freq: 165, q: 3.8, sampleRate: sampleRate)
            mode3.configure(freq: 540, q: 2.8, sampleRate: sampleRate)
        case .nylonGuitar:
            mode1.configure(freq: 92, q: 3.0, sampleRate: sampleRate)
            mode2.configure(freq: 192, q: 3.2, sampleRate: sampleRate)
            mode3.configure(freq: 760, q: 2.4, sampleRate: sampleRate)
        case .electricGuitar:
            mode1.configure(freq: 145, q: 2.0, sampleRate: sampleRate)
            mode2.configure(freq: 620, q: 2.2, sampleRate: sampleRate)
            mode3.configure(freq: 2200, q: 2.4, sampleRate: sampleRate)
        case .electricPiano:
            mode1.configure(freq: 165, q: 2.0, sampleRate: sampleRate)
            mode2.configure(freq: 520, q: 2.4, sampleRate: sampleRate)
            mode3.configure(freq: 1850, q: 2.0, sampleRate: sampleRate)
        }
    }

    public mutating func process(_ x: Double) -> Double {
        let r1 = mode1.process(x)
        let r2 = mode2.process(x)
        let r3 = mode3.process(x)
        return x * 0.72 + (r1 * 0.55 + r2 * 0.45 + r3 * 0.25)
    }
}

// MARK: - Zero-Allocation Atelier Chamber Reverb (4 Parallel Comb + 2 Allpass)

public struct AtelierChamberReverb {
    private var c1: [Double]
    private var c2: [Double]
    private var c3: [Double]
    private var c4: [Double]
    private var i1 = 0, i2 = 0, i3 = 0, i4 = 0
    private var lp1 = 0.0, lp2 = 0.0, lp3 = 0.0, lp4 = 0.0

    public init(sampleRate: Double) {
        let scale = sampleRate / 48000.0
        c1 = [Double](repeating: 0.0, count: max(64, Int(1557.0 * scale)))
        c2 = [Double](repeating: 0.0, count: max(64, Int(1617.0 * scale)))
        c3 = [Double](repeating: 0.0, count: max(64, Int(1491.0 * scale)))
        c4 = [Double](repeating: 0.0, count: max(64, Int(1422.0 * scale)))
    }

    public mutating func process(_ x: Double, wet: Double) -> (Double, Double) {
        guard wet > 0.002 else { return (x, x) }
        let fb = 0.76
        let damp = 0.34

        let o1 = c1[i1]
        lp1 = o1 * (1.0 - damp) + lp1 * damp
        c1[i1] = x + lp1 * fb
        i1 = (i1 + 1) % c1.count

        let o2 = c2[i2]
        lp2 = o2 * (1.0 - damp) + lp2 * damp
        c2[i2] = x + lp2 * fb
        i2 = (i2 + 1) % c2.count

        let o3 = c3[i3]
        lp3 = o3 * (1.0 - damp) + lp3 * damp
        c3[i3] = x + lp3 * fb
        i3 = (i3 + 1) % c3.count

        let o4 = c4[i4]
        lp4 = o4 * (1.0 - damp) + lp4 * damp
        c4[i4] = x + lp4 * fb
        i4 = (i4 + 1) % c4.count

        let leftWet = (o1 + o3) * 0.32
        let rightWet = (o2 + o4) * 0.32
        let dry = 1.0 - wet * 0.35
        return (x * dry + leftWet * wet, x * dry + rightWet * wet)
    }
}
