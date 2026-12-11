import AppKit
import G2NuKit
import SwiftUI

/// Diagnóstico: `G2NuEditor --render-snapshot <arquivo.png>` conecta na
/// pedaleira, espera os dados chegarem e salva uma imagem do editor (sem
/// precisar de permissão de gravação de tela). Controles nativos do AppKit
/// (Picker, Toggle, TextField) podem aparecer como placeholders na imagem.
@MainActor
enum Snapshot {
    /// Diagnóstico: `G2NuEditor --restore-selftest` espera a lista carregar e
    /// regrava o patch J9 com o próprio conteúdo (nada muda na pedaleira),
    /// testando a fila de restauração, a conferência e os backups automáticos.
    static func restoreSelfTest() {
        let controller = PedalController()
        func poll(_ cond: @escaping () -> Bool, timeout: Double, _ then: @escaping () -> Void) {
            let start = Date.now
            func tick() {
                if cond() { return then() }
                if Date.now.timeIntervalSince(start) > timeout { print("restore-selftest: tempo esgotado"); exit(1) }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { MainActor.assumeIsolated { tick() } }
            }
            tick()
        }
        poll({ controller.listGeneration > 0 }, timeout: 90) {
            guard let p = controller.storedSlots[99] else { print("restore-selftest: sem J9"); exit(1) }
            print("lista lida; backups:", controller.backups.allItems().map(\.title))
            controller.restore([(slot: 99, patch: p)], from: "autoteste")
            poll({ controller.restoreProgress == nil }, timeout: 20) {
                print("resultado:", controller.lastRestoreResult ?? "-")
                print("J9 igual:", controller.storedSlots[99] == p)
                controller.shutdown()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { exit(0) }
            }
        }
        RunLoop.main.run()
    }

    static func save<V: View>(_ r: ImageRenderer<V>, _ url: URL) {
        r.scale = 1
        if let img = r.nsImage, let tiff = img.tiffRepresentation,
           let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
            try? png.write(to: url)
        }
    }

    static func runIfRequested() {
        let args = CommandLine.arguments
        if args.contains("--restore-selftest") { restoreSelfTest() }
        if args.contains("--write-sample-pedals") { writeSamplePedals(); exit(0) }
        if let i = args.firstIndex(of: "--render-window"), args.indices.contains(i + 1) {
            renderWindow(to: URL(fileURLWithPath: args[i + 1]))
        }
        guard let i = args.firstIndex(of: "--render-snapshot"), args.indices.contains(i + 1) else { return }
        let url = URL(fileURLWithPath: args[i + 1])
        let dark = ProcessInfo.processInfo.environment["SNAPSHOT_DARK"] == "1"
        let controller = PedalController()
        func render() {
            let view = HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(0..<32, id: \.self) { i in
                        HStack {
                            Text(PedalController.label(i)).monospaced().foregroundStyle(.secondary)
                            Text(controller.patchNames[i] ?? "…")
                            Spacer()
                        }
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(i == controller.currentSlot ? Color.accentColor.opacity(0.25) : .clear, in: RoundedRectangle(cornerRadius: 5))
                    }
                }
                .padding(8)
                .frame(width: 230, height: 1080, alignment: .top)
                Divider()
                Group {
                    if let p = controller.editBuffer { PatchEditorContent(patch: p) } else { DisconnectedView() }
                }
                .frame(width: 1300, height: 1080, alignment: .top)
            }
            .environment(controller)
            .environment(\.colorScheme, dark ? .dark : .light)
            .background(dark ? Color(white: 0.13) : Color(nsColor: .windowBackgroundColor))
            let r = ImageRenderer(content: view)
            r.scale = 1
            save(r, url)
            print("snapshot:", url.path, "patch:", controller.editBuffer?.name ?? "-", "lista:", controller.patchNames.compactMap { $0 }.count)
            // Telas de ajuda e boas-vindas, para conferência.
            let base = url.deletingPathExtension().path
            save(ImageRenderer(content: HelpArticle(topic: .start).frame(width: 700).background(Color(nsColor: .windowBackgroundColor))), URL(fileURLWithPath: base + "-ajuda.png"))
            save(ImageRenderer(content: WelcomeSheet().background(Color(nsColor: .windowBackgroundColor))), URL(fileURLWithPath: base + "-boasvindas.png"))
            if let p = controller.editBuffer, let m = EffectCatalog.module(4) {
                save(ImageRenderer(content: ModuleInfoPopover(module: m, effect: m.type(at: p.effectType(module: 4))).background(Color(nsColor: .windowBackgroundColor))), URL(fileURLWithPath: base + "-info.png"))
            }
            save(ImageRenderer(content: songPedalSamples(base: controller.editBuffer).environment(controller).environment(\.colorScheme, dark ? .dark : .light)), URL(fileURLWithPath: base + "-pedais.png"))
            exit(0)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { MainActor.assumeIsolated { render() } }
        RunLoop.main.run()
    }

    /// Pedais de música fictícios, um de cada estilo, para conferir o desenho.
    @MainActor
    static func songPedalSamples(base: Patch?) -> some View {
        let zero = base ?? Patch(bytes: [UInt8](repeating: 0, count: PatchLayout.byteCount))
        let samples: [(String, String, [String])] = [
            ("Metallica", "Metallica - Enter Sandman (Official Music Video)", ["#0B0B0B", "#3A3A3A"]),
            ("Nirvana", "Nirvana - Smells Like Teen Spirit (Official Music Video)", ["#C9A227", "#3B2F1E"]),
            ("U2", "U2 - Where The Streets Have No Name", ["#1B2A49", "#C24D2C"]),
            ("Legião Urbana", "Legião Urbana - Tempo Perdido", []),
            ("Djavan", "Djavan - Oceano (Ao Vivo)", ["#1F6E8C", "#E8D8B0"]),
            ("Bob Marley", "Bob Marley - Could You Be Loved", []),
            ("Jamiroquai", "Jamiroquai - Virtual Insanity (Official Video)", ["#D9D9D9", "#B3261E"]),
            ("Banda Nova", "Banda Nova - Primeira Faixa", ["#6A0DAD", "#00C2A8"]),
        ]
        let pedals: [SongPedal] = samples.map { band, title, palette in
            let d = LocalToneDesigner.design(band: band, videoTitle: title, features: nil, palette: palette)
            var p = SongPedal(band: band, design: d, palette: palette, warnings: [], patchHex: "")
            p.patch = d.makePatch(base: zero).patch
            return p
        }
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(210), spacing: 16), count: 4), spacing: 20) {
            ForEach(Array(pedals.enumerated()), id: \.offset) { i, p in
                SongPedalView(pedal: p, isActive: i % 2 == 0)
            }
        }
        .padding(24)
        .background(Color(white: 0.16))
    }

    /// `G2NuEditor --write-sample-pedals`: cria pedais de exemplo na biblioteca
    /// (use com G2NU_SUPPORT_DIR apontando para uma pasta temporária).
    static func writeSamplePedals() {
        let samples: [(String, String, [String])] = [
            ("Nirvana", "Nirvana - Smells Like Teen Spirit (Official Music Video)", ["#C9A227", "#3B2F1E"]),
            ("U2", "U2 - Where The Streets Have No Name", ["#1B2A49", "#C24D2C"]),
            ("Metallica", "Metallica - Enter Sandman (Official Music Video)", ["#0B0B0B", "#3A3A3A"]),
            ("Bob Marley", "Bob Marley - Could You Be Loved", []),
            ("Djavan", "Djavan - Oceano", ["#1F6E8C", "#E8D8B0"]),
        ]
        let zero = Patch(bytes: [UInt8](repeating: 0, count: PatchLayout.byteCount))
        for (band, title, palette) in samples.reversed() {
            let d = LocalToneDesigner.design(band: band, videoTitle: title, features: nil, palette: palette)
            var p = SongPedal(band: band, design: d, palette: palette, warnings: [], patchHex: "")
            p.patch = d.makePatch(base: zero).patch
            SongPedalLibrary.shared.add(p)
        }
        print("pedais de exemplo:", SongPedalLibrary.shared.pedals.count)
    }

    /// `G2NuEditor --render-window <png>`: abre a janela principal de verdade
    /// (controles nativos incluídos) fora da tela e salva uma imagem dela.
    /// O app pode capturar a própria janela sem permissão de gravação de tela.
    static func renderWindow(to url: URL) {
        let env = ProcessInfo.processInfo.environment
        let dark = env["SNAPSHOT_DARK"] == "1"
        let width = Double(env["SNAPSHOT_WIDTH"] ?? "") ?? 1560
        let height = Double(env["SNAPSHOT_HEIGHT"] ?? "") ?? 1700
        UserDefaults.standard.set(true, forKey: "welcomeSeen")
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let controller = PedalController()
        if let path = env["G2NU_DEMO_BACKUP"],
           let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
           let file = try? JSONDecoder().decode(PatchFile.self, from: data) {
            controller.loadDemo(file, slot: Int(env["G2NU_DEMO_SLOT"] ?? "") ?? 0)
        }
        let host = NSHostingView(rootView: ContentView().environment(controller))
        host.sceneBridgingOptions = [.toolbars, .title]
        let window = NSWindow(contentRect: NSRect(x: -12000, y: -12000, width: width, height: height),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.toolbarStyle = .unified
        window.contentView = host
        window.setFrame(NSRect(x: -12000, y: -12000, width: width, height: height), display: true)
        window.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
            MainActor.assumeIsolated {
                window.setFrame(NSRect(x: -12000, y: -12000, width: width, height: height), display: true)
                guard let frameView = window.contentView?.superview,
                      let rep = frameView.bitmapImageRepForCachingDisplay(in: frameView.bounds) else { exit(1) }
                frameView.cacheDisplay(in: frameView.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: url)
                print("janela:", url.path, rep.pixelsWide, "x", rep.pixelsHigh, "patch:", controller.editBuffer?.name ?? "-")
                exit(0)
            }
        }
        RunLoop.main.run()
    }
}
