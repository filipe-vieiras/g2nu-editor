import G2NuKit
import SwiftUI

struct ContentView: View {
    @Environment(PedalController.self) private var controller
    @Environment(\.openWindow) private var openWindow
    @AppStorage("welcomeSeen") private var welcomeSeen = false
    @LocalState private var search = ""
    @LocalState private var exportDoc: PatchFileDocument?
    @LocalState private var exportName = ""
    @LocalState private var showExport = false
    @LocalState private var showImport = false
    @LocalState private var importChoices: [PatchFile.Entry] = []

    var body: some View {
        NavigationSplitView {
            PatchList(search: $search)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 320)
        } detail: {
            if let patch = controller.editBuffer {
                PatchEditor(patch: patch)
            } else {
                DisconnectedView()
            }
        }
        .toolbar { toolbar }
        .navigationTitle(controller.editBuffer?.name ?? "G2Nu Editor")
        .navigationSubtitle(subtitle)
        .fileExporter(isPresented: $showExport, document: exportDoc, contentType: .json, defaultFilename: exportName) { result in
            if case .failure(let e) = result { controller.report(L("Falha ao exportar: %@", e.localizedDescription)) }
        }
        .fileImporter(isPresented: $showImport, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let file = try JSONDecoder().decode(PatchFile.self, from: Data(contentsOf: url))
                if file.patches.count == 1, let p = file.patches[0].patch {
                    controller.loadIntoEditBuffer(p)
                } else {
                    importChoices = file.patches
                }
            } catch {
                controller.report(L("Arquivo inválido: %@", error.localizedDescription))
            }
        }
        .sheet(isPresented: Binding(get: { !importChoices.isEmpty }, set: { if !$0 { importChoices = [] } })) {
            ImportPickerSheet(entries: importChoices) { controller.loadIntoEditBuffer($0) }
        }
        .sheet(isPresented: Binding(get: { controller.showWelcome }, set: { controller.showWelcome = $0 })) {
            WelcomeSheet()
        }
        .sheet(item: Binding(get: { controller.restoreRequest }, set: { controller.restoreRequest = $0 })) { req in
            RestoreSheet(initialURL: req.url)
        }
        .sheet(isPresented: Binding(get: { controller.showFactoryReset }, set: { controller.showFactoryReset = $0 })) {
            FactoryResetSheet()
        }
        .onChange(of: controller.fileAction) { _, action in
            guard let action else { return }
            controller.fileAction = nil
            perform(action)
        }
        .onAppear {
            if !welcomeSeen {
                welcomeSeen = true
                controller.showWelcome = true
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup {
            Button { controller.refresh() } label: { Label(L("Atualizar"), systemImage: "arrow.clockwise") }
                .help(L("Relê o patch atual da pedaleira (⌘R)"))
                .disabled(controller.connection == .disconnected)

            Menu {
                Button(L("Exportar backup dos 100 patches…")) { controller.fileAction = .exportBackup }
                    .disabled(!controller.canExportBackup)
                Button(L("Exportar patch atual…")) { controller.fileAction = .exportPatch }
                    .disabled(controller.editBuffer == nil)
                Button(L("Abrir patch…")) { controller.fileAction = .openPatch }
                    .disabled(controller.editBuffer == nil)
                Divider()
                Button(L("Restaurar patches de um backup…")) { controller.restoreRequest = .init() }
                    .disabled(controller.connection == .disconnected)
                Button(L("Voltar ao padrão de fábrica…")) { controller.showFactoryReset = true }
                    .disabled(controller.connection == .disconnected)
                Divider()
                Button(L("Mostrar backups no Finder")) { controller.backups.revealInFinder() }
            } label: {
                Label(L("Backup"), systemImage: "externaldrive")
            }
            .help(controller.canExportBackup ? L("Backup e arquivos de patch") : L("Backup e arquivos de patch (o backup fica disponível quando a lista terminar de carregar)"))

            Button { openWindow(id: "song-pedal") } label: { Label(L("Pedal da Música"), systemImage: "music.note.list") }
                .help(L("Cria um timbre e um pedal a partir de um clipe do YouTube (⇧⌘M)"))

            Button { openWindow(id: "help") } label: { Label(L("Ajuda"), systemImage: "questionmark.circle") }
                .help(L("Abre a ajuda (⌘?)"))
        }
    }

    private func perform(_ action: PedalController.FileAction) {
        switch action {
        case .exportBackup:
            guard let f = controller.exportBackup() else {
                controller.report(L("Aguarde a lista de patches terminar de carregar para exportar o backup."))
                return
            }
            exportDoc = PatchFileDocument(file: f)
            exportName = "G2Nu-backup-\(Date.now.formatted(.iso8601.year().month().day()))"
            showExport = true
        case .exportPatch:
            guard let p = controller.editBuffer else {
                controller.report(L("Conecte a pedaleira e escolha um patch para exportar."))
                return
            }
            exportDoc = PatchFileDocument(file: PatchFile(patches: [.init(slot: controller.currentSlot, patch: p)]))
            exportName = p.name.isEmpty ? "patch" : p.name
            showExport = true
        case .openPatch:
            guard controller.editBuffer != nil else {
                controller.report(L("Conecte a pedaleira antes de abrir um patch: ele é carregado direto nela."))
                return
            }
            showImport = true
        }
    }

    private var subtitle: String {
        switch controller.connection {
        case .disconnected: L("Desconectado")
        case .connected(_, let fw):
            "G2Nu/G2.1Nu" + (fw.map { " · firmware \($0)" } ?? "") + (controller.currentSlot.map { " · patch \(PedalController.label($0))" } ?? "")
        }
    }
}

// MARK: - Lista de patches

struct PatchList: View {
    @Environment(PedalController.self) private var controller
    @Binding var search: String

    private var slots: [Int] {
        let all = Array(0..<G2NuProtocol.patchCount)
        guard !search.isEmpty else { return all }
        return all.filter { (controller.patchNames[$0] ?? "").localizedCaseInsensitiveContains(search) || PedalController.label($0).contains(search) }
    }

    var body: some View {
        List(selection: Binding(get: { controller.currentSlot }, set: { if let s = $0 { controller.selectPatch(s) } })) {
            ForEach(slots, id: \.self) { slot in
                HStack(spacing: 8) {
                    Text(PedalController.label(slot))
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Text(controller.patchNames[slot] ?? "…")
                        .foregroundStyle(controller.patchNames[slot] == nil ? .tertiary : .primary)
                    Spacer()
                    if slot == controller.currentSlot && controller.isModified {
                        Circle().fill(.orange).frame(width: 7, height: 7).help(L("Alterado, não gravado"))
                    }
                }
                .tag(slot)
            }
        }
        .searchable(text: $search, placement: .sidebar, prompt: L("Buscar patch"))
        .overlay(alignment: .bottom) {
            if controller.isLoadingList {
                let loaded = controller.patchNames.compactMap { $0 }.count
                ProgressView(value: Double(loaded), total: Double(G2NuProtocol.patchCount)) {
                    Text(L("Lendo patches… %ld/%ld", loaded, G2NuProtocol.patchCount)).font(.caption)
                }
                .padding(10)
                .background(.bar)
            }
        }
    }
}

// MARK: - Editor

struct PatchEditor: View {
    @Environment(PedalController.self) private var controller
    let patch: Patch

    var body: some View {
        ScrollView { PatchEditorContent(patch: patch) }
    }
}

struct PatchEditorContent: View {
    @Environment(PedalController.self) private var controller
    let patch: Patch

    var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                TipsBanner()
                PatchHeader(patch: patch)
                Text(L("Cadeia de efeitos")).font(.title3.weight(.semibold))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: CardFrame<EmptyView, EmptyView, EmptyView>.width, maximum: CardFrame<EmptyView, EmptyView, EmptyView>.width), spacing: 14, alignment: .top)], alignment: .leading, spacing: 12) {
                    ForEach(EffectCatalog.modules) { m in
                        ModuleCard(module: m, patch: patch, controller: controller)
                    }
                    PedalCard(patch: patch, controller: controller)
                }
                SongPedalsSection()
                    .padding(.top, 8)
                Text(controller.status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
    }
}

struct PatchHeader: View {
    @Environment(PedalController.self) private var controller
    let patch: Patch
    @LocalState private var nameDraft = ""
    @LocalState private var showStore = false
    @FocusState private var nameFocused: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text(L("Nome")).font(.caption).foregroundStyle(.secondary)
                TextField(L("Nome"), text: $nameDraft)
                    .font(.system(.title2, design: .monospaced).weight(.semibold))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 190)
                    .focused($nameFocused)
                    .onChange(of: nameDraft) { _, new in
                        let clean = Patch.sanitizeName(new)
                        if clean != new { nameDraft = clean }
                    }
                    .onSubmit { controller.setName(nameDraft) }
                    .onChange(of: nameFocused) { _, focused in if !focused { controller.setName(nameDraft) } }
                    .help(L("Até 8 caracteres ASCII. Enter para enviar à pedaleira."))
            }

            KnobView(title: "Patch Level", value: patch.level, max: 49, tint: .accentColor,
                     label: { String($0 * 2 + 2) }, hint: L("Volume geral do patch (2 a 100)."),
                     onChange: { controller.setLevel($0) })
                .fixedSize()

            Spacer()

            if controller.isModified {
                Label(L("Alterado"), systemImage: "circle.fill")
                    .labelStyle(.titleAndIcon)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            Button(L("Reverter")) { controller.revert() }
                .disabled(!controller.isModified)
                .help(L("Descarta as alterações e recarrega o patch gravado"))
            Button(L("Gravar…")) { showStore = true }
                .keyboardShortcut("s")
                .buttonStyle(.borderedProminent)
                .help(L("Grava o patch na memória da pedaleira"))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(.background.secondary))
        .onAppear { nameDraft = patch.name }
        .onChange(of: patch.name) { _, n in if !nameFocused { nameDraft = n } }
        .sheet(isPresented: $showStore) { StoreSheet(patch: patch) }
    }
}

struct StoreSheet: View {
    @Environment(PedalController.self) private var controller
    @Environment(\.dismiss) private var dismiss
    let patch: Patch
    @LocalState private var slot = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("Gravar \"%@\"", patch.name)).font(.title3.weight(.semibold))
            Picker(L("Destino"), selection: $slot) {
                ForEach(0..<G2NuProtocol.patchCount, id: \.self) { s in
                    Text("\(PedalController.label(s))  \(controller.patchNames[s] ?? "")").tag(s)
                }
            }
            Text(L("O patch %@ %@será substituído na memória da pedaleira. O app guarda uma cópia automática antes; para desfazer use Arquivo › Restaurar patches de um backup….", PedalController.label(slot), controller.patchNames[slot].map { "(\"\($0)\") " } ?? ""))
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(L("Cancelar"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L("Gravar")) {
                    controller.store(toSlot: slot)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 420)
        .onAppear { slot = controller.currentSlot ?? 0 }
    }
}

struct DisconnectedView: View {
    @Environment(PedalController.self) private var controller

    var body: some View {
        ContentUnavailableView {
            Label(L("Pedaleira não conectada"), systemImage: "cable.connector.slash")
        } description: {
            Text(controller.status)
        } actions: {
            Button(L("Tentar novamente")) { controller.connect() }
        }
    }
}

// MARK: - Importação

struct ImportPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let entries: [PatchFile.Entry]
    let onPick: (Patch) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Escolha o patch para carregar")).font(.title3.weight(.semibold))
            Text(L("Ele vai para o buffer de edição; nada é gravado até você usar \"Gravar…\"."))
                .font(.callout).foregroundStyle(.secondary)
            List(Array(entries.enumerated()), id: \.offset) { _, e in
                Button {
                    if let p = e.patch { onPick(p) }
                    dismiss()
                } label: {
                    HStack {
                        Text(e.slot.map { PedalController.label($0) } ?? "--").monospaced().foregroundStyle(.secondary)
                        Text(e.name)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(e.patch == nil)
            }
            .frame(height: 320)
            HStack { Spacer(); Button(L("Cancelar"), role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction) }
        }
        .padding(20)
        .frame(width: 380)
    }
}
