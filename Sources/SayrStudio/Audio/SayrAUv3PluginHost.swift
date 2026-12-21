import AppKit
import AudioToolbox
import AVFoundation
import CoreAudioKit
import Foundation
import SwiftUI

/// Metadata for an installed macOS AUv3 / Audio Unit effect (`aufx`) or instrument (`aumu`) discovered via `AVAudioUnitComponentManager`.
public struct ExternalAUv3PluginInfo: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let name: String
    public let manufacturer: String
    public let componentType: UInt32
    public let componentSubType: UInt32
    public let componentManufacturer: UInt32
    public let versionString: String

    public init(
        name: String,
        manufacturer: String,
        componentType: UInt32,
        componentSubType: UInt32,
        componentManufacturer: UInt32,
        versionString: String = ""
    ) {
        self.id = "\(componentType):\(componentSubType):\(componentManufacturer)"
        self.name = name
        self.manufacturer = manufacturer
        self.componentType = componentType
        self.componentSubType = componentSubType
        self.componentManufacturer = componentManufacturer
        self.versionString = versionString
    }

    public var audioComponentDescription: AudioComponentDescription {
        AudioComponentDescription(
            componentType: componentType,
            componentSubType: componentSubType,
            componentManufacturer: componentManufacturer,
            componentFlags: 0,
            componentFlagsMask: 0
        )
    }

    public var displayLabel: String {
        manufacturer.isEmpty ? name : "\(manufacturer): \(name)"
    }
}

/// Target bus for an external AUv3 insert slot (Phase 8A Per-Bus Routing).
public enum AUv3InsertBus: String, CaseIterable, Identifiable, Codable, Sendable {
    case master = "Master"
    case instrument = "Instrumento"
    case percussion = "Percussão"
    case input = "Mic / Input"

    public var id: String { rawValue }
}

/// Serializable state of an occupied external AUv3 insert slot (compatible with project/session persistence).
public struct ExternalAUv3SlotState: Identifiable, Hashable, Codable, Sendable {
    public var id: Int { slotIndex }
    public let slotIndex: Int
    public let plugin: ExternalAUv3PluginInfo
    public var bypassed: Bool
    public var bus: AUv3InsertBus
    public var fullStatePlistData: Data?

    public init(
        slotIndex: Int,
        plugin: ExternalAUv3PluginInfo,
        bypassed: Bool = false,
        bus: AUv3InsertBus = .master,
        fullStatePlistData: Data? = nil
    ) {
        self.slotIndex = slotIndex
        self.plugin = plugin
        self.bypassed = bypassed
        self.bus = bus
        self.fullStatePlistData = fullStatePlistData
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        slotIndex = try c.decode(Int.self, forKey: .slotIndex)
        plugin = try c.decode(ExternalAUv3PluginInfo.self, forKey: .plugin)
        bypassed = try c.decodeIfPresent(Bool.self, forKey: .bypassed) ?? false
        bus = try c.decodeIfPresent(AUv3InsertBus.self, forKey: .bus) ?? .master
        fullStatePlistData = try c.decodeIfPresent(Data.self, forKey: .fullStatePlistData)
    }
}

/// Phase 7A + 8A: Native macOS AUv3 External Effects & Instrument Host
/// (3 serial insert slots with per-bus routing + External AUv3 Instrument `aumu` driven by MPE 14-bit microtonal pitch bend).
@MainActor
public final class SayrAUv3PluginHost: ObservableObject {
    public static let maxSlots: Int = 3

    @Published public private(set) var availableEffects: [ExternalAUv3PluginInfo] = []
    @Published public private(set) var availableInstruments: [ExternalAUv3PluginInfo] = []
    @Published public private(set) var slots: [ExternalAUv3SlotState?] = Array(repeating: nil, count: maxSlots)
    @Published public private(set) var externalInstrumentInfo: ExternalAUv3PluginInfo?
    @Published public private(set) var externalInstrumentBypassed: Bool = false
    @Published public private(set) var isScanning: Bool = false
    @Published public private(set) var lastStatus: String = ""

    private var loadedUnits: [AVAudioUnit?] = Array(repeating: nil, count: maxSlots)
    private var loadedInstrumentUnit: AVAudioUnitMIDIInstrument?
    private var pluginPanels: [Int: NSPanel] = [:]
    private var instrumentPanel: NSPanel?
    private var activeInstrumentChannels: [UInt8: UInt8] = [:]
    private var nextMpeChannel: UInt8 = 1

    public init() {}

    /// Discovers all installed macOS Audio Unit / AUv3 effects (`aufx`) and instruments (`aumu`) on the system.
    public func refreshAvailableEffects() {
        isScanning = true
        availableEffects = discoverComponents(type: kAudioUnitType_Effect)
        availableInstruments = discoverComponents(type: kAudioUnitType_MusicDevice)
        isScanning = false
        lastStatus = "\(availableEffects.count) efeitos AUv3 e \(availableInstruments.count) instrumentos aumu encontrados"
    }

    private func discoverComponents(type: OSType) -> [ExternalAUv3PluginInfo] {
        let desc = AudioComponentDescription(
            componentType: type,
            componentSubType: 0,
            componentManufacturer: 0,
            componentFlags: 0,
            componentFlagsMask: 0
        )
        let components = AVAudioUnitComponentManager.shared().components(matching: desc)
        var found: [ExternalAUv3PluginInfo] = []
        found.reserveCapacity(components.count)
        for comp in components {
            let d = comp.audioComponentDescription
            found.append(ExternalAUv3PluginInfo(
                name: comp.name,
                manufacturer: comp.manufacturerName,
                componentType: d.componentType,
                componentSubType: d.componentSubType,
                componentManufacturer: d.componentManufacturer,
                versionString: comp.versionString
            ))
        }
        found.sort { lhs, rhs in
            if lhs.manufacturer != rhs.manufacturer {
                return lhs.manufacturer.localizedCaseInsensitiveCompare(rhs.manufacturer) == .orderedAscending
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
        return found
    }

    /// Returns the ordered list of currently instantiated `AVAudioUnit` effect nodes for engine graph insertion.
    public func activeAudioUnits() -> [AVAudioUnit] {
        loadedUnits.compactMap { $0 }
    }

    /// Phase 9A: Returns instantiated `AVAudioUnit` effect nodes paired with their target `AUv3InsertBus`.
    public func activeAudioUnitsByBus() -> [(unit: AVAudioUnit, bus: AUv3InsertBus)] {
        var result: [(AVAudioUnit, AUv3InsertBus)] = []
        for idx in 0..<Self.maxSlots {
            if let unit = loadedUnits[idx], let st = slots[idx] {
                result.append((unit, st.bus))
            }
        }
        return result
    }

    /// Instantiates an external AUv3 effect into the requested insert slot (0..2) and invokes `onChainChanged`.
    public func loadPlugin(
        _ info: ExternalAUv3PluginInfo,
        intoSlot slot: Int,
        bus: AUv3InsertBus = .master,
        fullStatePlistData: Data? = nil,
        onChainChanged: @escaping ([AVAudioUnit]) -> Void
    ) {
        guard slot >= 0 && slot < Self.maxSlots else { return }
        closePluginWindow(slot: slot)
        lastStatus = "Carregando \(info.name) no Slot \(slot + 1)..."

        let desc = info.audioComponentDescription
        AVAudioUnit.instantiate(with: desc, options: .loadOutOfProcess) { [weak self] unit, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let unit {
                    self.finalizeLoadedUnit(unit, info: info, slot: slot, bus: bus, fullStatePlistData: fullStatePlistData, onChainChanged: onChainChanged)
                } else {
                    AVAudioUnit.instantiate(with: desc, options: .loadInProcess) { [weak self] fallbackUnit, fallbackErr in
                        Task { @MainActor [weak self] in
                            guard let self else { return }
                            if let fallbackUnit {
                                self.finalizeLoadedUnit(fallbackUnit, info: info, slot: slot, bus: bus, fullStatePlistData: fullStatePlistData, onChainChanged: onChainChanged)
                            } else {
                                let msg = fallbackErr?.localizedDescription ?? error?.localizedDescription ?? "Erro desconhecido"
                                self.lastStatus = "Falha ao carregar \(info.name): \(msg)"
                            }
                        }
                    }
                }
            }
        }
    }

    private func finalizeLoadedUnit(
        _ unit: AVAudioUnit,
        info: ExternalAUv3PluginInfo,
        slot: Int,
        bus: AUv3InsertBus,
        fullStatePlistData: Data?,
        onChainChanged: @escaping ([AVAudioUnit]) -> Void
    ) {
        if let data = fullStatePlistData,
           let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
            unit.auAudioUnit.fullState = plist
        }
        unit.auAudioUnit.shouldBypassEffect = false
        loadedUnits[slot] = unit
        slots[slot] = ExternalAUv3SlotState(
            slotIndex: slot,
            plugin: info,
            bypassed: false,
            bus: bus,
            fullStatePlistData: fullStatePlistData
        )
        onChainChanged(activeAudioUnits())
        lastStatus = "Slot \(slot + 1) [\(bus.rawValue)]: \(info.displayLabel) ativo"
    }

    /// Updates target bus metadata for a slot and optionally notifies the engine to rewire per-bus inserts.
    public func setSlotBus(
        slot: Int,
        bus: AUv3InsertBus,
        onChainChanged: (([(unit: AVAudioUnit, bus: AUv3InsertBus)]) -> Void)? = nil
    ) {
        guard slot >= 0 && slot < Self.maxSlots, var st = slots[slot] else { return }
        st.bus = bus
        slots[slot] = st
        onChainChanged?(activeAudioUnitsByBus())
        lastStatus = "Slot \(slot + 1) roteado para \(bus.rawValue)"
    }

    /// Toggles real-time bypass on the given insert slot without rebuilding the audio graph.
    public func toggleBypass(slot: Int) {
        guard slot >= 0 && slot < Self.maxSlots,
              let unit = loadedUnits[slot],
              var st = slots[slot] else { return }
        st.bypassed.toggle()
        unit.auAudioUnit.shouldBypassEffect = st.bypassed
        slots[slot] = st
        lastStatus = "Slot \(slot + 1) (\(st.plugin.name)): \(st.bypassed ? "Bypass" : "Ativo")"
    }

    /// Removes the plugin from the given slot, closes its floating window, and reconnects the audio graph.
    public func removePlugin(slot: Int, onChainChanged: @escaping ([AVAudioUnit]) -> Void) {
        guard slot >= 0 && slot < Self.maxSlots else { return }
        closePluginWindow(slot: slot)
        let prevName = slots[slot]?.plugin.name
        loadedUnits[slot] = nil
        slots[slot] = nil
        onChainChanged(activeAudioUnits())
        if let prevName {
            lastStatus = "Slot \(slot + 1) limpo (\(prevName) removido)"
        }
    }

    /// Opens the plugin's native AUv3 Cocoa UI inside a floating `NSPanel`.
    public func openPluginUI(slot: Int) {
        guard slot >= 0 && slot < Self.maxSlots,
              let unit = loadedUnits[slot],
              let st = slots[slot] else { return }

        if let existing = pluginPanels[slot] {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        presentPanel(for: unit, title: "AUv3 · Slot \(slot + 1) · \(st.plugin.name)") { [weak self] panel in
            self?.pluginPanels[slot] = panel
            self?.lastStatus = "Interface aberta: \(st.plugin.name)"
        }
    }

    public func closePluginWindow(slot: Int) {
        if let panel = pluginPanels.removeValue(forKey: slot) {
            panel.close()
        }
    }

    // MARK: - Phase 8A: External AUv3 Instrument (`aumu`) Hosting + MPE 14-bit Microtonal Retuner

    public func loadExternalInstrument(
        _ info: ExternalAUv3PluginInfo,
        onInstrumentChanged: @escaping (AVAudioUnitMIDIInstrument?) -> Void
    ) {
        closeInstrumentWindow()
        lastStatus = "Carregando instrumento externo \(info.name)..."
        let desc = info.audioComponentDescription
        AVAudioUnit.instantiate(with: desc, options: .loadOutOfProcess) { [weak self] unit, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let midiInst = unit as? AVAudioUnitMIDIInstrument {
                    self.loadedInstrumentUnit = midiInst
                    self.externalInstrumentInfo = info
                    self.externalInstrumentBypassed = false
                    self.activeInstrumentChannels.removeAll()
                    onInstrumentChanged(midiInst)
                    self.lastStatus = "Instrumento AUv3 ativo: \(info.displayLabel) (MPE 24-TET)"
                } else {
                    AVAudioUnit.instantiate(with: desc, options: .loadInProcess) { [weak self] fbUnit, fbErr in
                        Task { @MainActor [weak self] in
                            guard let self else { return }
                            if let fbInst = fbUnit as? AVAudioUnitMIDIInstrument {
                                self.loadedInstrumentUnit = fbInst
                                self.externalInstrumentInfo = info
                                self.externalInstrumentBypassed = false
                                self.activeInstrumentChannels.removeAll()
                                onInstrumentChanged(fbInst)
                                self.lastStatus = "Instrumento AU ativo: \(info.displayLabel) (MPE 24-TET)"
                            } else {
                                let msg = fbErr?.localizedDescription ?? error?.localizedDescription ?? "Incompatível com MIDI"
                                self.lastStatus = "Falha ao carregar instrumento \(info.name): \(msg)"
                            }
                        }
                    }
                }
            }
        }
    }

    public func unloadExternalInstrument(onInstrumentChanged: @escaping (AVAudioUnitMIDIInstrument?) -> Void) {
        closeInstrumentWindow()
        loadedInstrumentUnit = nil
        externalInstrumentInfo = nil
        activeInstrumentChannels.removeAll()
        onInstrumentChanged(nil)
        lastStatus = "Instrumento AUv3 externo removido"
    }

    public func toggleExternalInstrumentBypass() {
        externalInstrumentBypassed.toggle()
        lastStatus = externalInstrumentBypassed ? "Instrumento AUv3 externo em Bypass" : "Instrumento AUv3 externo ativo"
    }

    public func openExternalInstrumentUI() {
        guard let unit = loadedInstrumentUnit, let info = externalInstrumentInfo else { return }
        if let existing = instrumentPanel {
            existing.makeKeyAndOrderFront(nil)
            return
        }
        presentPanel(for: unit, title: "AUv3 Instrumento · \(info.name)") { [weak self] panel in
            self?.instrumentPanel = panel
            self?.lastStatus = "Interface aberta: \(info.name)"
        }
    }

    public func closeInstrumentWindow() {
        instrumentPanel?.close()
        instrumentPanel = nil
    }

    /// Routes a 24-TET microtonal note into the hosted external AUv3 instrument via MPE 14-bit Pitch Bend + Note-On.
    public func sendMicrotonalNote(
        quarterTone: Double,
        velocity: Double,
        centsOffset: Double = 0.0,
        bendRangeSemitones: Double = 2.0
    ) {
        guard !externalInstrumentBypassed, let inst = loadedInstrumentUnit else { return }
        // Convert 24-TET quarterTone (where C4 = 120 -> MIDI 60) to nearest 12-TET MIDI note + residual cents
        let midiFloat = 60.0 + (quarterTone - 120.0) * 0.5
        let nearestMidi = max(12, min(115, Int(midiFloat.rounded())))
        let residualCents = (midiFloat - Double(nearestMidi)) * 100.0 + centsOffset

        let ch = nextMpeChannel
        nextMpeChannel = (nextMpeChannel >= 14) ? 1 : (nextMpeChannel + 1)
        let noteByte = UInt8(nearestMidi)
        activeInstrumentChannels[noteByte] = ch

        let maxCents = max(100.0, bendRangeSemitones * 100.0)
        let norm = max(-1.0, min(1.0, residualCents / maxCents))
        let bend14 = UInt16(max(0, min(16383, Int((8192.0 + norm * 8191.0).rounded()))))
        inst.sendPitchBend(bend14, onChannel: ch)

        let velByte = UInt8(max(1, min(127, Int((velocity * 127.0).rounded()))))
        inst.startNote(noteByte, withVelocity: velByte, onChannel: ch)

        // Schedule automatic note-off after 0.65s for plucked studio previews
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak self] in
            self?.loadedInstrumentUnit?.stopNote(noteByte, onChannel: ch)
        }
    }

    private func presentPanel(for unit: AVAudioUnit, title: String, onCreated: @escaping (NSPanel) -> Void) {
        unit.auAudioUnit.requestViewController { vc in
            Task { @MainActor in
                let resolvedVC: NSViewController
                if let vc {
                    resolvedVC = vc
                } else {
                    let genericView = AUGenericView(audioUnit: unit.audioUnit)
                    genericView.showsExpertParameters = true
                    let wrapper = NSViewController()
                    wrapper.view = genericView
                    resolvedVC = wrapper
                }
                let size = resolvedVC.preferredContentSize
                let w = max(420, size.width > 40 ? size.width : 580)
                let h = max(260, size.height > 40 ? size.height : 380)
                let panel = NSPanel(
                    contentRect: NSRect(x: 0, y: 0, width: w, height: h),
                    styleMask: [.titled, .closable, .resizable, .utilityWindow],
                    backing: .buffered,
                    defer: false
                )
                panel.title = title
                panel.contentViewController = resolvedVC
                panel.isFloatingPanel = true
                panel.center()
                panel.makeKeyAndOrderFront(nil)
                onCreated(panel)
            }
        }
    }

    /// Captures full serialized state (`fullState`) for all occupied insert slots.
    public func exportSlotStates() -> [ExternalAUv3SlotState] {
        var result: [ExternalAUv3SlotState] = []
        for idx in 0..<Self.maxSlots {
            guard var st = slots[idx] else { continue }
            if let unit = loadedUnits[idx],
               let fullState = unit.auAudioUnit.fullState,
               let data = try? PropertyListSerialization.data(fromPropertyList: fullState, format: .binary, options: 0) {
                st.fullStatePlistData = data
            }
            result.append(st)
        }
        return result
    }

    /// Restores serialized AUv3 insert slots (from `.sayrproj`, `.sayrpack`, or saved FX chains).
    public func restoreSlotStates(
        _ savedSlots: [ExternalAUv3SlotState],
        onChainChanged: @escaping ([AVAudioUnit]) -> Void
    ) {
        for idx in 0..<Self.maxSlots {
            closePluginWindow(slot: idx)
            loadedUnits[idx] = nil
            slots[idx] = nil
        }
        if savedSlots.isEmpty {
            onChainChanged([])
            return
        }
        for saved in savedSlots where saved.slotIndex >= 0 && saved.slotIndex < Self.maxSlots {
            loadPlugin(saved.plugin, intoSlot: saved.slotIndex, bus: saved.bus, fullStatePlistData: saved.fullStatePlistData) { [weak self] units in
                if saved.bypassed, let self {
                    self.toggleBypass(slot: saved.slotIndex)
                }
                onChainChanged(units)
            }
        }
    }
}
