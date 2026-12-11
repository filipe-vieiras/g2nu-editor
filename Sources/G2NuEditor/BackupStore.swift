import AppKit
import Foundation

/// Pasta de dados do app em Application Support. Versões antigas usavam
/// "Zoom G2Nu Editor"; na primeira execução a pasta é renomeada para manter os backups.
enum AppSupport {
    static let folder: URL = {
        // Pasta alternativa para testes e capturas de tela (não mexe nos dados reais).
        if let dir = ProcessInfo.processInfo.environment["G2NU_SUPPORT_DIR"] {
            let url = URL(fileURLWithPath: dir, isDirectory: true)
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return url
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let current = base.appendingPathComponent("G2Nu Editor", isDirectory: true)
        let legacy = base.appendingPathComponent("Zoom G2Nu Editor", isDirectory: true)
        let fm = FileManager.default
        if !fm.fileExists(atPath: current.path), fm.fileExists(atPath: legacy.path) {
            try? fm.moveItem(at: legacy, to: current)
        }
        try? fm.createDirectory(at: current, withIntermediateDirectories: true)
        return current
    }()
}
import G2NuKit

/// Backups que o próprio app guarda, em
/// ~/Library/Application Support/G2Nu Editor/Backups:
///
/// - `originais.json`: os 100 patches como estavam na primeira vez que o app
///   leu a pedaleira. Nunca é substituído.
/// - `fabrica.json`: os patches de fábrica, capturados logo depois de um
///   ALL INITIALIZE feito pelo assistente de restauração de fábrica.
/// - `automaticos/*.json`: uma cópia a cada conexão e antes de cada gravação
///   ou restauração, só quando algo mudou desde a última. Guarda as 60 mais recentes.
@MainActor
final class BackupStore {
    enum Kind { case originals, factory, automatic, external }

    struct Item: Identifiable, Hashable {
        let url: URL
        let kind: Kind
        let date: Date
        let note: String
        var id: URL { url }

        var title: String {
            let d = date.formatted(date: .abbreviated, time: .shortened)
            switch kind {
            case .originals: return L("Originais (%@)", d)
            case .factory: return L("Padrão de fábrica (capturado em %@)", d)
            case .automatic: return note.isEmpty ? L("Automático · %@", d) : "\(d) · \(BackupStore.displayNote(note))"
            case .external: return url.lastPathComponent
            }
        }
    }

    /// A nota fica gravada no arquivo em português; aqui ela é traduzida só
    /// para exibição. Notas com slot/origem variável são reconhecidas pelo prefixo.
    nonisolated static func displayNote(_ note: String) -> String {
        if note.hasPrefix("Antes de gravar ") {
            return L("Antes de gravar %@", String(note.dropFirst("Antes de gravar ".count)))
        }
        if note.hasPrefix("Antes de restaurar ") {
            return L("Antes de restaurar %@", String(note.dropFirst("Antes de restaurar ".count)))
        }
        return L(note)
    }

    static let shared = BackupStore()
    static let keepAutomatic = 60

    let folder: URL
    var originalsURL: URL { folder.appendingPathComponent("originais.json") }
    var factoryURL: URL { folder.appendingPathComponent("fabrica.json") }
    var automaticFolder: URL { folder.appendingPathComponent("automaticos", isDirectory: true) }

    init(folder: URL? = nil) {
        self.folder = folder ?? AppSupport.folder.appendingPathComponent("Backups", isDirectory: true)
    }

    var hasOriginals: Bool { FileManager.default.fileExists(atPath: originalsURL.path) }
    var hasFactory: Bool { FileManager.default.fileExists(atPath: factoryURL.path) }

    func load(_ url: URL) throws -> PatchFile {
        try JSONDecoder().decode(PatchFile.self, from: Data(contentsOf: url))
    }

    /// Guarda os originais se ainda não existirem. Retorna true se gravou agora.
    @discardableResult
    func saveOriginalsIfMissing(_ slots: [Int: Patch]) throws -> Bool {
        guard !hasOriginals, let file = PatchFile(slots: slots, note: "Originais", created: .now) else { return false }
        try write(file, to: originalsURL)
        return true
    }

    func saveFactory(_ slots: [Int: Patch]) throws {
        guard let file = PatchFile(slots: slots, note: "Padrão de fábrica", created: .now) else { return }
        try write(file, to: factoryURL)
    }

    /// Cópia automática. Se o conteúdo for igual ao da cópia mais recente,
    /// não cria outra e devolve a existente.
    @discardableResult
    func saveSnapshot(_ slots: [Int: Patch], note: String) throws -> URL? {
        guard let file = PatchFile(slots: slots, note: note, created: .now) else { return nil }
        if let latest = automaticItems().first, let old = try? load(latest.url), old.samePatches(as: file) {
            return latest.url
        }
        let stamp = Date.now.formatted(.verbatim("\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits)_\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased))-\(minute: .twoDigits)-\(second: .twoDigits)", timeZone: .current, calendar: .current))
        var url = automaticFolder.appendingPathComponent("\(stamp).json")
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = automaticFolder.appendingPathComponent("\(stamp)-\(n).json"); n += 1
        }
        try write(file, to: url)
        prune()
        return url
    }

    /// Todos os backups conhecidos: originais, fábrica e automáticos (mais recentes primeiro).
    func allItems() -> [Item] {
        var out: [Item] = []
        if hasOriginals { out.append(item(originalsURL, .originals)) }
        if hasFactory { out.append(item(factoryURL, .factory)) }
        return out + automaticItems()
    }

    func automaticItems() -> [Item] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: automaticFolder, includingPropertiesForKeys: nil)) ?? []
        return urls.filter { $0.pathExtension == "json" }
            .map { item($0, .automatic) }
            .sorted { $0.date > $1.date }
    }

    func item(_ url: URL, _ kind: Kind) -> Item {
        let file = try? load(url)
        let mdate = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        return Item(url: url, kind: kind, date: file?.createdDate ?? mdate ?? .distantPast, note: file?.note ?? "")
    }

    func revealInFinder() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([hasOriginals ? originalsURL : folder])
    }

    private func write(_ file: PatchFile, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try file.jsonData().write(to: url, options: .atomic)
    }

    private func prune() {
        for old in automaticItems().dropFirst(Self.keepAutomatic) {
            try? FileManager.default.removeItem(at: old.url)
        }
    }
}
