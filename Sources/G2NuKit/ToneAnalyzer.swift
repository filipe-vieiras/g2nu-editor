import Accelerate
import Foundation

/// Medições aproximadas de um trecho de música (mix completa), usadas como
/// pistas para montar um timbre. Não isolam a guitarra: descrevem o som todo.
public struct AudioFeatures: Codable, Sendable, Equatable {
    public var seconds: Double
    /// Andamento estimado (BPM) e confiança 0–1.
    public var bpm: Double?
    public var bpmConfidence: Double
    /// Nível médio (dBFS) e fator de crista (pico/RMS, dB): crista baixa = som comprimido/saturado.
    public var rmsDB: Double
    public var crestDB: Double
    /// Centroide espectral (Hz): quanto maior, mais brilhante.
    public var centroidHz: Double
    /// Planicidade espectral 0–1: perto de 1 = ruidoso/saturado, perto de 0 = tonal/limpo.
    public var flatness: Double
    /// Energia relativa (dB) nas bandas do EQ da G2Nu, comparada a um som equilibrado (ruído rosa).
    public var bands: [Band]
    /// Queda média do som depois dos ataques (dB/s): perto de zero = muita ambiência.
    public var decayDBPerSecond: Double?
    /// Correlação entre canais esquerdo e direito (1 = mono; baixo = estéreo largo).
    public var stereoCorrelation: Double?

    public struct Band: Codable, Sendable, Equatable {
        public var name: String
        public var relativeDB: Double
    }

    public var ambienceLabel: String {
        guard let d = decayDBPerSecond else { return "indeterminada" }
        switch d {
        case (-25)...: return "muita ambiência (reverb/delay longos)"
        case (-50)...: return "ambiência média"
        default: return "som seco"
        }
    }

    /// Resumo em texto para mandar ao modelo.
    public var summary: String {
        var lines: [String] = []
        lines.append(String(format: "Trecho analisado: %.0f s da mix completa (não é a guitarra isolada).", seconds))
        if let bpm { lines.append(String(format: "Andamento estimado: %.0f BPM (confiança %.0f%%).", bpm, bpmConfidence * 100)) }
        lines.append(String(format: "Nível RMS: %.1f dBFS; fator de crista: %.1f dB (abaixo de ~10 dB sugere muita compressão/saturação).", rmsDB, crestDB))
        lines.append(String(format: "Centroide espectral: %.0f Hz; planicidade: %.2f (0 = tonal/limpo, 1 = ruidoso/saturado).", centroidHz, flatness))
        lines.append("Bandas do EQ relativas a um som equilibrado: " + bands.map { String(format: "%@ %+.1f dB", $0.name, $0.relativeDB) }.joined(separator: ", ") + ".")
        if let d = decayDBPerSecond { lines.append(String(format: "Queda depois dos ataques: %.0f dB/s → %@.", d, ambienceLabel)) }
        if let c = stereoCorrelation { lines.append(String(format: "Correlação estéreo E/D: %.2f (abaixo de ~0,6 = imagem larga: chorus, delay estéreo ou guitarras dobradas).", c)) }
        return lines.joined(separator: "\n")
    }
}

/// Acumula áudio (estéreo ou mono) e calcula `AudioFeatures`.
/// `append` pode ser chamado de qualquer thread.
public final class ToneAnalyzer: @unchecked Sendable {
    public let sampleRate: Double
    public let maxSeconds: Double
    private let lock = NSLock()
    private var mono: [Float] = []
    private var sumLL = 0.0, sumRR = 0.0, sumLR = 0.0
    private var recentRMS: Float = 0

    public init(sampleRate: Double, maxSeconds: Double = 60) {
        self.sampleRate = sampleRate
        self.maxSeconds = maxSeconds
        mono.reserveCapacity(Int(sampleRate * maxSeconds))
    }

    public var duration: Double { lock.withLock { Double(mono.count) / sampleRate } }
    public var isFull: Bool { duration >= maxSeconds }
    /// Nível recente (0–1), para medidor na tela.
    public var level: Float { lock.withLock { recentRMS } }

    public func append(left: UnsafeBufferPointer<Float>, right: UnsafeBufferPointer<Float>?) {
        lock.withLock {
            let room = Int(sampleRate * maxSeconds) - mono.count
            let n = min(left.count, max(room, 0))
            guard n > 0 else { return }
            var sq: Float = 0
            for i in 0..<n {
                let l = left[i]
                let r = right?[i] ?? l
                let m = (l + r) * 0.5
                mono.append(m)
                sq += m * m
                sumLL += Double(l * l); sumRR += Double(r * r); sumLR += Double(l * r)
            }
            recentRMS = sqrt(sq / Float(n))
        }
    }

    public func append(_ samples: [Float]) {
        samples.withUnsafeBufferPointer { append(left: $0, right: nil) }
    }

    public func analyze() -> AudioFeatures {
        let (x, ll, rr, lr) = lock.withLock { (mono, sumLL, sumRR, sumLR) }
        return Self.analyze(x, sampleRate: sampleRate, stereo: (ll, rr, lr))
    }

    static let bandDefs: [(name: String, lo: Double, hi: Double, center: Double)] = [
        ("160Hz", 100, 250, 160), ("400Hz", 250, 570, 400), ("800Hz", 570, 1600, 800),
        ("3.2kHz", 1600, 4500, 3200), ("6.4kHz", 4500, 9000, 6400), ("12kHz", 9000, 16000, 12000),
    ]

    static func analyze(_ x: [Float], sampleRate sr: Double, stereo: (Double, Double, Double)) -> AudioFeatures {
        let n = 2048, hop = 512, log2n = vDSP_Length(11)
        let seconds = Double(x.count) / sr
        var features = AudioFeatures(seconds: seconds, bpm: nil, bpmConfidence: 0, rmsDB: -120, crestDB: 0,
                                     centroidHz: 0, flatness: 0, bands: [], decayDBPerSecond: nil, stereoCorrelation: nil)
        guard x.count > n * 4, let setup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2)) else { return features }
        defer { vDSP_destroy_fftsetup(setup) }

        // Nível e crista.
        var rms: Float = 0, peak: Float = 0
        vDSP_rmsqv(x, 1, &rms, vDSP_Length(x.count))
        vDSP_maxmgv(x, 1, &peak, vDSP_Length(x.count))
        features.rmsDB = 20 * log10(Double(max(rms, 1e-9)))
        features.crestDB = 20 * log10(Double(max(peak, 1e-9)) / Double(max(rms, 1e-9)))
        let (ll, rr, lr) = stereo
        if ll > 0, rr > 0 { features.stereoCorrelation = lr / sqrt(ll * rr) }

        var window = [Float](repeating: 0, count: n)
        vDSP_hann_window(&window, vDSP_Length(n), Int32(vDSP_HANN_NORM))
        let half = n / 2
        var avgSpectrum = [Double](repeating: 0, count: half)
        var prevMag = [Float](repeating: 0, count: half)
        var flux: [Float] = []
        var frameDB: [Double] = []
        var centroidSum = 0.0, flatSum = 0.0, weightSum = 0.0
        var frame = [Float](repeating: 0, count: n)
        var real = [Float](repeating: 0, count: half), imag = [Float](repeating: 0, count: half)
        var power = [Float](repeating: 0, count: half)
        var mag = [Float](repeating: 0, count: half)
        let binHz = sr / Double(n)

        var start = 0
        while start + n <= x.count {
            x.withUnsafeBufferPointer { xp in
                vDSP_vmul(xp.baseAddress! + start, 1, window, 1, &frame, 1, vDSP_Length(n))
            }
            real.withUnsafeMutableBufferPointer { rp in
                imag.withUnsafeMutableBufferPointer { ip in
                    var split = DSPSplitComplex(realp: rp.baseAddress!, imagp: ip.baseAddress!)
                    frame.withUnsafeBufferPointer { fp in
                        fp.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: half) {
                            vDSP_ctoz($0, 2, &split, 1, vDSP_Length(half))
                        }
                    }
                    vDSP_fft_zrip(setup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                    split.imagp[0] = 0  // descarta Nyquist empacotado
                    vDSP_zvmags(&split, 1, &power, 1, vDSP_Length(half))
                }
            }
            var total: Float = 0
            vDSP_sve(power, 1, &total, vDSP_Length(half))
            frameDB.append(10 * log10(Double(total) / Double(n * n) + 1e-12))
            // Fluxo espectral (para achar ataques/tempo).
            var count = Int32(half)
            vvsqrtf(&mag, power, &count)
            var f: Float = 0
            for k in 1..<half { let d = mag[k] - prevMag[k]; if d > 0 { f += d } }
            flux.append(f)
            swap(&mag, &prevMag)
            // Espectro médio, centroide e planicidade (só quadros com som).
            if total > 1e-6 {
                var c = 0.0, logSum = 0.0, lin = 0.0
                for k in 1..<half {
                    let p = Double(power[k])
                    avgSpectrum[k] += p
                    c += Double(k) * binHz * p
                    logSum += log(p + 1e-12)
                    lin += p
                }
                let w = Double(total)
                centroidSum += (c / lin) * w
                let geo = exp(logSum / Double(half - 1)), arith = lin / Double(half - 1)
                flatSum += (geo / arith) * w
                weightSum += w
            }
            start += hop
        }
        if weightSum > 0 {
            features.centroidHz = centroidSum / weightSum
            features.flatness = flatSum / weightSum
        }

        // Bandas do EQ, compensadas para ruído rosa.
        var bandDB: [Double] = []
        for b in bandDefs {
            let lo = max(1, Int(b.lo / binHz)), hi = min(half - 1, Int(b.hi / binHz))
            guard hi > lo else { bandDB.append(-120); continue }
            let density = avgSpectrum[lo...hi].reduce(0, +) / Double(hi - lo + 1)
            bandDB.append(10 * log10(density + 1e-20) + 10 * log10(b.center))
        }
        let mean = bandDB.reduce(0, +) / Double(bandDB.count)
        features.bands = zip(bandDefs, bandDB).map { .init(name: $0.name, relativeDB: ($1 - mean).rounded(toPlaces: 1)) }

        // Tempo: autocorrelação do fluxo espectral, com preferência suave por ~120 BPM.
        let fr = sr / Double(hop)
        if flux.count > Int(fr * 4) {
            let m = flux.reduce(0, +) / Float(flux.count)
            let o = flux.map { max($0 - m, 0) }
            let minLag = Int(fr * 60 / 200), maxLag = min(Int(fr * 60 / 60), o.count / 2)
            var ac0: Float = 0
            vDSP_dotpr(o, 1, o, 1, &ac0, vDSP_Length(o.count))
            var best = (lag: 0, score: -Double.infinity, raw: 0.0)
            var acs = [Double](repeating: 0, count: maxLag + 2)
            for lag in minLag...maxLag {
                var s: Float = 0
                o.withUnsafeBufferPointer { op in
                    vDSP_dotpr(op.baseAddress!, 1, op.baseAddress! + lag, 1, &s, vDSP_Length(o.count - lag))
                }
                let v = Double(s) / Double(o.count - lag)
                acs[lag] = v
                let bpm = fr * 60 / Double(lag)
                let prior = exp(-0.5 * pow(log2(bpm / 120) / 0.9, 2))
                let score = v * prior
                if score > best.score { best = (lag, score, v) }
            }
            if best.lag > minLag, best.lag < maxLag, ac0 > 0 {
                // Interpolação parabólica do pico.
                let a = acs[best.lag - 1], b = acs[best.lag], c = acs[best.lag + 1]
                let denom = a - 2 * b + c
                let shift = denom != 0 ? 0.5 * (a - c) / denom : 0
                let lag = Double(best.lag) + max(-0.5, min(0.5, shift))
                features.bpm = (fr * 60 / lag).rounded(toPlaces: 1)
                features.bpmConfidence = max(0, min(1, best.raw / (Double(ac0) / Double(o.count))))
            }
        }

        // Ambiência: quanto o nível cai nos ~300 ms depois de cada ataque forte.
        let span = Int(0.3 * fr)
        if frameDB.count > span * 3 {
            let sorted = frameDB.sorted()
            let median = sorted[sorted.count / 2]
            var slopes: [Double] = []
            var i = 1
            while i < frameDB.count - span - 1 {
                if frameDB[i] > frameDB[i - 1], frameDB[i] >= frameDB[i + 1], frameDB[i] > median + 6 {
                    let drop = frameDB[i + span] - frameDB[i]
                    slopes.append(drop / 0.3)
                    i += span
                } else {
                    i += 1
                }
            }
            if slopes.count >= 3 {
                let s = slopes.sorted()
                features.decayDBPerSecond = s[s.count / 2].rounded(toPlaces: 0)
            }
        }
        return features
    }
}

extension Double {
    func rounded(toPlaces p: Int) -> Double {
        let m = pow(10, Double(p))
        return (self * m).rounded() / m
    }
}
