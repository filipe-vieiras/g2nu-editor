import Foundation
@testable import G2NuKit

// Os testes comparam textos em português; fixa o idioma antes de qualquer L().
setenv("G2NU_LANG", "pt-BR", 1)

/// Dados reais capturados de uma G2Nu (firmware 1.10).
struct PatchTests {
    static func hex(_ s: String) -> [UInt8] { s.split(separator: " ").map { UInt8($0, radix: 16)! } }

    // Resposta ao 0x29 (buffer de edição), patch 36 "YngDrv".
    let editBufferReply = hex("F0 52 00 4C 28 0C 21 00 38 0B 20 40 45 36 69 42 2F 3A 36 27 18 22 04 00 02 00 08 0C 74 20 38 16 48 00 05 29 00 40 00 0C 00 00 59 6E 67 00 44 72 76 20 20 00 F7")
    // Resposta ao 0x09 para o patch 99 "MultiTap".
    let patch99Reply = hex("F0 52 00 4C 08 00 00 63 29 00 00 22 0C 38 41 04 71 06 1A 00 78 6F 09 31 46 18 24 03 00 02 18 48 00 59 22 50 28 16 5E 01 4D 00 00 40 06 00 00 4D 75 6C 00 74 69 54 61 70 00 2F 6B 46 7A 09 F7")

    func editBuffer() throws -> Patch {
        guard case .editBuffer(let p) = G2NuMessage.parse(editBufferReply) else {
            throw ParseError()
        }
        return p
    }

    struct ParseError: Error {}

    func layoutMatchesLegacyTable() {
        check(PatchLayout.widths.flatMap { $0 }.reduce(0, +) == 242)
        check(PatchLayout.field(module: 4, prm: 2) == .init(start: 65, width: 7))    // DRIVE Gain
        check(PatchLayout.field(module: 8, prm: 2) == .init(start: 158, width: 13))  // DELAY Time
        check(PatchLayout.pedalTarget == .init(start: 213, width: 3))
    }

    func decodeEditBuffer() throws {
        let p = try editBuffer()
        check(p.name == "YngDrv")
        check(p.level == 33)                    // exibido como 68
        check(p.isOn(module: 1) == false)       // COMP desligado
        check(p.value(module: 4, prm: 3) == 15)
        check(p.value(module: 8, prm: 2) == 466) // tempo do delay
        check(p[PatchLayout.pedalTarget] == 1)  // VOLUME
        check(p[PatchLayout.pedalMax] == 100)
    }

    func storedPatchChecksumAndTypes() throws {
        guard case .storedPatch(let slot, let p, let ok) = G2NuMessage.parse(patch99Reply) else {
            throw ParseError()
        }
        check(slot == 99)
        check(ok)
        check(p.name == "MultiTap")
        check(EffectCatalog.module(9)?.type(at: p.effectType(module: 9))?.name == "MultiTapD")
        // Gravar usa exatamente o formato que a pedaleira envia na leitura.
        check(G2NuProtocol.writePatch(p, toSlot: 99) == patch99Reply)
        check(G2NuMessage.parse(Self.hex("F0 52 00 4C 00 00 F7")) == .acknowledge)
    }

    func sevenBitRoundTripAndWriteMessage() throws {
        let p = try editBuffer()
        check(SevenBit.decode(SevenBit.encode(p.bytes)) == p.bytes)
        // Escrever o buffer de volta gera exatamente a mensagem recebida (mesmo comando 0x28).
        check(G2NuProtocol.writeEditBuffer(p) == editBufferReply)
    }

    func settersOnlyTouchTheirField() throws {
        var p = try editBuffer()
        let before = p
        p.setValue(127, module: 7, prm: 4)
        p.setValue(before.value(module: 7, prm: 4), module: 7, prm: 4)
        check(p == before)
        p.name = "Novo Patch Longo"
        check(p.name == "Novo Pat")
        check(p.level == before.level)
        p.level = 999 // satura no máximo do campo
        check(p.level == 63)
    }

    func catalogFitsDeviceFields() {
        check(EffectCatalog.modules.map(\.types.count) == [3, 9, 3, 30, 1, 4, 21, 5, 7])
        for m in EffectCatalog.modules {
            if let f = PatchLayout.field(module: m.index, prm: 1) {
                check(m.types.count - 1 <= f.maxValue, "\(m.key)")
            }
            for t in m.types {
                for prm in t.params {
                    let f = PatchLayout.field(module: m.index, prm: prm.prm)
                    check(f != nil, "\(m.key)/\(t.name)/\(prm.name)")
                    check(prm.max <= (f?.maxValue ?? 0), "\(m.key)/\(t.name)/\(prm.name)")
                }
            }
        }
    }

    func displayAndSlotNames() {
        check(G2NuProtocol.slotName(0) == "A0")
        check(G2NuProtocol.slotName(36) == "D6")
        check(G2NuProtocol.slotName(99) == "J9")
        let delay = EffectCatalog.module(8)!.types[0].params[0]   // DELAY/Delay Time
        check(delay.display(0) == "1 ms")
        check(delay.display(4999) == "5000 ms")
        check(delay.display(5000) == "♩ sinc 1")
        check(delay.display(5022) == "♩ sinc 23")
        let rate = EffectCatalog.module(2)!.types[3].params[1]    // EFX/Tremolo Rate
        check(rate.name == "Rate" && rate.display(50) == "50" && rate.display(51) == "♩ sinc 1")
        let chorusRate = EffectCatalog.module(7)!.types[0].params[1]
        check(chorusRate.display(49) == "50" && !chorusRate.isTempoSync(49))
    }

    func patchFileRoundTrip() {
        guard case .storedPatch(_, let p99, _) = G2NuMessage.parse(patch99Reply),
              case .editBuffer(let p36) = G2NuMessage.parse(editBufferReply) else { return check(false, "dumps") }
        var slots: [Int: Patch] = [:]
        for s in 0..<G2NuProtocol.patchCount { slots[s] = s == 99 ? p99 : p36 }
        check(PatchFile(slots: [0: p36]) == nil, "backup incompleto não é criado")
        guard let file = PatchFile(slots: slots, note: "teste", created: Date(timeIntervalSince1970: 0)) else { return check(false, "backup") }
        let back = try? JSONDecoder().decode(PatchFile.self, from: file.jsonData())
        check(back == file)
        check(back?.note == "teste" && back?.createdDate == Date(timeIntervalSince1970: 0))
        check(file.slotPatches.count == 100 && file.slotPatches[99] == p99)
        check(file.differences(from: slots).isEmpty)
        var changed = slots; changed[5] = p99; changed[99] = p36
        check(file.differences(from: changed) == [5, 99])
        check(file.samePatches(as: PatchFile(slots: slots)!))
        check(!file.samePatches(as: PatchFile(slots: changed)!))
        // Formato antigo: array puro, como em backups/.
        let legacy = "[{\"slot\": 3, \"name\": \"x\", \"data\": \"\(file.patches[3].data)\"}, {\"slot\": 120, \"name\": \"y\", \"data\": \"00\"}]"
        let old = try? JSONDecoder().decode(PatchFile.self, from: Data(legacy.utf8))
        check(old?.patches.count == 2 && old?.slotPatches == [3: p36], "array puro; slot inválido ignorado")
    }

    func toneAnalyzer() {
        // Ataques de ruído decaindo a cada 0,5 s (120 BPM), 20 s a 44,1 kHz.
        let sr = 44_100.0
        var x = [Float](repeating: 0, count: Int(sr * 20))
        var seed: UInt32 = 1
        func rnd() -> Float { seed = seed &* 1_664_525 &+ 1_013_904_223; return Float(seed >> 8) / Float(1 << 24) * 2 - 1 }
        for beat in stride(from: 0.0, to: 20.0, by: 0.5) {
            let s = Int(beat * sr)
            for i in 0..<Int(0.12 * sr) where s + i < x.count {
                x[s + i] = rnd() * 0.5 * exp(-Float(i) / Float(0.02 * sr))
            }
        }
        let a = ToneAnalyzer(sampleRate: sr)
        a.append(x)
        let f = a.analyze()
        check(abs((f.bpm ?? 0) - 120) < 3, "bpm \(f.bpm ?? 0)")
        check(f.bands.count == 6)
        check((f.decayDBPerSecond ?? 0) < -50, "ataques secos: \(f.decayDBPerSecond ?? 0)")
        check(f.summary.contains("BPM"))
        // Som grave (senoide 200 Hz) tem centroide bem menor que ruído branco.
        let sine = (0..<Int(sr * 5)).map { Float(sin(2 * Double.pi * 200 * Double($0) / sr)) * 0.5 }
        let noise = (0..<Int(sr * 5)).map { _ in rnd() * 0.5 }
        let fs = ToneAnalyzer(sampleRate: sr); fs.append(sine)
        let fn = ToneAnalyzer(sampleRate: sr); fn.append(noise)
        let cs = fs.analyze(), cn = fn.analyze()
        check(cs.centroidHz < 600 && cn.centroidHz > 5000, "centroides \(cs.centroidHz) \(cn.centroidHz)")
        check(cs.flatness < 0.1 && cn.flatness > 0.4, "planicidade \(cs.flatness) \(cn.flatness)")
        check(fs.duration == 5 && !fs.isFull)
    }

    func toneDesignToPatch() {
        guard case .editBuffer(let base) = G2NuMessage.parse(editBufferReply) else { return check(false, "dump") }
        let json = """
        {"song":"Teste","artist":"Banda","summary":"s","playing_tips":"t","confidence":"média","patch_name":"Teste Ç",
         "patch_level":80,
         "modules":[
          {"module":"DRIVE","on":true,"type":"MS Crunch","params":[{"name":"Gain","value":"70"},{"name":"Tone","value":"7"},{"name":"Level","value":"80"}],"why":"w"},
          {"module":"EQ","on":true,"type":"Equalizer","params":[{"name":"160Hz","value":"-2"},{"name":"400Hz","value":"0"},{"name":"800Hz","value":"+4"},{"name":"3.2kHz","value":"3"},{"name":"6.4kHz","value":"+12"},{"name":"12kHz","value":"-12"}],"why":"w"},
          {"module":"DELAY","on":true,"type":"Delay","params":[{"name":"Time","value":"375 ms"},{"name":"F.B","value":"30"},{"name":"Mix","value":"99999"}],"why":"w"},
          {"module":"REV","on":true,"type":"hall","params":[{"name":"Decay","value":"12"},{"name":"Tone","value":"5"}],"why":"w"},
          {"module":"MOD","on":true,"type":"Inexistente","params":[],"why":"w"}
         ],
         "pedal":{"target":"volume","min":0,"max":250},
         "knobs":[{"label":"GANHO","module":"DRIVE","param":"Gain"}],
         "style":{"pedal_name":"X","subtitle":"y","body_color":"#112233","ink_color":"#ffffff","accent_color":"#ff0000","finish":"gloss","font":"impact","decoration":"stars","rationale":"r"}}
        """
        guard let d = try? JSONDecoder().decode(ToneDesign.self, from: Data(json.utf8)) else { return check(false, "decode") }
        let (p, warnings) = d.makePatch(base: base)
        let drive = EffectCatalog.module(4)!, eq = EffectCatalog.module(5)!, delay = EffectCatalog.module(8)!, rev = EffectCatalog.module(9)!
        check(p.isOn(module: 4) && drive.types[p.effectType(module: 4)].name == "MS Crunch")
        let dt = drive.types[p.effectType(module: 4)]
        check(dt.params.map { $0.display(p.value(module: 4, prm: $0.prm)) } == ["70", "7", "80"], "drive")
        let et = eq.types[0]
        check(et.params.map { $0.display(p.value(module: 5, prm: $0.prm)) } == ["-2", "0", "+4", "+3", "+12", "-12"], "eq \(et.params.map { $0.display(p.value(module: 5, prm: $0.prm)) })")
        let dl = delay.types[p.effectType(module: 8)]
        check(dl.name == "Delay" && dl.params[0].display(p.value(module: 8, prm: dl.params[0].prm)) == "375 ms", "delay time")
        check(p.value(module: 8, prm: dl.params[2].prm) == dl.params[2].max, "mix limitado ao máximo")
        check(ToneDesign.raw(for: "25", param: dl.params[2]).map { dl.params[2].display($0) } == "24" || ToneDesign.raw(for: "25", param: dl.params[2]).map { dl.params[2].display($0) } == "26", "tabela em passos de 2")
        check(rev.types[p.effectType(module: 9)].name == "Hall" && p.isOn(module: 9), "REV → REVERB")
        check(!p.isOn(module: 1) && !p.isOn(module: 2), "módulos ausentes desligados")
        check(warnings.contains { $0.contains("Inexistente") }, "aviso de tipo")
        check(p.level * 2 + 2 == 80, "level \(p.level)")
        check(p.name == "Teste", "nome \(p.name)")
        check(p[PatchLayout.pedalTarget] == 1 && p[PatchLayout.pedalMax] == 100, "pedal")
        check(d.knobTarget(d.knobs[0], in: p)?.param.name == "Gain")
        check(ToneDesign.raw(for: "Slow", param: EffectCatalog.module(1)!.types[0].params[1]) != nil, "tabela por nome")
    }

    func localToneDesigner() {
        guard case .editBuffer(let base) = G2NuMessage.parse(editBufferReply) else { return check(false, "dump") }
        check(LocalToneDesigner.genre(forBand: "Metallica") == .metal)
        check(LocalToneDesigner.genre(forBand: "Beatles") == .classicRock, "sem 'The'")
        check(LocalToneDesigner.genre(forBand: "legião urbana") == .alternative, "acentos/minúsculas")
        check(LocalToneDesigner.genre(forBand: "Chitãozinho & Xororó") == .acoustic, "& → e")
        check(LocalToneDesigner.genre(forBand: "Banda Que Não Existe") == nil)
        check(LocalToneDesigner.songTitle(from: "Nirvana - Smells Like Teen Spirit (Official Music Video)", band: "Nirvana") == "Smells Like Teen Spirit")
        check(LocalToneDesigner.songTitle(from: "Tempo Perdido [HD] - Legião Urbana", band: "Legião Urbana") == "Tempo Perdido")

        // Todos os estilos, com e sem áudio: tipos e parâmetros válidos, sem ajustes automáticos.
        let sr = 44_100.0
        var feat = AudioFeatures(seconds: 45, bpm: 128, bpmConfidence: 0.6, rmsDB: -14, crestDB: 9, centroidHz: 2600, flatness: 0.3,
                                 bands: ["160Hz", "400Hz", "800Hz", "3.2kHz", "6.4kHz", "12kHz"].map { .init(name: $0, relativeDB: 0) },
                                 decayDBPerSecond: -30, stereoCorrelation: 0.5)
        _ = sr
        let sample: [Genre: String] = [.metal: "Metallica", .hardRock: "AC/DC", .classicRock: "Queen", .punk: "Ramones", .grunge: "Nirvana",
                                       .alternative: "Radiohead", .atmospheric: "U2", .psychedelic: "Pink Floyd", .blues: "B.B. King",
                                       .funk: "Jamiroquai", .pop: "Taylor Swift", .jazz: "Pat Metheny", .country: "Johnny Cash",
                                       .surf: "Dick Dale", .reggae: "Bob Marley", .acoustic: "Djavan"]
        check(sample.count == Genre.allCases.count, "um exemplo por estilo")
        for (g, band) in sample {
            check(LocalToneDesigner.genre(forBand: band) == g, "\(band) → \(g)")
            for f in [nil, feat] as [AudioFeatures?] {
                let d = LocalToneDesigner.design(band: band, videoTitle: "\(band) - Uma Música Qualquer (Official Video)", features: f, palette: ["#204080", "#E0C020", "#101010"])
                let (p, warnings) = d.makePatch(base: base)
                check(warnings.isEmpty, "\(g): \(warnings)")
                check(d.modules.count == 9, "\(g): 9 módulos")
                check(d.knobs.count == 3 && d.knobs.allSatisfy { d.knobTarget($0, in: p) != nil }, "\(g): knobs válidos")
                check(!d.style.pedalName.isEmpty && d.style.pedalName.count <= 18, "\(g): nome \(d.style.pedalName)")
                check(ToneDesign.fonts.contains(d.style.font) && ToneDesign.finishes.contains(d.style.finish) && ToneDesign.decorations.contains(d.style.decoration), "\(g): estilo")
                let body = LocalToneDesigner.RGB(hex: d.style.bodyColor)!, ink = LocalToneDesigner.RGB(hex: d.style.inkColor)!
                check(body.contrast(with: ink) >= 4.5, "\(g): contraste \(body.contrast(with: ink))")
                check(!p.name.isEmpty && p.name.allSatisfy(\.isASCII), "\(g): nome do patch \(p.name)")
            }
        }
        // Delay em colcheia pontuada a 120 BPM = 375 ms.
        feat.bpm = 120
        let u2 = LocalToneDesigner.design(band: "U2", videoTitle: nil, features: feat, palette: [])
        check(u2.modules.first { $0.module == "DELAY" }?.params.first { $0.name == "Time" }?.value == "375", "delay pontuado")
        // Mais saturação medida → mais ganho (banda desconhecida pesa mais o áudio).
        var clean = feat; clean.flatness = 0.08; clean.crestDB = 18
        var dirty = feat; dirty.flatness = 0.45; dirty.crestDB = 7
        func gain(_ f: AudioFeatures) -> Int { Int(LocalToneDesigner.design(band: "Desconhecida", videoTitle: nil, features: f, palette: []).modules.first { $0.module == "DRIVE" }!.params.first { $0.name == "Gain" }!.value)! }
        check(gain(dirty) > gain(clean) + 30, "ganho segue a saturação: \(gain(clean)) → \(gain(dirty))")
        // Cores da capa viram o corpo do pedal.
        let withPalette = LocalToneDesigner.design(band: "Queen", videoTitle: nil, features: nil, palette: ["#101010", "#C81E1E"])
        check(withPalette.style.bodyColor == "#C81E1E", "cor da capa: \(withPalette.style.bodyColor)")
        // Mesmo pedido → mesmo resultado.
        check(LocalToneDesigner.design(band: "Queen", videoTitle: "x", features: feat, palette: []) == LocalToneDesigner.design(band: "Queen", videoTitle: "x", features: feat, palette: []))
    }

    func parameterAndProgramChange() {
        check(G2NuProtocol.parameterChange(module: 10, prm: 7, value: 250) == Self.hex("F0 52 00 4C 31 0A 07 7A 01 F7"))
        check(G2NuMessage.parse(G2NuProtocol.parameterChange(module: 1, prm: 4, value: 20)) == .parameterChange(module: 1, prm: 4, value: 20))
        check(G2NuMessage.parse([0xC0, 0x24]) == .programChange(36))
    }
}

// MARK: - Runner mínimo (XCTest/Swift Testing exigem Xcode completo)

nonisolated(unsafe) var failures = 0
nonisolated(unsafe) var checks = 0

func check(_ ok: @autoclosure () -> Bool, _ msg: @autoclosure () -> String = "", file: StaticString = #file, line: UInt = #line) {
    checks += 1
    if !ok() { failures += 1; print("FALHOU \(file):\(line) \(msg())") }
}

/// Confere as traduções: todo L("…") do código tem inglês, sem interpolação na
/// chave, e os especificadores (%@, %ld, %.0f…) batem em quantidade, tipo e ordem.
func localizationCoverage() {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let files = (FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?.allObjects as? [URL] ?? [])
        .filter { $0.pathExtension == "swift" && !$0.path.contains("/Localization/") && !$0.path.contains("/G2NuSelfTest/") }
    let call = try! NSRegularExpression(pattern: #"\bL\("((?:[^"\\]|\\.)*)""#)
    func unescape(_ s: String) -> String {
        var out = "", it = s.makeIterator()
        while let c = it.next() {
            guard c == "\\", let n = it.next() else { out.append(c); continue }
            switch n { case "n": out.append("\n"); case "t": out.append("\t"); default: out.append(n) }
        }
        return out
    }
    var keys: [String: String] = [:]
    for f in files {
        guard let text = try? String(contentsOf: f, encoding: .utf8) else { continue }
        for m in call.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            let raw = String(text[Range(m.range(at: 1), in: text)!])
            check(!raw.contains("\\("), "interpolação dentro de L(): \(f.lastPathComponent): \(raw.prefix(60))")
            keys[unescape(raw)] = f.lastPathComponent
        }
    }
    check(keys.count > 300, "achou \(keys.count) chaves")
    var missing: [String] = []
    for (k, file) in keys.sorted(by: { $0.key < $1.key }) where EnglishStrings.all[k] == nil {
        missing.append("\(file): \(k.prefix(70))")
    }
    check(missing.isEmpty, "sem tradução (\(missing.count)):\n  " + missing.prefix(40).joined(separator: "\n  "))
    let spec = try! NSRegularExpression(pattern: #"%(\d+\$)?[-+ #0]*\d*(\.\d+)?(lld|ld|d|@|f|%)"#)
    func specs(_ s: String) -> [String] {
        spec.matches(in: s, range: NSRange(s.startIndex..., in: s)).map { String(s[Range($0.range(at: 3), in: s)!]) }.filter { $0 != "%" }
    }
    var bad: [String] = []
    for (pt, en) in EnglishStrings.all where specs(pt) != specs(en) { bad.append("\(pt.prefix(50)) → \(specs(pt)) × \(specs(en))") }
    check(bad.isEmpty, "especificadores diferentes:\n  " + bad.joined(separator: "\n  "))
    let empty = EnglishStrings.all.filter { $0.value.trimmingCharacters(in: .whitespaces).isEmpty }
    check(empty.isEmpty, "traduções vazias: \(empty.keys.prefix(5))")
}

let t = PatchTests()
let all: [(String, () throws -> Void)] = [
    ("layoutMatchesLegacyTable", t.layoutMatchesLegacyTable),
    ("decodeEditBuffer", t.decodeEditBuffer),
    ("storedPatchChecksumAndTypes", t.storedPatchChecksumAndTypes),
    ("sevenBitRoundTripAndWriteMessage", t.sevenBitRoundTripAndWriteMessage),
    ("settersOnlyTouchTheirField", t.settersOnlyTouchTheirField),
    ("catalogFitsDeviceFields", t.catalogFitsDeviceFields),
    ("parameterAndProgramChange", t.parameterAndProgramChange),
    ("displayAndSlotNames", t.displayAndSlotNames),
    ("patchFileRoundTrip", t.patchFileRoundTrip),
    ("toneAnalyzer", t.toneAnalyzer),
    ("toneDesignToPatch", t.toneDesignToPatch),
    ("localToneDesigner", t.localToneDesigner),
    ("localization", localizationCoverage),
]
for (name, f) in all {
    do { try f() } catch { failures += 1; print("FALHOU \(name): \(error)") }
}
print("\(checks) verificações, \(failures) falhas")
exit(failures == 0 ? 0 : 1)
