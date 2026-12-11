import AppKit
import G2NuKit
import SwiftUI

/// Um pedal criado a partir de uma música: o timbre (patch) e a identidade visual.
struct SongPedal: Codable, Identifiable, Equatable {
    var id = UUID()
    var created = Date.now
    var band: String
    var video: YouTubeVideo?
    var design: ToneDesign
    var features: AudioFeatures?
    var palette: [String]
    var warnings: [String]
    /// Patch atual (41 bytes em hex), já com os ajustes feitos nos knobs.
    var patchHex: String
    /// Onde o pedal foi gravado pela última vez (A0–J9), se foi.
    var storedSlot: Int?

    var patch: Patch {
        get { PatchFile.Entry(slot: nil, name: "", data: patchHex).patch ?? Patch(bytes: [UInt8](repeating: 0, count: PatchLayout.byteCount)) }
        set { patchHex = newValue.bytes.map { String(format: "%02x", $0) }.joined() }
    }

    var title: String { design.song.isEmpty ? (video?.title ?? L("Música")) : design.song }
}

extension PatchFile.Entry {
    init(slot: Int?, name: String, data: String) {
        self.init(slot: slot, patch: Patch(bytes: [UInt8](repeating: 0, count: PatchLayout.byteCount)))
        self.name = name
        self.data = data
    }
}

/// Biblioteca de pedais de músicas, salva em
/// ~/Library/Application Support/G2Nu Editor/pedais-de-musicas.json.
@MainActor
@Observable
final class SongPedalLibrary {
    static let shared = SongPedalLibrary()
    private(set) var pedals: [SongPedal] = []
    private let url: URL

    init() {
        url = AppSupport.folder.appendingPathComponent("pedais-de-musicas.json")
        if let d = try? Data(contentsOf: url) {
            let dec = JSONDecoder()
            dec.dateDecodingStrategy = .iso8601
            pedals = (try? dec.decode([SongPedal].self, from: d)) ?? []
        }
    }

    func add(_ p: SongPedal) { pedals.insert(p, at: 0); save() }
    func remove(_ id: UUID) { pedals.removeAll { $0.id == id }; save() }
    func update(_ p: SongPedal) {
        guard let i = pedals.firstIndex(where: { $0.id == p.id }) else { return }
        pedals[i] = p
        save()
    }

    private func save() {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? enc.encode(pedals).write(to: url, options: .atomic)
    }
}

// MARK: - Desenho do pedal da música

struct SongPedalView: View {
    let pedal: SongPedal
    let isActive: Bool
    var onKnob: ((ModuleDef, ParamDef, Int) -> Void)?
    var onFootswitch: (() -> Void)?

    private var style: ToneDesign.Style { pedal.design.style }
    private var body_: Color { Color(hex: style.bodyColor, fallback: Color(white: 0.3)) }
    private var ink: Color { Color(hex: style.inkColor, fallback: .white) }
    private var accent: Color { Color(hex: style.accentColor, fallback: .red) }
    private var seed: UInt64 { pedal.id.uuid.0.toU64 &* 31 &+ pedal.id.uuid.7.toU64 &* 131 &+ pedal.id.uuid.15.toU64 }

    var body: some View {
        let size = StompboxView.size
        ZStack {
            HStack { Jack(); Spacer(); Jack() }
                .frame(width: size.width + 10)
                .offset(y: -size.height * 0.12)
            ZStack {
                StyledPedalBody(color: body_, accent: accent, ink: ink, finish: style.finish, seed: seed)
                SongPedalDecoration(kind: style.decoration, ink: ink, accent: accent, seed: seed)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .allowsHitTesting(false)
                VStack(spacing: 0) {
                    knobs.frame(height: 80, alignment: .top).padding(.top, 12)
                    AccentLED(color: accent, isOn: isActive).padding(.vertical, 5)
                    VStack(spacing: 2) {
                        Text(style.pedalName)
                            .font(SongPedalFont.font(style.font, size: 24))
                            .lineLimit(1)
                            .minimumScaleFactor(0.4)
                        Text(style.subtitle.uppercased())
                            .font(.system(size: 7.5, weight: .heavy))
                            .tracking(1)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .opacity(0.85)
                    }
                    .foregroundStyle(ink)
                    .shadow(color: .black.opacity(0.25), radius: 0.5, y: 0.5)
                    .padding(.horizontal, 12)
                    Spacer(minLength: 4)
                    Footswitch { onFootswitch?() }
                        .help(isActive ? L("Este timbre está carregado na pedaleira") : L("Clique para carregar este timbre na pedaleira"))
                        .padding(.bottom, 12)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .frame(width: size.width + 10, height: size.height)
    }

    @ViewBuilder
    private var knobs: some View {
        let patch = pedal.patch
        let targets = pedal.design.knobs.prefix(3).compactMap { k in pedal.design.knobTarget(k, in: patch).map { (k, $0) } }
        HStack(alignment: .top, spacing: targets.count == 3 ? 4 : 14) {
            ForEach(Array(targets.enumerated()), id: \.offset) { _, item in
                let (k, t) = item
                KnobView(
                    title: String(k.label.prefix(8)),
                    value: min(patch.value(module: t.module.index, prm: t.param.prm), t.param.max),
                    max: t.param.max,
                    tint: accent,
                    label: { t.param.display($0) },
                    hint: "\(t.module.displayName) › \(t.param.name). " + EffectInfo.parameter(t.param.name, module: t.module.key, effect: ""),
                    style: .pedal(ink: ink),
                    onChange: { onKnob?(t.module, t.param, $0) }
                )
            }
        }
    }
}

private extension UInt8 { var toU64: UInt64 { UInt64(self) } }

/// Gerador pseudoaleatório determinístico (o mesmo pedal sempre sai igual).
struct SeededRandom {
    var state: UInt64
    init(_ seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 11) / Double(1 << 53)
    }
}

enum SongPedalFont {
    static func font(_ name: String, size: CGFloat) -> Font {
        switch name {
        case "impact": .custom("Impact", size: size)
        case "futura": .custom("Futura-CondensedExtraBold", size: size)
        case "didot": .custom("Didot-Bold", size: size)
        case "typewriter": .custom("AmericanTypewriter-Bold", size: size)
        case "chalk": .custom("Chalkduster", size: size)
        case "gothic": .custom("Luminari-Regular", size: size)
        case "script": .custom("SnellRoundhand-Black", size: size + 2)
        case "western": .custom("Rockwell-Bold", size: size)
        case "marker": .custom("MarkerFelt-Wide", size: size)
        case "psychedelic": .custom("Phosphate-Solid", size: size)
        case "copperplate": .custom("Copperplate-Bold", size: size)
        case "rounded": .system(size: size, weight: .heavy, design: .rounded)
        default: .system(size: size, weight: .black).italic()
        }
    }
}

struct AccentLED: View {
    let color: Color
    let isOn: Bool
    var body: some View {
        ZStack {
            Circle().fill(Color(white: 0.12)).frame(width: 13, height: 13)
            Circle()
                .fill(RadialGradient(colors: isOn ? [.white.opacity(0.9), color, color.opacity(0.7)] : [color.opacity(0.35), Color(white: 0.1)],
                                     center: UnitPoint(x: 0.4, y: 0.35), startRadius: 0, endRadius: 6))
                .frame(width: 9, height: 9)
                .shadow(color: isOn ? color : .clear, radius: 5)
        }
    }
}

/// Corpo do pedal com o acabamento escolhido.
struct StyledPedalBody: View {
    let color: Color
    let accent: Color
    let ink: Color
    let finish: String
    let seed: UInt64

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        ZStack {
            switch finish {
            case "matte":
                shape.fill(color)
                    .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.06), .black.opacity(0.2)], startPoint: .top, endPoint: .bottom)))
                    .overlay(shape.strokeBorder(.black.opacity(0.3), lineWidth: 1))
                    .shadow(color: .black.opacity(0.5), radius: 7, y: 5)
            case "metallic":
                PedalBody(color: color)
                    .overlay(shape.fill(AngularGradient(colors: [.white.opacity(0.3), .clear, .black.opacity(0.25), .clear, .white.opacity(0.3)], center: .center)).blendMode(.overlay))
                    .overlay(Canvas { ctx, size in
                        var p = Path()
                        var y: CGFloat = 0
                        while y < size.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y)); y += 2 }
                        ctx.stroke(p, with: .color(.white.opacity(0.05)), lineWidth: 0.5)
                    }.clipShape(shape))
            case "sparkle":
                PedalBody(color: color)
                    .overlay(Canvas { ctx, size in
                        var r = SeededRandom(seed)
                        for _ in 0..<260 {
                            let x = r.next() * size.width, y = r.next() * size.height, s = 0.6 + r.next() * 1.6
                            let c: Color = r.next() > 0.7 ? accent : .white
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: s, height: s)), with: .color(c.opacity(0.25 + r.next() * 0.5)))
                        }
                    }.clipShape(shape))
            case "worn":
                PedalBody(color: color)
                    .overlay(Canvas { ctx, size in
                        var r = SeededRandom(seed)
                        for _ in 0..<70 {
                            let x = r.next() * size.width, y = r.next() * size.height
                            let len = 4 + r.next() * 18, ang = r.next() * .pi
                            var p = Path()
                            p.move(to: CGPoint(x: x, y: y))
                            p.addLine(to: CGPoint(x: x + cos(ang) * len, y: y + sin(ang) * len))
                            ctx.stroke(p, with: .color(.white.opacity(0.08 + r.next() * 0.15)), lineWidth: 0.6 + r.next())
                        }
                    }.clipShape(shape))
                    .overlay(shape.strokeBorder(.black.opacity(0.35), lineWidth: 5).blur(radius: 3).clipShape(shape))
            default:
                PedalBody(color: color)
            }
        }
    }
}

/// Grafismos de fundo do pedal.
struct SongPedalDecoration: View {
    let kind: String
    let ink: Color
    let accent: Color
    let seed: UInt64

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            switch kind {
            case "stripes":
                HStack(spacing: 8) {
                    Rectangle().fill(accent.opacity(0.6)).frame(width: 14)
                    Rectangle().fill(accent.opacity(0.6)).frame(width: 14)
                }
                .frame(width: w, height: h)
            case "waves":
                Canvas { ctx, size in
                    for i in 0..<3 {
                        var p = Path()
                        let y0 = size.height * 0.62 + CGFloat(i) * 9
                        p.move(to: CGPoint(x: 0, y: y0))
                        for x in stride(from: 0, through: size.width, by: 2) {
                            p.addLine(to: CGPoint(x: x, y: y0 + sin(x / 14 + CGFloat(i)) * 5))
                        }
                        ctx.stroke(p, with: .color(ink.opacity(0.28 - Double(i) * 0.06)), lineWidth: 2)
                    }
                }
            case "flames":
                HStack(spacing: -6) {
                    ForEach(0..<7) { i in
                        Image(systemName: "flame.fill")
                            .font(.system(size: i % 2 == 0 ? 44 : 34))
                            .foregroundStyle(LinearGradient(colors: [accent, accent.opacity(0.2)], startPoint: .bottom, endPoint: .top))
                    }
                }
                .opacity(0.55)
                .frame(width: w, height: h, alignment: .bottom)
                .offset(y: 6)
            case "stars", "notes":
                Canvas { ctx, size in
                    var r = SeededRandom(seed)
                    let symbol = ctx.resolve(Image(systemName: kind == "stars" ? "star.fill" : "music.note"))
                    for _ in 0..<16 {
                        let s = 0.5 + r.next() * 0.9
                        var c = ctx
                        c.opacity = 0.18 + r.next() * 0.22
                        c.translateBy(x: r.next() * size.width, y: r.next() * size.height)
                        c.scaleBy(x: s, y: s)
                        c.draw(symbol, at: .zero)
                    }
                }
                .foregroundStyle(ink)
            case "lightning":
                Image(systemName: "bolt.fill")
                    .font(.system(size: 120))
                    .foregroundStyle(accent.opacity(0.35))
                    .rotationEffect(.degrees(12))
                    .frame(width: w, height: h)
                    .offset(y: 20)
            case "checker":
                Canvas { ctx, size in
                    let sq: CGFloat = 8, y0 = size.height * 0.56
                    for row in 0..<2 {
                        var x: CGFloat = 0, i = row
                        while x < size.width {
                            if i % 2 == 0 { ctx.fill(Path(CGRect(x: x, y: y0 + CGFloat(row) * sq, width: sq, height: sq)), with: .color(ink.opacity(0.45))) }
                            x += sq; i += 1
                        }
                    }
                }
            case "circles":
                ZStack {
                    ForEach(0..<5) { i in
                        Circle().stroke(ink.opacity(0.16), lineWidth: 2).frame(width: 40 + CGFloat(i) * 34, height: 40 + CGFloat(i) * 34)
                    }
                }
                .frame(width: w, height: h)
                .offset(y: 30)
            case "diamonds":
                Canvas { ctx, size in
                    let s: CGFloat = 22
                    var y: CGFloat = 0, row = 0
                    while y < size.height + s {
                        var x: CGFloat = row % 2 == 0 ? 0 : s / 2
                        while x < size.width + s {
                            var p = Path()
                            p.move(to: CGPoint(x: x, y: y - s / 2)); p.addLine(to: CGPoint(x: x + s / 2, y: y))
                            p.addLine(to: CGPoint(x: x, y: y + s / 2)); p.addLine(to: CGPoint(x: x - s / 2, y: y)); p.closeSubpath()
                            ctx.stroke(p, with: .color(ink.opacity(0.1)), lineWidth: 1)
                            x += s
                        }
                        y += s / 2; row += 1
                    }
                }
            case "skyline":
                Canvas { ctx, size in
                    var r = SeededRandom(seed)
                    var x: CGFloat = 0
                    var p = Path()
                    while x < size.width {
                        let bw = 8 + r.next() * 16, bh = 18 + r.next() * 46
                        p.addRect(CGRect(x: x, y: size.height - bh, width: bw, height: bh))
                        x += bw + 1
                    }
                    ctx.fill(p, with: .color(ink.opacity(0.22)))
                }
            default:
                EmptyView()
            }
        }
    }
}

// MARK: - Cartão na área "Pedais de músicas"

struct SongPedalCard: View {
    @Environment(PedalController.self) private var controller
    let pedal: SongPedal
    let library: SongPedalLibrary
    @LocalState private var showInfo = false
    @LocalState private var confirmDelete = false
    @LocalState private var showStore = false

    private var isActive: Bool { controller.activeSongPedalID == pedal.id }
    private var accent: Color { Color(hex: pedal.design.style.accentColor, fallback: .pink) }

    var body: some View {
        CardFrame(tint: accent, isOn: isActive) {
            VStack(alignment: .leading, spacing: 0) {
                Text(pedal.title).font(.headline).lineLimit(1)
                Text(pedal.band).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            Button { showInfo.toggle() } label: { Image(systemName: "info.circle") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help(L("Como este timbre foi montado"))
                .popover(isPresented: $showInfo, arrowEdge: .bottom) { SongPedalInfo(pedal: pedal) }
            Menu {
                Button(L("Carregar na pedaleira")) { load() }
                    .disabled(controller.editBuffer == nil)
                Button(L("Gravar num patch da pedaleira…")) { showStore = true }
                    .disabled(!controller.canStore)
                if let v = pedal.video {
                    Button(L("Abrir o vídeo no YouTube")) { NSWorkspace.shared.open(v.watchURL) }
                }
                Divider()
                Button(L("Excluir pedal…"), role: .destructive) { confirmDelete = true }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        } selector: {
            HStack(spacing: 8) {
                Text(statusLine)
                    .font(.caption2)
                    .foregroundStyle(isActive ? accent : .secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    showStore = true
                } label: {
                    Label(L("Gravar…"), systemImage: "square.and.arrow.down")
                }
                .controlSize(.small)
                .disabled(!controller.canStore)
                .help(controller.canStore ? L("Grava este pedal num dos patches A0–J9 da pedaleira") : L("Conecte a pedaleira e espere a lista de patches carregar"))
            }
            .frame(minHeight: 22)
        } content: {
            SongPedalView(pedal: pedal, isActive: isActive, onKnob: { m, p, v in
                var updated = pedal
                var patch = updated.patch
                patch.setValue(v, module: m.index, prm: p.prm)
                updated.patch = patch
                library.update(updated)
                if isActive { controller.setValue(v, module: m.index, prm: p.prm) }
            }, onFootswitch: load)
        }
        .sheet(isPresented: $showStore) { SongPedalStoreSheet(pedal: pedal, library: library) }
        .confirmationDialog(L("Excluir o pedal \"%@\"?", pedal.design.style.pedalName), isPresented: $confirmDelete) {
            Button(L("Excluir"), role: .destructive) {
                if isActive { controller.activeSongPedalID = nil }
                library.remove(pedal.id)
            }
        } message: {
            Text(L("Ele sai da biblioteca do app. Patches já gravados na pedaleira não mudam."))
        }
    }

    private var statusLine: String {
        if let slot = pedal.storedSlot {
            let same = controller.storedPatches[slot] == pedal.patch
            return same ? L("Gravado no patch %@", PedalController.label(slot)) : L("Gravado em %@ (com mudanças depois)", PedalController.label(slot))
        }
        return isActive ? L("Tocando na pedaleira, ainda não gravado") : L("Clique no footswitch para ouvir")
    }

    private func load() {
        guard controller.editBuffer != nil else {
            controller.report(L("Conecte a pedaleira para ouvir este timbre."))
            return
        }
        controller.loadIntoEditBuffer(pedal.patch)
        controller.activeSongPedalID = pedal.id
        controller.report(L("Timbre \"%@\" carregado. Para guardar, use Gravar… no cartão do pedal.", pedal.design.style.pedalName))
    }
}

/// Escolhe em qual patch (A0–J9) gravar um pedal de música.
struct SongPedalStoreSheet: View {
    @Environment(PedalController.self) private var controller
    @Environment(\.dismiss) private var dismiss
    let pedal: SongPedal
    let library: SongPedalLibrary
    @LocalState private var slot = 0
    @LocalState private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "square.and.arrow.down").font(.title2).foregroundStyle(Color(hex: pedal.design.style.accentColor, fallback: .accentColor))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Gravar \"%@\" na pedaleira", pedal.design.style.pedalName)).font(.title3.weight(.semibold))
                    Text("\(pedal.title) — \(pedal.band)").font(.caption).foregroundStyle(.secondary)
                }
            }
            Text(L("A G2Nu guarda 100 patches (A0 a J9), os mesmos da lista à esquerda. Escolha um para receber este timbre: o que estiver nele será substituído."))
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)

            Form {
                TextField(L("Nome do patch"), text: $name)
                    .onChange(of: name) { _, new in
                        let clean = Patch.sanitizeName(new)
                        if clean != new { name = clean }
                    }
                    .help(L("Até 8 caracteres, sem acentos. É o nome que aparece no visor da pedaleira."))
                Picker(L("Gravar no patch"), selection: $slot) {
                    ForEach(0..<G2NuProtocol.patchCount, id: \.self) { s in
                        Text("\(PedalController.label(s))  \(controller.patchNames[s] ?? "")").tag(s)
                    }
                }
            }
            .formStyle(.grouped)
            .frame(height: 120)

            Label {
                Text(L("O patch %@%@ será substituído. O app guarda uma cópia automática antes; para desfazer, use Arquivo › Restaurar patches de um backup….", PedalController.label(slot), controller.patchNames[slot].map { " (\"\($0)\")" } ?? ""))
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
            .font(.callout)

            HStack {
                Spacer()
                Button(L("Cancelar"), role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L("Gravar em %@", PedalController.label(slot))) { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || !controller.canStore)
            }
        }
        .padding(20)
        .frame(width: 460)
        .onAppear {
            name = pedal.patch.name.isEmpty ? pedal.design.patchName : pedal.patch.name
            slot = pedal.storedSlot ?? controller.currentSlot ?? 0
        }
    }

    private func save() {
        var updated = pedal
        var p = updated.patch
        p.name = name
        updated.patch = p
        updated.storedSlot = slot
        library.update(updated)
        let id = pedal.id
        controller.store(p, toSlot: slot) { controller.activeSongPedalID = id }
        dismiss()
    }
}

struct SongPedalInfo: View {
    let pedal: SongPedal

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(pedal.title) — \(pedal.band)").font(.headline)
                HStack {
                    Text(L("Confiança: %@", L(pedal.design.confidence)))
                    if let bpm = pedal.features?.bpm { Text(String(format: "· %.0f BPM", bpm)) }
                }
                .font(.caption).foregroundStyle(.secondary)
                Text(pedal.design.summary)
                if !pedal.design.playingTips.isEmpty {
                    Text(L("Dicas")).font(.subheadline.weight(.semibold))
                    Text(pedal.design.playingTips)
                }
                Text(L("Cadeia")).font(.subheadline.weight(.semibold))
                ForEach(Array(pedal.design.modules.filter(\.on).enumerated()), id: \.offset) { _, m in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(m.module) · \(m.type)").font(.callout.weight(.semibold))
                        Text(m.params.map { "\($0.name) \($0.value)" }.joined(separator: " · ")).font(.caption.monospaced()).foregroundStyle(.secondary)
                        Text(m.why).font(.caption)
                    }
                }
                Text(L("Visual: %@", pedal.design.style.rationale)).font(.caption).foregroundStyle(.secondary)
                if !pedal.warnings.isEmpty {
                    Text(L("Ajustes automáticos: ") + pedal.warnings.joined(separator: " ")).font(.caption2).foregroundStyle(.orange)
                }
                Text(L("Timbre aproximado, montado pelo app a partir do estilo da banda e de medições do áudio."))
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(16)
            .frame(width: 360, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: 520)
    }
}
