import AudioToolbox
import AVFoundation
import Foundation

/// Pure, testable microtonal MIDI retuning & MPE voice allocation engine (Frente 3).
/// Sits in front of any third-party DAW synth/sampler to retune incoming 12-TET MIDI notes
/// into 24-TET Arabic Maqam, 53-TET Turkish, Just 3/4-Tone, or custom Scala (.scl) via 14-bit Pitch Bend.
public final class SayrRetunerEngine {
    public static let maqamLabels: [String] = [
        "Livre (12-TET)", "Rast", "Bayati", "Hijaz", "Saba",
        "Nahawand", "Kurd", "Sikah", "Ajam", "Huzam", "Nikriz"
    ]

    public static let maqamIntervals24: [[Double]] = [
        [],                                        // 0: Livre (12-TET)
        [0, 4, 7, 10, 14, 18, 21, 24],             // 1: Rast
        [0, 3, 6, 10, 14, 16, 20, 24],             // 2: Bayati
        [0, 2, 8, 10, 14, 16, 20, 24],             // 3: Hijaz
        [0, 3, 6, 8, 12, 16, 18, 24],              // 4: Saba
        [0, 4, 6, 10, 14, 16, 22, 24],             // 5: Nahawand
        [0, 2, 6, 10, 14, 16, 20, 24],             // 6: Kurd
        [0, 3, 7, 11, 14, 17, 21, 24],             // 7: Sikah
        [0, 4, 8, 10, 14, 18, 22, 24],             // 8: Ajam
        [0, 3, 7, 9, 15, 17, 21, 24],              // 9: Huzam
        [0, 4, 6, 12, 14, 18, 20, 24]              // 10: Nikriz
    ]

    public static let rootLabels: [String] = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    public static let temperamentLabels: [String] = ["24-TET Árabe", "53-TET Turco", "Justo 3/4", "12-TET"]

    public struct RetuneResult: Equatable, Sendable {
        public let outputNote: UInt8
        public let outputChannel: UInt8
        public let centsOffset: Double
        public let pitchBend14: UInt16 // 0..16383, center = 8192
        public let pbLsb: UInt8
        public let pbMsb: UInt8
    }

    // MPE round-robin voice allocator for member channels 1..14 (MIDI channels 2..15, 0-indexed 1..14)
    private var activeChannelByNote: [UInt8: UInt8] = [:]
    private var nextMpeChannel: UInt8 = 1

    public init() {}

    public func allocateChannel(forNote note: UInt8, mpeEnabled: Bool, inputChannel: UInt8) -> UInt8 {
        guard mpeEnabled else { return inputChannel & 0x0F }
        if let existing = activeChannelByNote[note] { return existing }
        let ch = nextMpeChannel
        nextMpeChannel = (nextMpeChannel >= 14) ? 1 : (nextMpeChannel + 1)
        activeChannelByNote[note] = ch
        return ch
    }

    public func releaseChannel(forNote note: UInt8, mpeEnabled: Bool, inputChannel: UInt8) -> UInt8 {
        guard mpeEnabled else { return inputChannel & 0x0F }
        return activeChannelByNote.removeValue(forKey: note) ?? (inputChannel & 0x0F)
    }

    public func resetVoices() {
        activeChannelByNote.removeAll()
        nextMpeChannel = 1
    }

    /// Computes exact target MIDI note + 14-bit Pitch Bend for a given incoming MIDI note.
    /// Supports optional custom Scala (.scl) cents table loaded from the App Group Shared Vault.
    public static func computeRetune(
        midiNote: UInt8,
        outputChannel: UInt8,
        maqamIndex: Int,
        rootPitchClass: Int,
        temperamentId: Int,
        bendRangeSemitones: Double = 48.0,
        customScalaCents: [Double] = []
    ) -> RetuneResult {
        let clampedMaqam = max(0, min(maqamIntervals24.count - 1, maqamIndex))
        let clampedRoot = ((rootPitchClass % 12) + 12) % 12
        let rangeCents = max(100.0, bendRangeSemitones * 100.0)

        var targetCentsDelta = 0.0
        if !customScalaCents.isEmpty {
            let periodCents = max(100.0, customScalaCents.last ?? 1200.0)
            let relSemis = (Int(midiNote) - clampedRoot)
            let relMod12 = ((relSemis % 12) + 12) % 12
            let inCents = Double(relMod12) * 100.0
            var scalaDegrees = [0.0]
            scalaDegrees.append(contentsOf: customScalaCents)
            if abs(periodCents - 1200.0) < 1.0 && !scalaDegrees.contains(where: { abs($0 - 1200.0) < 1.0 }) {
                scalaDegrees.append(1200.0)
            }
            var nearestCents = inCents
            var bestDist = 1e9
            for degC in scalaDegrees {
                let d = abs(degC - inCents)
                if d < bestDist {
                    bestDist = d
                    nearestCents = degC
                }
            }
            targetCentsDelta = nearestCents - inCents
        } else if clampedMaqam > 0 {
            let scale = maqamIntervals24[clampedMaqam]
            let relSemis = (Int(midiNote) - clampedRoot)
            let relMod12 = ((relSemis % 12) + 12) % 12
            let inQuarterTones = Double(relMod12) * 2.0
            // Snap to nearest degree in the active Maqam
            var nearestQ = inQuarterTones
            var bestDist = 999.0
            for degQ in scale {
                let d = abs(degQ - inQuarterTones)
                if d < bestDist {
                    bestDist = d
                    nearestQ = degQ
                }
            }
            var quarterDelta = nearestQ - inQuarterTones
            // Apply temperament microtonal nuance on neutral (odd quarter-tone) degrees
            var extraCents = 0.0
            if Int(nearestQ.rounded()) % 2 != 0 {
                switch temperamentId {
                case 1: extraCents = 14.0   // 53-TET Turkish elevation
                case 2: extraCents = -12.0  // Just 3/4-tone
                case 3: quarterDelta = round(quarterDelta / 2.0) * 2.0 // 12-TET snap
                default: extraCents = 0.0   // Pure 24-TET Arabic
                }
            }
            targetCentsDelta = quarterDelta * 50.0 + extraCents
        }

        // Keep pure quarter-tone bends (±50c) on the original MIDI note for cleaner DAW piano-roll readout
        let semiShift = abs(targetCentsDelta) <= 50.0 ? 0 : Int(round(targetCentsDelta / 100.0))
        let outNoteInt = max(0, min(127, Int(midiNote) + semiShift))
        let remCents = targetCentsDelta - Double(semiShift) * 100.0
        let normBend = max(-1.0, min(1.0, remCents / rangeCents))
        let pb14Int = max(0, min(16383, Int(round(8192.0 + normBend * 8192.0))))
        let pb14 = UInt16(pb14Int)
        let lsb = UInt8(pb14 & 0x7F)
        let msb = UInt8((pb14 >> 7) & 0x7F)

        return RetuneResult(
            outputNote: UInt8(outNoteInt),
            outputChannel: outputChannel & 0x0F,
            centsOffset: remCents,
            pitchBend14: pb14,
            pbLsb: lsb,
            pbMsb: msb
        )
    }

    public static func encodeAUPresetXML(
        name: String,
        maqamIndex: Int,
        rootPitchClass: Int,
        temperamentId: Int,
        mpeEnabled: Bool,
        bendRangeSemitones: Double
    ) -> Data? {
        let dict: [String: Any] = [
            "name": name,
            "manufacturer": Int(0x53617972), // 'Sayr'
            "subtype": Int(0x73726574),      // 'sret'
            "type": Int(0x61756D69),         // 'aumi'
            "version": 0,
            "sayrRetunerParams": [
                "maqamIndex": maqamIndex,
                "rootPitchClass": rootPitchClass,
                "temperamentId": temperamentId,
                "mpeEnabled": mpeEnabled ? 1 : 0,
                "bendRangeSemitones": bendRangeSemitones
            ] as [String: Any]
        ]
        return try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
    }

    public static func decodeAUPresetXML(_ data: Data) -> [String: Any]? {
        guard let dict = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
            return nil
        }
        return dict["sayrRetunerParams"] as? [String: Any]
    }
}

/// Frente 3: Dedicated AUv3 MIDI FX / Microtonal Retuner (`aumi` / `sret` / `Sayr`).
/// Retunes incoming MIDI to 24-TET Maqam / 53-TET / Just Intonation via MPE 14-bit Pitch Bend
/// for any downstream third-party synth in Logic Pro, MainStage, Ableton Live, or Reaper.
public final class SayrRetunerAudioUnit: AUAudioUnit {
    public enum ParameterAddress: AUParameterAddress {
        case maqamIndex = 0
        case rootPitchClass = 1
        case temperamentId = 2
        case mpeEnabled = 3
        case bendRangeSemitones = 4
        case bypass = 5
    }

    private var _parameterTree: AUParameterTree?
    private var outputBusArray: AUAudioUnitBusArray?
    private let retuner = SayrRetunerEngine()
    private var _currentPreset: AUAudioUnitPreset?

    private var cachedMaqamIndex: Int = 1
    private var cachedRootPitchClass: Int = 0
    private var cachedTemperamentId: Int = 0
    private var cachedMpeEnabled: Bool = true
    private var cachedBendRangeSemitones: Double = 48.0
    private var cachedBypass: Bool = false

    public static let appGroupIdentifier = "group.labs.sayraudio.studio.shared"
    public private(set) var lastInputNote: UInt8 = 60
    public private(set) var lastCentsOffset: Double = 0.0
    private var customScalaCents: [Double] = []
    public private(set) var activeScalaName: String? = nil
    private var mtsEspManualScalaLock: Bool = false
    public private(set) var activeMTSESPName: String? = nil
    private var mtsEspWatcher: SayrSharedVaultTuningWatcher?
    public var followStudioTuning: Bool = true {
        didSet { mtsEspWatcher?.isEnabled = followStudioTuning }
    }

    public func applyMTSESPSnapshot(_ snapshot: SayrSharedVaultTuningSnapshot) {
        let cents = snapshot.derivedScalaCents(rootMidi: 60)
        guard !cents.isEmpty else { return }
        activeMTSESPName = snapshot.name
        if followStudioTuning && !mtsEspManualScalaLock {
            customScalaCents = cents
            activeScalaName = "MTS-ESP · \(snapshot.name)"
        }
    }

    public override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        if mtsEspWatcher == nil {
            let watcher = SayrSharedVaultTuningWatcher { [weak self] snap in
                self?.applyMTSESPSnapshot(snap)
            }
            watcher.isEnabled = followStudioTuning
            mtsEspWatcher = watcher
        }
        if let snap = mtsEspWatcher?.pollNow() { applyMTSESPSnapshot(snap) }
        mtsEspWatcher?.start()
    }

    public override func deallocateRenderResources() {
        mtsEspWatcher?.stop()
        super.deallocateRenderResources()
    }

    public struct SharedVaultScalaSummary: Sendable {
        public let name: String
        public let sclText: String
    }

    public static func sharedVaultDirectoryURL() -> URL {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return groupURL.appendingPathComponent("SayrSharedVault", isDirectory: true)
        }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return appSupport.appendingPathComponent("SayrAudioLabs/SharedVault", isDirectory: true)
    }

    public func loadSharedVaultScalaScales() -> [SharedVaultScalaSummary] {
        let url = Self.sharedVaultDirectoryURL().appendingPathComponent("shared-scala.json")
        guard let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return raw.compactMap { item in
            guard let name = item["name"] as? String, let scl = item["sclText"] as? String else { return nil }
            return SharedVaultScalaSummary(name: name, sclText: scl)
        }
    }

    @discardableResult
    public func loadScalaScl(_ content: String, name: String? = nil) -> Bool {
        guard content.utf8.count <= 512_000 else { return false }
        let lines = content.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("!") }
        guard lines.count >= 2, let count = Int(lines[1]), count >= 1, count <= 128 else { return false }
        var cents: [Double] = []
        cents.reserveCapacity(count)
        for raw in lines.dropFirst(2).prefix(count) {
            let token = raw.split(whereSeparator: { $0.isWhitespace }).first.map(String.init) ?? ""
            if token.contains("/") {
                let parts = token.split(separator: "/")
                guard parts.count == 2, let num = Double(parts[0]), let den = Double(parts[1]), num > 0, den > 0 else { return false }
                let c = 1200.0 * log2(num / den)
                guard c.isFinite else { return false }
                cents.append(c)
            } else if let c = Double(token), c.isFinite {
                cents.append(c)
            } else {
                return false
            }
        }
        guard !cents.isEmpty else { return false }
        customScalaCents = cents
        activeScalaName = name ?? (lines[0].isEmpty ? "Scala (\(cents.count) graus)" : lines[0])
        return true
    }

    public func clearScalaTuning() {
        customScalaCents = []
        activeScalaName = nil
    }

    private static let _factoryPresets: [AUAudioUnitPreset] = [
        (0, "MPE Rast (C) · 24-TET"),
        (1, "MPE Bayati (D) · 24-TET"),
        (2, "MPE Hijaz (D) · 53-TET Turco"),
        (3, "Mono Lead Saba (D) · ±2st")
    ].map { idx, title in
        let p = AUAudioUnitPreset()
        p.number = idx
        p.name = title
        return p
    }

    public override var factoryPresets: [AUAudioUnitPreset]? { Self._factoryPresets }
    public override var supportsUserPresets: Bool { true }

    public override var currentPreset: AUAudioUnitPreset? {
        get { _currentPreset }
        set {
            _currentPreset = newValue
            guard let n = newValue?.number else { return }
            func set(_ addr: ParameterAddress, _ v: AUValue) {
                _parameterTree?.parameter(withAddress: addr.rawValue)?.value = v
            }
            switch n {
            case 0: set(.maqamIndex, 1); set(.rootPitchClass, 0); set(.temperamentId, 0); set(.mpeEnabled, 1); set(.bendRangeSemitones, 48)
            case 1: set(.maqamIndex, 2); set(.rootPitchClass, 2); set(.temperamentId, 0); set(.mpeEnabled, 1); set(.bendRangeSemitones, 48)
            case 2: set(.maqamIndex, 3); set(.rootPitchClass, 2); set(.temperamentId, 1); set(.mpeEnabled, 1); set(.bendRangeSemitones, 48)
            default: set(.maqamIndex, 4); set(.rootPitchClass, 2); set(.temperamentId, 0); set(.mpeEnabled, 0); set(.bendRangeSemitones, 2)
            }
        }
    }

    public override init(
        componentDescription: AudioComponentDescription,
        options: AudioComponentInstantiationOptions = []
    ) throws {
        try super.init(componentDescription: componentDescription, options: options)
        let format = AVAudioFormat(standardFormatWithSampleRate: 48000.0, channels: 2)!
        let outBus = try AUAudioUnitBus(format: format)
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outBus])

        let pMaqam = AUParameterTree.createParameter(withIdentifier: "maqamIndex", name: "Maqam", address: ParameterAddress.maqamIndex.rawValue, min: 0, max: Float(SayrRetunerEngine.maqamLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: SayrRetunerEngine.maqamLabels, dependentParameters: nil)
        let pRoot = AUParameterTree.createParameter(withIdentifier: "rootPitchClass", name: "Root", address: ParameterAddress.rootPitchClass.rawValue, min: 0, max: 11, unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: SayrRetunerEngine.rootLabels, dependentParameters: nil)
        let pTemp = AUParameterTree.createParameter(withIdentifier: "temperamentId", name: "Temperament", address: ParameterAddress.temperamentId.rawValue, min: 0, max: Float(SayrRetunerEngine.temperamentLabels.count - 1), unit: .indexed, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: SayrRetunerEngine.temperamentLabels, dependentParameters: nil)
        let pMpe = AUParameterTree.createParameter(withIdentifier: "mpeEnabled", name: "MPE Poly Retune", address: ParameterAddress.mpeEnabled.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pBend = AUParameterTree.createParameter(withIdentifier: "bendRangeSemitones", name: "Pitch Bend Range", address: ParameterAddress.bendRangeSemitones.rawValue, min: 2, max: 48, unit: .relativeSemiTones, unitName: "st", flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
        let pBypass = AUParameterTree.createParameter(withIdentifier: "bypass", name: "Bypass", address: ParameterAddress.bypass.rawValue, min: 0, max: 1, unit: .boolean, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)

        pMaqam.value = 1
        pRoot.value = 0
        pTemp.value = 0
        pMpe.value = 1
        pBend.value = 48
        pBypass.value = 0

        _parameterTree = AUParameterTree.createTree(withChildren: [pMaqam, pRoot, pTemp, pMpe, pBend, pBypass])
        _parameterTree?.implementorValueObserver = { [weak self] param, value in
            guard let self else { return }
            switch ParameterAddress(rawValue: param.address) {
            case .maqamIndex: self.cachedMaqamIndex = Int(round(value))
            case .rootPitchClass: self.cachedRootPitchClass = Int(round(value))
            case .temperamentId: self.cachedTemperamentId = Int(round(value))
            case .mpeEnabled:
                self.cachedMpeEnabled = value >= 0.5
                self.retuner.resetVoices()
            case .bendRangeSemitones: self.cachedBendRangeSemitones = max(2.0, min(48.0, Double(value)))
            case .bypass: self.cachedBypass = value >= 0.5
            case .none: break
            }
        }
    }

    public override var parameterTree: AUParameterTree? {
        get { _parameterTree }
        set { _parameterTree = newValue }
    }
    public override var outputBusses: AUAudioUnitBusArray { outputBusArray! }
    public override var midiOutputNames: [String] { ["Sayr Microtonal MIDI Out"] }

    public override var fullState: [String: Any]? {
        get {
            var st = super.fullState ?? [:]
            st["sayrRetunerParams"] = [
                "maqamIndex": cachedMaqamIndex,
                "rootPitchClass": cachedRootPitchClass,
                "temperamentId": cachedTemperamentId,
                "mpeEnabled": cachedMpeEnabled ? 1 : 0,
                "bendRangeSemitones": cachedBendRangeSemitones
            ] as [String: Any]
            return st
        }
        set {
            super.fullState = newValue
            if let p = newValue?["sayrRetunerParams"] as? [String: Any] {
                if let v = p["maqamIndex"] as? Int { _parameterTree?.parameter(withAddress: 0)?.value = AUValue(v) }
                if let v = p["rootPitchClass"] as? Int { _parameterTree?.parameter(withAddress: 1)?.value = AUValue(v) }
                if let v = p["temperamentId"] as? Int { _parameterTree?.parameter(withAddress: 2)?.value = AUValue(v) }
                if let v = p["mpeEnabled"] as? Int { _parameterTree?.parameter(withAddress: 3)?.value = AUValue(v) }
                if let v = p["bendRangeSemitones"] as? Double { _parameterTree?.parameter(withAddress: 4)?.value = AUValue(v) }
            }
        }
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] _, _, _, _, _, realtimeEventListHead, _ in
            guard let self, let midiOut = self.midiOutputEventBlock else { return noErr }
            var eventPtr = realtimeEventListHead
            while let ev = eventPtr {
                let evType = ev.pointee.head.eventType
                if evType == .parameter || evType == .parameterRamp {
                    let pEv = ev.pointee.parameter
                    self._parameterTree?.parameter(withAddress: pEv.parameterAddress)?.setValue(pEv.value, originator: nil)
                } else if evType == .MIDI {
                    let midi = ev.pointee.MIDI
                    let sampleTime = midi.eventSampleTime
                    let status = midi.data.0 & 0xF0
                    let inCh = midi.data.0 & 0x0F
                    let d1 = midi.data.1
                    let d2 = midi.data.2

                    if self.cachedBypass {
                        var raw: [UInt8] = [midi.data.0, d1, d2]
                        _ = midiOut(sampleTime, 0, Int(midi.length), &raw)
                    } else if status == 0x90 && d2 > 0 {
                        let outCh = self.retuner.allocateChannel(forNote: d1, mpeEnabled: self.cachedMpeEnabled, inputChannel: inCh)
                        let res = SayrRetunerEngine.computeRetune(
                            midiNote: d1,
                            outputChannel: outCh,
                            maqamIndex: self.cachedMaqamIndex,
                            rootPitchClass: self.cachedRootPitchClass,
                            temperamentId: self.cachedTemperamentId,
                            bendRangeSemitones: self.cachedBendRangeSemitones,
                            customScalaCents: self.customScalaCents
                        )
                        self.lastInputNote = d1
                        self.lastCentsOffset = res.centsOffset
                        // Send 14-bit Pitch Bend first, then Note On on the allocated MPE channel
                        var pbMsg: [UInt8] = [0xE0 | res.outputChannel, res.pbLsb, res.pbMsb]
                        _ = midiOut(sampleTime, 0, 3, &pbMsg)
                        var noteMsg: [UInt8] = [0x90 | res.outputChannel, res.outputNote, d2]
                        _ = midiOut(sampleTime, 0, 3, &noteMsg)
                    } else if status == 0x80 || (status == 0x90 && d2 == 0) {
                        let outCh = self.retuner.releaseChannel(forNote: d1, mpeEnabled: self.cachedMpeEnabled, inputChannel: inCh)
                        let res = SayrRetunerEngine.computeRetune(
                            midiNote: d1,
                            outputChannel: outCh,
                            maqamIndex: self.cachedMaqamIndex,
                            rootPitchClass: self.cachedRootPitchClass,
                            temperamentId: self.cachedTemperamentId,
                            bendRangeSemitones: self.cachedBendRangeSemitones,
                            customScalaCents: self.customScalaCents
                        )
                        var noteOff: [UInt8] = [0x80 | res.outputChannel, res.outputNote, 0]
                        _ = midiOut(sampleTime, 0, 3, &noteOff)
                    } else {
                        var passthrough: [UInt8] = [midi.data.0, d1, d2]
                        _ = midiOut(sampleTime, 0, Int(midi.length), &passthrough)
                    }
                }
                eventPtr = UnsafePointer(ev.pointee.head.next)
            }
            return noErr
        }
    }
}
