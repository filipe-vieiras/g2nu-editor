/// Mensagens SysEx da Zoom G2Nu / G2.1Nu (fabricante 0x52, modelo 0x4C).
///
/// Comandos confirmados no aparelho (firmware 1.10) e nos nomes de função do
/// Edit&Share 5.1 legado:
///
/// | TX            | RX            | Significado                                  |
/// |---------------|---------------|----------------------------------------------|
/// | `50`          | —             | entra no modo de edição (aparelho passa a reportar mudanças) |
/// | `51`          | —             | sai do modo de edição                        |
/// | `33`          | B0/B0/C0      | patch atual (bank select + program change)   |
/// | `29`          | `28` + dados  | lê o buffer de edição                        |
/// | `28` + dados  | —             | escreve o buffer de edição                   |
/// | `31 m p lo hi`| `31 m p lo hi`| altera um parâmetro (nos dois sentidos)      |
/// | `09 b 00 n`   | `08` + dados  | lê o patch `n` sem trocar o patch atual      |
/// | `07`          | `06 64 00 29 00` | 100 patches de 41 bytes                    |
/// | `08 00 00 n 29 00` + dados + CRC | `00 00` | grava o patch no slot `n`         |
///
/// Obs.: `32 01 00 00 n …` (store do Edit&Share para outros modelos) é ignorado pela G2Nu.
public enum G2NuProtocol {
    public static let manufacturer: UInt8 = 0x52
    public static let deviceID: UInt8 = 0x4C
    public static let patchCount = 100

    /// Nome do slot como a pedaleira mostra: bancos de usuário A–J, patches 0–9 (A0…J9).
    /// Os bancos de preset 0–9 (00…99) são só de leitura e não aparecem aqui.
    public static func slotName(_ slot: Int) -> String {
        guard (0..<patchCount).contains(slot) else { return "--" }
        let bank = Character(UnicodeScalar(UInt8(ascii: "A") + UInt8(slot / 10)))
        return "\(bank)\(slot % 10)"
    }

    /// Endereço SysEx do nível do patch (módulo "total").
    public static let levelAddress: (module: UInt8, prm: UInt8) = (0x0A, 0x02)

    static func sysex(_ body: [UInt8]) -> [UInt8] {
        [0xF0, manufacturer, 0x00, deviceID] + body + [0xF7]
    }

    public static let identityRequest: [UInt8] = [0xF0, 0x7E, 0x7F, 0x06, 0x01, 0xF7]
    public static var enterEditMode: [UInt8] { sysex([0x50]) }
    public static var exitEditMode: [UInt8] { sysex([0x51]) }
    public static var requestCurrentProgram: [UInt8] { sysex([0x33]) }
    public static var requestEditBuffer: [UInt8] { sysex([0x29]) }
    public static var requestPatchInfo: [UInt8] { sysex([0x07]) }

    public static func requestPatch(_ slot: Int) -> [UInt8] {
        sysex([0x09, 0x00, 0x00, UInt8(slot & 0x7F)])
    }

    public static func parameterChange(module: UInt8, prm: UInt8, value: Int) -> [UInt8] {
        sysex([0x31, module & 0x7F, prm & 0x7F, UInt8(value & 0x7F), UInt8((value >> 7) & 0x7F)])
    }

    public static func writeEditBuffer(_ patch: Patch) -> [UInt8] {
        sysex([0x28] + SevenBit.encode(patch.bytes))
    }

    /// Grava um patch direto no slot (memória da pedaleira). Mesmo formato da
    /// resposta ao 0x09, com checksum. A pedaleira confirma com `F0 52 00 4C 00 00 F7`.
    public static func writePatch(_ patch: Patch, toSlot slot: Int) -> [UInt8] {
        let len = PatchLayout.byteCount
        return sysex([0x08, 0x00, 0x00, UInt8(slot & 0x7F), UInt8(len & 0x7F), UInt8(len >> 7)]
            + SevenBit.encode(patch.bytes) + CRC32.zoomTrailer(for: patch.bytes))
    }

    /// Troca de patch: o aparelho reporta Bank Select MSB = 1, LSB = 0.
    public static func programChange(_ slot: Int) -> [[UInt8]] {
        [[0xB0, 0x00, 0x01], [0xB0, 0x20, 0x00], [0xC0, UInt8(slot & 0x7F)]]
    }
}

/// Mensagem recebida da pedaleira, já interpretada.
public enum G2NuMessage: Equatable, Sendable {
    case identity(model: UInt8, firmware: String)
    case editBuffer(Patch)
    case storedPatch(slot: Int, patch: Patch, checksumOK: Bool)
    case parameterChange(module: Int, prm: Int, value: Int)
    case patchInfo(count: Int, size: Int)
    case programChange(Int)
    /// Confirmação após gravar um patch (`F0 52 00 4C 00 00 F7`).
    case acknowledge
    case other([UInt8])

    public static func parse(_ m: [UInt8]) -> G2NuMessage {
        // Mensagens de canal (program change chega sozinho como C0 nn).
        if m.count == 2, m[0] & 0xF0 == 0xC0 { return .programChange(Int(m[1])) }

        guard m.count >= 5, m.first == 0xF0, m.last == 0xF7 else { return .other(m) }

        // Identity reply: F0 7E dd 06 02 52 4C 00 00 00 v v v v F7
        if m[1] == 0x7E, m.count >= 15, m[3] == 0x06, m[4] == 0x02, m[5] == G2NuProtocol.manufacturer {
            let fw = String(decoding: m[10..<14], as: UTF8.self)
            return .identity(model: m[6], firmware: fw)
        }

        guard m[1] == G2NuProtocol.manufacturer, m[3] == G2NuProtocol.deviceID else { return .other(m) }
        let body = Array(m[4..<(m.count - 1)])
        switch body.first {
        case 0x00 where body == [0x00, 0x00]:
            return .acknowledge
        case 0x28:
            let data = SevenBit.decode(body.dropFirst())
            if data.count >= PatchLayout.byteCount {
                return .editBuffer(Patch(bytes: Array(data.prefix(PatchLayout.byteCount))))
            }
        case 0x08 where body.count >= 6:
            // 08 bank 00 slot lenLo lenHi <dados 7-bit> <5 bytes de checksum>
            let slot = Int(body[3])
            let len = Int(body[4]) | Int(body[5]) << 7
            let payload = Array(body.dropFirst(6))
            guard payload.count > 5 else { break }
            let data = SevenBit.decode(payload.dropLast(5))
            guard data.count >= len, len == PatchLayout.byteCount else { break }
            let bytes = Array(data.prefix(len))
            let ok = CRC32.zoomTrailer(for: bytes) == Array(payload.suffix(5))
            return .storedPatch(slot: slot, patch: Patch(bytes: bytes), checksumOK: ok)
        case 0x31 where body.count >= 5:
            return .parameterChange(module: Int(body[1]), prm: Int(body[2]), value: Int(body[3]) | Int(body[4]) << 7)
        case 0x06 where body.count >= 5:
            return .patchInfo(count: Int(body[1]) | Int(body[2]) << 7, size: Int(body[3]) | Int(body[4]) << 7)
        default:
            break
        }
        return .other(m)
    }
}
