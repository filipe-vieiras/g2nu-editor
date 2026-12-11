import G2NuKit
import SwiftUI

// MARK: - Restaurar patches de um backup

struct RestoreSheet: View {
    @Environment(PedalController.self) private var controller
    @Environment(\.dismiss) private var dismiss
    /// Backup a selecionar ao abrir (nil = originais, se existirem).
    let initialURL: URL?

    @LocalState private var items: [BackupStore.Item] = []
    @LocalState private var selectedURL: URL?
    @LocalState private var file: PatchFile?
    @LocalState private var loadError: String?
    @LocalState private var chosen: Set<Int> = []
    @LocalState private var showImporter = false
    @LocalState private var confirm = false
    @LocalState private var started = false

    private var source: [Int: Patch] { file?.slotPatches ?? [:] }
    private var current: [Int: Patch] { controller.storedSlots }
    private var differing: [Int] { file?.differences(from: current) ?? [] }
    private var sourceTitle: String { items.first { $0.url == selectedURL }?.title ?? selectedURL?.lastPathComponent ?? "" }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Restaurar patches")).font(.title2.weight(.semibold))
            Text(L("Escolha um backup e marque os patches que devem voltar para a pedaleira. Antes de gravar, o app guarda uma cópia do estado atual, então dá para desfazer depois."))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Picker(L("Backup"), selection: Binding(get: { selectedURL }, set: { select($0) })) {
                    ForEach(items) { Text($0.title).tag(Optional($0.url)) }
                    if let u = selectedURL, !items.contains(where: { $0.url == u }) {
                        Text(u.lastPathComponent).tag(Optional(u))
                    }
                }
                Button(L("Outro arquivo…")) { showImporter = true }
            }

            if let loadError {
                Text(loadError).foregroundStyle(.red)
            } else if file != nil {
                HStack {
                    Text(differing.isEmpty
                         ? L("Todos os patches deste backup são iguais aos da pedaleira.")
                         : L("%ld patch(es) diferente(s) do que está na pedaleira.", differing.count))
                        .font(.callout)
                    Spacer()
                    Button(L("Marcar diferentes")) { chosen = Set(differing) }
                    Button(L("Todos")) { chosen = Set(source.keys) }
                    Button(L("Nenhum")) { chosen = [] }
                }
                .controlSize(.small)
                List {
                    ForEach(source.keys.sorted(), id: \.self) { slot in
                        row(slot)
                    }
                }
                .frame(minHeight: 300)
            }

            if let prog = controller.restoreProgress {
                ProgressView(value: Double(prog.done), total: Double(prog.total)) {
                    Text(L("Gravando %ld/%ld… não desconecte a pedaleira.", prog.done, prog.total)).font(.callout)
                }
            } else if started, let result = controller.lastRestoreResult {
                Label(result, systemImage: result.contains(L("Não conferiram")) || result.contains(L("interrompida")) ? "exclamationmark.triangle" : "checkmark.circle")
                    .foregroundStyle(result.contains(L("Não conferiram")) || result.contains(L("interrompida")) ? .orange : .green)
            }

            HStack {
                if !controller.canExportBackup {
                    Text(L("Aguarde a lista de patches terminar de carregar.")).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(started && controller.restoreProgress == nil ? L("Fechar") : L("Cancelar"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .disabled(controller.restoreProgress != nil)
                Button(L("Restaurar %ld patch(es)…", chosen.count)) { confirm = true }
                    .keyboardShortcut(.defaultAction)
                    .disabled(chosen.isEmpty || controller.isBusy || !controller.canExportBackup)
            }
        }
        .padding(20)
        .frame(width: 600, height: 600)
        .onAppear(perform: reloadItems)
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { select(url) }
        }
        .confirmationDialog(L("Restaurar %ld patch(es)?", chosen.count), isPresented: $confirm) {
            Button(L("Restaurar"), role: .destructive) {
                started = true
                let list = chosen.sorted().compactMap { s in source[s].map { (slot: s, patch: $0) } }
                controller.restore(list, from: sourceTitle)
            }
        } message: {
            Text(L("Os patches marcados serão substituídos na pedaleira pelos do backup \"%@\". Uma cópia do estado atual será guardada antes.", sourceTitle))
        }
    }

    private func row(_ slot: Int) -> some View {
        let differs = current[slot] != source[slot]
        return Toggle(isOn: Binding(get: { chosen.contains(slot) }, set: { on in
            if on { chosen.insert(slot) } else { chosen.remove(slot) }
        })) {
            HStack(spacing: 8) {
                Text(PedalController.label(slot)).monospaced().foregroundStyle(.secondary)
                Text(source[slot]?.name ?? "").monospaced().frame(width: 90, alignment: .leading)
                if differs {
                    Image(systemName: "arrow.left").foregroundStyle(.secondary).font(.caption)
                    Text(L("agora: %@", current[slot]?.name ?? "?")).foregroundStyle(.orange).font(.callout)
                } else {
                    Text(L("igual ao atual")).foregroundStyle(.tertiary).font(.callout)
                }
            }
        }
        .toggleStyle(.checkbox)
    }

    private func reloadItems() {
        items = controller.backups.allItems()
        let start = initialURL ?? items.first { $0.kind == .originals }?.url ?? items.first?.url
        select(start)
    }

    private func select(_ url: URL?) {
        selectedURL = url
        file = nil
        loadError = nil
        chosen = []
        guard let url else { return }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let f = try controller.backups.load(url)
            if f.slotPatches.isEmpty {
                loadError = L("Este arquivo não tem patches com número (A0–J9). Para um patch avulso use Arquivo › Abrir patch…")
            } else {
                file = f
                chosen = Set(f.differences(from: current))
            }
        } catch {
            loadError = L("Não foi possível ler o arquivo: %@", error.localizedDescription)
        }
    }
}

// MARK: - Padrão de fábrica

struct FactoryResetSheet: View {
    @Environment(PedalController.self) private var controller
    @Environment(\.dismiss) private var dismiss

    enum Step: Equatable { case intro, waiting, done }
    @LocalState private var step: Step = .intro
    @LocalState private var before: PatchFile?
    @LocalState private var beforeURL: URL?
    @LocalState private var startGeneration = 0
    @LocalState private var unchanged = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(L("Voltar ao padrão de fábrica"), systemImage: "arrow.counterclockwise.circle")
                .font(.title2.weight(.semibold))
            switch step {
            case .intro: intro
            case .waiting: waiting
            case .done: done
            }
        }
        .padding(22)
        .frame(width: 560)
        .onChange(of: controller.listGeneration) { _, gen in
            guard step == .waiting, gen > startGeneration else { return }
            checkAfterReset()
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedStringKey(L("Os sons de fábrica ficam guardados nos bancos de preset (00–99), que só a própria pedaleira consegue copiar de volta para os bancos A–J. Isso se chama ALL INITIALIZE e substitui **todos** os 100 patches de usuário.")))
                .fixedSize(horizontal: false, vertical: true)
            Text(L("Antes de começar, o app guarda uma cópia dos seus patches atuais. Depois da inicialização, você pode trazer de volta só os que quiser."))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if controller.backups.hasFactory {
                GroupBox {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L("Só alguns patches?")).font(.headline)
                            Text(L("O app já tem uma cópia dos patches de fábrica. Dá para restaurar só os patches escolhidos, sem apagar os outros e sem mexer na pedaleira."))
                                .font(.callout).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Button(L("Escolher patches…")) {
                            let url = controller.backups.factoryURL
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                controller.restoreRequest = .init(url: url)
                            }
                        }
                    }
                    .padding(4)
                }
            }

            HStack {
                if !controller.canExportBackup {
                    Text(controller.connection == .disconnected ? L("Conecte a pedaleira para começar.") : L("Aguarde a lista de patches terminar de carregar."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(L("Cancelar"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L("Guardar cópia e continuar")) { begin() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!controller.canExportBackup || controller.isBusy)
            }
        }
    }

    private var waiting: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let beforeURL {
                Label(L("Cópia dos seus patches guardada (%@).", beforeURL.lastPathComponent), systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            Text(L("Agora, na pedaleira:")).font(.headline)
            VStack(alignment: .leading, spacing: 8) {
                stepRow(1, L("Desligue a pedaleira: tire o cabo USB do Mac (se ela estiver com pilhas ou fonte, coloque o POWER em OFF)."))
                stepRow(2, L("Segure a tecla STORE/SWAP."))
                stepRow(3, L("Sem soltar, ligue de novo: conecte o cabo USB (ou coloque o POWER em ON)."))
                stepRow(4, L("Quando o visor pedir confirmação, aperte STORE/SWAP mais uma vez. Para desistir, aperte a tecla de ritmo ▶/■."))
            }
            Divider()
            HStack(spacing: 10) {
                if controller.connection == .disconnected {
                    ProgressView().controlSize(.small)
                    Text(L("Pedaleira desconectada. Aguardando ela voltar…"))
                } else if controller.isLoadingList {
                    ProgressView().controlSize(.small)
                    Text(L("Lendo os patches…"))
                } else {
                    Image(systemName: "hourglass")
                    Text(L("Aguardando a inicialização. O app lê a pedaleira sozinho quando ela voltar."))
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)

            if unchanged {
                Text(L("A pedaleira voltou, mas os patches são iguais aos de antes: parece que a inicialização não foi confirmada. Tente de novo. Se os seus patches já eram os de fábrica, você pode guardá-los como cópia de fábrica."))
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                if unchanged {
                    Button(L("Guardar os atuais como cópia de fábrica")) {
                        if controller.saveCurrentAsFactory() { step = .done }
                    }
                }
                Spacer()
                Button(L("Fechar"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
        }
    }

    private var done: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(L("Pronto! Os patches A0–J9 estão no padrão de fábrica."), systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundStyle(.green)
            Text(L("O app guardou uma cópia dos patches de fábrica. Na próxima vez, dá para voltar só alguns patches ao padrão sem apagar os outros."))
                .fixedSize(horizontal: false, vertical: true)
            if beforeURL != nil {
                Text(L("Quer trazer de volta alguns dos seus patches antigos? Eles estão na cópia feita antes da inicialização."))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                if let beforeURL {
                    Button(L("Trazer patches antigos…")) {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            controller.restoreRequest = .init(url: beforeURL)
                        }
                    }
                }
                Button(L("Concluir")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func stepRow(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(n)")
                .font(.callout.weight(.bold))
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.accentColor.opacity(0.18)))
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func begin() {
        guard let url = controller.autoBackup(note: "Antes do padrão de fábrica"),
              let file = try? controller.backups.load(url) else {
            controller.report(L("Não foi possível guardar a cópia de segurança; a restauração de fábrica foi cancelada."))
            return
        }
        before = file
        beforeURL = url
        startGeneration = controller.listGeneration
        unchanged = false
        step = .waiting
    }

    private func checkAfterReset() {
        guard let before, let now = controller.exportBackup() else { return }
        if now.samePatches(as: before) {
            unchanged = true
            startGeneration = controller.listGeneration
        } else if controller.saveCurrentAsFactory() {
            step = .done
        }
    }
}
