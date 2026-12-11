import SwiftUI

@main
struct G2NuEditorApp: App {
    @LocalState private var controller = PedalController()

    init() { Snapshot.runIfRequested() }

    var body: some Scene {
        WindowGroup("G2Nu Editor") {
            ContentView()
                .environment(controller)
                .frame(minWidth: 900, minHeight: 620)
        }
        .windowToolbarStyle(.unified)
        .commands { AppCommands(controller: controller) }

        Window("Pedal da Música", id: "song-pedal") {
            SongPedalCreatorView()
                .environment(controller)
        }
        .defaultSize(width: 960, height: 620)

        Window("Ajuda do G2Nu Editor", id: "help") {
            HelpView()
        }
        .defaultSize(width: 860, height: 640)
    }
}

struct AppCommands: Commands {
    let controller: PedalController
    @Environment(\.openWindow) private var openWindow
    @AppStorage("showTips") private var showTips = true

    var body: some Commands {
        // Menu Arquivo do Mac.
        CommandGroup(replacing: .newItem) {
            Button("Abrir patch…") { controller.fileAction = .openPatch }
                .keyboardShortcut("o")
        }
        CommandGroup(after: .saveItem) {
            Button("Exportar patch atual…") { controller.fileAction = .exportPatch }
                .keyboardShortcut("e")
            Button("Exportar backup dos 100 patches…") { controller.fileAction = .exportBackup }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            Divider()
            Button("Restaurar patches de um backup…") { controller.restoreRequest = .init() }
                .disabled(controller.connection == .disconnected)
            Button("Voltar ao padrão de fábrica…") { controller.showFactoryReset = true }
                .disabled(controller.connection == .disconnected)
            Button("Mostrar backups no Finder") { controller.backups.revealInFinder() }
        }
        CommandMenu("Pedaleira") {
            Button("Atualizar patch atual") { controller.refresh() }
                .keyboardShortcut("r")
            Button("Reler lista de patches") { controller.reloadPatchList() }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            Button("Reconectar") { controller.connect() }
            Divider()
            Button("Criar pedal de uma música…") { openWindow(id: "song-pedal") }
                .keyboardShortcut("m", modifiers: [.command, .shift])
        }
        // Menu Ajuda.
        CommandGroup(replacing: .help) {
            Button("Ajuda do G2Nu Editor") { openWindow(id: "help") }
                .keyboardShortcut("?")
            Button("Primeiros passos") { controller.showWelcome = true }
            Toggle("Mostrar dicas", isOn: $showTips)
        }
    }
}
