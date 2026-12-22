import AppKit
import AudioToolbox
import AVFoundation
import CoreAudioKit
import Foundation
import SwiftUI

// MARK: - Dream Suite Window-Only Multi-AUv3 Host (Dedicated Native AppKit NSPanel per Plugin)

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

private final class DreamAUv3PanelContainerVC: NSViewController {
    private let auVC: NSViewController
    private let engineId: DreamEngineId
    private let onNote: (UInt8, Double) -> Void
    private let onToggleDrone: (Bool) -> Void
    private var droneOn = false
    private weak var droneBtn: NSButton?

    init(
        auVC: NSViewController,
        engineId: DreamEngineId,
        onNote: @escaping (UInt8, Double) -> Void,
        onToggleDrone: @escaping (Bool) -> Void
    ) {
        self.auVC = auVC
        self.engineId = engineId
        self.onNote = onNote
        self.onToggleDrone = onToggleDrone
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not implemented") }

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 760, height: 660))
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor(red: 0.051, green: 0.035, blue: 0.027, alpha: 1.0).cgColor

        let bar = NSView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.wantsLayer = true
        bar.layer?.backgroundColor = NSColor(red: 0.086, green: 0.063, blue: 0.051, alpha: 1.0).cgColor

        let hairline = NSView()
        hairline.translatesAutoresizingMaskIntoConstraints = false
        hairline.wantsLayer = true
        hairline.layer?.backgroundColor = NSColor(red: 0.875, green: 0.722, blue: 0.424, alpha: 0.32).cgColor
        bar.addSubview(hairline)

        let titleLabel = NSTextField(labelWithString: "\(engineId.title)  ·  \(engineId.subtitle)  (\(engineId.fourCC))")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = NSFont(name: "Baskerville-Italic", size: 13.5) ?? NSFont.systemFont(ofSize: 12)
        titleLabel.textColor = NSColor(red: 0.945, green: 0.915, blue: 0.865, alpha: 0.92)
        bar.addSubview(titleLabel)

        let stack = NSStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .horizontal
        stack.spacing = 8
        bar.addSubview(stack)

        if engineId.auType == "aumu" {
            let b1 = makeBarButton("Nota C4", action: #selector(triggerC4))
            let b2 = makeBarButton("Nota G4", action: #selector(triggerG4))
            stack.addArrangedSubview(b1)
            stack.addArrangedSubview(b2)
        } else if engineId.auType == "aufx" {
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
    @objc private func triggerG4() { onNote(67, 391.9954) }
    @objc private func toggleDrone() {
        droneOn.toggle()
        droneBtn?.title = droneOn ? "Drone: On" : "Drone: Off"
        onToggleDrone(droneOn)
    }
}

private final class DreamAUv3WindowSession: NSObject, NSWindowDelegate {
    let id: DreamEngineId
    let engine = AVAudioEngine()
    let avUnit: AVAudioUnit
    var srcNode: AVAudioSourceNode?
    let panel: NSPanel
    private let onClosed: (DreamEngineId) -> Void

    private let lock = NSLock()
    private var droneOn = false
    private var pluckEnv = 0.0
    private var pluckHz = 261.62556
    private var ph1 = 0.0
    private var ph2 = 0.0
    private var pPh = 0.0
    private var sr = 48000.0

    init(id: DreamEngineId, avUnit: AVAudioUnit, auVC: NSViewController, cascadeIndex: Int, onClosed: @escaping (DreamEngineId) -> Void) {
        self.id = id
        self.avUnit = avUnit
        self.onClosed = onClosed

        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 670),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        p.title = "Sayr Dream Suite · \(id.title)"
        p.appearance = NSAppearance(named: .darkAqua)
        p.isReleasedWhenClosed = false
        p.minSize = NSSize(width: 660, height: 560)
        self.panel = p

        super.init()

        let container = DreamAUv3PanelContainerVC(
            auVC: auVC,
            engineId: id,
            onNote: { [weak self] midi, hz in self?.trigger(midiNote: midi, hz: hz) },
            onToggleDrone: { [weak self] on in self?.setDrone(on) }
        )
        p.contentViewController = container
        p.delegate = self

        p.center()
        let offset = CGFloat(cascadeIndex % 5) * 28.0
        p.setFrameOrigin(NSPoint(x: p.frame.origin.x + offset, y: p.frame.origin.y - offset))

        setupAudioGraph()
        p.makeKeyAndOrderFront(nil)
    }

    private func setupAudioGraph() {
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

    func setDrone(_ on: Bool) {
        lock.lock()
        droneOn = on
        lock.unlock()
    }

    func trigger(midiNote: UInt8, hz: Double) {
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

    func tearDownAudio() {
        lock.lock(); droneOn = false; pluckEnv = 0; lock.unlock()
        if engine.isRunning { engine.stop() }
        engine.detach(avUnit)
        if let s = srcNode { engine.detach(s) }
        srcNode = nil
    }

    func windowWillClose(_ notification: Notification) {
        tearDownAudio()
        panel.contentViewController = nil
        onClosed(id)
    }
}

@MainActor
final class DreamSuiteAUv3Host: ObservableObject {
    @Published var openEngines: Set<DreamEngineId> = []
    @Published var loadingEngine: DreamEngineId? = nil
    @Published var status: String = "4 Motores prontos · Cada AUv3 abre em janela nativa dedicada."
    @Published var auvalResults: [DreamEngineId: DreamAuvalResult] = [:]
    @Published var runningAuval: DreamEngineId? = nil

    private var sessions: [DreamEngineId: DreamAUv3WindowSession] = [:]

    func openWindow(for id: DreamEngineId) {
        if let existing = sessions[id] {
            existing.panel.makeKeyAndOrderFront(nil)
            status = "\(id.title) AUv3 trazido para frente."
            return
        }
        loadingEngine = id
        status = "Abrindo \(id.title) (\(id.fourCC)) em janela dedicada..."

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
                self.loadingEngine = nil
                if let error {
                    self.status = "Falha ao abrir \(id.title): \(error.localizedDescription). Use 'Registrar 4 AUv3s'."
                    return
                }
                guard let avUnit else {
                    self.status = "AUv3 não retornado pelo macOS."
                    return
                }
                avUnit.auAudioUnit.requestViewController { [weak self] vc in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        guard let vc else {
                            self.status = "\(id.title) carregado sem ViewController."
                            return
                        }
                        let session = DreamAUv3WindowSession(
                            id: id,
                            avUnit: avUnit,
                            auVC: vc,
                            cascadeIndex: self.sessions.count
                        ) { [weak self] closedId in
                            Task { @MainActor [weak self] in
                                self?.sessions.removeValue(forKey: closedId)
                                self?.openEngines.remove(closedId)
                                self?.status = "\(closedId.title) AUv3 fechado."
                            }
                        }
                        self.sessions[id] = session
                        self.openEngines.insert(id)
                        self.status = "\(id.title) AUv3 aberto em janela dedicada."
                    }
                }
            }
        }
    }

    func closeWindow(for id: DreamEngineId) {
        guard let session = sessions[id] else { return }
        session.panel.close()
    }

    func closeAllWindows() {
        for session in Array(sessions.values) {
            session.panel.close()
        }
    }

    func isOpen(_ id: DreamEngineId) -> Bool {
        openEngines.contains(id)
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
}
