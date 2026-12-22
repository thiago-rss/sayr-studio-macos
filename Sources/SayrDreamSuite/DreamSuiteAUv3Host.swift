import AppKit
import AudioToolbox
import AVFoundation
import CoreAudioKit
import Foundation
import SwiftUI

// MARK: - Dream Suite AUv3 Host & SharedVault Integrator

private func dreamFourCC(_ s: String) -> OSType {
    var result: OSType = 0
    for b in s.utf8.prefix(4) {
        result = (result << 8) | OSType(b)
    }
    return result
}

enum DreamEngineId: String, CaseIterable, Identifiable {
    case tape = "tape"
    case kinetix = "kinetix"
    case body = "body"
    case optic = "optic"

    var id: String { rawValue }
    var number: String {
        switch self {
        case .tape: return "1"
        case .kinetix: return "2"
        case .body: return "3"
        case .optic: return "4"
        }
    }
    var title: String {
        switch self {
        case .tape: return "Sayr Tape"
        case .kinetix: return "Sayr Kinetix"
        case .body: return "Sayr Body"
        case .optic: return "Sayr Optic"
        }
    }
    var subtitle: String {
        switch self {
        case .tape: return "Órbitas Magnéticas"
        case .kinetix: return "Planetário 24-TET"
        case .body: return "Relicário Modal 3D"
        case .optic: return "Prancheta Prismática"
        }
    }
    var role: String {
        switch self {
        case .tape, .body: return "Audio FX"
        case .kinetix: return "MIDI FX"
        case .optic: return "Instrumento"
        }
    }
    var bundleName: String {
        switch self {
        case .tape: return "SayrTapeAUv3.appex"
        case .kinetix: return "SayrKinetixAUv3.appex"
        case .body: return "SayrBodyAUv3.appex"
        case .optic: return "SayrOpticAUv3.appex"
        }
    }
    var auType: String {
        switch self {
        case .tape, .body: return "aufx"
        case .kinetix: return "aumi"
        case .optic: return "aumu"
        }
    }
    var auSubtype: String {
        switch self {
        case .tape: return "stpe"
        case .kinetix: return "sknx"
        case .body: return "sbdy"
        case .optic: return "sopt"
        }
    }
    var fourCC: String { "\(auType) / \(auSubtype) / Sayr" }
    var signatureColor: Color {
        switch self {
        case .tape: return DreamObservatoryTheme.instTape
        case .kinetix: return DreamObservatoryTheme.instKinetix
        case .body: return DreamObservatoryTheme.instBody
        case .optic: return DreamObservatoryTheme.instOptic
        }
    }
    var symbol: String {
        switch self {
        case .tape: return "recordingtape"
        case .kinetix: return "atom"
        case .body: return "hexagon"
        case .optic: return "prism"
        }
    }
}

struct DreamAuvalResult {
    let passed: Bool
    let summary: String
}

@MainActor
final class DreamSuiteAUv3Host: ObservableObject {
    @Published var loadedEngine: DreamEngineId? = nil
    @Published var hostedVC: NSViewController? = nil
    @Published var isLoading: Bool = false
    @Published var status: String = "4 Motores Conectados · Clique em 'Abrir AUv3' em qualquer painel."
    @Published var fxDroneOn: Bool = false {
        didSet {
            lock.lock(); droneOn = fxDroneOn; lock.unlock()
        }
    }
    @Published var auvalResults: [DreamEngineId: DreamAuvalResult] = [:]
    @Published var runningAuval: DreamEngineId? = nil

    private let engine = AVAudioEngine()
    private var activeUnit: AVAudioUnit?
    private var srcNode: AVAudioSourceNode?
    private let lock = NSLock()
    private var droneOn = false
    private var pluckEnv = 0.0
    private var pluckHz = 261.62556
    private var ph1 = 0.0
    private var ph2 = 0.0
    private var pPh = 0.0
    private var sr = 48000.0

    func load(_ id: DreamEngineId) {
        unload()
        isLoading = true
        loadedEngine = id
        status = "Instanciando \(id.title) (\(id.fourCC))..."

        let desc = AudioComponentDescription(
            componentType: dreamFourCC(id.auType),
            componentSubType: dreamFourCC(id.auSubtype),
            componentManufacturer: dreamFourCC("Sayr"),
            componentFlags: 0,
            componentFlagsMask: 0
        )

        AVAudioUnit.instantiate(with: desc, options: []) { [weak self] avUnit, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isLoading = false
                if let error {
                    self.status = "Falha ao instanciar \(id.title): \(error.localizedDescription). Use 'Registrar 4 AUv3s' no Cockpit."
                    return
                }
                guard let avUnit else {
                    self.status = "AUv3 não retornado pelo macOS."
                    return
                }
                self.activeUnit = avUnit
                self.setupGraph(for: avUnit, id: id)
                avUnit.auAudioUnit.requestViewController { [weak self] vc in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        self.hostedVC = vc
                        self.status = vc != nil ? "\(id.title) AUv3 ativo ao vivo no Observatório." : "\(id.title) carregado sem ViewController."
                    }
                }
            }
        }
    }

    private func setupGraph(for avUnit: AVAudioUnit, id: DreamEngineId) {
        let outFmt = engine.outputNode.outputFormat(forBus: 0)
        sr = outFmt.sampleRate > 8000 ? outFmt.sampleRate : 48000.0
        guard let stereo = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) else { return }

        if id.auType == "aumu" {
            engine.attach(avUnit)
            engine.connect(avUnit, to: engine.mainMixerNode, format: stereo)
            try? engine.start()
        } else if id.auType == "aufx" {
            let src = makeFXFeedNode(format: stereo)
            srcNode = src
            engine.attach(src)
            engine.attach(avUnit)
            engine.connect(src, to: avUnit, format: stereo)
            engine.connect(avUnit, to: engine.mainMixerNode, format: stereo)
            try? engine.start()
        }
    }

    private func makeFXFeedNode(format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let frames = Int(frameCount)
            guard abl.count >= 2,
                  let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
                  let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) else { return noErr }

            self.lock.lock()
            let drone = self.droneOn
            var env = self.pluckEnv
            let hz = self.pluckHz
            var a1 = self.ph1
            var a2 = self.ph2
            var ap = self.pPh
            let sampleRate = self.sr
            self.lock.unlock()

            let twoPi = 2.0 * Double.pi
            let i1 = twoPi * 130.81278 / sampleRate
            let i2 = twoPi * 196.21917 / sampleRate
            let ip = twoPi * hz / sampleRate
            let decay = exp(-3.0 / sampleRate)

            for i in 0..<frames {
                var s = 0.0
                if drone {
                    s += (0.55 * sin(a1) + 0.30 * sin(a2)) * 0.22
                    a1 += i1; if a1 >= twoPi { a1 -= twoPi }
                    a2 += i2; if a2 >= twoPi { a2 -= twoPi }
                }
                if env > 0.0002 {
                    s += (0.65 * sin(ap) + 0.25 * sin(ap * 2.0) + 0.10 * sin(ap * 3.0)) * env * 0.42
                    ap += ip; if ap >= twoPi { ap -= twoPi }
                    env *= decay
                }
                let f = Float(max(-0.85, min(0.85, s)))
                outL[i] = f
                outR[i] = f
            }

            self.lock.lock()
            self.pluckEnv = env
            self.ph1 = a1
            self.ph2 = a2
            self.pPh = ap
            self.lock.unlock()
            return noErr
        }
    }

    func triggerTest(midiNote: UInt8 = 60, hz: Double = 261.62556) {
        guard let id = loadedEngine, let avUnit = activeUnit else { return }
        if id.auType == "aumu" {
            if let sched = avUnit.auAudioUnit.scheduleMIDIEventBlock {
                var on: [UInt8] = [0x90, midiNote, 104]
                sched(AUEventSampleTimeImmediate, 0, 3, &on)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                    var off: [UInt8] = [0x80, midiNote, 0]
                    sched(AUEventSampleTimeImmediate, 0, 3, &off)
                }
            }
        } else if id.auType == "aufx" {
            lock.lock()
            pluckHz = hz
            pluckEnv = 1.0
            lock.unlock()
        }
    }

    func unload() {
        floatingPanel?.close()
        floatingPanel = nil
        fxDroneOn = false
        lock.lock(); droneOn = false; pluckEnv = 0; lock.unlock()
        if engine.isRunning { engine.stop() }
        if let u = activeUnit { engine.detach(u) }
        if let s = srcNode { engine.detach(s) }
        activeUnit = nil
        srcNode = nil
        hostedVC = nil
        loadedEngine = nil
    }

    func isEmbedded(_ id: DreamEngineId) -> Bool {
        guard let plugInsURL = Bundle.main.builtInPlugInsURL else { return false }
        return FileManager.default.fileExists(atPath: plugInsURL.appendingPathComponent(id.bundleName).path)
    }

    func registerDreamAUv3s() {
        status = "Registrando os 4 AUv3s da Dream Suite via pluginkit..."
        Task.detached {
            guard let plugInsURL = Bundle.main.builtInPlugInsURL else { return }
            for eng in DreamEngineId.allCases {
                let p = plugInsURL.appendingPathComponent(eng.bundleName).path
                if FileManager.default.fileExists(atPath: p) {
                    let proc = Process()
                    proc.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
                    proc.arguments = ["-a", p]
                    try? proc.run()
                    proc.waitUntilExit()
                }
            }
            await MainActor.run {
                self.status = "4 AUv3s da Dream Suite registrados no sistema via pluginkit."
            }
        }
    }

    func runAuval(for id: DreamEngineId) {
        runningAuval = id
        status = "Validando \(id.title) via auval -v \(id.auType) \(id.auSubtype) Sayr..."
        Task.detached {
            let proc = Process()
            let pipe = Pipe()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/auval")
            proc.arguments = ["-v", id.auType, id.auSubtype, "Sayr"]
            proc.standardOutput = pipe
            proc.standardError = pipe
            var passed = false
            do {
                try proc.run()
                proc.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let txt = String(data: data, encoding: .utf8) ?? ""
                passed = (proc.terminationStatus == 0) && txt.contains("AU VALIDATION SUCCEEDED")
            } catch {
                passed = false
            }
            await MainActor.run {
                self.auvalResults[id] = DreamAuvalResult(passed: passed, summary: passed ? "AUVAL PASS" : "AUVAL FAIL")
                self.runningAuval = nil
                self.status = "\(id.title): \(passed ? "AU VALIDATION SUCCEEDED" : "Falha ou registro pendente")"
            }
        }
    }
    private var floatingPanel: NSPanel?

    func openFloatingPanel() {
        guard let vc = hostedVC, let eng = loadedEngine else { return }
        if let existing = floatingPanel {
            existing.makeKeyAndOrderFront(nil)
            return
        }
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 740, height: 650),
            styleMask: [.titled, .closable, .resizable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        panel.title = "Sayr Dream Suite · \(eng.title) AUv3"
        panel.contentViewController = vc
        panel.isFloatingPanel = true
        panel.center()
        panel.makeKeyAndOrderFront(nil)
        floatingPanel = panel
    }
}

final class DreamAUv3ContainerViewController: NSViewController {
    private var embeddedVC: NSViewController?

    override func loadView() {
        let v = NSView(frame: NSRect(x: 0, y: 0, width: 720, height: 620))
        v.wantsLayer = true
        v.layer?.cornerRadius = 10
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

struct DreamAUv3HostView: NSViewControllerRepresentable {
    let viewController: NSViewController
    func makeNSViewController(context: Context) -> DreamAUv3ContainerViewController {
        let container = DreamAUv3ContainerViewController()
        container.embed(viewController)
        return container
    }
    func updateNSViewController(_ nsViewController: DreamAUv3ContainerViewController, context: Context) {
        nsViewController.embed(viewController)
    }
}
