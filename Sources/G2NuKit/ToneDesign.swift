import Foundation

/// Timbre proposto para uma música: patch da G2Nu + identidade visual do pedal.
/// Gerado por `LocalToneDesigner` e guardado em JSON na biblioteca de pedais.
public struct ToneDesign: Codable, Sendable, Equatable {
    public struct Param: Codable, Sendable, Equatable {
        public var name: String
        /// Valor como aparece no editor: "7", "+3", "357 ms", "Slow"…
        public var value: String
    }

    public struct Module: Codable, Sendable, Equatable {
        public var module: String
        public var on: Bool
        public var type: String
        public var params: [Param]
        public var why: String
    }

    public struct Pedal: Codable, Sendable, Equatable {
        public var target: String
        public var min: Int
        public var max: Int
    }

    /// Knob em destaque no pedal da música, ligado a um parâmetro do patch.
    public struct Knob: Codable, Sendable, Equatable {
        public var label: String
        public var module: String
        public var param: String
    }

    public struct Style: Codable, Sendable, Equatable {
        public var pedalName: String
        public var subtitle: String
        public var bodyColor: String
        public var inkColor: String
        public var accentColor: String
        public var finish: String
        public var font: String
        public var decoration: String
        public var rationale: String

        enum CodingKeys: String, CodingKey {
            case pedalName = "pedal_name", subtitle
            case bodyColor = "body_color", inkColor = "ink_color", accentColor = "accent_color"
            case finish, font, decoration, rationale
        }
    }

    public var song: String
    public var artist: String
    public var summary: String
    public var playingTips: String
    public var confidence: String
    public var patchName: String
    public var patchLevel: Int
    public var modules: [Module]
    public var pedal: Pedal
    public var knobs: [Knob]
    public var style: Style

    enum CodingKeys: String, CodingKey {
        case song, artist, summary, confidence, modules, pedal, knobs, style
        case playingTips = "playing_tips", patchName = "patch_name", patchLevel = "patch_level"
    }

    public static let finishes = ["gloss", "matte", "metallic", "sparkle", "worn"]
    public static let fonts = ["standard", "impact", "futura", "didot", "typewriter", "chalk", "gothic", "script", "western", "marker", "psychedelic", "copperplate", "rounded"]
    public static let decorations = ["none", "stripes", "waves", "flames", "stars", "lightning", "checker", "circles", "notes", "diamonds", "skyline"]

    /// Converte o timbre num patch, partindo de `base` (para manter bits que não mexemos).
    /// Devolve avisos sobre valores que precisaram ser ajustados.
    public func makePatch(base: Patch) -> (patch: Patch, warnings: [String]) {
        var p = base
        var warnings: [String] = []
        for m in EffectCatalog.modules {
            guard let d = modules.last(where: { Self.norm($0.module) == Self.norm(m.key) || (m.key == "REVERB" && Self.norm($0.module) == "REV") }) else {
                if m.hasOnOff { p.setValue(0, module: m.index, prm: 0) }
                continue
            }
            var typeIndex = m.types.firstIndex { Self.norm($0.name) == Self.norm(d.type) }
            if typeIndex == nil {
                typeIndex = m.types.firstIndex { Self.norm($0.name).contains(Self.norm(d.type)) || Self.norm(d.type).contains(Self.norm($0.name)) }
            }
            if typeIndex == nil {
                warnings.append(L("%@: tipo \"%@\" não existe; usei %@.", m.key, d.type, m.types[0].name))
            }
            let ti = typeIndex ?? 0
            if m.hasTypeSelector { p.setValue(ti, module: m.index, prm: 1) }
            if m.hasOnOff { p.setValue(d.on ? 1 : 0, module: m.index, prm: 0) }
            for def in m.types[ti].params {
                if let given = d.params.first(where: { Self.norm($0.name) == Self.norm(def.name) }) {
                    if let raw = Self.raw(for: given.value, param: def) {
                        p.setValue(raw, module: m.index, prm: def.prm)
                    } else {
                        warnings.append(L("%@ %@: valor \"%@\" inválido; usei o meio da faixa.", m.key, def.name, given.value))
                        p.setValue(def.max / 2, module: m.index, prm: def.prm)
                    }
                } else {
                    p.setValue(def.max / 2, module: m.index, prm: def.prm)
                    if d.on { warnings.append(L("%@ %@: sem valor; usei o meio da faixa.", m.key, def.name)) }
                }
            }
        }
        p.level = Swift.max(0, Swift.min(49, (patchLevel - 2 + 1) / 2))
        p.name = patchName
        let target = EffectCatalog.pedalTargets.firstIndex { Self.norm($0) == Self.norm(pedal.target) } ?? 0
        p[PatchLayout.pedalTarget] = target
        let limit = target == 1 ? 100 : PatchLayout.pedalMin.maxValue
        p[PatchLayout.pedalMin] = Swift.max(0, Swift.min(limit, pedal.min))
        p[PatchLayout.pedalMax] = Swift.max(0, Swift.min(limit, pedal.max))
        return (p, warnings)
    }

    /// Valor bruto para um texto como o editor mostra ("+3", "357 ms", "Slow").
    public static func raw(for text: String, param p: ParamDef) -> Int? {
        let t = text.trimmingCharacters(in: .whitespaces)
        if !p.table.isEmpty {
            if let i = p.table.firstIndex(of: t) { return i }
            if let v = leadingInt(t), let i = p.table.firstIndex(where: { leadingInt($0) == v }) { return i }
            if t.contains(where: \.isLetter), let i = p.table.firstIndex(where: { norm($0) == norm(t) }) { return i }
            // Tabela numérica em passos (ex.: 0, 2, 4…): usa o valor mais próximo.
            if let v = leadingInt(t) {
                let numeric = p.table.enumerated().compactMap { i, s in leadingInt(s).map { (i, $0) } }
                if numeric.count == p.table.count, let best = numeric.min(by: { abs($0.1 - v) < abs($1.1 - v) }) { return best.0 }
            }
            return nil
        }
        guard var v = leadingInt(t) else { return nil }
        if let limit = p.tempoSyncLimit { v = Swift.min(v, limit) }
        return Swift.max(0, Swift.min(p.max, v - p.offset))
    }

    /// Localiza um parâmetro do patch pelo nome do módulo e do parâmetro.
    public func knobTarget(_ k: Knob, in patch: Patch) -> (module: ModuleDef, param: ParamDef)? {
        guard let m = EffectCatalog.modules.first(where: { Self.norm($0.key) == Self.norm(k.module) }),
              let t = m.type(at: patch.effectType(module: m.index)),
              let p = t.params.first(where: { Self.norm($0.name) == Self.norm(k.param) }) else { return nil }
        return (m, p)
    }

    static func leadingInt(_ s: String) -> Int? {
        let scalars = Array(s.unicodeScalars)
        var i = 0, sign = 1
        if i < scalars.count, scalars[i] == "+" || scalars[i] == "-" { sign = scalars[i] == "-" ? -1 : 1; i += 1 }
        var digits = ""
        while i < scalars.count, CharacterSet.decimalDigits.contains(scalars[i]) { digits.unicodeScalars.append(scalars[i]); i += 1 }
        return Int(digits).map { $0 * sign }
    }

    static func norm(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber }
            .uppercased()
    }
}
