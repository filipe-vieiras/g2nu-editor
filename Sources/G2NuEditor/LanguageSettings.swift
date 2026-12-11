import AppKit
import G2NuKit
import SwiftUI

/// Ajustes (⌘,): escolha do idioma do app.
struct SettingsView: View {
    @LocalState private var selection = Lang.choice
    @LocalState private var pending: AppLanguage?

    var body: some View {
        Form {
            Picker(L("Idioma do app"), selection: Binding(get: { selection }, set: { new in
                guard new != selection else { return }
                pending = new
            })) {
                ForEach(AppLanguage.allCases) { Text($0.nativeName).tag($0) }
            }
            Text(L("O app reabre para trocar o idioma."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .confirmationDialog(L("Trocar o idioma?"), isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
            Button(L("Reabrir agora")) {
                if let p = pending {
                    Lang.choose(p)
                    selection = p
                    Relauncher.relaunch()
                }
            }
            Button(L("Depois")) {
                if let p = pending {
                    Lang.choose(p)
                    selection = p
                }
                pending = nil
            }
        } message: {
            Text(L("O G2Nu Editor vai fechar e abrir de novo em %@. Alterações não gravadas na pedaleira continuam no buffer de edição dela.", pending?.nativeName ?? ""))
        }
    }
}

enum Relauncher {
    /// Abre uma nova instância do app logo depois que esta fechar.
    static func relaunch() {
        let path = Bundle.main.bundleURL.path
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 0.7; /usr/bin/open \"$0\"", path]
        try? task.run()
        NSApp.terminate(nil)
    }
}
