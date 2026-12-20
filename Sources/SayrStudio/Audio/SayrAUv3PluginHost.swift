import AppKit
import AudioToolbox
import AVFoundation
import CoreAudioKit
import Foundation
import SwiftUI

/// Metadata for an installed macOS AUv3 / Audio Unit effect (`aufx`) discovered via `AVAudioUnitComponentManager`.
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

/// Serializable state of an occupied external AUv3 insert slot (compatible with project/session persistence).
public struct ExternalAUv3SlotState: Identifiable, Hashable, Codable, Sendable {
    public var id: Int { slotIndex }
    public let slotIndex: Int
    public let plugin: ExternalAUv3PluginInfo
    public var bypassed: Bool
    public var fullStatePlistData: Data?

    public init(
        slotIndex: Int,
        plugin: ExternalAUv3PluginInfo,
        bypassed: Bool = false,
        fullStatePlistData: Data? = nil
    ) {
        self.slotIndex = slotIndex
        self.plugin = plugin
        self.bypassed = bypassed
        self.fullStatePlistData = fullStatePlistData
    }
}

/// Phase 7A: Native macOS AUv3 External Effects Host (3 serial insert slots between SayrDSPKernel and mainMixerNode).
@MainActor
public final class SayrAUv3PluginHost: ObservableObject {
    public static let maxSlots: Int = 3

    @Published public private(set) var availableEffects: [ExternalAUv3PluginInfo] = []
    @Published public private(set) var slots: [ExternalAUv3SlotState?] = Array(repeating: nil, count: maxSlots)
    @Published public private(set) var isScanning: Bool = false
    @Published public private(set) var lastStatus: String = ""

    private var loadedUnits: [AVAudioUnit?] = Array(repeating: nil, count: maxSlots)
    private var pluginPanels: [Int: NSPanel] = [:]

    public init() {}

    /// Discovers all installed macOS Audio Unit / AUv3 effects (`aufx`) on the system.
    public func refreshAvailableEffects() {
        isScanning = true
        let desc = AudioComponentDescription(
            componentType: kAudioUnitType_Effect,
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
        availableEffects = found
        isScanning = false
        lastStatus = "\(found.count) efeitos AUv3/AU disponíveis no macOS"
    }

    /// Returns the ordered list of currently instantiated `AVAudioUnit` nodes for engine graph insertion.
    public func activeAudioUnits() -> [AVAudioUnit] {
        loadedUnits.compactMap { $0 }
    }

    /// Instantiates an external AUv3 effect into the requested insert slot (0..2) and invokes `onChainChanged`.
    public func loadPlugin(
        _ info: ExternalAUv3PluginInfo,
        intoSlot slot: Int,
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
                    self.finalizeLoadedUnit(unit, info: info, slot: slot, fullStatePlistData: fullStatePlistData, onChainChanged: onChainChanged)
                } else {
                    // Fallback to in-process load for legacy Audio Units that do not support out-of-process hosting
                    AVAudioUnit.instantiate(with: desc, options: .loadInProcess) { [weak self] fallbackUnit, fallbackErr in
                        Task { @MainActor [weak self] in
                            guard let self else { return }
                            if let fallbackUnit {
                                self.finalizeLoadedUnit(fallbackUnit, info: info, slot: slot, fullStatePlistData: fullStatePlistData, onChainChanged: onChainChanged)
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
            fullStatePlistData: fullStatePlistData
        )
        onChainChanged(activeAudioUnits())
        lastStatus = "Slot \(slot + 1): \(info.displayLabel) ativo"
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

        unit.auAudioUnit.requestViewController { [weak self] vc in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let resolvedVC: NSViewController
                if let vc {
                    resolvedVC = vc
                } else {
                    // Fallback generic Apple AU parameter view when plugin provides no custom UI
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
                panel.title = "AUv3 · Slot \(slot + 1) · \(st.plugin.name)"
                panel.contentViewController = resolvedVC
                panel.isFloatingPanel = true
                panel.center()
                panel.makeKeyAndOrderFront(nil)
                self.pluginPanels[slot] = panel
                self.lastStatus = "Interface aberta: \(st.plugin.name)"
            }
        }
    }

    public func closePluginWindow(slot: Int) {
        if let panel = pluginPanels.removeValue(forKey: slot) {
            panel.close()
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
}
