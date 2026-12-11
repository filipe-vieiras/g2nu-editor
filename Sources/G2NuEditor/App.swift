import G2NuKit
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

        Window(L("Pedal da Música"), id: "song-pedal") {
            SongPedalCreatorView()
                .environment(controller)
        }
        .defaultSize(width: 960, height: 620)

        Settings {
            SettingsView()
        }

        Window(L("Ajuda do G2Nu Editor"), id: "help") {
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
            Button(L("Abrir patch…")) { controller.fileAction = .openPatch }
                .keyboardShortcut("o")
        }
        CommandGroup(after: .saveItem) {
            Button(L("Exportar patch atual…")) { controller.fileAction = .exportPatch }
                .keyboardShortcut("e")
            Button(L("Exportar backup dos 100 patches…")) { controller.fileAction = .exportBackup }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            Divider()
            Button(L("Restaurar patches de um backup…")) { controller.restoreRequest = .init() }
                .disabled(controller.connection == .disconnected)
            Button(L("Voltar ao padrão de fábrica…")) { controller.showFactoryReset = true }
                .disabled(controller.connection == .disconnected)
            Button(L("Mostrar backups no Finder")) { controller.backups.revealInFinder() }
        }
        CommandMenu(L("Pedaleira")) {
            Button(L("Atualizar patch atual")) { controller.refresh() }
                .keyboardShortcut("r")
            Button(L("Reler lista de patches")) { controller.reloadPatchList() }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            Button(L("Reconectar")) { controller.connect() }
            Divider()
            Button(L("Criar pedal de uma música…")) { openWindow(id: "song-pedal") }
                .keyboardShortcut("m", modifiers: [.command, .shift])
        }
        // Menu Ajuda.
        CommandGroup(replacing: .help) {
            Button(L("Ajuda do G2Nu Editor")) { openWindow(id: "help") }
                .keyboardShortcut("?")
            Button(L("Primeiros passos")) { controller.showWelcome = true }
            Toggle(L("Mostrar dicas"), isOn: $showTips)
        }
    }
}
