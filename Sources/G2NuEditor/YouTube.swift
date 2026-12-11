import AppKit
import G2NuKit
import SwiftUI
import WebKit

/// Informações públicas de um vídeo do YouTube (via oEmbed; nada é baixado além da capa).
struct YouTubeVideo: Codable, Equatable {
    var id: String
    var title: String
    var channel: String
    var thumbnailURL: URL?

    var watchURL: URL { URL(string: "https://www.youtube.com/watch?v=\(id)")! }

    /// Extrai o ID de links como youtu.be/ID, youtube.com/watch?v=ID, /shorts/ID, /embed/ID, music.youtube.com.
    static func videoID(from text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let valid = { (s: String) -> String? in
            let ok = s.count == 11 && s.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
            return ok ? s : nil
        }
        if let v = valid(t) { return v }
        guard let comps = URLComponents(string: t.hasPrefix("http") ? t : "https://" + t), let host = comps.host?.lowercased() else { return nil }
        if host.hasSuffix("youtu.be") { return valid(String(comps.path.dropFirst()).components(separatedBy: "/").first ?? "") }
        guard host.contains("youtube.com") else { return nil }
        if let v = comps.queryItems?.first(where: { $0.name == "v" })?.value { return valid(v) }
        let parts = comps.path.split(separator: "/").map(String.init)
        if parts.count >= 2, ["shorts", "embed", "live", "v"].contains(parts[0]) { return valid(parts[1]) }
        return nil
    }

    static func fetch(id: String) async throws -> YouTubeVideo {
        var c = URLComponents(string: "https://www.youtube.com/oembed")!
        c.queryItems = [.init(name: "url", value: "https://www.youtube.com/watch?v=\(id)"), .init(name: "format", value: "json")]
        let (data, resp) = try await URLSession.shared.data(from: c.url!)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw NSError(domain: "YouTube", code: 1, userInfo: [NSLocalizedDescriptionKey: L("Vídeo não encontrado ou não pode ser incorporado.")])
        }
        struct OEmbed: Decodable { let title: String; let author_name: String; let thumbnail_url: String? }
        let o = try JSONDecoder().decode(OEmbed.self, from: data)
        return YouTubeVideo(id: id, title: o.title, channel: o.author_name, thumbnailURL: o.thumbnail_url.flatMap(URL.init(string:)))
    }

    /// Cores predominantes da capa (hex), da mais para a menos presente.
    func thumbnailPalette() async -> [String] {
        guard let url = thumbnailURL, let (data, _) = try? await URLSession.shared.data(from: url),
              let img = NSImage(data: data) else { return [] }
        return ColorPalette.dominant(in: img)
    }
}

enum ColorPalette {
    /// k-means simples em 40×40 pixels, ignorando as faixas pretas das capas.
    static func dominant(in image: NSImage, k: Int = 5) -> [String] {
        let side = 40
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                                         hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return [] }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        NSGraphicsContext.restoreGraphicsState()
        var px: [SIMD3<Double>] = []
        for y in 0..<side {
            for x in 0..<side {
                guard let c = rep.colorAt(x: x, y: y) else { continue }
                let v = SIMD3(Double(c.redComponent), Double(c.greenComponent), Double(c.blueComponent))
                if v.max() > 0.07 { px.append(v) }
            }
        }
        guard px.count >= k else { return [] }
        var centers = (0..<k).map { px[$0 * px.count / k] }
        var counts = [Int](repeating: 0, count: k)
        for _ in 0..<12 {
            var sums = [SIMD3<Double>](repeating: .zero, count: k)
            counts = [Int](repeating: 0, count: k)
            for p in px {
                let i = (0..<k).min { simd_len2(p - centers[$0]) < simd_len2(p - centers[$1]) }!
                sums[i] += p; counts[i] += 1
            }
            for i in 0..<k where counts[i] > 0 { centers[i] = sums[i] / Double(counts[i]) }
        }
        return zip(centers, counts).sorted { $0.1 > $1.1 }.filter { $0.1 > 0 }.map { c, _ in
            String(format: "#%02X%02X%02X", Int(c.x * 255), Int(c.y * 255), Int(c.z * 255))
        }
    }

    private static func simd_len2(_ v: SIMD3<Double>) -> Double { (v * v).sum() }
}

extension Color {
    init(hex: String, fallback: Color = .gray) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { self = fallback; return }
        self = Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

// MARK: - Player

/// Controla o player oficial embutido (estado lido por JavaScript).
@MainActor
final class YouTubePlayer: ObservableObject {
    struct State: Equatable { var playing = false; var time: Double = 0; var duration: Double = 0; var error: String? }
    @Published private(set) var state = State()
    let webView: WKWebView
    private var timer: Timer?

    init() {
        let cfg = WKWebViewConfiguration()
        cfg.mediaTypesRequiringUserActionForPlayback = []
        webView = WKWebView(frame: .zero, configuration: cfg)
    }

    func load(_ id: String, start: Int = 0) {
        var r = URLRequest(url: URL(string: "https://www.youtube.com/embed/\(id)?autoplay=1&rel=0&playsinline=1&start=\(start)")!)
        // Sem um referer o YouTube recusa o player embutido (erro 153).
        r.setValue("https://github.com/filipe-vieiras/g2nu-editor", forHTTPHeaderField: "Referer")
        webView.load(r)
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    func play() { webView.evaluateJavaScript("var v=document.querySelector('video'); if(v){v.play()}") }
    func pause() { webView.evaluateJavaScript("var v=document.querySelector('video'); if(v){v.pause()}") }

    func stop() {
        pause()
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        let js = "(function(){var v=document.querySelector('video');var e=document.querySelector('.ytp-error-content-wrap-reason');return JSON.stringify({p:v?!v.paused:false,t:v?v.currentTime:0,d:v?(v.duration||0):0,e:e?e.innerText:null})})()"
        webView.evaluateJavaScript(js) { [weak self] r, _ in
            guard let s = r as? String, let d = s.data(using: .utf8),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
            MainActor.assumeIsolated {
                self?.state = State(playing: o["p"] as? Bool ?? false, time: o["t"] as? Double ?? 0,
                                    duration: o["d"] as? Double ?? 0, error: o["e"] as? String)
            }
        }
    }
}

struct YouTubePlayerView: NSViewRepresentable {
    let player: YouTubePlayer
    func makeNSView(context: Context) -> WKWebView { player.webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
