import AppKit
import AudioToolbox
import AVFoundation
import CoreAudioKit
import SwiftUI

// MARK: - Live AUv3 Host Rack (Instantiates & Renders any of the 8 AUv3 Plugins Inside the Hub)

private func sayrFourCC(_ s: String) -> OSType {
    var result: OSType = 0
    for b in s.utf8.prefix(4) {
        result = (result << 8) | OSType(b)
    }
    return result
}

@MainActor
final class HubAUv3HostController: ObservableObject {
    @Published var loadedPlugin: HubPluginSpec? = nil
    @Published var hostedViewController: NSViewController? = nil
    @Published var isLoading: Bool = false
    @Published var hostStatus: String = "Selecione um plugin para abrir a interface ao vivo."
    @Published var fxFeedDroneEnabled: Bool = false {
        didSet { updateFXFeedState() }
    }

    private let engine = AVAudioEngine()
    private var activeUnit: AVAudioUnit?
    private var fxSourceNode: AVAudioSourceNode?

    private let feedLock = NSLock()
    private var feedDroneOn = false
    private var feedPluckEnv = 0.0
    private var feedPluckHz = 261.62556
    private var feedPhase1 = 0.0
    private var feedPhase2 = 0.0
    private var feedPluckPhase = 0.0
    private var feedSampleRate = 48000.0

    func load(plugin: HubPluginSpec) {
        unload()
        isLoading = true
        loadedPlugin = plugin
        hostStatus = "Instanciando \(plugin.displayName) (\(plugin.fourCC))..."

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
                self.isLoading = false
                if let error {
                    self.hostStatus = "Falha ao instanciar \(plugin.displayName): \(error.localizedDescription). Clique em 'Registrar 8 AUv3s (pluginkit)' primeiro."
                    return
                }
                guard let avUnit else {
                    self.hostStatus = "Componente AUv3 não retornado pelo sistema."
                    return
                }
                self.activeUnit = avUnit
                self.configureAudioGraph(for: avUnit, plugin: plugin)

                avUnit.auAudioUnit.requestViewController { [weak self] vc in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if let vc {
                            self.hostedViewController = vc
                            self.hostStatus = "\(plugin.displayName) ativo ao vivo no Rack do Hub."
                        } else {
                            self.hostStatus = "\(plugin.displayName) carregado (sem ViewController retornado)."
                        }
                    }
                }
            }
        }
    }

    private func configureAudioGraph(for avUnit: AVAudioUnit, plugin: HubPluginSpec) {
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
        // aumi (MIDI FX) renders its UI live without needing an audio render bus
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

    private func updateFXFeedState() {
        feedLock.lock()
        feedDroneOn = fxFeedDroneEnabled
        feedLock.unlock()
    }

    func triggerTestSound(midiNote: UInt8 = 60, hz: Double = 261.62556) {
        guard let plugin = loadedPlugin, let avUnit = activeUnit else { return }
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

    func unload() {
        fxFeedDroneEnabled = false
        feedLock.lock()
        feedDroneOn = false
        feedPluckEnv = 0.0
        feedLock.unlock()
        if engine.isRunning { engine.stop() }
        if let u = activeUnit { engine.detach(u) }
        if let s = fxSourceNode { engine.detach(s) }
        activeUnit = nil
        fxSourceNode = nil
        hostedViewController = nil
        loadedPlugin = nil
    }
}

// MARK: - SwiftUI Wrapper for Embedded AUv3 NSViewController

final class HubAUv3ContainerViewController: NSViewController {
    private var embeddedVC: NSViewController?

    override func loadView() {
        let v = NSView(frame: NSRect(x: 0, y: 0, width: 720, height: 620))
        v.wantsLayer = true
        v.layer?.cornerRadius = 12
        v.layer?.masksToBounds = true
        self.view = v
    }

    func embed(_ child: NSViewController) {
        guard embeddedVC !== child else { return }
        if let old = embeddedVC {
            old.view.removeFromSuperview()
            old.removeFromParent()
        }
        addChild(child)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(child.view)
        NSLayoutConstraint.activate([
            child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            child.view.topAnchor.constraint(equalTo: view.topAnchor),
            child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        embeddedVC = child
    }
}

struct AUv3ViewControllerHost: NSViewControllerRepresentable {
    let viewController: NSViewController

    func makeNSViewController(context: Context) -> HubAUv3ContainerViewController {
        let container = HubAUv3ContainerViewController()
        container.embed(viewController)
        return container
    }

    func updateNSViewController(_ nsViewController: HubAUv3ContainerViewController, context: Context) {
        nsViewController.embed(viewController)
    }
}
