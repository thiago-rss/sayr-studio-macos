import AppKit
import AudioToolbox
import AVFoundation
import CoreAudioKit
import SwiftUI

// MARK: - Window-Only Multi-AUv3 Host Rack (Dedicated Native AppKit NSPanel per Plugin)

private func sayrFourCC(_ s: String) -> OSType {
    var result: OSType = 0
    for b in s.utf8.prefix(4) {
        result = (result << 8) | OSType(b)
    }
    return result
}

private final class HubAUv3PanelContainerVC: NSViewController {
    private let auVC: NSViewController
    private let plugin: HubPluginSpec
    private let onNote: (UInt8, Double) -> Void
    private let onToggleDrone: (Bool) -> Void
    private var droneOn = false
    private weak var droneBtn: NSButton?

    init(
        auVC: NSViewController,
        plugin: HubPluginSpec,
        onNote: @escaping (UInt8, Double) -> Void,
        onToggleDrone: @escaping (Bool) -> Void
    ) {
        self.auVC = auVC
        self.plugin = plugin
        self.onNote = onNote
        self.onToggleDrone = onToggleDrone
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not implemented") }

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 760, height: 670))
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor(red: 0.067, green: 0.055, blue: 0.043, alpha: 1.0).cgColor

        let bar = NSView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.wantsLayer = true
        bar.layer?.backgroundColor = NSColor(red: 0.098, green: 0.082, blue: 0.067, alpha: 1.0).cgColor

        let hairline = NSView()
        hairline.translatesAutoresizingMaskIntoConstraints = false
        hairline.wantsLayer = true
        hairline.layer?.backgroundColor = NSColor(red: 0.875, green: 0.722, blue: 0.424, alpha: 0.34).cgColor
        bar.addSubview(hairline)

        let titleLabel = NSTextField(labelWithString: "\(plugin.displayName)  ·  \(plugin.role)  (\(plugin.fourCC))")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = NSFont(name: "Baskerville-Italic", size: 13.5) ?? NSFont.systemFont(ofSize: 12)
        titleLabel.textColor = NSColor(red: 0.949, green: 0.918, blue: 0.875, alpha: 0.92)
        bar.addSubview(titleLabel)

        let stack = NSStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .horizontal
        stack.spacing = 8
        bar.addSubview(stack)

        if plugin.auType == "aumu" {
            let b1 = makeBarButton("C4", action: #selector(triggerC4))
            let b2 = makeBarButton("E4", action: #selector(triggerE4))
            let b3 = makeBarButton("G4", action: #selector(triggerG4))
            stack.addArrangedSubview(b1)
            stack.addArrangedSubview(b2)
            stack.addArrangedSubview(b3)
        } else if plugin.auType == "aufx" {
            let d = makeBarButton("Drone: Off", action: #selector(toggleDrone))
            droneBtn = d
            let p = makeBarButton("Pulso Acústico", action: #selector(triggerC4))
            stack.addArrangedSubview(d)
            stack.addArrangedSubview(p)
        } else {
            let tag = NSTextField(labelWithString: "MIDI FX ao vivo")
            tag.font = NSFont(name: "Baskerville-Italic", size: 12) ?? NSFont.systemFont(ofSize: 11)
            tag.textColor = NSColor(red: 0.875, green: 0.722, blue: 0.424, alpha: 0.85)
            stack.addArrangedSubview(tag)
        }

        addChild(auVC)
        let auView = auVC.view
        auView.translatesAutoresizingMaskIntoConstraints = false

        root.addSubview(bar)
        root.addSubview(auView)

        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: root.topAnchor),
            bar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            bar.heightAnchor.constraint(equalToConstant: 38),

            hairline.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            hairline.trailingAnchor.constraint(equalTo: bar.trailingAnchor),
            hairline.bottomAnchor.constraint(equalTo: bar.bottomAnchor),
            hairline.heightAnchor.constraint(equalToConstant: 1),

            titleLabel.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 14),
            titleLabel.centerYAnchor.constraint(equalTo: bar.centerYAnchor),

            stack.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -14),
            stack.centerYAnchor.constraint(equalTo: bar.centerYAnchor),

            auView.topAnchor.constraint(equalTo: bar.bottomAnchor),
            auView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            auView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            auView.bottomAnchor.constraint(equalTo: root.bottomAnchor)
        ])

        self.view = root
    }

    private func makeBarButton(_ title: String, action: Selector) -> NSButton {
        let btn = NSButton(title: title, target: self, action: action)
        btn.bezelStyle = .rounded
        btn.controlSize = .small
        btn.font = NSFont(name: "Baskerville", size: 11.5) ?? NSFont.systemFont(ofSize: 11)
        return btn
    }

    @objc private func triggerC4() { onNote(60, 261.62556) }
    @objc private func triggerE4() { onNote(64, 329.62756) }
    @objc private func triggerG4() { onNote(67, 391.9954) }
    @objc private func toggleDrone() {
        droneOn.toggle()
        droneBtn?.title = droneOn ? "Drone: On" : "Drone: Off"
        onToggleDrone(droneOn)
    }
}

private final class HubAUv3WindowSession: NSObject, NSWindowDelegate {
    let plugin: HubPluginSpec
    let engine = AVAudioEngine()
    let avUnit: AVAudioUnit
    var fxSourceNode: AVAudioSourceNode?
    let panel: NSPanel
    private let onClosed: (String) -> Void

    private let feedLock = NSLock()
    private var feedDroneOn = false
    private var feedPluckEnv = 0.0
    private var feedPluckHz = 261.62556
    private var feedPhase1 = 0.0
    private var feedPhase2 = 0.0
    private var feedPluckPhase = 0.0
    private var feedSampleRate = 48000.0

    init(plugin: HubPluginSpec, avUnit: AVAudioUnit, auVC: NSViewController, cascadeIndex: Int, onClosed: @escaping (String) -> Void) {
        self.plugin = plugin
        self.avUnit = avUnit
        self.onClosed = onClosed

        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 670),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        p.title = "Sayr Production Hub · \(plugin.displayName)"
        p.appearance = NSAppearance(named: .darkAqua)
        p.isReleasedWhenClosed = false
        p.minSize = NSSize(width: 660, height: 560)
        self.panel = p

        super.init()

        let container = HubAUv3PanelContainerVC(
            auVC: auVC,
            plugin: plugin,
            onNote: { [weak self] midi, hz in self?.triggerTestSound(midiNote: midi, hz: hz) },
            onToggleDrone: { [weak self] on in self?.setDrone(on) }
        )
        p.contentViewController = container
        p.delegate = self

        p.center()
        let offset = CGFloat(cascadeIndex % 5) * 28.0
        p.setFrameOrigin(NSPoint(x: p.frame.origin.x + offset, y: p.frame.origin.y - offset))

        configureAudioGraph()
        p.makeKeyAndOrderFront(nil)
    }

    private func configureAudioGraph() {
        let outFormat = engine.outputNode.outputFormat(forBus: 0)
        feedSampleRate = outFormat.sampleRate > 8000 ? outFormat.sampleRate : 48000.0
        guard let stereoFormat = AVAudioFormat(standardFormatWithSampleRate: feedSampleRate, channels: 2) else { return }

        if plugin.auType == "aumu" {
            engine.attach(avUnit)
            engine.connect(avUnit, to: engine.mainMixerNode, format: stereoFormat)
            try? engine.start()
        } else if plugin.auType == "aufx" {
            let src = makeFXTestSourceNode(format: stereoFormat)
            fxSourceNode = src
            engine.attach(src)
            engine.attach(avUnit)
            engine.connect(src, to: avUnit, format: stereoFormat)
            engine.connect(avUnit, to: engine.mainMixerNode, format: stereoFormat)
            try? engine.start()
        }
    }

    private func makeFXTestSourceNode(format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let frames = Int(frameCount)
            guard abl.count >= 2,
                  let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
                  let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }
            self.feedLock.lock()
            let drone = self.feedDroneOn
            var env = self.feedPluckEnv
            let pHz = self.feedPluckHz
            var ph1 = self.feedPhase1
            var ph2 = self.feedPhase2
            var pPh = self.feedPluckPhase
            let sr = self.feedSampleRate
            self.feedLock.unlock()

            let twoPi = 2.0 * Double.pi
            let inc1 = twoPi * 130.81278 / sr
            let inc2 = twoPi * 196.21917 / sr
            let pInc = twoPi * pHz / sr
            let decay = exp(-3.2 / sr)

            for i in 0..<frames {
                var s = 0.0
                if drone {
                    s += (0.55 * sin(ph1) + 0.30 * sin(ph2)) * 0.24
                    ph1 += inc1; if ph1 >= twoPi { ph1 -= twoPi }
                    ph2 += inc2; if ph2 >= twoPi { ph2 -= twoPi }
                }
                if env > 0.0002 {
                    let pluck = (0.68 * sin(pPh) + 0.24 * sin(pPh * 2.0) + 0.08 * sin(pPh * 3.0)) * env
                    s += pluck * 0.42
                    pPh += pInc; if pPh >= twoPi { pPh -= twoPi }
                    env *= decay
                }
                let clamped = Float(max(-0.85, min(0.85, s)))
                outL[i] = clamped
                outR[i] = clamped
            }

            self.feedLock.lock()
            self.feedPluckEnv = env
            self.feedPhase1 = ph1
            self.feedPhase2 = ph2
            self.feedPluckPhase = pPh
            self.feedLock.unlock()
            return noErr
        }
    }

    func setDrone(_ on: Bool) {
        feedLock.lock()
        feedDroneOn = on
        feedLock.unlock()
    }

    func triggerTestSound(midiNote: UInt8, hz: Double) {
        if plugin.auType == "aumu" {
            if let scheduleMIDI = avUnit.auAudioUnit.scheduleMIDIEventBlock {
                var noteOn: [UInt8] = [0x90, midiNote, 102]
                scheduleMIDI(AUEventSampleTimeImmediate, 0, 3, &noteOn)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                    var noteOff: [UInt8] = [0x80, midiNote, 0]
                    scheduleMIDI(AUEventSampleTimeImmediate, 0, 3, &noteOff)
                }
            }
        } else if plugin.auType == "aufx" {
            feedLock.lock()
            feedPluckHz = hz
            feedPluckEnv = 1.0
            feedLock.unlock()
        }
    }

    func tearDownAudio() {
        feedLock.lock(); feedDroneOn = false; feedPluckEnv = 0.0; feedLock.unlock()
        if engine.isRunning { engine.stop() }
        engine.detach(avUnit)
        if let s = fxSourceNode { engine.detach(s) }
        fxSourceNode = nil
    }

    func windowWillClose(_ notification: Notification) {
        tearDownAudio()
        panel.contentViewController = nil
        onClosed(plugin.id)
    }
}

@MainActor
final class HubAUv3HostController: ObservableObject {
    @Published var openPluginIds: Set<String> = []
    @Published var loadingPluginId: String? = nil
    @Published var hostStatus: String = "Cada plugin AUv3 abre em sua própria janela nativa dedicada."

    private var sessions: [String: HubAUv3WindowSession] = [:]

    func openWindow(for plugin: HubPluginSpec) {
        if let existing = sessions[plugin.id] {
            existing.panel.makeKeyAndOrderFront(nil)
            hostStatus = "\(plugin.displayName) trazido para frente."
            return
        }
        loadingPluginId = plugin.id
        hostStatus = "Abrindo \(plugin.displayName) (\(plugin.fourCC)) em janela dedicada..."

        let desc = AudioComponentDescription(
            componentType: sayrFourCC(plugin.auType),
            componentSubType: sayrFourCC(plugin.auSubtype),
            componentManufacturer: sayrFourCC("Sayr"),
            componentFlags: 0,
            componentFlagsMask: 0
        )

        AVAudioUnit.instantiate(with: desc, options: []) { [weak self] avUnit, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.loadingPluginId = nil
                if let error {
                    self.hostStatus = "Falha ao instanciar \(plugin.displayName): \(error.localizedDescription). Clique em 'Registrar 4 AUv3s' primeiro."
                    return
                }
                guard let avUnit else {
                    self.hostStatus = "Componente AUv3 não retornado pelo sistema."
                    return
                }
                avUnit.auAudioUnit.requestViewController { [weak self] vc in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        guard let vc else {
                            self.hostStatus = "\(plugin.displayName) carregado sem ViewController."
                            return
                        }
                        let session = HubAUv3WindowSession(
                            plugin: plugin,
                            avUnit: avUnit,
                            auVC: vc,
                            cascadeIndex: self.sessions.count
                        ) { [weak self] closedId in
                            Task { @MainActor [weak self] in
                                self?.sessions.removeValue(forKey: closedId)
                                self?.openPluginIds.remove(closedId)
                                self?.hostStatus = "\(plugin.displayName) fechado."
                            }
                        }
                        self.sessions[plugin.id] = session
                        self.openPluginIds.insert(plugin.id)
                        self.hostStatus = "\(plugin.displayName) aberto em janela dedicada."
                    }
                }
            }
        }
    }

    func closeWindow(for pluginId: String) {
        sessions[pluginId]?.panel.close()
    }

    func closeAllWindows() {
        for s in Array(sessions.values) {
            s.panel.close()
        }
    }

    func isOpen(_ pluginId: String) -> Bool {
        openPluginIds.contains(pluginId)
    }
}
