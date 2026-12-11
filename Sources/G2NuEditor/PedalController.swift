import AppKit
import Foundation
import G2NuKit
import Observation

/// Estado do editor e sincronização com a pedaleira.
///
/// Edições de knob/liga-desliga/tipo/nível vão em tempo real via SysEx 0x31.
/// Nome e pedal de expressão (sem endereço 0x31 conhecido) são enviados
/// reescrevendo o buffer de edição inteiro (0x28). Nada é gravado na memória
/// da pedaleira até o usuário pedir "Gravar".
@MainActor
@Observable
final class PedalController {
    enum Connection: Equatable {
        case disconnected
        case connected(name: String, firmware: String?)
    }

    private(set) var connection: Connection = .disconnected
    private(set) var editBuffer: Patch?
    private(set) var currentSlot: Int?
    private(set) var patchNames: [String?] = Array(repeating: nil, count: G2NuProtocol.patchCount)
    private(set) var storedPatches: [Int: Patch] = [:]
    private(set) var isLoadingList = false
    private(set) var status: String = L("Procurando a pedaleira…")

    /// Pedidos vindos dos menus (barra de menus do Mac), tratados pela janela principal.
    enum FileAction: Equatable { case openPatch, exportPatch, exportBackup }
    var fileAction: FileAction?
    var showWelcome = false
    var showFactoryReset = false
    struct RestoreRequest: Identifiable { let id = UUID(); var url: URL? }
    var restoreRequest: RestoreRequest?
    var canExportBackup: Bool { storedPatches.count == G2NuProtocol.patchCount }

    /// Cópias de segurança que o app guarda sozinho.
    let backups = BackupStore.shared
    /// Aumenta cada vez que os 100 patches são lidos por completo.
    private(set) var listGeneration = 0
    private(set) var lastAutoBackup: URL?
    /// Pedal de música carregado agora no edit buffer (some ao trocar de patch).
    var activeSongPedalID: UUID?

    /// Restauração em andamento (gravação de vários patches, um por vez).
    struct RestoreProgress: Equatable { var total: Int; var done = 0; var failed: [Int] = [] }
    private(set) var restoreProgress: RestoreProgress?
    private(set) var lastRestoreResult: String?
    var isBusy: Bool { isLoadingList || restoreProgress != nil }
    /// O buffer de edição difere do patch gravado no slot atual.
    /// Dá para gravar na memória da pedaleira agora?
    var canStore: Bool { midi.isConnected && editBuffer != nil && restoreProgress == nil }

    var isModified: Bool {
        guard let slot = currentSlot, let e = editBuffer, let s = storedPatches[slot] else { return false }
        return e != s
    }

    private let midi = MIDIConnection()
    private var listQueue: [Int] = []
    private var listReceived: Set<Int> = []
    private var restoreQueue: [(slot: Int, patch: Patch)] = []
    private var restoreTimeout: DispatchWorkItem?
    private var listTimeout: DispatchWorkItem?
    private var pendingEditBufferRequest: DispatchWorkItem?
    private var pendingStoreVerification: (slot: Int, expected: Patch)?

    init() {
        midi.onMessage = { [weak self] m in MainActor.assumeIsolated { self?.handle(m) } }
        midi.onSetupChanged = { [weak self] in MainActor.assumeIsolated { self?.reconnectIfNeeded() } }
        do {
            try midi.start()
        } catch {
            status = L("Falha ao iniciar CoreMIDI: %@", "\(error)")
            return
        }
        connect()
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.shutdown() }
        }
    }

    // MARK: - Conexão

    /// Só para capturas de tela (`--render-window` com G2NU_DEMO_BACKUP): mostra
    /// os patches de um backup como se a pedaleira estivesse ligada. Nada é enviado.
    func loadDemo(_ file: PatchFile, slot: Int) {
        let slots = file.slotPatches
        storedPatches = slots
        patchNames = (0..<G2NuProtocol.patchCount).map { slots[$0]?.name }
        connection = .connected(name: "ZOOM G Series", firmware: "1.10")
        currentSlot = slot
        editBuffer = slots[slot]
        status = L("Conectado")
    }

    func connect() {
        guard midi.connect(), let name = midi.deviceName else {
            connection = .disconnected
            editBuffer = nil
            activeSongPedalID = nil
            currentSlot = nil
            status = L("Pedaleira não encontrada. Conecte a G2Nu/G2.1Nu via USB.")
            return
        }
        connection = .connected(name: name, firmware: nil)
        status = L("Conectado")
        // Pode ser outra pedaleira, ou a mesma depois de um ALL INITIALIZE.
        storedPatches = [:]
        patchNames = Array(repeating: nil, count: G2NuProtocol.patchCount)
        cancelRestore(reason: L("a pedaleira foi reconectada"))
        midi.send(G2NuProtocol.identityRequest)
        midi.send(G2NuProtocol.enterEditMode)
        midi.send(G2NuProtocol.requestCurrentProgram)
        midi.send(G2NuProtocol.requestEditBuffer)
        reloadPatchList()
    }

    private func reconnectIfNeeded() {
        let was = midi.isConnected
        let found = midi.connect()
        if found != was || (found && connection == .disconnected) { connect() }
    }

    func shutdown() {
        if midi.isConnected { midi.send(G2NuProtocol.exitEditMode) }
    }

    // MARK: - Lista de patches

    func reloadPatchList() {
        guard midi.isConnected, restoreProgress == nil else { return }
        listQueue = Array(0..<G2NuProtocol.patchCount)
        listReceived = []
        isLoadingList = true
        requestNextInList()
    }

    private func requestNextInList() {
        listTimeout?.cancel()
        guard let next = listQueue.first else {
            isLoadingList = false
            if listReceived.count == G2NuProtocol.patchCount { listCompleted() }
            return
        }
        midi.send(G2NuProtocol.requestPatch(next))
        // Se a resposta não vier, segue em frente.
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.listQueue.first == next else { return }
                self.listQueue.removeFirst()
                self.requestNextInList()
            }
        }
        listTimeout = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    /// Os 100 patches acabaram de ser lidos: guarda os originais (só na
    /// primeira vez) e uma cópia automática se algo mudou desde a última.
    private func listCompleted() {
        do {
            if try backups.saveOriginalsIfMissing(storedPatches) {
                status = L("Os patches originais da pedaleira foram guardados (Arquivo › Mostrar backups no Finder).")
            }
            lastAutoBackup = try backups.saveSnapshot(storedPatches, note: "Ao conectar")
        } catch {
            status = L("Não foi possível guardar o backup automático: %@", error.localizedDescription)
        }
        listGeneration += 1
    }

    /// Cópia automática antes de alterar a memória da pedaleira.
    @discardableResult
    func autoBackup(note: String) -> URL? {
        guard canExportBackup else { return nil }
        do {
            lastAutoBackup = try backups.saveSnapshot(storedPatches, note: note)
            return lastAutoBackup
        } catch {
            status = L("Não foi possível guardar o backup automático: %@", error.localizedDescription)
            return nil
        }
    }

    var storedSlots: [Int: Patch] { storedPatches }

    /// Salva o estado atual como cópia de fábrica (após um ALL INITIALIZE).
    func saveCurrentAsFactory() -> Bool {
        guard canExportBackup else { return false }
        do {
            try backups.saveFactory(storedPatches)
            status = L("Cópia dos patches de fábrica guardada.")
            return true
        } catch {
            status = L("Não foi possível guardar a cópia de fábrica: %@", error.localizedDescription)
            return false
        }
    }

    // MARK: - Restauração

    /// Grava vários patches na pedaleira, um de cada vez, conferindo cada um.
    /// Antes, guarda uma cópia automática do estado atual.
    func restore(_ items: [(slot: Int, patch: Patch)], from source: String) {
        guard midi.isConnected, !isBusy, !items.isEmpty else { return }
        autoBackup(note: "Antes de restaurar \(source)")
        lastRestoreResult = nil
        restoreQueue = items.sorted { $0.slot < $1.slot }
        restoreProgress = RestoreProgress(total: items.count)
        status = L("Restaurando %ld patch(es)…", items.count)
        restoreNext()
    }

    private func restoreNext() {
        restoreTimeout?.cancel()
        guard let item = restoreQueue.first else {
            finishRestore()
            return
        }
        midi.send(G2NuProtocol.writePatch(item.patch, toSlot: item.slot))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.restoreQueue.first?.slot == item.slot else { return }
                self.midi.send(G2NuProtocol.requestPatch(item.slot))
            }
        }
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.restoreQueue.first?.slot == item.slot else { return }
                self.restoreStep(slot: item.slot, ok: false)
            }
        }
        restoreTimeout = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: work)
    }

    private func restoreStep(slot: Int, ok: Bool) {
        guard var prog = restoreProgress, restoreQueue.first?.slot == slot else { return }
        restoreQueue.removeFirst()
        prog.done += 1
        if !ok { prog.failed.append(slot) }
        restoreProgress = prog
        restoreNext()
    }

    private func finishRestore() {
        guard let prog = restoreProgress else { return }
        restoreProgress = nil
        if prog.failed.isEmpty {
            lastRestoreResult = L("%ld patch(es) restaurado(s) e conferido(s).", prog.total)
        } else {
            lastRestoreResult = L("%ld de %ld restaurados. Não conferiram: %@. Tente de novo.", prog.total - prog.failed.count, prog.total, prog.failed.map(Self.label).joined(separator: ", "))
        }
        status = lastRestoreResult ?? ""
        autoBackup(note: "Depois de restaurar")
        // Recarrega o patch atual, caso ele tenha sido substituído.
        if currentSlot != nil { revert() }
    }

    private func cancelRestore(reason: String) {
        guard let prog = restoreProgress else { return }
        restoreTimeout?.cancel()
        restoreQueue = []
        restoreProgress = nil
        lastRestoreResult = L("Restauração interrompida (%@) depois de %ld de %ld patches.", reason, prog.done, prog.total)
    }

    // MARK: - Ações do usuário

    func selectPatch(_ slot: Int) {
        guard midi.isConnected else { return }
        for m in G2NuProtocol.programChange(slot) { midi.send(m) }
        currentSlot = slot
        activeSongPedalID = nil
        requestEditBuffer(after: 0.15)
    }

    func refresh() {
        midi.send(G2NuProtocol.requestCurrentProgram)
        requestEditBuffer(after: 0)
    }

    func setValue(_ value: Int, module: Int, prm: Int) {
        guard var p = editBuffer else { return }
        p.setValue(value, module: module, prm: prm)
        let stored = p.value(module: module, prm: prm)
        editBuffer = p
        midi.send(G2NuProtocol.parameterChange(module: UInt8(module), prm: UInt8(prm), value: stored))
        // Trocar o tipo de efeito faz a pedaleira resetar os knobs: relê o buffer.
        if prm == 1 { requestEditBuffer(after: 0.12) }
    }

    func setOn(_ on: Bool, module: Int) { setValue(on ? 1 : 0, module: module, prm: 0) }

    func setLevel(_ level: Int) {
        guard var p = editBuffer else { return }
        p.level = level
        editBuffer = p
        let a = G2NuProtocol.levelAddress
        midi.send(G2NuProtocol.parameterChange(module: a.module, prm: a.prm, value: p.level))
    }

    func setName(_ name: String) {
        guard var p = editBuffer else { return }
        p.name = name
        guard p != editBuffer else { return }
        sendWholeEditBuffer(p)
    }

    func setPedal(target: Int? = nil, min: Int? = nil, max: Int? = nil) {
        guard var p = editBuffer else { return }
        if let target { p[PatchLayout.pedalTarget] = target }
        if let min { p[PatchLayout.pedalMin] = min }
        if let max { p[PatchLayout.pedalMax] = max }
        sendWholeEditBuffer(p)
    }

    /// Descarta as alterações recarregando o patch gravado.
    func revert() {
        guard let slot = currentSlot else { return }
        let other = slot == 0 ? 1 : slot - 1
        for m in G2NuProtocol.programChange(other) { midi.send(m) }
        selectPatch(slot)
    }

    /// Grava o buffer de edição atual no slot indicado (memória da pedaleira).
    func store(toSlot slot: Int) {
        guard let p = editBuffer, midi.isConnected, restoreProgress == nil else { return }
        autoBackup(note: "Antes de gravar \(Self.label(slot))")
        midi.send(G2NuProtocol.writePatch(p, toSlot: slot))
        pendingStoreVerification = (slot, p)
        status = L("Gravando no patch %@…", Self.label(slot))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            MainActor.assumeIsolated { self?.midi.send(G2NuProtocol.requestPatch(slot)) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let v = self.pendingStoreVerification, v.slot == slot else { return }
                self.pendingStoreVerification = nil
                self.status = L("Não foi possível confirmar a gravação no patch %@.", Self.label(slot))
            }
        }
    }

    /// Grava um patch pronto (ex.: um pedal de música) no slot indicado e deixa
    /// esse patch selecionado na pedaleira.
    func store(_ patch: Patch, toSlot slot: Int, then done: (() -> Void)? = nil) {
        guard midi.isConnected, restoreProgress == nil else { return }
        sendWholeEditBuffer(patch)
        store(toSlot: slot)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.selectPatch(slot)
                done?()
            }
        }
    }

    /// Carrega um patch (ex.: de arquivo) no buffer de edição, sem gravar.
    func loadIntoEditBuffer(_ patch: Patch) {
        sendWholeEditBuffer(patch)
        status = L("Patch \"%@\" carregado no buffer de edição (ainda não gravado).", patch.name)
    }

    // MARK: - Arquivos

    func report(_ message: String) { status = message }

    func exportBackup() -> PatchFile? {
        PatchFile(slots: storedPatches, note: "Backup exportado", created: .now)
    }

    // MARK: - Recepção

    private func handle(_ bytes: [UInt8]) {
        switch G2NuMessage.parse(bytes) {
        case .identity(_, let fw):
            if case .connected(let name, _) = connection { connection = .connected(name: name, firmware: fw) }
        case .editBuffer(let p):
            editBuffer = p
        case .storedPatch(let slot, let p, let ok):
            guard ok, (0..<G2NuProtocol.patchCount).contains(slot) else { break }
            storedPatches[slot] = p
            patchNames[slot] = p.name
            if let r = restoreQueue.first, r.slot == slot {
                restoreStep(slot: slot, ok: p == r.patch)
            }
            if listQueue.first == slot {
                listReceived.insert(slot)
                listQueue.removeFirst()
                requestNextInList()
            }
            if let v = pendingStoreVerification, v.slot == slot {
                pendingStoreVerification = nil
                status = p == v.expected ? L("Patch %@ gravado e conferido.", Self.label(slot)) : L("Atenção: o patch %@ lido não confere com o enviado.", Self.label(slot))
            }
        case .parameterChange(let module, let prm, let value):
            // A pedaleira avisa quando um knob é girado no próprio aparelho.
            guard var p = editBuffer else { break }
            if (1...9).contains(module), PatchLayout.field(module: module, prm: prm) != nil, prm != 1 {
                p.setValue(value, module: module, prm: prm)
                editBuffer = p
            } else if module == Int(G2NuProtocol.levelAddress.module), prm == Int(G2NuProtocol.levelAddress.prm) {
                p.level = value
                editBuffer = p
            } else {
                requestEditBuffer(after: 0.05)
            }
        case .programChange(let slot):
            currentSlot = slot
            activeSongPedalID = nil
            requestEditBuffer(after: 0.05)
        case .patchInfo, .acknowledge, .other:
            break
        }
    }

    private func requestEditBuffer(after delay: Double) {
        pendingEditBufferRequest?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.midi.send(G2NuProtocol.requestEditBuffer) }
        }
        pendingEditBufferRequest = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func sendWholeEditBuffer(_ p: Patch) {
        editBuffer = p
        midi.send(G2NuProtocol.writeEditBuffer(p))
    }

    static func label(_ slot: Int) -> String { G2NuProtocol.slotName(slot) }
}
