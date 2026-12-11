import Foundation

/// Layout dos 41 bytes de um patch da G2Nu/G2.1Nu.
///
/// Os campos são empacotados em sequência, LSB primeiro, na ordem
/// [módulo][param] com as larguras de `bit_tbl_G2` (extraída do Edit&Share
/// legado e conferida no aparelho, firmware 1.10).
public enum PatchLayout {
    public static let byteCount = 41
    public static let nameOffset = 32
    public static let nameLength = 8

    static let widths: [[Int]] = [
        [0, 0, 0, 0, 0, 6, 0, 0],      // 0  total: prm5 = nível do patch
        [1, 2, 6, 4, 6, 0, 0, 0],      // 1  COMP
        [1, 4, 7, 7, 6, 0, 0, 0],      // 2  EFX
        [1, 2, 6, 0, 0, 0, 0, 0],      // 3  ZNR
        [1, 5, 7, 5, 7, 0, 0, 0],      // 4  DRIVE
        [1, 0, 5, 5, 5, 5, 5, 5],      // 5  EQ
        [0, 4, 0, 0, 0, 0, 0, 0],      // 6  CAB
        [1, 5, 11, 11, 7, 0, 0, 0],    // 7  MOD
        [1, 3, 13, 6, 6, 0, 0, 0],     // 8  DELAY
        [1, 3, 13, 7, 6, 0, 0, 0],     // 9  REVERB
        [0, 0, 0, 3, 13, 13, 0, 0],    // 10 pedal de expressão: alvo, mín, máx
    ]

    public struct Field: Hashable, Sendable {
        public let start: Int
        public let width: Int
        public var maxValue: Int { (1 << width) - 1 }
    }

    private static let fields: [[Field?]] = {
        var bit = 0
        return widths.map { row in
            row.map { w in
                defer { bit += w }
                return w > 0 ? Field(start: bit, width: w) : nil
            }
        }
    }()

    public static func field(module: Int, prm: Int) -> Field? {
        guard fields.indices.contains(module), fields[module].indices.contains(prm) else { return nil }
        return fields[module][prm]
    }

    public static let level = field(module: 0, prm: 5)!
    public static let pedalTarget = field(module: 10, prm: 3)!
    public static let pedalMin = field(module: 10, prm: 4)!
    public static let pedalMax = field(module: 10, prm: 5)!
}

/// Um patch decodificado (41 bytes).
public struct Patch: Hashable, Sendable {
    public var bytes: [UInt8]

    public init(bytes: [UInt8]) {
        precondition(bytes.count == PatchLayout.byteCount, "patch precisa de \(PatchLayout.byteCount) bytes")
        self.bytes = bytes
    }

    public subscript(field: PatchLayout.Field) -> Int {
        get {
            var v = 0
            for i in 0..<field.width {
                let b = field.start + i
                if bytes[b >> 3] & (1 << (b & 7)) != 0 { v |= 1 << i }
            }
            return v
        }
        set {
            let v = min(max(newValue, 0), field.maxValue)
            for i in 0..<field.width {
                let b = field.start + i
                if v & (1 << i) != 0 { bytes[b >> 3] |= 1 << (b & 7) } else { bytes[b >> 3] &= ~(1 << (b & 7)) }
            }
        }
    }

    /// Valor de `prm` no módulo `module` (0 se o campo não existe).
    public func value(module: Int, prm: Int) -> Int {
        PatchLayout.field(module: module, prm: prm).map { self[$0] } ?? 0
    }

    public mutating func setValue(_ value: Int, module: Int, prm: Int) {
        if let f = PatchLayout.field(module: module, prm: prm) { self[f] = value }
    }

    public func isOn(module: Int) -> Bool {
        PatchLayout.field(module: module, prm: 0).map { self[$0] != 0 } ?? true
    }

    public func effectType(module: Int) -> Int { value(module: module, prm: 1) }

    public var level: Int {
        get { self[PatchLayout.level] }
        set { self[PatchLayout.level] = newValue }
    }

    public var name: String {
        get {
            let raw = bytes[PatchLayout.nameOffset ..< PatchLayout.nameOffset + PatchLayout.nameLength]
            return String(decoding: raw.map { (0x20...0x7E).contains($0) ? $0 : 0x20 }, as: UTF8.self)
                .trimmingCharacters(in: .whitespaces)
        }
        set {
            let chars = Array(Patch.sanitizeName(newValue).utf8)
            for i in 0..<PatchLayout.nameLength {
                bytes[PatchLayout.nameOffset + i] = i < chars.count ? chars[i] : 0x20
            }
        }
    }

    /// Mantém só ASCII imprimível e corta em 8 caracteres.
    public static func sanitizeName(_ s: String) -> String {
        String(s.unicodeScalars.filter { (0x20...0x7E).contains($0.value) }.prefix(PatchLayout.nameLength).map(Character.init))
    }
}

/// Codificação 8→7 bits usada pela Zoom: a cada 7 bytes, um byte de prefixo
/// carrega os bits altos, com o bit `6-j` correspondendo ao byte `j`.
public enum SevenBit {
    public static func decode(_ packed: some Collection<UInt8>) -> [UInt8] {
        var out: [UInt8] = []
        let a = Array(packed)
        var i = 0
        while i < a.count {
            let hb = a[i]
            let n = min(7, a.count - i - 1)
            for j in 0..<max(n, 0) {
                out.append(a[i + 1 + j] | (((hb >> (6 - j)) & 1) << 7))
            }
            i += 8
        }
        return out
    }

    public static func encode(_ data: some Collection<UInt8>) -> [UInt8] {
        var out: [UInt8] = []
        let a = Array(data)
        var i = 0
        while i < a.count {
            let group = a[i ..< min(i + 7, a.count)]
            var hb: UInt8 = 0
            for (j, b) in group.enumerated() where b & 0x80 != 0 { hb |= 1 << (6 - j) }
            out.append(hb)
            out.append(contentsOf: group.map { $0 & 0x7F })
            i += 7
        }
        return out
    }
}

public enum CRC32 {
    private static let table: [UInt32] = (0..<256).map { n in
        var c = UInt32(n)
        for _ in 0..<8 { c = (c & 1) != 0 ? 0xEDB8_8320 ^ (c >> 1) : c >> 1 }
        return c
    }

    public static func checksum(_ data: some Sequence<UInt8>) -> UInt32 {
        var c: UInt32 = 0xFFFF_FFFF
        for b in data { c = table[Int((c ^ UInt32(b)) & 0xFF)] ^ (c >> 8) }
        return c ^ 0xFFFF_FFFF
    }

    /// Checksum anexado aos dumps de patch: `~crc32(dados)` em 5 grupos de 7 bits, LSB primeiro.
    public static func zoomTrailer(for data: [UInt8]) -> [UInt8] {
        let v = ~checksum(data)
        return (0..<5).map { UInt8((v >> (7 * UInt32($0))) & 0x7F) }
    }
}
