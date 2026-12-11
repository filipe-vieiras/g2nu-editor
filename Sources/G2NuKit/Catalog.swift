/// Definição de um parâmetro (knob) de um efeito.
///
/// O valor armazenado no aparelho é o índice cru `0...max`. O texto exibido é
/// `table[raw]` quando há tabela, ou `raw + offset` caso contrário — mesma regra
/// usada pelo Edit&Share legado.
public struct ParamDef: Hashable, Sendable {
    public let prm: Int
    public let name: String
    public let max: Int
    public let offset: Int
    public let table: [String]

    public init(prm: Int, name: String, max: Int, offset: Int, table: [String] = []) {
        self.prm = prm
        self.name = name
        self.max = max
        self.offset = offset
        self.table = table
    }

    /// Acima deste valor, Time/Rate deixam de ser números e passam a ser
    /// figuras musicais sincronizadas ao tempo (TAP/BPM global), conforme o manual.
    public var tempoSyncLimit: Int? {
        let top = max + offset
        if name == "Time", offset > 0, top > 1000 { return top / 100 * 100 }  // 5022→5000 ms, 2014→2000 ms…
        if name == "Rate", top == 78 { return 50 }
        return nil
    }

    public func isTempoSync(_ raw: Int) -> Bool {
        tempoSyncLimit.map { raw + offset > $0 } ?? false
    }

    public func display(_ raw: Int) -> String {
        if !table.isEmpty { return table.indices.contains(raw) ? table[raw] : "?" }
        let v = raw + offset
        if let limit = tempoSyncLimit {
            if v > limit { return L("♩ sinc %ld", v - limit) }
            if name == "Time" { return "\(v) ms" }
        }
        return String(v)
    }
}

public struct EffectType: Hashable, Sendable {
    public let name: String
    public let params: [ParamDef]
}

/// Um módulo da cadeia (COMP, EFX, …). `index` é o mesmo no buffer de edição
/// e no endereço SysEx de alteração de parâmetro.
public struct ModuleDef: Hashable, Sendable, Identifiable {
    public let index: Int
    public let key: String
    public let types: [EffectType]
    public var id: Int { index }

    public var displayName: String { key == "REVERB" ? "REV" : key }
    public var hasOnOff: Bool { PatchLayout.field(module: index, prm: 0) != nil }
    public var hasTypeSelector: Bool { types.count > 1 }

    public func type(at raw: Int) -> EffectType? { types.indices.contains(raw) ? types[raw] : nil }
}

public enum EffectCatalog {
    public static func module(_ index: Int) -> ModuleDef? { modules.first { $0.index == index } }
}
