import SwiftUI
import AppKit
import Foundation
import UniformTypeIdentifiers

// MARK: - Sayr Production Hub (Integrador Microtonal Universal & Rack 4 Core AUv3s)

enum ProductionHubTab: String, CaseIterable, Identifiable {
    case tuning = "Mestre Microtonal"
    case bridge = "Ponte DAW & MPE"
    case vault = "Cofre SharedVault"
    case plugins = "4 Plugins Core"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .tuning: return "tuningfork"
        case .bridge: return "cable.connector"
        case .vault: return "tray.full"
        case .plugins: return "puzzlepiece.extension"
        }
    }
    var subtitle: String {
        switch self {
        case .tuning: return "MTS-ESP · Mandala 24-TET · Drone"
        case .bridge: return "CoreMIDI Live · SysEx 408B · MPE"
        case .vault: return "IRs .wav · Scala .scl · Snapshots"
        case .plugins: return "4 Core AUv3s · Integração Dream"
        }
    }
}

struct HubMaqamSpec: Identifiable, Hashable {
    let id: String
    let name: String
    let intervals24: [Int]
}

struct HubPluginSpec: Identifiable {
    let bundleName: String
    let displayName: String
    let role: String
    let auType: String
    let auSubtype: String
    let fourCC: String
    let detail: String
    var id: String { bundleName }
}

struct HubTrailPreset: Identifiable {
    let id: String
    let title: String
    let maqamId: String
    let rootMidiOffset: Int
    let temperament: String
    let detail: String
}

struct HubDegreePreview: Identifiable {
    let id: Int
    let midiNote: Int
    let step24: Int
    let label: String
    let hz: Double
    let centsFrom12: Double
}

@MainActor
final class ProductionHubState: ObservableObject {
    static let maqamat: [HubMaqamSpec] = [
        HubMaqamSpec(id: "rast", name: "Rast", intervals24: [0, 4, 7, 10, 14, 18, 21, 24]),
        HubMaqamSpec(id: "bayati", name: "Bayati", intervals24: [0, 3, 6, 10, 14, 16, 20, 24]),
        HubMaqamSpec(id: "hijaz", name: "Hijaz", intervals24: [0, 2, 8, 10, 14, 16, 20, 24]),
        HubMaqamSpec(id: "nahawand", name: "Nahawand", intervals24: [0, 4, 6, 10, 14, 16, 22, 24]),
        HubMaqamSpec(id: "kurd", name: "Kurd", intervals24: [0, 2, 6, 10, 14, 16, 20, 24]),
        HubMaqamSpec(id: "saba", name: "Saba", intervals24: [0, 3, 6, 8, 14, 16, 20, 24]),
        HubMaqamSpec(id: "sikah", name: "Sikah", intervals24: [0, 3, 7, 11, 14, 17, 21, 24]),
        HubMaqamSpec(id: "nawa_athar", name: "Nawa Athar", intervals24: [0, 4, 6, 12, 14, 16, 22, 24]),
        HubMaqamSpec(id: "ajam", name: "Ajam", intervals24: [0, 4, 8, 10, 14, 18, 22, 24]),
        HubMaqamSpec(id: "chromatic12", name: "12-TET Cromático", intervals24: [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24])
    ]

    static let temperaments: [(id: String, label: String, neutralShiftCents: Double)] = [
        ("cairo", "Cairo (Ehb +10c)", 10.0),
        ("tet24", "24-TET Padrão (0c)", 0.0),
        ("istanbul53", "Istambul 53-TET (+14c)", 14.0),
        ("just", "Justo / Zalzal (-12c)", -12.0)
    ]

    static let roots: [(offset: Int, label: String)] = [
        (0, "C (Dó)"), (2, "D (Ré)"), (4, "E (Mi)"), (5, "F (Fá)"),
        (7, "G (Sol)"), (9, "A (Lá)"), (10, "Bb"), (11, "B (Si)")
    ]

    static let noteNames12 = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    static let plugins: [HubPluginSpec] = [
        HubPluginSpec(bundleName: "SayrAUv3.appex", displayName: "Sayr 24-TET Synth", role: "Instrumento", auType: "aumu", auSubtype: "s24t", fourCC: "aumu / s24t / Sayr", detail: "28 modelos físicos Karplus-Strong, IR estéreo real, MPE e MTS-ESP vivo"),
        HubPluginSpec(bundleName: "SayrRetunerAUv3.appex", displayName: "Sayr Microtonal Retuner", role: "MIDI FX", auType: "aumi", auSubtype: "sret", fourCC: "aumi / sret / Sayr", detail: "Converte MIDI 12-TET da DAW em MPE 14-bit afinado no Maqam/Scala"),
        HubPluginSpec(bundleName: "SayrResonatorAUv3.appex", displayName: "Sayr Acoustic Resonator", role: "Audio FX", auType: "aufx", auSubtype: "sres", fourCC: "aufx / sres / Sayr", detail: "Corpos acústicos IR, ressonância simpática modal e Spectral Freeze"),
        HubPluginSpec(bundleName: "SayrOudRigAUv3.appex", displayName: "Sayr Oud Real Rig", role: "Audio FX", auType: "aufx", auSubtype: "soud", fourCC: "aufx / soud / Sayr", detail: "De-Piezo, Jawari, Harmonizer 24-TET de 2 vozes e Audio-to-MPE")
    ]

    static let trails: [HubTrailPreset] = [
        HubTrailPreset(id: "rast-cairo-six-courses", title: "Rast no Cairo · 6 Ordens", maqamId: "rast", rootMidiOffset: 0, temperament: "cairo", detail: "Rast em Dó · Cairo (+10c) · Maqsum 4/4"),
        HubTrailPreset(id: "bayati-dulab-risha", title: "Bayati Dulab & Risha", maqamId: "bayati", rootMidiOffset: 2, temperament: "tet24", detail: "Bayati em Ré · 24-TET · Baladi 4/4"),
        HubTrailPreset(id: "nawa-athar-taqsim-4acts", title: "Nawa Athar · Taqsim 4 Atos", maqamId: "nawa_athar", rootMidiOffset: 0, temperament: "tet24", detail: "Nawa Athar em Dó · 24-TET · Wahda 4/4"),
        HubTrailPreset(id: "hijaz-samai-10-8", title: "Hijaz & Sama'i 10/8 (DAW)", maqamId: "hijaz", rootMidiOffset: 2, temperament: "istanbul53", detail: "Hijaz em Ré · 53-TET · Sama'i Thaqil 10/8"),
        HubTrailPreset(id: "kurd-basslab-fretless-groove", title: "Kurd Fretless · BassLab", maqamId: "kurd", rootMidiOffset: 2, temperament: "tet24", detail: "Kurd em Ré · 24-TET · Baladi 4/4"),
        HubTrailPreset(id: "saba-fretlab-microtonal-guitar", title: "Saba · FretLab & Tonnetz", maqamId: "saba", rootMidiOffset: 2, temperament: "tet24", detail: "Saba em Ré · 24-TET · Wahda 4/4"),
        HubTrailPreset(id: "sikah-microlab-53tet-ear", title: "Sikah 53-TET vs 24-TET", maqamId: "sikah", rootMidiOffset: 4, temperament: "istanbul53", detail: "Sikah em Mi meio-bemol · 53-TET · Masmudi 8/4"),
        HubTrailPreset(id: "nahawand-dream-polyrhythm-lab", title: "Nahawand & Aksak 9/8 (Dream)", maqamId: "nahawand", rootMidiOffset: 0, temperament: "tet24", detail: "Nahawand em Dó · Aksak 9/8 · Sayr Tape/Body/Optic")
    ]

    let mtsMaster = HubMTSESPMaster()
    let midiSender = HubCoreMIDISender()
    let audioEngine = HubDroneAndPreviewEngine()
    private var scopeTimer: Timer?

    @Published var selectedTab: ProductionHubTab = .tuning
    @Published var selectedAtmosphereId: String = "damascus"
    @Published var selectedMaqamId: String = "rast"
    @Published var selectedRootOffset: Int = 0
    @Published var selectedTemperament: String = "cairo"
    @Published var a4Hz: Double = 440.0
    @Published var customScalaName: String? = nil
    @Published var customScalaCents: [Double] = []
    @Published var activeTrailId: String = "rast-cairo-six-courses"

    @Published var droneEnabled: Bool = false {
        didSet { updateDrone() }
    }
    @Published var droneGain: Double = 0.22 {
        didSet { updateDrone() }
    }

    @Published var midiDestinations: [HubMIDIDestination] = []
    @Published var selectedMIDIDestinationId: Int = -1
    @Published var inputProfile: String = "Piezo / Fishman Blend"

    @Published var isLibMTSActive: Bool = false
    @Published var mtsClientsCount: Int = 0
    @Published var statusMessage: String = "Pronto para sincronizar MTS-ESP com os 8 plugins AUv3."
    @Published var vaultFiles: [String] = []
    @Published var activeSnapshotSummary: String = "Nenhum snapshot lido ainda"
    @Published var auvalResults: [String: AuvalRunResult] = [:]
    @Published var runningAuvalId: String? = nil

    // Live visual telemetry for Studio oscilloscope, VU & mandala
    @Published var audioPeak: Double = 0.0
    @Published var audioSamples: [Float] = [Float](repeating: 0, count: 64)
    @Published var lastAuditionStep24: Int? = nil

    init() {
        isLibMTSActive = mtsMaster.registerIfAvailable()
        mtsClientsCount = mtsMaster.connectedClients()
        refreshMIDIDestinations()
        refreshVault()
        publishTuningToSharedVault()
        scopeTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let snap = self.audioEngine.telemetrySnapshot()
                self.audioPeak = snap.peak
                self.audioSamples = snap.samples
                if self.isLibMTSActive {
                    self.mtsClientsCount = self.mtsMaster.connectedClients()
                }
            }
        }
    }

    deinit {
        scopeTimer?.invalidate()
    }

    var currentMaqamSpec: HubMaqamSpec {
        Self.maqamat.first(where: { $0.id == selectedMaqamId }) ?? Self.maqamat[0]
    }

    var currentRootLabel: String {
        Self.roots.first(where: { $0.offset == selectedRootOffset })?.label ?? "C"
    }

    var sharedVaultDirectory: URL {
        if let grp = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SayrSharedVaultTuningWatcher.appGroupID) {
            return grp.appendingPathComponent("SayrSharedVault", isDirectory: true)
        }
        let appSup = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return appSup.appendingPathComponent("SayrAudioLabs/SharedVault", isDirectory: true)
    }

    func compute128NoteFrequencies() -> [Double] {
        if !customScalaCents.isEmpty {
            return HubVaultToolkit.frequencies128(fromScalaCents: customScalaCents, rootMidi: 60 + selectedRootOffset, a4Hz: a4Hz)
        }
        let maqam = currentMaqamSpec
        let neutralShift = Self.temperaments.first(where: { $0.id == selectedTemperament })?.neutralShiftCents ?? 0.0
        var freqs = [Double](repeating: 440.0, count: 128)
        for midi in 0..<128 {
            let relSemi = ((midi - selectedRootOffset) % 12 + 12) % 12
            let octaveBase = midi - relSemi
            let targetQ = Double(relSemi) * 2.0
            var nearestQ = targetQ
            var minDist = 999.0
            for q in maqam.intervals24 {
                let d = abs(Double(q) - targetQ)
                if d < minDist {
                    minDist = d
                    nearestQ = Double(q)
                }
            }
            let centsShift = (Int(round(nearestQ)) % 2 != 0) ? neutralShift : 0.0
            let effMidi = Double(octaveBase) + (nearestQ * 0.5) + (centsShift / 100.0)
            freqs[midi] = a4Hz * pow(2.0, (effMidi - 69.0) / 12.0)
        }
        return freqs
    }

    func activeOctaveDegrees() -> [HubDegreePreview] {
        let freqs = compute128NoteFrequencies()
        let baseMidi = 60 + selectedRootOffset
        var out: [HubDegreePreview] = []
        let maqam = currentMaqamSpec
        var seenSemis = Set<Int>()
        for (idx, q) in maqam.intervals24.enumerated() {
            let semi = Int(floor(Double(q) / 2.0))
            if seenSemis.contains(semi) { continue }
            seenSemis.insert(semi)
            let m = min(127, baseMidi + semi)
            let f = freqs[m]
            let f12 = a4Hz * pow(2.0, (Double(m) - 69.0) / 12.0)
            let cents = (f12 > 0 && f > 0) ? 1200.0 * log2(f / f12) : 0.0
            let pcName = Self.noteNames12[m % 12]
            out.append(HubDegreePreview(id: idx, midiNote: m, step24: q, label: pcName, hz: f, centsFrom12: cents))
        }
        return out
    }

    func updateDrone() {
        let freqs = compute128NoteFrequencies()
        let rootMidi = max(0, min(127, 48 + selectedRootOffset))
        audioEngine.setDrone(enabled: droneEnabled, rootHz: freqs[rootMidi], gain: droneGain)
    }

    func auditionDegree(_ deg: HubDegreePreview) {
        lastAuditionStep24 = deg.step24
        audioEngine.pluckPreview(hz: deg.hz)
    }

    func publishTuningToSharedVault(labelOverride: String? = nil) {
        let dir = sharedVaultDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let maqamName = customScalaName ?? currentMaqamSpec.name
        let tempLabel = Self.temperaments.first(where: { $0.id == selectedTemperament })?.label ?? selectedTemperament
        let title = labelOverride ?? (customScalaName != nil ? maqamName : "\(maqamName) · \(tempLabel)")
        let freqs = compute128NoteFrequencies()

        if isLibMTSActive {
            mtsMaster.push(name: title, frequenciesHz: freqs)
            mtsClientsCount = mtsMaster.connectedClients()
        }

        let payload: [String: Any] = [
            "schema": "sayr-mts-esp/1.0",
            "name": title,
            "a4Hz": a4Hz,
            "frequenciesHz": freqs,
            "updatedAt": ISO8601DateFormatter().string(from: Date())
        ]
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted]) {
            let target = dir.appendingPathComponent(SayrSharedVaultTuningWatcher.fileName)
            try? data.write(to: target, options: .atomic)
            statusMessage = "MTS-ESP publicado (\(isLibMTSActive ? "libMTS + SharedVault" : "SharedVault 8 AUv3s")): \(title)"
            refreshVault()
            updateDrone()
        }
    }

    func applyTrail(_ trail: HubTrailPreset) {
        activeTrailId = trail.id
        customScalaName = nil
        customScalaCents = []
        selectedMaqamId = trail.maqamId
        selectedRootOffset = trail.rootMidiOffset
        selectedTemperament = trail.temperament
        publishTuningToSharedVault(labelOverride: trail.title)
    }

    func clearCustomScala() {
        customScalaName = nil
        customScalaCents = []
        publishTuningToSharedVault()
    }

    func importSayrPackFile() {
        let panel = NSOpenPanel()
        panel.title = "Importar Trilha .sayrpack.json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url,
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        customScalaName = nil
        customScalaCents = []
        let session = json["session"] as? [String: Any]
        let project = json["project"] as? [String: Any]
        let meta = json["meta"] as? [String: Any]
        if let m = (session?["entityId"] as? String) ?? (project?["maqamId"] as? String),
           Self.maqamat.contains(where: { $0.id == m }) {
            selectedMaqamId = m
        }
        if let t = (session?["temperamentId"] as? String) ?? (project?["temperament"] as? String),
           Self.temperaments.contains(where: { $0.id == t }) {
            selectedTemperament = t
        }
        if let a4 = (session?["a4Hz"] as? NSNumber)?.doubleValue ?? (project?["a4Hz"] as? NSNumber)?.doubleValue,
           a4 >= 400 && a4 <= 470 {
            a4Hz = a4
        }
        let title = (meta?["title"] as? String) ?? url.deletingPathExtension().lastPathComponent
        publishTuningToSharedVault(labelOverride: title)
    }

    func importScalaFile() {
        let panel = NSOpenPanel()
        panel.title = "Importar Escala Scala (.scl)"
        panel.allowedContentTypes = [.plainText, .data]
        guard panel.runModal() == .OK, let url = panel.url,
              let text = try? String(contentsOf: url, encoding: .utf8),
              let parsed = HubVaultToolkit.parseScalaScl(text, fallbackName: url.deletingPathExtension().lastPathComponent) else {
            statusMessage = "Arquivo .scl inválido ou não legível."
            return
        }
        HubVaultToolkit.saveScalaToSharedVault(scale: parsed, vaultDir: sharedVaultDirectory)
        customScalaName = parsed.name
        customScalaCents = parsed.cents
        publishTuningToSharedVault(labelOverride: "Scala · \(parsed.name)")
    }

    func exportScalaFile() {
        let panel = NSSavePanel()
        panel.title = "Exportar Escala Scala (.scl)"
        panel.nameFieldStringValue = "sayr-\(selectedMaqamId)-\(selectedTemperament).scl"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let name = customScalaName ?? "\(selectedMaqamId) \(selectedTemperament)"
        let scl = HubVaultToolkit.exportScalaScl(name: name, frequenciesHz: compute128NoteFrequencies(), rootMidi: 60 + selectedRootOffset)
        try? scl.write(to: url, atomically: true, encoding: .utf8)
        statusMessage = "Escala Scala (.scl) exportada: \(url.lastPathComponent)"
    }

    func importIRWavFile() {
        let panel = NSOpenPanel()
        panel.title = "Importar Resposta ao Impulso (.wav) para o SharedVault"
        panel.allowedContentTypes = [.wav]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if let dest = HubVaultToolkit.importIRWavToSharedVault(sourceURL: url, vaultDir: sharedVaultDirectory) {
            statusMessage = "IR importado para SharedVault/shared-irs/: \(dest.lastPathComponent)"
            refreshVault()
        } else {
            statusMessage = "Falha ao importar IR .wav."
        }
    }

    func refreshMIDIDestinations() {
        midiDestinations = midiSender.listDestinations()
        if selectedMIDIDestinationId < 0, let first = midiDestinations.first {
            selectedMIDIDestinationId = first.id
        }
    }

    func sendLiveMTSSysExOverCoreMIDI() {
        guard let dest = midiDestinations.first(where: { $0.id == selectedMIDIDestinationId }) else {
            statusMessage = "Nenhuma porta CoreMIDI selecionada."
            return
        }
        let name = customScalaName ?? "Sayr \(selectedMaqamId)"
        let data = HubCoreMIDISender.encodeMTSBulkDumpSysEx(name: name, frequenciesHz: compute128NoteFrequencies())
        if midiSender.sendSysEx(data, to: dest) {
            statusMessage = "MTS SysEx (408 bytes) enviado ao vivo via CoreMIDI -> \(dest.name)"
        } else {
            statusMessage = "Falha ao enviar MTS SysEx para \(dest.name)."
        }
    }

    func exportMTSBulkDumpSysEx() {
        let panel = NSSavePanel()
        panel.title = "Exportar MIDI Tuning Standard (.syx)"
        panel.nameFieldStringValue = "sayr-\(selectedMaqamId)-\(selectedTemperament).syx"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let name = customScalaName ?? "Sayr \(selectedMaqamId)"
        let data = HubCoreMIDISender.encodeMTSBulkDumpSysEx(name: name, frequenciesHz: compute128NoteFrequencies())
        try? data.write(to: url, options: .atomic)
        statusMessage = "MTS SysEx (408 bytes) exportado: \(url.lastPathComponent)"
    }

    func refreshVault() {
        let dir = sharedVaultDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let items = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        vaultFiles = items.sorted()
        if let snap = SayrSharedVaultTuningWatcher.loadSnapshot(from: dir.appendingPathComponent(SayrSharedVaultTuningWatcher.fileName)) {
            activeSnapshotSummary = "\(snap.name) · A4 \(Int(snap.a4Hz)) Hz · 128 notas"
        } else {
            activeSnapshotSummary = "Nenhum mts-esp-active.json encontrado"
        }
    }

    func openVaultInFinder() {
        NSWorkspace.shared.open(sharedVaultDirectory)
    }

    func isPluginEmbedded(_ bundleName: String) -> Bool {
        guard let plugInsURL = Bundle.main.builtInPlugInsURL else { return false }
        return FileManager.default.fileExists(atPath: plugInsURL.appendingPathComponent(bundleName).path)
    }

    func dreamSuiteAppURL() -> URL? {
        let candidates = [
            Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Sayr Dream Suite.app"),
            URL(fileURLWithPath: "/Applications/Sayr Dream Suite.app")
        ]
        return candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) })
    }

    func openDreamSuiteApp() {
        if let url = dreamSuiteAppURL() {
            NSWorkspace.shared.open(url)
            statusMessage = "Sayr Dream Suite aberto · sincronização MTS-ESP ativa via SharedVault."
        }
    }

    func runAuvalForPlugin(_ plugin: HubPluginSpec) {
        runningAuvalId = plugin.id
        statusMessage = "Executando auval -v \(plugin.auType) \(plugin.auSubtype) Sayr..."
        Task {
            let res = await HubDiagnosticsRunner.runAuval(type: plugin.auType, subtype: plugin.auSubtype)
            auvalResults[plugin.id] = res
            runningAuvalId = nil
            statusMessage = "\(plugin.displayName): \(res.summary)"
        }
    }

    func registerPluginsWithPluginKit() {
        statusMessage = "Registrando extensões AUv3 via pluginkit..."
        Task {
            let msg = await HubDiagnosticsRunner.refreshPluginKitRegistration()
            statusMessage = msg
        }
    }
}

struct ProductionHubContentView: View {
    @StateObject private var state = ProductionHubState()
    @StateObject private var auHost = HubAUv3HostController()

    private var activeAtmosphere: SayrAtmospherePreset {
        SayrAtmospherePreset.all.first(where: { $0.id == state.selectedAtmosphereId }) ?? SayrAtmospherePreset.all[0]
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left Studio Sidebar
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    if let url = Bundle.main.url(forResource: "production-hub-emblem", withExtension: "png"),
                       let nsImg = NSImage(contentsOf: url) {
                        Image(nsImage: nsImg)
                            .resizable()
                            .interpolation(.high)
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 38, height: 38)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(SayrVisualPalette.brassLine, lineWidth: 1))
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("SAYR AUDIO LABS")
                            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                            .tracking(1.3)
                            .foregroundStyle(SayrVisualPalette.brass)
                        Text("Production Hub")
                            .font(.system(size: 16.5, weight: .bold, design: .serif))
                            .foregroundStyle(SayrVisualPalette.ink)
                        HStack(spacing: 5) {
                            SayrPulseLED(color: state.isLibMTSActive ? SayrVisualPalette.emerald : SayrVisualPalette.brass, active: true, size: 5.5)
                            Text(state.isLibMTSActive ? "MTS-ESP MASTER" : "SHAREDVAULT LIVE")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .foregroundStyle(SayrVisualPalette.muted)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 16)

                Divider().overlay(SayrVisualPalette.line)

                VStack(spacing: 6) {
                    ForEach(ProductionHubTab.allCases) { tab in
                        let selected = state.selectedTab == tab
                        Button {
                            state.selectedTab = tab
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: tab.symbol)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(selected ? SayrVisualPalette.ground : SayrVisualPalette.brass)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(tab.rawValue)
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundStyle(selected ? SayrVisualPalette.ground : SayrVisualPalette.ink)
                                    Text(tab.subtitle)
                                        .font(.system(size: 8.5, design: .monospaced))
                                        .foregroundStyle(selected ? SayrVisualPalette.ground.opacity(0.75) : SayrVisualPalette.muted)
                                        .lineLimit(1)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 9)
                            .background(selected ? SayrVisualPalette.brass : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(selected ? SayrVisualPalette.brass : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)

                Spacer()

                // Official Sayr Audio Labs Atmosphere Selector (5 Dark Flagship Palettes)
                VStack(alignment: .leading, spacing: 6) {
                    Text("ATMOSFERA SAYR")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(SayrVisualPalette.muted)
                    HStack(spacing: 6) {
                        ForEach(SayrAtmospherePreset.all) { preset in
                            let active = preset.id == state.selectedAtmosphereId
                            Button {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    state.selectedAtmosphereId = preset.id
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(LinearGradient(colors: [preset.ambientA, preset.ground], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 22, height: 22)
                                    Circle()
                                        .stroke(active ? preset.brass : SayrVisualPalette.line, lineWidth: active ? 2 : 1)
                                        .frame(width: 22, height: 22)
                                }
                            }
                            .buttonStyle(.plain)
                            .help(preset.name)
                        }
                        Spacer()
                        Text(activeAtmosphere.name)
                            .font(.system(size: 9, weight: .semibold, design: .serif))
                            .foregroundStyle(SayrVisualPalette.brass)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(SayrVisualPalette.panel.opacity(0.75), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(SayrVisualPalette.line, lineWidth: 1))
                .padding(.horizontal, 10)

                // Compact live telemetry footer inside sidebar
                VStack(alignment: .leading, spacing: 8) {
                    SayrSegmentedVUMeter(
                        level: min(1.0, state.audioPeak * 1.4),
                        segments: 14,
                        label: "DRONE / AUDITION"
                    )
                    HStack {
                        Text("4/4 Core AUv3s")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(SayrVisualPalette.emerald)
                        Spacer()
                        Text("A4 \(Int(state.a4Hz)) Hz")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(SayrVisualPalette.brass)
                    }
                }
                .padding(12)
                .background(SayrVisualPalette.panel.opacity(0.78), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(SayrVisualPalette.line, lineWidth: 1))
                .padding(10)
            }
            .frame(width: 240)
            .background(
                LinearGradient(
                    colors: [activeAtmosphere.ambientA.opacity(0.45), activeAtmosphere.ground],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            Divider().overlay(SayrVisualPalette.line)

            // Main Studio Canvas with Celestial Smoke & Mirrors Backdrop
            VStack(spacing: 0) {
                ZStack {
                    SayrAmbientPortalBackdrop(preset: activeAtmosphere)
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            switch state.selectedTab {
                            case .tuning: tuningView
                            case .bridge: bridgeView
                            case .vault: vaultView
                            case .plugins: pluginsView
                            }
                        }
                        .padding(20)
                    }
                }

                Divider().overlay(SayrVisualPalette.line)

                // Bottom Status Strip
                HStack(spacing: 12) {
                    SayrPulseLED(
                        color: state.isLibMTSActive ? SayrVisualPalette.emerald : SayrVisualPalette.brass,
                        active: true,
                        size: 6
                    )
                    Text(state.statusMessage)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.muted)
                        .lineLimit(1)
                    Spacer()
                    SayrLiveStatusPill(
                        label: state.isLibMTSActive ? "MTS-ESP (\(state.mtsClientsCount) CLIENTES)" : "SHAREDVAULT MTS-ESP",
                        color: state.isLibMTSActive ? SayrVisualPalette.emerald : SayrVisualPalette.cyan
                    )
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(SayrVisualPalette.elevated)
            }
        }
        .preferredColorScheme(.dark)
        .frame(minWidth: 980, minHeight: 680)
    }

    // MARK: - Tab 1: Mestre Microtonal

    private var tuningView: some View {
        VStack(alignment: .leading, spacing: 16) {
            SayrStudioHeaderBar(
                title: "MESTRE MICROTONAL · MTS-ESP & SHAREDVAULT",
                subtitle: "Transmissão em tempo real de 128 notas para os 8 plugins AUv3 e instrumentos compatíveis na DAW",
                badgeText: state.customScalaName != nil ? "SCALA .SCL" : "24-TET / 53-TET",
                ledColor: state.isLibMTSActive ? SayrVisualPalette.emerald : SayrVisualPalette.cyan
            ) {
                HStack(spacing: 8) {
                    if let scl = state.customScalaName {
                        SayrGlassActionButton(title: "Sair Scala: \(scl)", icon: "xmark", accent: SayrVisualPalette.cyan) {
                            state.clearCustomScala()
                        }
                    }
                    SayrGlassActionButton(title: "Publicar MTS-ESP", icon: "antenna.radiowaves.left.and.right", accent: SayrVisualPalette.brass, prominent: true) {
                        state.publishTuningToSharedVault()
                    }
                }
            }

            // Hero Visual Row: 24-TET Mandala Wheel + Live Oscilloscope & Drone Control
            HStack(alignment: .top, spacing: 14) {
                SayrStudioCard(
                    title: "MANDALA MICROTONAL 24-TET",
                    accent: SayrVisualPalette.brass,
                    trailingText: state.currentRootLabel
                ) {
                    SayrMicrotonalWheelCanvas(
                        intervals24: state.currentMaqamSpec.intervals24,
                        maqamLabel: state.customScalaName ?? state.currentMaqamSpec.name,
                        rootLabel: "Qarar \(state.currentRootLabel) · A4 \(Int(state.a4Hz))Hz",
                        highlightStep24: state.lastAuditionStep24,
                        energy: state.droneEnabled ? max(0.35, state.audioPeak * 2.0) : max(0.15, state.audioPeak * 2.5)
                    )
                    .frame(width: 195, height: 180)
                    .frame(maxWidth: .infinity)
                }
                .frame(width: 240)

                SayrStudioCard(
                    title: "OSCILOSCÓPIO ACÚSTICO & DRONE MODAL",
                    accent: SayrVisualPalette.cyan,
                    trailingText: state.droneEnabled ? "DRONE ATIVO" : "STANDBY"
                ) {
                    VStack(alignment: .leading, spacing: 10) {
                        SayrOscilloscopeCanvas(
                            level: max(state.droneEnabled ? 0.25 : 0.08, state.audioPeak * 1.8),
                            samples: state.audioSamples,
                            accent: state.droneEnabled ? SayrVisualPalette.emerald : SayrVisualPalette.cyan,
                            secondaryAccent: SayrVisualPalette.brass,
                            active: state.droneEnabled || state.audioPeak > 0.005
                        )
                        .frame(height: 92)

                        HStack(spacing: 12) {
                            SayrGlassTogglePill(
                                label: "Drone Modal (Qarar + 5ª)",
                                isOn: $state.droneEnabled,
                                accent: SayrVisualPalette.brass,
                                icon: "infinity"
                            )
                            SayrLuminousFader(
                                label: "GAIN",
                                value: $state.droneGain,
                                range: 0.05...0.45,
                                accent: SayrVisualPalette.brass,
                                format: "%.0f%%",
                                displayScale: 222.2,
                                labelWidth: 36
                            )
                            .frame(width: 170)
                            Spacer()
                            SayrSegmentedVUMeter(
                                level: min(1.0, state.audioPeak * 1.6),
                                segments: 16,
                                label: "LEVEL"
                            )
                            .frame(width: 145)
                        }

                        // Microtonal Degree Audition Strip
                        HStack(spacing: 6) {
                            ForEach(state.activeOctaveDegrees()) { deg in
                                let isQuarter = abs(deg.centsFrom12) > 15
                                let isRoot = deg.step24 == 0 || deg.step24 == 24
                                let isSelected = state.lastAuditionStep24 == deg.step24
                                Button {
                                    state.auditionDegree(deg)
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(deg.label)
                                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isRoot ? SayrVisualPalette.brass : (isQuarter ? SayrVisualPalette.cyan : SayrVisualPalette.ink))
                                        Text(String(format: "%.0f Hz", deg.hz))
                                            .font(.system(size: 8.5, design: .monospaced))
                                            .foregroundStyle(SayrVisualPalette.muted)
                                        Text(String(format: "%+.0fc", deg.centsFrom12))
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isQuarter ? SayrVisualPalette.cyan : SayrVisualPalette.muted)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(
                                        (isSelected ? SayrVisualPalette.brass.opacity(0.24) : (isQuarter ? SayrVisualPalette.cyan.opacity(0.10) : SayrVisualPalette.elevated)),
                                        in: RoundedRectangle(cornerRadius: 7)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7)
                                            .stroke(isSelected ? SayrVisualPalette.brass : (isQuarter ? SayrVisualPalette.cyan.opacity(0.45) : SayrVisualPalette.line), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            // Parameters Control Deck (Sculptural Glass Pickers & Rotary A4 Knob)
            SayrConsoleDeck(title: "CONTROLE DE AFINAÇÃO & IMPORTAÇÃO", accent: SayrVisualPalette.brass) {
                HStack(alignment: .center, spacing: 14) {
                    VStack(spacing: 8) {
                        HStack(spacing: 10) {
                            SayrGlassMenuPicker(
                                caption: "MAQAM",
                                options: ProductionHubState.maqamat.map { $0.name },
                                selection: Binding(
                                    get: { ProductionHubState.maqamat.firstIndex(where: { $0.id == state.selectedMaqamId }) ?? 0 },
                                    set: {
                                        state.selectedMaqamId = ProductionHubState.maqamat[$0].id
                                        state.customScalaName = nil
                                        state.customScalaCents = []
                                        state.publishTuningToSharedVault()
                                    }
                                ),
                                accent: SayrVisualPalette.brass
                            )
                            SayrGlassMenuPicker(
                                caption: "QARAR",
                                options: ProductionHubState.roots.map { $0.label },
                                selection: Binding(
                                    get: { ProductionHubState.roots.firstIndex(where: { $0.offset == state.selectedRootOffset }) ?? 0 },
                                    set: {
                                        state.selectedRootOffset = ProductionHubState.roots[$0].offset
                                        state.publishTuningToSharedVault()
                                    }
                                ),
                                accent: SayrVisualPalette.brass
                            )
                            SayrGlassMenuPicker(
                                caption: "TEMP.",
                                options: ProductionHubState.temperaments.map { $0.label },
                                selection: Binding(
                                    get: { ProductionHubState.temperaments.firstIndex(where: { $0.id == state.selectedTemperament }) ?? 0 },
                                    set: {
                                        state.selectedTemperament = ProductionHubState.temperaments[$0].id
                                        state.publishTuningToSharedVault()
                                    }
                                ),
                                accent: SayrVisualPalette.cyan
                            )
                        }
                        HStack(spacing: 8) {
                            SayrGlassActionButton(title: "Importar .sayrpack.json", icon: "doc.badge.plus", accent: SayrVisualPalette.brass) {
                                state.importSayrPackFile()
                            }
                            SayrGlassActionButton(title: "Importar Scala .scl", icon: "arrow.down.doc", accent: SayrVisualPalette.cyan) {
                                state.importScalaFile()
                            }
                            SayrGlassActionButton(title: "Exportar Scala .scl", icon: "arrow.up.doc", accent: SayrVisualPalette.micro) {
                                state.exportScalaFile()
                            }
                            Spacer()
                        }
                    }

                    SayrSculpturalKnob(
                        label: "Diapasão A4",
                        value: Binding(
                            get: { state.a4Hz },
                            set: {
                                let rounded = round($0)
                                if rounded != state.a4Hz {
                                    state.a4Hz = rounded
                                    state.publishTuningToSharedVault()
                                }
                            }
                        ),
                        range: 415...446,
                        defaultValue: 440,
                        accent: SayrVisualPalette.brass,
                        format: "%.0f Hz",
                        displayScale: 1,
                        size: 50
                    )
                    .frame(width: 96)
                }
            }

            // 8 Curated Trails
            SayrStudioCard(title: "8 TRILHAS .SAYRPACK/V3 (PRODUÇÃO & ESTUDO)", accent: SayrVisualPalette.brass) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                    ForEach(ProductionHubState.trails) { trail in
                        let isActive = state.activeTrailId == trail.id
                        Button {
                            state.applyTrail(trail)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text(trail.title)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(isActive ? SayrVisualPalette.brass : SayrVisualPalette.ink)
                                        .lineLimit(1)
                                    Spacer()
                                    if isActive {
                                        SayrPulseLED(color: SayrVisualPalette.emerald, active: true, size: 5)
                                    }
                                }
                                Text(trail.detail)
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(SayrVisualPalette.muted)
                                    .lineLimit(2)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(isActive ? SayrVisualPalette.brass.opacity(0.12) : SayrVisualPalette.elevated, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isActive ? SayrVisualPalette.brass : SayrVisualPalette.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Tab 2: Ponte DAW & MPE

    private var bridgeView: some View {
        let profiles = ["Piezo / Fishman Blend", "Microfone Acústico", "Guitarra Elétrica", "Linha / Preamp"]
        return VStack(alignment: .leading, spacing: 16) {
            SayrStudioHeaderBar(
                title: "PONTE DAW · COREMIDI SYSEX & AUDIO-TO-MPE",
                subtitle: "Transmissão MTS Bulk Dump (408 bytes) ao vivo para sintetizadores externos, barramento IAC e cadeia de plugins",
                badgeText: "MTS 408B / MPE",
                ledColor: state.midiDestinations.isEmpty ? SayrVisualPalette.amber : SayrVisualPalette.emerald
            ) {
                SayrGlassActionButton(title: "Atualizar Portas", icon: "arrow.clockwise", accent: SayrVisualPalette.cyan) {
                    state.refreshMIDIDestinations()
                }
            }

            // Signal Flow Visualization Strip
            SayrStudioCard(title: "FLUXO DE SINAL EM TEMPO REAL", accent: SayrVisualPalette.cyan) {
                HStack(spacing: 10) {
                    signalNode(title: state.inputProfile, sub: "Entrada / MIDI", color: SayrVisualPalette.brass)
                    Image(systemName: "arrow.right").foregroundStyle(SayrVisualPalette.brass)
                    signalNode(title: "Sayr Production Hub", sub: "MTS-ESP + CoreMIDI", color: SayrVisualPalette.cyan)
                    Image(systemName: "arrow.right").foregroundStyle(SayrVisualPalette.cyan)
                    signalNode(title: "8 Extensões AUv3", sub: "SharedVault Lock-Free", color: SayrVisualPalette.emerald)
                    Image(systemName: "arrow.right").foregroundStyle(SayrVisualPalette.emerald)
                    signalNode(title: "DAW (Logic/Reaper/Live)", sub: "Audio + MPE 14-bit", color: SayrVisualPalette.ink)
                }
            }

            SayrConsoleDeck(title: "SAÍDA COREMIDI LIVE (MTS BULK DUMP 408 BYTES)", accent: SayrVisualPalette.brass) {
                HStack(spacing: 12) {
                    if state.midiDestinations.isEmpty {
                        Text("Nenhuma porta CoreMIDI detectada (ative IAC Driver no Audio MIDI Setup).")
                            .font(.system(size: 11))
                            .foregroundStyle(SayrVisualPalette.muted)
                    } else {
                        SayrGlassMenuPicker(
                            caption: "MIDI OUT",
                            options: state.midiDestinations.map { $0.name },
                            selection: Binding(
                                get: { state.midiDestinations.firstIndex(where: { $0.id == state.selectedMIDIDestinationId }) ?? 0 },
                                set: { state.selectedMIDIDestinationId = state.midiDestinations[$0].id }
                            ),
                            accent: SayrVisualPalette.cyan,
                            maxWidth: 300
                        )
                    }
                    Spacer()
                    if !state.midiDestinations.isEmpty {
                        SayrGlassActionButton(title: "Enviar MTS SysEx", icon: "paperplane.fill", accent: SayrVisualPalette.brass, prominent: true) {
                            state.sendLiveMTSSysExOverCoreMIDI()
                        }
                    }
                    SayrGlassActionButton(title: "Exportar .syx", icon: "arrow.up.doc", accent: SayrVisualPalette.cyan) {
                        state.exportMTSBulkDumpSysEx()
                    }
                }
            }

            SayrConsoleDeck(title: "PERFIL DE ENTRADA & CADEIAS RECOMENDADAS", accent: SayrVisualPalette.brass) {
                VStack(alignment: .leading, spacing: 12) {
                    SayrGlassSegmentedBar(
                        options: profiles,
                        selection: Binding(
                            get: { profiles.firstIndex(of: state.inputProfile) ?? 0 },
                            set: { state.inputProfile = profiles[$0] }
                        ),
                        accent: SayrVisualPalette.brass
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        Text("1. Oud Real -> SayrOudRigAUv3 (aufx/soud) -> SayrBodyAUv3 (aufx/sbdy) -> SayrTapeAUv3 (aufx/stpe)")
                        Text("2. Teclado 12-TET -> SayrRetunerAUv3 (aumi/sret) -> SayrAUv3 (aumu/s24t) ou SayrOpticAUv3 (aumu/sopt)")
                        Text("3. Modulação Física -> SayrKinetixAUv3 (aumi/sknx) -> qualquer synth MPE/CC74 da DAW")
                    }
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(SayrVisualPalette.muted)
                }
            }
        }
    }

    private func signalNode(title: String, sub: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                SayrPulseLED(color: color, active: true, size: 5)
                Text(title)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(SayrVisualPalette.ink)
                    .lineLimit(1)
            }
            Text(sub)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(SayrVisualPalette.muted)
                .lineLimit(1)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SayrVisualPalette.elevated, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(color.opacity(0.35), lineWidth: 1))
    }

    // MARK: - Tab 3: Cofre SharedVault

    private var vaultView: some View {
        VStack(alignment: .leading, spacing: 16) {
            SayrStudioHeaderBar(
                title: "COFRE SHAREDVAULT · ESCALAS, IRS & SNAPSHOTS",
                subtitle: state.sharedVaultDirectory.path,
                badgeText: "\(state.vaultFiles.count) ITENS",
                ledColor: SayrVisualPalette.emerald
            ) {
                HStack(spacing: 8) {
                    SayrGlassActionButton(title: "Importar IR .wav", icon: "waveform.badge.plus", accent: SayrVisualPalette.brass, prominent: true) {
                        state.importIRWavFile()
                    }
                    SayrGlassActionButton(title: "Importar .scl", icon: "doc.badge.plus", accent: SayrVisualPalette.cyan) {
                        state.importScalaFile()
                    }
                    SayrGlassActionButton(title: "Finder", icon: "folder", accent: SayrVisualPalette.muted) {
                        state.openVaultInFinder()
                    }
                }
            }

            SayrStudioCard(title: "SNAPSHOT MTS-ESP ATIVO", accent: SayrVisualPalette.emerald) {
                HStack {
                    SayrPulseLED(color: SayrVisualPalette.emerald, active: true, size: 7)
                    Text(state.activeSnapshotSummary)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.ink)
                    Spacer()
                    SayrGlassActionButton(title: "Atualizar", icon: "arrow.clockwise", accent: SayrVisualPalette.emerald) {
                        state.refreshVault()
                    }
                }
            }

            SayrStudioCard(title: "ARQUIVOS NO SHAREDVAULT", accent: SayrVisualPalette.cyan) {
                if state.vaultFiles.isEmpty {
                    Text("Nenhum arquivo encontrado no cofre.")
                        .foregroundStyle(SayrVisualPalette.muted)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 8)], spacing: 8) {
                        ForEach(state.vaultFiles, id: \.self) { file in
                            HStack(spacing: 8) {
                                Image(systemName: file.hasSuffix(".json") ? "doc.text" : (file.hasSuffix(".wav") ? "waveform" : "folder"))
                                    .foregroundStyle(SayrVisualPalette.brass)
                                Text(file)
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(SayrVisualPalette.ink)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(8)
                            .background(SayrVisualPalette.elevated, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(SayrVisualPalette.line, lineWidth: 1))
                        }
                    }
                }
            }
        }
    }

    // MARK: - Tab 4: 4 Plugins Core AUv3

    private var pluginsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            SayrStudioHeaderBar(
                title: "RACK CORE (4 PLUGINS AUV3) & INTEGRAÇÃO DREAM SUITE",
                subtitle: "Integrador microtonal MTS-ESP para os 4 plugins Core e sincronização automática com Sayr Dream Suite",
                badgeText: auHost.loadedPlugin != nil ? "HOST ATIVO" : "4/4 CORE",
                ledColor: SayrVisualPalette.emerald
            ) {
                HStack(spacing: 8) {
                    if auHost.loadedPlugin != nil {
                        SayrGlassActionButton(
                            title: auHost.isFloatingWindow ? "Acoplar" : "Janela",
                            icon: auHost.isFloatingWindow ? "rectangle.inset.filled" : "macwindow.on.rectangle",
                            accent: SayrVisualPalette.cyan
                        ) {
                            if auHost.isFloatingWindow { auHost.dockInline() } else { auHost.openFloatingPanel() }
                        }
                        SayrGlassActionButton(title: "Fechar Plugin", icon: "xmark", accent: SayrVisualPalette.micro) {
                            auHost.unload()
                        }
                    }
                    SayrGlassActionButton(title: "Registrar 4 AUv3s", icon: "checkmark.seal", accent: SayrVisualPalette.brass, prominent: true) {
                        state.registerPluginsWithPluginKit()
                    }
                }
            }

            // Live Embedded AUv3 Audition Stage
            if let activePlugin = auHost.loadedPlugin {
                SayrStudioCard(
                    title: "PALCO DE AUDIÇÃO AUV3 AO VIVO · \(activePlugin.displayName.uppercased())",
                    accent: SayrVisualPalette.brass,
                    trailingText: activePlugin.fourCC
                ) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            SayrPulseLED(color: auHost.hostedViewController != nil ? SayrVisualPalette.emerald : SayrVisualPalette.amber, active: true, size: 6)
                            Text(auHost.hostStatus)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(SayrVisualPalette.muted)
                            Spacer()
                            if activePlugin.auType == "aumu" {
                                HStack(spacing: 6) {
                                    ForEach(state.activeOctaveDegrees().prefix(5)) { deg in
                                        SayrGlassActionButton(title: deg.label, accent: SayrVisualPalette.brass) {
                                            auHost.triggerTestSound(midiNote: UInt8(deg.midiNote), hz: deg.hz)
                                        }
                                    }
                                }
                            } else if activePlugin.auType == "aufx" {
                                HStack(spacing: 8) {
                                    SayrGlassTogglePill(label: "Drone Feed FX", isOn: $auHost.fxFeedDroneEnabled, accent: SayrVisualPalette.brass, icon: "waveform")
                                    SayrGlassActionButton(title: "Pulso Acústico", icon: "bolt.fill", accent: SayrVisualPalette.cyan, prominent: true) {
                                        let deg = state.activeOctaveDegrees().first
                                        auHost.triggerTestSound(midiNote: 60, hz: deg?.hz ?? 261.62556)
                                    }
                                }
                            } else {
                                SayrLiveStatusPill(label: "MIDI FX AO VIVO", color: SayrVisualPalette.micro)
                            }
                        }

                        if let vc = auHost.hostedViewController {
                            if auHost.isFloatingWindow {
                                VStack(spacing: 10) {
                                    Image(systemName: "macwindow.on.rectangle")
                                        .font(.system(size: 28))
                                        .foregroundStyle(SayrVisualPalette.brass)
                                    Text("\(activePlugin.displayName) aberto em janela flutuante.")
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(SayrVisualPalette.ink)
                                    SayrGlassActionButton(title: "Acoplar no Rack", icon: "rectangle.inset.filled", accent: SayrVisualPalette.brass, prominent: true) {
                                        auHost.dockInline()
                                    }
                                }
                                .frame(maxWidth: .infinity, minHeight: 160)
                            } else {
                                AUv3ViewControllerHost(viewController: vc)
                                    .id(activePlugin.id)
                                    .frame(minHeight: 580, idealHeight: 640, maxHeight: 720)
                            }
                        } else if auHost.isLoading {
                            HStack(spacing: 10) {
                                ProgressView().controlSize(.small)
                                Text("Carregando interface gráfica XPC do plugin AUv3...")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(SayrVisualPalette.muted)
                            }
                            .frame(maxWidth: .infinity, minHeight: 160)
                        }
                    }
                }
            }

            VStack(spacing: 10) {
                ForEach(ProductionHubState.plugins) { plugin in
                    let embedded = state.isPluginEmbedded(plugin.bundleName)
                    let auvalRes = state.auvalResults[plugin.id]
                    let isLoaded = auHost.loadedPlugin?.id == plugin.id
                    HStack(alignment: .center, spacing: 12) {
                        SayrPulseLED(
                            color: isLoaded ? SayrVisualPalette.cyan : (embedded ? SayrVisualPalette.emerald : SayrVisualPalette.amber),
                            active: embedded || isLoaded,
                            size: 7
                        )
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 8) {
                                Text(plugin.displayName)
                                    .font(.system(size: 12.5, weight: .bold, design: .serif))
                                    .foregroundStyle(isLoaded ? SayrVisualPalette.brass : SayrVisualPalette.ink)
                                Text(plugin.role.uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(SayrVisualPalette.brassSoft, in: Capsule())
                                    .foregroundStyle(SayrVisualPalette.brass)
                                Text(plugin.fourCC)
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(SayrVisualPalette.cyan)
                            }
                            Text(plugin.detail)
                                .font(.system(size: 10.5))
                                .foregroundStyle(SayrVisualPalette.muted)
                        }
                        Spacer()
                        if let res = auvalRes {
                            SayrLiveStatusPill(
                                label: res.passed ? "AUVAL PASS" : "AUVAL FAIL",
                                color: res.passed ? SayrVisualPalette.emerald : SayrVisualPalette.ruby
                            )
                        }
                        SayrGlassActionButton(
                            title: isLoaded ? "Fechar" : "Abrir ao Vivo",
                            icon: isLoaded ? "xmark" : "play.fill",
                            accent: isLoaded ? SayrVisualPalette.micro : SayrVisualPalette.brass,
                            prominent: true
                        ) {
                            if isLoaded {
                                auHost.unload()
                            } else {
                                auHost.load(plugin: plugin)
                            }
                        }
                        SayrGlassActionButton(
                            title: state.runningAuvalId == plugin.id ? "..." : "auval",
                            accent: SayrVisualPalette.cyan
                        ) {
                            if state.runningAuvalId == nil {
                                state.runAuvalForPlugin(plugin)
                            }
                        }
                    }
                    .padding(12)
                    .background(
                        LinearGradient(
                            colors: [SayrVisualPalette.elevated.opacity(isLoaded ? 0.92 : 0.78), SayrVisualPalette.panel.opacity(0.68)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(isLoaded ? SayrVisualPalette.brass : SayrVisualPalette.line, lineWidth: isLoaded ? 1.4 : 1)
                    )
                }
            }

            // Optional Companion Integration Card for Sayr Dream Suite.app
            SayrStudioCard(
                title: "INTEGRAÇÃO OPCIONAL · SAYR DREAM SUITE (APP SEPARADO)",
                accent: SayrVisualPalette.micro,
                trailingText: state.dreamSuiteAppURL() != nil ? "DETECTADO" : "MODULAR"
            ) {
                HStack(spacing: 12) {
                    if let url = Bundle.main.url(forResource: "dream-suite-emblem", withExtension: "png"),
                       let nsImg = NSImage(contentsOf: url) {
                        Image(nsImage: nsImg)
                            .resizable()
                            .interpolation(.high)
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 32, height: 32)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    } else {
                        SayrPulseLED(color: state.dreamSuiteAppURL() != nil ? SayrVisualPalette.emerald : SayrVisualPalette.micro, active: true, size: 7)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Sayr Tape · Sayr Kinetix · Sayr Body · Sayr Optic")
                            .font(.system(size: 12, weight: .bold, design: .serif))
                            .foregroundStyle(SayrVisualPalette.ink)
                        Text("Distribuídos no app independente Sayr Dream Suite.app. Toda afinação publicada neste Hub via MTS-ESP/SharedVault sincroniza automaticamente com a Dream Suite quando instalada.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(SayrVisualPalette.muted)
                    }
                    Spacer()
                    if state.dreamSuiteAppURL() != nil {
                        SayrGlassActionButton(title: "Abrir Dream Suite", icon: "sparkles", accent: SayrVisualPalette.micro, prominent: true) {
                            state.openDreamSuiteApp()
                        }
                    }
                }
            }
        }
    }
}

@main
struct SayrProductionHubApp: App {
    var body: some Scene {
        WindowGroup("Sayr Production Hub") {
            ProductionHubContentView()
        }
        .defaultSize(width: 1040, height: 700)
    }
}
