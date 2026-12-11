import AppKit
import G2NuKit
import SwiftUI

/// Liga/desliga a coleta de áudio a partir da thread de áudio.
final class CaptureGate: @unchecked Sendable {
    private let lock = NSLock()
    private var _open = false
    var open: Bool {
        get { lock.withLock { _open } }
        set { lock.withLock { _open = newValue } }
    }
}

/// Fluxo "criar pedal de uma música": vídeo → escuta → gerador local → pedal.
@MainActor
@Observable
final class SongPedalCreatorModel {
    enum Phase: Equatable {
        case idle, loadingVideo, ready, listening, designing
        case done(UUID)
        case failed(String)
    }

    static let listenSeconds = 45.0
    static let minimumSeconds = 12.0

    var link = ""
    var band = ""
    var phase: Phase = .idle
    /// Patch atual da pedaleira, usado como base (mantém bits que o timbre não define).
    var basePatch: Patch?
    private(set) var video: YouTubeVideo?
    private(set) var palette: [String] = []
    private(set) var captured: Double = 0
    private(set) var level: Float = 0
    private(set) var listenError: String?
    let player = YouTubePlayer()

    private var analyzer: ToneAnalyzer?
    private var tap: AnyObject?
    private let gate = CaptureGate()
    private var ticker: Timer?

    var isBusy: Bool { [.loadingVideo, .listening, .designing].contains(phase) }

    func loadVideo() async {
        guard let id = YouTubeVideo.videoID(from: link) else {
            phase = .failed(L("Não reconheci esse link. Cole o endereço de um vídeo do YouTube (youtube.com/watch?v=… ou youtu.be/…)."))
            return
        }
        phase = .loadingVideo
        do {
            let v = try await YouTubeVideo.fetch(id: id)
            video = v
            if band.trimmingCharacters(in: .whitespaces).isEmpty { band = Self.guessBand(from: v) }
            player.load(id)
            phase = .ready
            palette = await v.thumbnailPalette()
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    /// Nome provável da banda: "Banda - Música" no título, ou o canal sem "VEVO"/"- Topic".
    static func guessBand(from v: YouTubeVideo) -> String {
        if let r = v.title.range(of: " - ") { return String(v.title[..<r.lowerBound]).trimmingCharacters(in: .whitespaces) }
        var c = v.channel
        for suffix in ["VEVO", " - Topic", "Official", "TV"] where c.hasSuffix(suffix) { c = String(c.dropLast(suffix.count)) }
        return c.trimmingCharacters(in: .whitespaces)
    }

    func startListening() {
        listenError = nil
        guard #available(macOS 14.2, *) else {
            listenError = L("A escuta precisa do macOS 14.2 ou mais novo. Use \"Criar sem escutar\".")
            return
        }
        let t = SystemAudioTap()
        let gate = gate
        do {
            try t.start()
        } catch {
            listenError = error.localizedDescription
            return
        }
        let a = ToneAnalyzer(sampleRate: t.sampleRate, maxSeconds: Self.listenSeconds)
        t.onSamples = { l, r in if gate.open { a.append(left: l, right: r) } }
        analyzer = a
        tap = t
        captured = 0
        phase = .listening
        player.play()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        guard let a = analyzer else { return }
        // Só conta enquanto o clipe está tocando (pausas e anúncios não entram).
        gate.open = player.state.playing && player.state.time > 1
        captured = a.duration
        level = gate.open ? a.level : 0
        if a.isFull { Task { await finishListening() } }
    }

    func cancelListening() {
        stopCapture()
        phase = .ready
    }

    private func stopCapture() {
        ticker?.invalidate()
        ticker = nil
        gate.open = false
        if #available(macOS 14.2, *) { (tap as? SystemAudioTap)?.stop() }
        tap = nil
    }

    func finishListening() async {
        guard phase == .listening else { return }
        stopCapture()
        let features = analyzer.map { $0.duration >= Self.minimumSeconds ? $0.analyze() : nil } ?? nil
        await design(features: features)
    }

    func design(features: AudioFeatures?) async {
        let bandName = band.trimmingCharacters(in: .whitespaces)
        guard !bandName.isEmpty else {
            phase = .failed(L("Informe o nome da banda ou artista."))
            return
        }
        phase = .designing
        // Tudo local: estilo da banda (tabela do app) + medições do áudio + cores da capa.
        let d = LocalToneDesigner.design(band: bandName, videoTitle: video?.title, features: features, palette: palette)
        let base = basePatch ?? Patch(bytes: [UInt8](repeating: 0, count: PatchLayout.byteCount))
        let (patch, warnings) = d.makePatch(base: base)
        var pedal = SongPedal(band: bandName, video: video, design: d, features: features, palette: palette, warnings: warnings, patchHex: "")
        pedal.patch = patch
        SongPedalLibrary.shared.add(pedal)
        phase = .done(pedal.id)
        player.pause()
    }

    func reset() {
        stopCapture()
        player.stop()
        video = nil
        palette = []
        link = ""
        band = ""
        captured = 0
        phase = .idle
    }
}

struct SongPedalCreatorView: View {
    @Environment(PedalController.self) private var controller
    @LocalState private var model = SongPedalCreatorModel()
    @LocalState private var storePedal: SongPedal?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                inputs
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(.black)
                    if model.video != nil {
                        YouTubePlayerView(player: model.player)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "play.rectangle").font(.system(size: 40))
                            Text(L("O clipe toca aqui, no player oficial do YouTube.")).font(.callout)
                        }
                        .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .aspectRatio(16 / 9, contentMode: .fit)
                if let v = model.video {
                    HStack(spacing: 6) {
                        Text(v.title).font(.callout.weight(.semibold)).lineLimit(1)
                        Text("· \(v.channel)").font(.callout).foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                        ForEach(model.palette.prefix(5), id: \.self) { hex in
                            Circle().fill(Color(hex: hex)).frame(width: 12, height: 12).help(L("Cor da capa %@", hex))
                        }
                    }
                }
                actions
                Spacer(minLength: 0)
            }
            .padding(20)
            .frame(minWidth: 520, idealWidth: 600)

            Divider()

            result
                .frame(width: 300)
                .padding(20)
        }
        .frame(minWidth: 860, minHeight: 560)
        .sheet(item: $storePedal) { p in SongPedalStoreSheet(pedal: p, library: SongPedalLibrary.shared) }
        .onDisappear { model.reset() }
        .onAppear { model.basePatch = controller.editBuffer }
        .onChange(of: controller.editBuffer) { _, p in if model.phase != .designing { model.basePatch = p } }
    }

    // MARK: Entrada

    private var inputs: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Pedal da Música")).font(.title2.weight(.bold))
            Text(L("Cole o link de um clipe, diga a banda e deixe o app escutar. O próprio app monta um timbre aproximado para a G2Nu e desenha um pedal com a cara da banda — tudo no Mac, sem custo."))
                .font(.callout).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                TextField(L("Link do YouTube"), text: Binding(get: { model.link }, set: { model.link = $0 }))
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { Task { await model.loadVideo() } }
                Button(L("Carregar")) { Task { await model.loadVideo() } }
                    .disabled(model.link.isEmpty || model.isBusy)
            }
            TextField(L("Banda ou artista"), text: Binding(get: { model.band }, set: { model.band = $0 }))
                .textFieldStyle(.roundedBorder)
        }
    }

    // MARK: Ações

    @ViewBuilder
    private var actions: some View {
        Group {
            switch model.phase {
            case .idle, .loadingVideo:
                if model.phase == .loadingVideo { ProgressView().controlSize(.small) }
            case .ready, .failed, .done:
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Button {
                            model.startListening()
                        } label: {
                            Label(L("Escutar e criar pedal"), systemImage: "waveform")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.video == nil || model.band.isEmpty)
                        Button(L("Criar sem escutar")) { Task { await model.design(features: nil) } }
                            .disabled(model.band.isEmpty)
                            .help(L("Usa só o estilo da banda, sem medir o áudio"))
                    }
                    Text(L("O app escuta %ld s do clipe pelo áudio do Mac (só enquanto ele toca; nada é gravado em disco). Na primeira vez o macOS pede permissão para captar o áudio do sistema. Feche outros sons durante a escuta.", Int(SongPedalCreatorModel.listenSeconds)))
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let e = model.listenError {
                        Label(e, systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if case .failed(let msg) = model.phase {
                        Label(msg, systemImage: "xmark.octagon").font(.caption).foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            case .listening:
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        ProgressView(value: model.captured, total: SongPedalCreatorModel.listenSeconds)
                        Text("\(Int(model.captured)) / \(Int(SongPedalCreatorModel.listenSeconds)) s").font(.caption.monospacedDigit())
                    }
                    LevelMeter(level: model.level)
                    HStack {
                        Text(model.player.state.playing ? L("Escutando…") : L("Dê play no clipe para o app escutar."))
                            .font(.callout)
                        Spacer()
                        Button(L("Cancelar")) { model.cancelListening() }
                        Button(L("Já basta")) { Task { await model.finishListening() } }
                            .disabled(model.captured < SongPedalCreatorModel.minimumSeconds)
                            .help(L("Analisa o que já foi escutado (mínimo %ld s)", Int(SongPedalCreatorModel.minimumSeconds)))
                    }
                }
            case .designing:
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small)
                    Text(L("Montando o timbre e o pedal…")).font(.callout)
                }
            }
        }
    }

    // MARK: Resultado

    @ViewBuilder
    private var result: some View {
        if case .done(let id) = model.phase, let pedal = SongPedalLibrary.shared.pedals.first(where: { $0.id == id }) {
            ScrollView {
                VStack(spacing: 14) {
                    SongPedalView(pedal: pedal, isActive: controller.activeSongPedalID == pedal.id, onFootswitch: { load(pedal) })
                    Text(pedal.design.summary).font(.callout).fixedSize(horizontal: false, vertical: true)
                    Button {
                        load(pedal)
                    } label: {
                        Label(L("Ouvir na pedaleira"), systemImage: "guitars")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(controller.editBuffer == nil)
                    Button {
                        storePedal = pedal
                    } label: {
                        Label(L("Gravar num patch…"), systemImage: "square.and.arrow.down")
                    }
                    .disabled(!controller.canStore)
                    Text(L("O pedal também fica em \"Pedais de músicas\", na janela principal, onde dá para ajustar os knobs e gravar depois."))
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(L("Criar outro")) { model.reset() }
                }
            }
        } else {
            VStack(spacing: 12) {
                Image(systemName: "guitars").font(.system(size: 44)).foregroundStyle(.tertiary)
                Text(L("O pedal criado aparece aqui.")).foregroundStyle(.secondary)
                Text(L("O timbre é uma aproximação: a gravação passa por mixagem, e a G2Nu tem os efeitos dela. Use como ponto de partida e ajuste no ouvido."))
                    .font(.caption).foregroundStyle(.tertiary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func load(_ pedal: SongPedal) {
        guard controller.editBuffer != nil else { return }
        controller.loadIntoEditBuffer(pedal.patch)
        controller.activeSongPedalID = pedal.id
        controller.report(L("Timbre \"%@\" carregado. Ajuste à vontade e use Gravar… para salvar num patch.", pedal.design.style.pedalName))
    }
}

struct LevelMeter: View {
    let level: Float
    var body: some View {
        GeometryReader { geo in
            let v = CGFloat(min(1, max(0, (20 * log10(max(level, 1e-5)) + 60) / 60)))
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule().fill(LinearGradient(colors: [.green, .yellow, .red], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * v)
            }
        }
        .frame(height: 6)
        .animation(.linear(duration: 0.15), value: level)
    }
}

// MARK: - Área na janela principal

struct SongPedalsSection: View {
    @Environment(\.openWindow) private var openWindow
    let library = SongPedalLibrary.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("Pedais de músicas")).font(.title3.weight(.semibold))
                Spacer()
                Button {
                    openWindow(id: "song-pedal")
                } label: {
                    Label(L("Criar pedal de uma música…"), systemImage: "music.note.list")
                }
                .help(L("Escuta um clipe do YouTube e cria um timbre e um pedal com a cara da banda"))
            }
            if library.pedals.isEmpty {
                Text(L("Nenhum ainda. Clique em \"Criar pedal de uma música…\", cole o link de um clipe e diga a banda."))
                    .font(.callout).foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: CardFrame<EmptyView, EmptyView, EmptyView>.width, maximum: CardFrame<EmptyView, EmptyView, EmptyView>.width), spacing: 14, alignment: .top)], alignment: .leading, spacing: 12) {
                    ForEach(library.pedals) { p in
                        SongPedalCard(pedal: p, library: library)
                    }
                }
            }
        }
    }
}
