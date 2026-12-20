import Foundation
import SwiftUI

public enum DrumLabVoiceFamily: String, CaseIterable, Identifiable, Codable, Sendable {
    case acousticKit
    case electronic
    case arabLevant
    case persiaIndia
    case brasilAfroLatin

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .acousticKit: return "Bateria Acústica"
        case .electronic: return "Eletrônica 808/909"
        case .arabLevant: return "Árabe & Levante"
        case .persiaIndia: return "Pérsia, Turquia & Índia"
        case .brasilAfroLatin: return "Brasil & Afro-Latino"
        }
    }
}

public enum DrumLabVoiceColorRole: String, Codable, Sendable {
    case root
    case micro
    case brass
    case blue
    case ok
}

public enum DrumLabVoiceID: String, CaseIterable, Identifiable, Codable, Sendable {
    // Bateria Acústica
    case kick
    case snare
    case closedHat
    case openHat
    case ride
    case crash
    case tomLow
    case tomMid
    case tomHigh
    case rimshot

    // Eletrônica 808/909
    case sub808
    case clap

    // Árabe & Levante
    case dum
    case tak
    case ka
    case riqq
    case bendir
    case darbukaSlap

    // Pérsia, Turquia & Índia
    case daf
    case tablaDayan

    // Brasil & Afro-Latino
    case cajonBass
    case cajonSnare
    case congaOpen
    case congaSlap
    case agogoBell
    case shakerCaxixi
    case surdoZabumba
    case claveWood

    public var id: String { rawValue }

    public var dspCode: Int32 {
        switch self {
        case .dum: return Int32(SAYR_DRUM_DUM.rawValue)
        case .tak: return Int32(SAYR_DRUM_TAK.rawValue)
        case .ka: return Int32(SAYR_DRUM_KA.rawValue)
        case .riqq: return Int32(SAYR_DRUM_RIQQ.rawValue)
        case .bendir: return Int32(SAYR_DRUM_BENDIR.rawValue)
        case .darbukaSlap: return Int32(SAYR_DRUM_DARBUKA_SLAP.rawValue)
        case .daf: return Int32(SAYR_DRUM_DAF.rawValue)
        case .kick: return Int32(SAYR_DRUM_DRUMLAB_KICK.rawValue)
        case .snare: return Int32(SAYR_DRUM_DRUMLAB_SNARE.rawValue)
        case .closedHat: return Int32(SAYR_DRUM_DRUMLAB_HAT.rawValue)
        case .openHat: return Int32(SAYR_DRUM_OPEN_HAT.rawValue)
        case .ride: return Int32(SAYR_DRUM_RIDE.rawValue)
        case .crash: return Int32(SAYR_DRUM_CRASH.rawValue)
        case .tomLow: return Int32(SAYR_DRUM_TOM_LOW.rawValue)
        case .tomMid: return Int32(SAYR_DRUM_TOM_MID.rawValue)
        case .tomHigh: return Int32(SAYR_DRUM_TOM_HIGH.rawValue)
        case .rimshot: return Int32(SAYR_DRUM_RIMSHOT.rawValue)
        case .clap: return Int32(SAYR_DRUM_CLAP.rawValue)
        case .cajonBass: return Int32(SAYR_DRUM_CAJON_BASS.rawValue)
        case .cajonSnare: return Int32(SAYR_DRUM_CAJON_SNARE.rawValue)
        case .congaOpen: return Int32(SAYR_DRUM_CONGA_OPEN.rawValue)
        case .congaSlap: return Int32(SAYR_DRUM_CONGA_SLAP.rawValue)
        case .agogoBell: return Int32(SAYR_DRUM_AGOGO_BELL.rawValue)
        case .shakerCaxixi: return Int32(SAYR_DRUM_SHAKER_CAXIXI.rawValue)
        case .surdoZabumba: return Int32(SAYR_DRUM_SURDO_ZABUMBA.rawValue)
        case .tablaDayan: return Int32(SAYR_DRUM_TABLA_DAYAN.rawValue)
        case .sub808: return Int32(SAYR_DRUM_808_SUB.rawValue)
        case .claveWood: return Int32(SAYR_DRUM_CLAVE_WOOD.rawValue)
        }
    }

    public var family: DrumLabVoiceFamily {
        switch self {
        case .kick, .snare, .closedHat, .openHat, .ride, .crash, .tomLow, .tomMid, .tomHigh, .rimshot:
            return .acousticKit
        case .sub808, .clap:
            return .electronic
        case .dum, .tak, .ka, .riqq, .bendir, .darbukaSlap:
            return .arabLevant
        case .daf, .tablaDayan:
            return .persiaIndia
        case .cajonBass, .cajonSnare, .congaOpen, .congaSlap, .agogoBell, .shakerCaxixi, .surdoZabumba, .claveWood:
            return .brasilAfroLatin
        }
    }

    public var label: String {
        switch self {
        case .kick: return "Bumbo (Kick)"
        case .snare: return "Caixa (Snare)"
        case .closedHat: return "Chimbal Fechado"
        case .openHat: return "Chimbal Aberto"
        case .ride: return "Prato Ride"
        case .crash: return "Prato Crash"
        case .tomLow: return "Surdo / Tom Grave"
        case .tomMid: return "Tom Médio"
        case .tomHigh: return "Tom Agudo"
        case .rimshot: return "Rimshot / Aro"
        case .sub808: return "Bumbo 808 Sub"
        case .clap: return "Palmas / Hand Clap"
        case .dum: return "Darbuka Dum"
        case .tak: return "Darbuka Tak"
        case .ka: return "Darbuka Ka"
        case .riqq: return "Riqq (Platinelas)"
        case .bendir: return "Bendir (Frame)"
        case .darbukaSlap: return "Darbuka Slap"
        case .daf: return "Daf (Anéis)"
        case .tablaDayan: return "Tabla Dayan"
        case .cajonBass: return "Cajón Grave"
        case .cajonSnare: return "Cajón Esteira"
        case .congaOpen: return "Conga / Atabaque"
        case .congaSlap: return "Conga Slap"
        case .agogoBell: return "Agogô / Gonguê"
        case .shakerCaxixi: return "Shaker / Caxixi"
        case .surdoZabumba: return "Surdo / Zabumba"
        case .claveWood: return "Clave / Woodblock"
        }
    }

    public var shortLabel: String {
        switch self {
        case .kick: return "KICK"
        case .snare: return "SNARE"
        case .closedHat: return "CH-HAT"
        case .openHat: return "OP-HAT"
        case .ride: return "RIDE"
        case .crash: return "CRASH"
        case .tomLow: return "TOM-L"
        case .tomMid: return "TOM-M"
        case .tomHigh: return "TOM-H"
        case .rimshot: return "RIM"
        case .sub808: return "808"
        case .clap: return "CLAP"
        case .dum: return "DUM"
        case .tak: return "TAK"
        case .ka: return "KA"
        case .riqq: return "RIQQ"
        case .bendir: return "BENDIR"
        case .darbukaSlap: return "SLAP"
        case .daf: return "DAF"
        case .tablaDayan: return "TABLA"
        case .cajonBass: return "CAJON-B"
        case .cajonSnare: return "CAJON-S"
        case .congaOpen: return "CONGA"
        case .congaSlap: return "C-SLAP"
        case .agogoBell: return "AGOGO"
        case .shakerCaxixi: return "CAXIXI"
        case .surdoZabumba: return "SURDO"
        case .claveWood: return "CLAVE"
        }
    }

    public var colorRole: DrumLabVoiceColorRole {
        switch self {
        case .kick, .sub808, .dum, .surdoZabumba, .cajonBass, .tomLow:
            return .root
        case .snare, .tak, .darbukaSlap, .cajonSnare, .clap, .rimshot, .congaSlap, .tablaDayan:
            return .micro
        case .ka, .bendir, .congaOpen, .tomMid, .tomHigh, .claveWood:
            return .brass
        case .closedHat, .openHat, .ride, .crash, .riqq, .shakerCaxixi:
            return .blue
        case .daf, .agogoBell:
            return .ok
        }
    }

    public var gmMidiNote: UInt8 {
        switch self {
        case .kick: return 36
        case .snare: return 38
        case .closedHat: return 42
        case .openHat: return 46
        case .ride: return 51
        case .crash: return 49
        case .tomLow: return 41
        case .tomMid: return 47
        case .tomHigh: return 50
        case .rimshot: return 37
        case .sub808: return 35
        case .clap: return 39
        case .dum: return 61
        case .tak: return 60
        case .ka: return 62
        case .riqq: return 54
        case .bendir: return 64
        case .darbukaSlap: return 65
        case .daf: return 55
        case .tablaDayan: return 66
        case .cajonBass: return 43
        case .cajonSnare: return 40
        case .congaOpen: return 63
        case .congaSlap: return 62
        case .agogoBell: return 67
        case .shakerCaxixi: return 70
        case .surdoZabumba: return 45
        case .claveWood: return 75
        }
    }

    public func color(in palette: SayrPalette) -> Color {
        switch colorRole {
        case .root: return palette.luthier.rootGem
        case .micro: return palette.micro
        case .brass: return palette.brass
        case .blue: return palette.accentBlue
        case .ok: return palette.statusOk
        }
    }

    public static func voices(in family: DrumLabVoiceFamily) -> [DrumLabVoiceID] {
        allCases.filter { $0.family == family }
    }
}

/// Estado expressivo de cada passo na pista do DrumLab (0=silêncio, 1=normal, 2=acento, 3=nota fantasma)
public enum DrumLabStepLevel: UInt8, Codable, Sendable {
    case off = 0
    case hit = 1
    case accent = 2
    case ghost = 3

    public var next: DrumLabStepLevel {
        switch self {
        case .off: return .hit
        case .hit: return .accent
        case .accent: return .ghost
        case .ghost: return .off
        }
    }

    public var velocity: Double {
        switch self {
        case .off: return 0.0
        case .hit: return 0.84
        case .accent: return 1.00
        case .ghost: return 0.42
        }
    }
}

public struct DrumLabTrack: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var voice: DrumLabVoiceID
    public var steps: [UInt8]
    public var volume: Double
    public var isMuted: Bool
    public var isSolo: Bool

    public init(
        id: UUID = UUID(),
        name: String? = nil,
        voice: DrumLabVoiceID,
        stepCount: Int = 8,
        activeSteps: [Int: DrumLabStepLevel] = [:],
        volume: Double = 0.88,
        isMuted: Bool = false,
        isSolo: Bool = false
    ) {
        self.id = id
        self.name = name ?? voice.label
        self.voice = voice
        let safeCount = max(4, min(16, stepCount))
        var arr = [UInt8](repeating: 0, count: safeCount)
        for (idx, lvl) in activeSteps where idx >= 0 && idx < safeCount {
            arr[idx] = lvl.rawValue
        }
        self.steps = arr
        self.volume = max(0.0, min(1.0, volume))
        self.isMuted = isMuted
        self.isSolo = isSolo
    }

    public func level(at index: Int) -> DrumLabStepLevel {
        guard index >= 0 && index < steps.count else { return .off }
        return DrumLabStepLevel(rawValue: steps[index]) ?? .off
    }

    public mutating func resize(to newCount: Int) {
        let clamped = max(4, min(16, newCount))
        if steps.count == clamped { return }
        if steps.count < clamped {
            let old = steps
            while steps.count < clamped {
                let src = old.isEmpty ? 0 : old[steps.count % old.count]
                steps.append(src)
            }
        } else {
            steps = Array(steps.prefix(clamped))
        }
    }
}

public struct DrumLabPreset: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let subtitle: String
    public let stepCount: Int
    public let buildTracks: @Sendable () -> [DrumLabTrack]

    public static let curated: [DrumLabPreset] = [
        DrumLabPreset(
            id: "acoustic_6",
            name: "Bateria Acústica (6 pistas)",
            subtitle: "Kick, Caixa, Chimbal Fechado/Aberto, Ride e Tom Grave",
            stepCount: 8,
            buildTracks: {
                [
                    DrumLabTrack(voice: .kick, stepCount: 8, activeSteps: [0: .accent, 4: .hit]),
                    DrumLabTrack(voice: .snare, stepCount: 8, activeSteps: [2: .accent, 6: .accent, 7: .ghost]),
                    DrumLabTrack(voice: .closedHat, stepCount: 8, activeSteps: [0: .hit, 1: .ghost, 2: .hit, 3: .ghost, 4: .hit, 5: .ghost, 6: .hit]),
                    DrumLabTrack(voice: .openHat, stepCount: 8, activeSteps: [7: .hit], volume: 0.72),
                    DrumLabTrack(voice: .ride, stepCount: 8, activeSteps: [0: .ghost, 4: .ghost], volume: 0.65),
                    DrumLabTrack(voice: .tomLow, stepCount: 8, activeSteps: [5: .ghost], volume: 0.78)
                ]
            }
        ),
        DrumLabPreset(
            id: "takht_hybrid_8",
            name: "Takht + Bateria Híbrida (8 pistas)",
            subtitle: "Darbuka Dum/Tak/Ka, Riqq, Bendir + Kick, Snare e Hi-Hat",
            stepCount: 8,
            buildTracks: {
                [
                    DrumLabTrack(voice: .dum, stepCount: 8, activeSteps: [0: .accent, 4: .hit]),
                    DrumLabTrack(voice: .tak, stepCount: 8, activeSteps: [1: .hit, 3: .accent, 6: .hit]),
                    DrumLabTrack(voice: .ka, stepCount: 8, activeSteps: [2: .ghost, 5: .ghost, 7: .hit], volume: 0.82),
                    DrumLabTrack(voice: .riqq, stepCount: 8, activeSteps: [0: .hit, 2: .ghost, 4: .hit, 6: .ghost], volume: 0.74),
                    DrumLabTrack(voice: .bendir, stepCount: 8, activeSteps: [0: .hit], volume: 0.76),
                    DrumLabTrack(voice: .kick, stepCount: 8, activeSteps: [0: .hit, 4: .ghost], volume: 0.74),
                    DrumLabTrack(voice: .snare, stepCount: 8, activeSteps: [3: .ghost, 6: .hit], volume: 0.68),
                    DrumLabTrack(voice: .closedHat, stepCount: 8, activeSteps: [1: .ghost, 3: .ghost, 5: .ghost, 7: .ghost], volume: 0.62)
                ]
            }
        ),
        DrumLabPreset(
            id: "brasil_ijexa_6",
            name: "Brasil & Ijexá (6 pistas)",
            subtitle: "Surdo/Zabumba, Atabaque, Slap, Agogô, Caxixi e Clave",
            stepCount: 8,
            buildTracks: {
                [
                    DrumLabTrack(voice: .surdoZabumba, stepCount: 8, activeSteps: [0: .accent, 4: .hit]),
                    DrumLabTrack(voice: .congaOpen, stepCount: 8, activeSteps: [0: .hit, 3: .hit, 6: .hit]),
                    DrumLabTrack(voice: .congaSlap, stepCount: 8, activeSteps: [2: .accent, 5: .ghost]),
                    DrumLabTrack(voice: .agogoBell, stepCount: 8, activeSteps: [0: .accent, 2: .hit, 3: .hit, 5: .hit, 7: .hit], volume: 0.76),
                    DrumLabTrack(voice: .shakerCaxixi, stepCount: 8, activeSteps: [0: .hit, 1: .ghost, 2: .hit, 3: .ghost, 4: .hit, 5: .ghost, 6: .hit, 7: .ghost], volume: 0.72),
                    DrumLabTrack(voice: .claveWood, stepCount: 8, activeSteps: [0: .hit, 3: .hit, 6: .hit], volume: 0.70)
                ]
            }
        ),
        DrumLabPreset(
            id: "flamenco_latin_6",
            name: "Cajón, Palmas & Afro-Latino (6 pistas)",
            subtitle: "Cajón Grave/Esteira, Palmas, Congas e Clave",
            stepCount: 8,
            buildTracks: {
                [
                    DrumLabTrack(voice: .cajonBass, stepCount: 8, activeSteps: [0: .accent, 3: .hit, 4: .hit]),
                    DrumLabTrack(voice: .cajonSnare, stepCount: 8, activeSteps: [2: .accent, 6: .accent, 7: .ghost]),
                    DrumLabTrack(voice: .clap, stepCount: 8, activeSteps: [2: .hit, 5: .ghost, 6: .accent], volume: 0.76),
                    DrumLabTrack(voice: .congaOpen, stepCount: 8, activeSteps: [4: .hit, 7: .hit], volume: 0.78),
                    DrumLabTrack(voice: .congaSlap, stepCount: 8, activeSteps: [1: .ghost, 5: .hit], volume: 0.74),
                    DrumLabTrack(voice: .claveWood, stepCount: 8, activeSteps: [0: .hit, 3: .hit, 6: .hit], volume: 0.68)
                ]
            }
        ),
        DrumLabPreset(
            id: "electronic_808_6",
            name: "Eletrônica 808 / Modal (6 pistas)",
            subtitle: "808 Sub, Kick, Clap, Rimshot, Chimbal Fechado e Aberto",
            stepCount: 8,
            buildTracks: {
                [
                    DrumLabTrack(voice: .sub808, stepCount: 8, activeSteps: [0: .accent, 5: .hit]),
                    DrumLabTrack(voice: .kick, stepCount: 8, activeSteps: [0: .hit, 4: .hit], volume: 0.80),
                    DrumLabTrack(voice: .clap, stepCount: 8, activeSteps: [2: .accent, 6: .accent]),
                    DrumLabTrack(voice: .rimshot, stepCount: 8, activeSteps: [3: .ghost, 7: .hit], volume: 0.75),
                    DrumLabTrack(voice: .closedHat, stepCount: 8, activeSteps: [0: .hit, 1: .hit, 2: .hit, 3: .ghost, 4: .hit, 5: .hit, 6: .hit], volume: 0.74),
                    DrumLabTrack(voice: .openHat, stepCount: 8, activeSteps: [7: .hit], volume: 0.70)
                ]
            }
        ),
        DrumLabPreset(
            id: "sufi_hindustani_6",
            name: "Sufi & Hindustani (6 pistas)",
            subtitle: "Daf, Bendir, Tabla Dayan, Darbuka Slap, Dum e Riqq",
            stepCount: 8,
            buildTracks: {
                [
                    DrumLabTrack(voice: .daf, stepCount: 8, activeSteps: [0: .accent, 4: .hit]),
                    DrumLabTrack(voice: .bendir, stepCount: 8, activeSteps: [0: .hit, 3: .ghost]),
                    DrumLabTrack(voice: .tablaDayan, stepCount: 8, activeSteps: [1: .hit, 2: .ghost, 5: .hit, 6: .accent]),
                    DrumLabTrack(voice: .darbukaSlap, stepCount: 8, activeSteps: [3: .hit, 7: .ghost], volume: 0.78),
                    DrumLabTrack(voice: .dum, stepCount: 8, activeSteps: [4: .ghost], volume: 0.75),
                    DrumLabTrack(voice: .riqq, stepCount: 8, activeSteps: [0: .ghost, 2: .hit, 4: .ghost, 6: .hit], volume: 0.68)
                ]
            }
        )
    ]
}

public struct DrumLabTriggerEvent: Sendable {
    public let voice: DrumLabVoiceID
    public let velocity: Double
}

struct DrumLabPersistedState: Codable {
    var tracks: [DrumLabTrack]
    var stepCount: Int
    var syncStepCountToIqa: Bool
    var activePresetId: String
}

@MainActor
public final class DrumLabSessionController: ObservableObject {
    public static let maxTracks = 16
    public static let minTracks = 1

    @Published public var tracks: [DrumLabTrack]
    @Published public var stepCount: Int = 8
    @Published public var syncStepCountToIqa: Bool = true
    @Published public var activePresetId: String = "takht_hybrid_8"
    @Published public var voicePickerTrackId: UUID? = nil

    private let storageKey = "labs.sayraudio.studio.macos.drumlab.v1"

    public init() {
        if let data = UserDefaults.standard.data(forKey: "labs.sayraudio.studio.macos.drumlab.v1"),
           let saved = try? JSONDecoder().decode(DrumLabPersistedState.self, from: data),
           !saved.tracks.isEmpty {
            self.tracks = Array(saved.tracks.prefix(Self.maxTracks))
            self.stepCount = max(4, min(16, saved.stepCount))
            self.syncStepCountToIqa = saved.syncStepCountToIqa
            self.activePresetId = saved.activePresetId
        } else {
            let def = DrumLabPreset.curated[1]
            self.tracks = def.buildTracks()
            self.stepCount = def.stepCount
            self.activePresetId = def.id
        }
    }

    public func persist() {
        let snap = DrumLabPersistedState(
            tracks: tracks,
            stepCount: stepCount,
            syncStepCountToIqa: syncStepCountToIqa,
            activePresetId: activePresetId
        )
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    public func applyPreset(_ preset: DrumLabPreset) {
        activePresetId = preset.id
        var built = preset.buildTracks()
        let targetSteps = syncStepCountToIqa ? stepCount : preset.stepCount
        if !syncStepCountToIqa {
            stepCount = preset.stepCount
        }
        for i in built.indices {
            built[i].resize(to: targetSteps)
        }
        tracks = built
        persist()
    }

    public func syncStepLengthIfNeeded(to iqaBeatCount: Int) {
        guard syncStepCountToIqa else { return }
        let clamped = max(4, min(16, iqaBeatCount))
        guard clamped != stepCount else { return }
        setStepCount(clamped, disableIqaSync: false)
    }

    public func setStepCount(_ count: Int, disableIqaSync: Bool = true) {
        let clamped = max(4, min(16, count))
        if disableIqaSync {
            syncStepCountToIqa = false
        }
        stepCount = clamped
        for i in tracks.indices {
            tracks[i].resize(to: clamped)
        }
        persist()
    }

    @discardableResult
    public func addTrack(voice: DrumLabVoiceID? = nil) -> DrumLabTrack? {
        guard tracks.count < Self.maxTracks else { return nil }
        let used = Set(tracks.map(\.voice))
        let chosen = voice ?? DrumLabVoiceID.allCases.first(where: { !used.contains($0) }) ?? .claveWood
        let track = DrumLabTrack(voice: chosen, stepCount: stepCount)
        tracks.append(track)
        activePresetId = "custom"
        persist()
        return track
    }

    public func removeTrack(id: UUID) {
        guard tracks.count > Self.minTracks else { return }
        tracks.removeAll { $0.id == id }
        activePresetId = "custom"
        persist()
    }

    public func duplicateTrack(id: UUID) {
        guard tracks.count < Self.maxTracks,
              let idx = tracks.firstIndex(where: { $0.id == id }) else { return }
        let src = tracks[idx]
        var copy = DrumLabTrack(
            name: src.name,
            voice: src.voice,
            stepCount: stepCount,
            volume: src.volume,
            isMuted: false,
            isSolo: false
        )
        copy.steps = src.steps
        tracks.insert(copy, at: idx + 1)
        activePresetId = "custom"
        persist()
    }

    public func moveTrack(id: UUID, delta: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == id }) else { return }
        let target = idx + delta
        guard target >= 0 && target < tracks.count else { return }
        let item = tracks.remove(at: idx)
        tracks.insert(item, at: target)
        persist()
    }

    public func setVoice(trackId: UUID, voice: DrumLabVoiceID) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        tracks[idx].voice = voice
        tracks[idx].name = voice.label
        activePresetId = "custom"
        persist()
    }

    @discardableResult
    public func cycleStep(trackId: UUID, stepIndex: Int) -> DrumLabStepLevel {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }),
              stepIndex >= 0 && stepIndex < tracks[idx].steps.count else { return .off }
        let next = tracks[idx].level(at: stepIndex).next
        tracks[idx].steps[stepIndex] = next.rawValue
        persist()
        return next
    }

    public func setTrackVolume(trackId: UUID, volume: Double) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        tracks[idx].volume = max(0.0, min(1.0, volume))
        persist()
    }

    public func toggleMute(trackId: UUID) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        tracks[idx].isMuted.toggle()
        persist()
    }

    public func toggleSolo(trackId: UUID) {
        guard let idx = tracks.firstIndex(where: { $0.id == trackId }) else { return }
        tracks[idx].isSolo.toggle()
        persist()
    }

    public func clearTrack(id: UUID) {
        guard let idx = tracks.firstIndex(where: { $0.id == id }) else { return }
        tracks[idx].steps = [UInt8](repeating: 0, count: tracks[idx].steps.count)
        persist()
    }

    public func fillTrack(id: UUID, every stride: Int) {
        guard let idx = tracks.firstIndex(where: { $0.id == id }), stride >= 1 else { return }
        for s in 0..<tracks[idx].steps.count {
            tracks[idx].steps[s] = (s % stride == 0) ? DrumLabStepLevel.hit.rawValue : 0
        }
        persist()
    }

    public func clearAllSteps() {
        for i in tracks.indices {
            tracks[i].steps = [UInt8](repeating: 0, count: tracks[i].steps.count)
        }
        persist()
    }

    public func eventsToTrigger(atStep globalStep: Int, masterGain: Double = 1.0, velMult: Double = 1.0) -> [DrumLabTriggerEvent] {
        guard !tracks.isEmpty, masterGain > 0.01 else { return [] }
        let anySolo = tracks.contains { $0.isSolo }
        var out: [DrumLabTriggerEvent] = []
        out.reserveCapacity(tracks.count)
        for track in tracks {
            if track.isMuted { continue }
            if anySolo && !track.isSolo { continue }
            guard !track.steps.isEmpty else { continue }
            let localIdx = ((globalStep % track.steps.count) + track.steps.count) % track.steps.count
            let level = track.level(at: localIdx)
            guard level != .off else { continue }
            let vel = max(0.08, min(1.0, level.velocity * track.volume * masterGain * velMult))
            out.append(DrumLabTriggerEvent(voice: track.voice, velocity: vel))
        }
        return out
    }
}

// MARK: - DrumLab Multi-Track Exporter (SMF-1 MIDI + 24-bit Stereo WAV Master & Per-Track Stems)

public enum DrumLabExporter {
    private static func activeExportTracks(from tracks: [DrumLabTrack]) -> [DrumLabTrack] {
        let anySolo = tracks.contains { $0.isSolo }
        return tracks.filter { track in
            guard !track.isMuted else { return false }
            if anySolo && !track.isSolo { return false }
            return track.steps.contains { $0 != DrumLabStepLevel.off.rawValue }
        }
    }

    private static func slugify(_ raw: String) -> String {
        let folded = raw.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        let allowed = CharacterSet.alphanumerics
        var out = ""
        var lastDash = false
        for scalar in folded.unicodeScalars {
            if allowed.contains(scalar) {
                out.unicodeScalars.append(scalar)
                lastDash = false
            } else if !lastDash && !out.isEmpty {
                out.append("-")
                lastDash = true
            }
        }
        while out.hasSuffix("-") { out.removeLast() }
        return out.isEmpty ? "pista" : String(out.prefix(28))
    }

    private static func appendVLQ(_ value: Int, to data: inout Data) {
        var v = max(0, value)
        var bytes: [UInt8] = [UInt8(v & 0x7F)]
        v >>= 7
        while v > 0 {
            bytes.append(UInt8((v & 0x7F) | 0x80))
            v >>= 7
        }
        for b in bytes.reversed() { data.append(b) }
    }

    private static func appendBE16(_ value: UInt16, to data: inout Data) {
        data.append(UInt8((value >> 8) & 0xFF))
        data.append(UInt8(value & 0xFF))
    }

    private static func appendBE32(_ value: UInt32, to data: inout Data) {
        data.append(UInt8((value >> 24) & 0xFF))
        data.append(UInt8((value >> 16) & 0xFF))
        data.append(UInt8((value >> 8) & 0xFF))
        data.append(UInt8(value & 0xFF))
    }

    private static func wrapMidiTrack(_ body: Data) -> Data {
        var chunk = Data("MTrk".utf8)
        appendBE32(UInt32(body.count), to: &chunk)
        chunk.append(body)
        return chunk
    }

    /// Exports all active DrumLab tracks (1..16) to a multi-track Standard MIDI File (SMF Format 1, GM Ch 10).
    public static func exportMIDI(
        tracks: [DrumLabTrack],
        bpm: Int,
        swingAmount: Double = 0.0,
        cycles: Int = 4,
        title: String = "Sayr DrumLab"
    ) -> Data {
        let ppq = 480
        let stepTicks = ppq / 2 // 8th-note step grid
        let safeBpm = max(40, min(220, bpm))
        let safeCycles = max(1, min(16, cycles))
        let safeSwing = max(0.0, min(0.5, swingAmount))
        let active = activeExportTracks(from: tracks)

        var midiTracks: [Data] = []

        // Track 0: Tempo + Session Name
        var tempoBody = Data()
        let titleBytes = Data(title.utf8.prefix(64))
        appendVLQ(0, to: &tempoBody)
        tempoBody.append(contentsOf: [0xFF, 0x03])
        appendVLQ(titleBytes.count, to: &tempoBody)
        tempoBody.append(titleBytes)
        let usPerQuarter = Int((60_000_000.0 / Double(safeBpm)).rounded())
        appendVLQ(0, to: &tempoBody)
        tempoBody.append(contentsOf: [
            0xFF, 0x51, 0x03,
            UInt8((usPerQuarter >> 16) & 0xFF),
            UInt8((usPerQuarter >> 8) & 0xFF),
            UInt8(usPerQuarter & 0xFF)
        ])
        appendVLQ(0, to: &tempoBody)
        tempoBody.append(contentsOf: [0xFF, 0x2F, 0x00])
        midiTracks.append(wrapMidiTrack(tempoBody))

        // Tracks 1..N: One dedicated MIDI track per DrumLab percussion track on GM Drum Channel 10 (0x99/0x89)
        let noteLen = max(60, stepTicks / 2)
        for track in active {
            var body = Data()
            let nameBytes = Data(track.name.utf8.prefix(48))
            appendVLQ(0, to: &body)
            body.append(contentsOf: [0xFF, 0x03])
            appendVLQ(nameBytes.count, to: &body)
            body.append(nameBytes)

            let count = max(1, track.steps.count)
            let totalSteps = count * safeCycles
            let midiNote = track.voice.gmMidiNote

            struct MidiEv { let tick: Int; let isOn: Bool; let velocity: UInt8 }
            var evs: [MidiEv] = []
            evs.reserveCapacity(totalSteps * 2)
            for s in 0..<totalSteps {
                let localIdx = s % count
                let lvl = track.level(at: localIdx)
                guard lvl != .off else { continue }
                let swingTicks = (localIdx % 2 == 1) ? Int(Double(stepTicks) * safeSwing * 0.35) : 0
                let startTick = s * stepTicks + swingTicks
                let velVal = max(16, min(127, Int((lvl.velocity * track.volume * 127.0).rounded())))
                evs.append(MidiEv(tick: startTick, isOn: true, velocity: UInt8(velVal)))
                evs.append(MidiEv(tick: startTick + noteLen, isOn: false, velocity: 0))
            }
            evs.sort { a, b in a.tick == b.tick ? (!a.isOn && b.isOn) : a.tick < b.tick }

            var lastTick = 0
            for ev in evs {
                let delta = max(0, ev.tick - lastTick)
                appendVLQ(delta, to: &body)
                body.append(ev.isOn ? 0x99 : 0x89)
                body.append(midiNote)
                body.append(ev.velocity)
                lastTick = ev.tick
            }
            appendVLQ(0, to: &body)
            body.append(contentsOf: [0xFF, 0x2F, 0x00])
            midiTracks.append(wrapMidiTrack(body))
        }

        var smf = Data("MThd".utf8)
        appendBE32(6, to: &smf)
        appendBE16(1, to: &smf) // SMF Format 1 (multi-track)
        appendBE16(UInt16(midiTracks.count), to: &smf)
        appendBE16(UInt16(ppq), to: &smf)
        for t in midiTracks { smf.append(t) }
        return smf
    }

    /// Renders a 24-bit Stereo WAV Master Mix + individual 24-bit Stereo WAV stems for each active DrumLab track via C++20 SayrDSPKernel.
    public static func renderWavMasterAndStems24Bit(
        tracks: [DrumLabTrack],
        bpm: Int,
        swingAmount: Double = 0.0,
        cycles: Int = 4,
        masterGain: Double = 1.0,
        sampleRate: Int = 48000
    ) -> [String: Data] {
        let active = activeExportTracks(from: tracks)
        guard !active.isEmpty else { return [:] }

        let sr = Double(max(22050, sampleRate))
        let safeBpm = max(40, min(220, bpm))
        let safeCycles = max(1, min(16, cycles))
        let safeSwing = max(0.0, min(0.5, swingAmount))
        let safeMaster = max(0.1, min(1.0, masterGain))
        let maxStepsPerCycle = active.map { max(1, $0.steps.count) }.max() ?? 8
        let stepSec = (60.0 / Double(safeBpm)) * 0.5
        let totalMusicSec = Double(maxStepsPerCycle * safeCycles) * stepSec
        let totalFrames = Int((totalMusicSec + 1.4) * sr)
        let blockSize = 512

        var masterL = [Float](repeating: 0.0, count: totalFrames)
        var masterR = [Float](repeating: 0.0, count: totalFrames)
        var outputs: [String: Data] = [:]

        for (idx, track) in active.enumerated() {
            guard let kernel = sayr_dsp_create(sr) else { continue }
            defer { sayr_dsp_destroy(kernel) }
            sayr_dsp_set_mixer(kernel, 0.0, 0.0, 1.0)
            sayr_dsp_set_drum_mix(kernel, 1.0, 1.0, 1.0, 1.0)
            sayr_dsp_set_drone(kernel, 0, 130.81, 0.0)

            let count = max(1, track.steps.count)
            let totalSteps = maxStepsPerCycle * safeCycles
            var evs: [(frame: Int, vel: Double)] = []
            evs.reserveCapacity(totalSteps)
            for s in 0..<totalSteps {
                let localIdx = s % count
                let lvl = track.level(at: localIdx)
                guard lvl != .off else { continue }
                let swingOff = (localIdx % 2 == 1) ? (safeSwing * stepSec * 0.32) : 0.0
                let tSec = Double(s) * stepSec + swingOff
                let frameIdx = min(totalFrames - 1, max(0, Int(tSec * sr)))
                let vel = max(0.08, min(1.0, lvl.velocity * track.volume * safeMaster))
                evs.append((frameIdx, vel))
            }

            var stemL = [Float](repeating: 0.0, count: totalFrames)
            var stemR = [Float](repeating: 0.0, count: totalFrames)
            var evCursor = 0
            var frame = 0
            let code = track.voice.dspCode
            while frame < totalFrames {
                let n = min(blockSize, totalFrames - frame)
                while evCursor < evs.count && evs[evCursor].frame < frame + n {
                    sayr_dsp_enqueue_drum(kernel, code, evs[evCursor].vel)
                    evCursor += 1
                }
                stemL.withUnsafeMutableBufferPointer { lBuf in
                    stemR.withUnsafeMutableBufferPointer { rBuf in
                        guard let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress else { return }
                        sayr_dsp_render(kernel, lPtr.advanced(by: frame), rPtr.advanced(by: frame), Int32(n))
                    }
                }
                frame += n
            }

            for i in 0..<totalFrames {
                masterL[i] += stemL[i]
                masterR[i] += stemR[i]
            }
            let prefix = String(format: "%02d", idx + 1)
            let fname = "\(prefix)-\(slugify(track.name))-24bit.wav"
            outputs[fname] = SayrAudioEngine.encodeStereoWav24Bit(left: stemL, right: stemR, sampleRate: Int(sr))
        }

        // Soft-clip master bus protection
        var peak: Float = 0.0
        for i in 0..<totalFrames {
            peak = max(peak, max(abs(masterL[i]), abs(masterR[i])))
        }
        if peak > 0.96 {
            let norm = 0.96 / peak
            for i in 0..<totalFrames {
                masterL[i] = tanh(masterL[i] * norm * 1.15) * 0.96
                masterR[i] = tanh(masterR[i] * norm * 1.15) * 0.96
            }
        }
        outputs["00-DrumLab-Master-24bit.wav"] = SayrAudioEngine.encodeStereoWav24Bit(left: masterL, right: masterR, sampleRate: Int(sr))
        return outputs
    }
}
