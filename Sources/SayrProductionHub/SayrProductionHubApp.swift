import SwiftUI
import AppKit
import Foundation
import UniformTypeIdentifiers

// MARK: - Sayr Production Hub (App Hospedeiro Enxuto dos 8 Plugins AUv3 · ADR-003)

enum ProductionHubTab: String, CaseIterable, Identifiable {
    case tuning = "Mestre Microtonal"
    case bridge = "Ponte DAW & MPE"
    case vault = "Cofre SharedVault"
    case plugins = "8 Plugins AUv3"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .tuning: return "tuningfork"
        case .bridge: return "cable.connector"
        case .vault: return "tray.full"
        case .plugins: return "puzzlepiece.extension"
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
        HubPluginSpec(bundleName: "SayrOudRigAUv3.appex", displayName: "Sayr Oud Real Rig", role: "Audio FX", auType: "aufx", auSubtype: "soud", fourCC: "aufx / soud / Sayr", detail: "De-Piezo, Jawari, Harmonizer 24-TET de 2 vozes e Audio-to-MPE"),
        HubPluginSpec(bundleName: "SayrTapeAUv3.appex", displayName: "Sayr Tape (Dream Suite)", role: "Audio FX", auType: "aufx", auSubtype: "stpe", fourCC: "aufx / stpe / Sayr", detail: "Live Tape Looper polimétrico de Iqa' (10/8, 9/8, 7/8, 10/16) e varispeed 24-TET"),
        HubPluginSpec(bundleName: "SayrBodyAUv3.appex", displayName: "Sayr Body (Dream Suite)", role: "Audio FX", auType: "aufx", auSubtype: "sbdy", fourCC: "aufx / sbdy / Sayr", detail: "Ressonador modal acústico com Pitch Lock e exportação de IR ao SharedVault"),
        HubPluginSpec(bundleName: "SayrKinetixAUv3.appex", displayName: "Sayr Kinetix (Dream Suite)", role: "MIDI FX", auType: "aumi", auSubtype: "sknx", fourCC: "aumi / sknx / Sayr", detail: "Gerador físico MIDI-MPE/CC74 com Audio-Driven Physics"),
        HubPluginSpec(bundleName: "SayrOpticAUv3.appex", displayName: "Sayr Optic (Dream Suite)", role: "Instrumento", auType: "aumu", auSubtype: "sopt", fourCC: "aumu / sopt / Sayr", detail: "Síntese aditiva microtonal + Sidechain Spectral Filter de 16 bandas")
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

    @Published var selectedTab: ProductionHubTab = .tuning
    @Published var selectedMaqamId: String = "rast"
    @Published var selectedRootOffset: Int = 0
    @Published var selectedTemperament: String = "cairo"
    @Published var a4Hz: Double = 440.0
    @Published var customScalaName: String? = nil
    @Published var customScalaCents: [Double] = []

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

    init() {
        isLibMTSActive = mtsMaster.registerIfAvailable()
        mtsClientsCount = mtsMaster.connectedClients()
        refreshMIDIDestinations()
        refreshVault()
        publishTuningToSharedVault()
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
        let maqam = Self.maqamat.first(where: { $0.id == selectedMaqamId }) ?? Self.maqamat[0]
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
        let maqam = Self.maqamat.first(where: { $0.id == selectedMaqamId }) ?? Self.maqamat[0]
        let uniqueSemis = Array(Set(maqam.intervals24.map { Int(floor(Double($0) / 2.0)) })).sorted()
        for (idx, semi) in uniqueSemis.enumerated() {
            let m = min(127, baseMidi + semi)
            let f = freqs[m]
            let f12 = a4Hz * pow(2.0, (Double(m) - 69.0) / 12.0)
            let cents = (f12 > 0 && f > 0) ? 1200.0 * log2(f / f12) : 0.0
            let pcName = Self.noteNames12[m % 12]
            out.append(HubDegreePreview(id: idx, midiNote: m, label: pcName, hz: f, centsFrom12: cents))
        }
        return out
    }

    func updateDrone() {
        let freqs = compute128NoteFrequencies()
        let rootMidi = max(0, min(127, 48 + selectedRootOffset))
        audioEngine.setDrone(enabled: droneEnabled, rootHz: freqs[rootMidi], gain: droneGain)
    }

    func auditionDegree(_ deg: HubDegreePreview) {
        audioEngine.pluckPreview(hz: deg.hz)
    }

    func publishTuningToSharedVault(labelOverride: String? = nil) {
        let dir = sharedVaultDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let maqamName = customScalaName ?? (Self.maqamat.first(where: { $0.id == selectedMaqamId })?.name ?? selectedMaqamId)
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

    var body: some View {
        NavigationSplitView {
            List(ProductionHubTab.allCases, selection: $state.selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.symbol)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        } detail: {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        switch state.selectedTab {
                        case .tuning: tuningView
                        case .bridge: bridgeView
                        case .vault: vaultView
                        case .plugins: pluginsView
                        }
                    }
                    .padding(22)
                }
                Divider()
                HStack(spacing: 12) {
                    Circle()
                        .fill(state.isLibMTSActive ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(state.statusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    Text(state.isLibMTSActive ? "MTS-ESP Master (\(state.mtsClientsCount) clientes)" : "SharedVault Live (8 AUv3s)")
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
        .preferredColorScheme(.dark)
        .frame(minWidth: 900, minHeight: 620)
    }

    private var tuningView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Mestre Microtonal (MTS-ESP & SharedVault)")
                        .font(.title2.bold())
                    Text("Publica a tabela de 128 notas em tempo real para os 8 plugins AUv3 e para synths compatíveis com ODDSound MTS-ESP na DAW.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let scl = state.customScalaName {
                    Button("Sair do Scala: \(scl)") { state.clearCustomScala() }
                        .controlSize(.small)
                }
            }

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow {
                    Text("Maqam").fontWeight(.semibold)
                    Picker("", selection: $state.selectedMaqamId) {
                        ForEach(ProductionHubState.maqamat) { m in
                            Text(m.name).tag(m.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 220)
                    .onChange(of: state.selectedMaqamId) { _, _ in
                        state.customScalaName = nil
                        state.customScalaCents = []
                        state.publishTuningToSharedVault()
                    }
                }
                GridRow {
                    Text("Tônica (Qarar)").fontWeight(.semibold)
                    Picker("", selection: $state.selectedRootOffset) {
                        ForEach(ProductionHubState.roots, id: \.offset) { r in
                            Text(r.label).tag(r.offset)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 220)
                    .onChange(of: state.selectedRootOffset) { _, _ in state.publishTuningToSharedVault() }
                }
                GridRow {
                    Text("Temperamento").fontWeight(.semibold)
                    Picker("", selection: $state.selectedTemperament) {
                        ForEach(ProductionHubState.temperaments, id: \.id) { t in
                            Text(t.label).tag(t.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 240)
                    .onChange(of: state.selectedTemperament) { _, _ in state.publishTuningToSharedVault() }
                }
                GridRow {
                    Text("Diapasão A4").fontWeight(.semibold)
                    HStack {
                        Slider(value: $state.a4Hz, in: 415...446, step: 1)
                            .frame(width: 190)
                            .onChange(of: state.a4Hz) { _, _ in state.publishTuningToSharedVault() }
                        Text("\(Int(state.a4Hz)) Hz").monospacedDigit()
                    }
                }
            }

            HStack(spacing: 10) {
                Button("Publicar MTS-ESP") { state.publishTuningToSharedVault() }
                    .buttonStyle(.borderedProminent)
                Button("Importar .sayrpack.json...") { state.importSayrPackFile() }
                Button("Importar Scala .scl...") { state.importScalaFile() }
                Button("Exportar Scala .scl...") { state.exportScalaFile() }
            }

            GroupBox("Audição Microtonal & Drone Modal (Referência Acústica ao Vivo)") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        Toggle("Drone Modal (Qarar + 5ª)", isOn: $state.droneEnabled)
                            .toggleStyle(.switch)
                        Slider(value: $state.droneGain, in: 0.05...0.45)
                            .frame(width: 140)
                        Spacer()
                        Text("Clique nos graus para ouvir a frequência exata da tabela MTS-ESP")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 8) {
                        ForEach(state.activeOctaveDegrees()) { deg in
                            Button {
                                state.auditionDegree(deg)
                            } label: {
                                VStack(spacing: 3) {
                                    Text(deg.label).font(.headline)
                                    Text(String(format: "%.1f Hz", deg.hz)).font(.caption2.monospacedDigit())
                                    Text(String(format: "%+.0fc", deg.centsFrom12))
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(abs(deg.centsFrom12) > 15 ? .yellow : .secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                .padding(6)
            }

            Divider()
            Text("Trilhas .sayrpack/v3 (8 Presets de Produção & Estudo)")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 10)], spacing: 10) {
                ForEach(ProductionHubState.trails) { trail in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(trail.title).font(.subheadline.bold())
                        Text(trail.detail).font(.caption).foregroundStyle(.secondary)
                        Button("Aplicar & Sincronizar AUv3s") {
                            state.applyTrail(trail)
                        }
                        .controlSize(.small)
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    private var bridgeView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Ponte Instrumento Real (Audio-to-MPE & CoreMIDI)")
                .font(.title2.bold())
            Text("Envie a tabela MTS Bulk Dump (408 bytes) diretamente via CoreMIDI para synths externos ou barramentos IAC da DAW, ou exporte como arquivo .syx.")
                .foregroundStyle(.secondary)

            GroupBox("Saída CoreMIDI Live (MTS Bulk Dump 408 bytes)") {
                HStack(spacing: 12) {
                    if state.midiDestinations.isEmpty {
                        Text("Nenhuma porta CoreMIDI detectada (ative IAC Driver no Audio MIDI Setup).")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Destino MIDI", selection: $state.selectedMIDIDestinationId) {
                            ForEach(state.midiDestinations) { dest in
                                Text(dest.name).tag(dest.id)
                            }
                        }
                        .frame(width: 280)
                    }
                    Button("Atualizar Portas") { state.refreshMIDIDestinations() }
                    Button("Enviar MTS SysEx ao Vivo") { state.sendLiveMTSSysExOverCoreMIDI() }
                        .buttonStyle(.borderedProminent)
                        .disabled(state.midiDestinations.isEmpty)
                }
                .padding(6)
            }

            Picker("Perfil de Entrada do Instrumento Real", selection: $state.inputProfile) {
                Text("Piezo / Fishman Blend").tag("Piezo / Fishman Blend")
                Text("Microfone Acústico").tag("Microfone Acústico")
                Text("Guitarra Elétrica").tag("Guitarra Elétrica")
                Text("Linha / Preamp").tag("Linha / Preamp")
            }
            .pickerStyle(.segmented)

            HStack(spacing: 12) {
                Button("Exportar MTS Bulk Dump (.syx · 408 bytes)") {
                    state.exportMTSBulkDumpSysEx()
                }
                Button("Exportar Scala (.scl)") {
                    state.exportScalaFile()
                }
            }

            GroupBox("Cadeias Recomendadas na DAW (Logic Pro · Reaper · Ableton Live)") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("1. Oud Real -> SayrOudRigAUv3 (aufx/soud) -> SayrBodyAUv3 (aufx/sbdy) -> SayrTapeAUv3 (aufx/stpe)")
                    Text("2. Teclado 12-TET -> SayrRetunerAUv3 (aumi/sret) -> SayrAUv3 (aumu/s24t) ou SayrOpticAUv3 (aumu/sopt)")
                    Text("3. Modulação Física -> SayrKinetixAUv3 (aumi/sknx) -> qualquer synth MPE/CC74 da DAW")
                }
                .font(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
            }
        }
    }

    private var vaultView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Cofre SharedVault (Escalas, IRs & Presets Compartilhados)")
                .font(.title2.bold())
            Text("Snapshot ativo: \(state.activeSnapshotSummary)")
                .font(.callout.bold())
            Text(state.sharedVaultDirectory.path)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button("Importar IR Acústico (.wav)...") { state.importIRWavFile() }
                    .buttonStyle(.borderedProminent)
                Button("Importar Escala Scala (.scl)...") { state.importScalaFile() }
                Button("Atualizar Lista") { state.refreshVault() }
                Button("Abrir no Finder") { state.openVaultInFinder() }
            }

            GroupBox("Arquivos no SharedVault (\(state.vaultFiles.count))") {
                if state.vaultFiles.isEmpty {
                    Text("Nenhum arquivo encontrado no cofre.")
                        .foregroundStyle(.secondary)
                        .padding(8)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(state.vaultFiles, id: \.self) { file in
                            Text(file).font(.caption.monospaced())
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
                }
            }
        }
    }

    private var pluginsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rack & Diagnóstico dos 8 Plugins AUv3")
                        .font(.title2.bold())
                    Text("Valide cada extensão diretamente via auval ou atualize o registro no macOS via pluginkit.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Registrar 8 AUv3s (pluginkit)") {
                    state.registerPluginsWithPluginKit()
                }
                .buttonStyle(.borderedProminent)
            }

            ForEach(ProductionHubState.plugins) { plugin in
                let embedded = state.isPluginEmbedded(plugin.bundleName)
                let auvalRes = state.auvalResults[plugin.id]
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 10) {
                        Image(systemName: embedded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(embedded ? .green : .orange)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 8) {
                                Text(plugin.displayName).font(.subheadline.bold())
                                Text(plugin.role).font(.caption).foregroundStyle(.secondary)
                                Text(plugin.fourCC).font(.caption.monospaced()).foregroundStyle(.secondary)
                            }
                            Text(plugin.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let res = auvalRes {
                            Text(res.passed ? "auval PASS" : "auval FAIL")
                                .font(.caption.bold())
                                .foregroundStyle(res.passed ? .green : .red)
                        }
                        Button(state.runningAuvalId == plugin.id ? "Validando..." : "Validar auval") {
                            state.runAuvalForPlugin(plugin)
                        }
                        .controlSize(.small)
                        .disabled(state.runningAuvalId != nil)
                    }
                }
                .padding(10)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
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
        .defaultSize(width: 960, height: 660)
    }
}
