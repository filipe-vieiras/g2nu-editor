import Foundation

/// Arquivo JSON com um ou mais patches (formato dos backups e exportações).
public struct PatchFile: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public var slot: Int?
        public var name: String
        /// 41 bytes do patch em hexadecimal.
        public var data: String

        public init(slot: Int?, patch: Patch) {
            self.slot = slot
            self.name = patch.name
            self.data = patch.bytes.map { String(format: "%02x", $0) }.joined()
        }

        public var patch: Patch? {
            var bytes: [UInt8] = []
            var s = Substring(data)
            while s.count >= 2 {
                guard let b = UInt8(s.prefix(2), radix: 16) else { return nil }
                bytes.append(b)
                s = s.dropFirst(2)
            }
            return bytes.count == PatchLayout.byteCount && s.isEmpty ? Patch(bytes: bytes) : nil
        }
    }

    public var patches: [Entry]
    /// Descrição opcional (ex.: "Originais", "Antes de gravar A3").
    public var note: String?
    /// Data de criação, ISO 8601.
    public var created: String?

    public init(patches: [Entry], note: String? = nil, created: Date? = nil) {
        self.patches = patches
        self.note = note
        self.created = created.map { ISO8601DateFormatter().string(from: $0) }
    }

    /// Backup completo a partir dos patches lidos da pedaleira (slot → patch).
    public init?(slots: [Int: Patch], note: String? = nil, created: Date? = nil) {
        guard (0..<G2NuProtocol.patchCount).allSatisfy({ slots[$0] != nil }) else { return nil }
        self.init(patches: (0..<G2NuProtocol.patchCount).map { Entry(slot: $0, patch: slots[$0]!) }, note: note, created: created)
    }

    public var createdDate: Date? { created.flatMap { ISO8601DateFormatter().date(from: $0) } }

    /// Patches válidos com número de slot de usuário (A0–J9); o último vence se houver repetidos.
    public var slotPatches: [Int: Patch] {
        var out: [Int: Patch] = [:]
        for e in patches {
            if let s = e.slot, (0..<G2NuProtocol.patchCount).contains(s), let p = e.patch { out[s] = p }
        }
        return out
    }

    /// Slots cujo conteúdo neste arquivo difere do informado (ex.: o que está na pedaleira).
    public func differences(from current: [Int: Patch]) -> [Int] {
        slotPatches.filter { current[$0.key] != $0.value }.map(\.key).sorted()
    }

    /// Mesmo conteúdo de patches, ignorando nota e data.
    public func samePatches(as other: PatchFile) -> Bool { slotPatches == other.slotPatches }

    // Aceita tanto `{"patches": [...]}` quanto um array puro (formato do backup inicial).
    public init(from decoder: Decoder) throws {
        if let arr = try? [Entry](from: decoder) {
            patches = arr
        } else {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            patches = try c.decode([Entry].self, forKey: .patches)
            note = try c.decodeIfPresent(String.self, forKey: .note)
            created = try c.decodeIfPresent(String.self, forKey: .created)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(patches, forKey: .patches)
        try c.encodeIfPresent(note, forKey: .note)
        try c.encodeIfPresent(created, forKey: .created)
    }

    public func jsonData() throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(self)
    }

    enum CodingKeys: String, CodingKey { case patches, note, created }
}
