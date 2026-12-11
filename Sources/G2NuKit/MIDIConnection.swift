import CoreMIDI
import Foundation

/// Conexão CoreMIDI com a pedaleira. A G2Nu é "class compliant": aparece como
/// dispositivo MIDI USB sem driver, com o nome "G2Nu/G2.1Nu Ver.x.xx [...]".
///
/// Recebe bytes MIDI 1.0, remonta SysEx que chegam fragmentados e entrega
/// cada mensagem completa em `onMessage` (sempre na main queue).
public final class MIDIConnection: @unchecked Sendable {
    public var onMessage: (([UInt8]) -> Void)?
    /// Chamado quando dispositivos MIDI aparecem/somem (main queue).
    public var onSetupChanged: (() -> Void)?

    public private(set) var deviceName: String?

    private var client = MIDIClientRef()
    private var inPort = MIDIPortRef()
    private var outPort = MIDIPortRef()
    private var source: MIDIEndpointRef = 0
    private var destination: MIDIEndpointRef = 0

    // Acessado só na thread de recepção do CoreMIDI.
    private var sysexBuffer: [UInt8] = []

    public init() {}

    public func start() throws {
        var status = MIDIClientCreateWithBlock("G2NuEditor" as CFString, &client) { [weak self] note in
            if note.pointee.messageID == .msgSetupChanged {
                DispatchQueue.main.async { self?.onSetupChanged?() }
            }
        }
        guard status == noErr else { throw MIDIError.os(status) }

        status = MIDIInputPortCreateWithBlock(client, "in" as CFString, &inPort) { [weak self] list, _ in
            self?.receive(list)
        }
        guard status == noErr else { throw MIDIError.os(status) }

        status = MIDIOutputPortCreate(client, "out" as CFString, &outPort)
        guard status == noErr else { throw MIDIError.os(status) }
    }

    /// Procura a pedaleira e conecta. Retorna `true` se encontrou.
    @discardableResult
    public func connect() -> Bool {
        if source != 0 { MIDIPortDisconnectSource(inPort, source) }
        source = 0
        destination = 0
        deviceName = nil
        sysexBuffer.removeAll()

        guard let src = Self.findEndpoint(count: MIDIGetNumberOfSources(), get: MIDIGetSource),
              let dst = Self.findEndpoint(count: MIDIGetNumberOfDestinations(), get: MIDIGetDestination)
        else { return false }

        source = src.ref
        destination = dst.ref
        deviceName = src.name
        MIDIPortConnectSource(inPort, source, nil)
        return true
    }

    public var isConnected: Bool { destination != 0 }

    public func send(_ bytes: [UInt8]) {
        guard destination != 0, !bytes.isEmpty else { return }
        // MIDIPacketList com espaço de sobra para um SysEx de patch (~63 bytes).
        let bufferSize = 1024
        let raw = UnsafeMutableRawPointer.allocate(byteCount: bufferSize, alignment: MemoryLayout<MIDIPacketList>.alignment)
        defer { raw.deallocate() }
        let list = raw.bindMemory(to: MIDIPacketList.self, capacity: 1)
        var packet = MIDIPacketListInit(list)
        bytes.withUnsafeBufferPointer { buf in
            packet = MIDIPacketListAdd(list, bufferSize, packet, 0, buf.count, buf.baseAddress!)
        }
        MIDISend(outPort, destination, list)
    }

    // MARK: - Recepção

    private func receive(_ list: UnsafePointer<MIDIPacketList>) {
        var complete: [[UInt8]] = []
        for packet in list.unsafeSequence() {
            let length = Int(packet.pointee.length)
            // Lê pelo ponteiro: `data` é uma tupla de 256 bytes, mas o pacote pode ser maior.
            let bytes = UnsafeRawPointer(packet).advanced(by: MemoryLayout<MIDIPacket>.offset(of: \.data)!)
                .assumingMemoryBound(to: UInt8.self)
            var i = 0
            while i < length {
                let b = bytes[i]
                switch b {
                case 0xF0:
                    sysexBuffer = [b]
                case 0xF7:
                    if !sysexBuffer.isEmpty {
                        sysexBuffer.append(b)
                        complete.append(sysexBuffer)
                        sysexBuffer.removeAll()
                    }
                case 0xF8...0xFF:
                    break // real-time: ignora
                case 0x80...0xEF:
                    let n = Self.channelMessageLength(b)
                    if i + n <= length {
                        complete.append(Array(UnsafeBufferPointer(start: bytes + i, count: n)))
                    }
                    i += n
                    continue
                default:
                    if !sysexBuffer.isEmpty { sysexBuffer.append(b) }
                }
                i += 1
            }
        }
        guard !complete.isEmpty else { return }
        DispatchQueue.main.async { [weak self] in
            for m in complete { self?.onMessage?(m) }
        }
    }

    private static func channelMessageLength(_ status: UInt8) -> Int {
        switch status & 0xF0 {
        case 0xC0, 0xD0: return 2
        default: return 3
        }
    }

    private static func findEndpoint(count: Int, get: (Int) -> MIDIEndpointRef) -> (ref: MIDIEndpointRef, name: String)? {
        for i in 0..<count {
            let e = get(i)
            var cf: Unmanaged<CFString>?
            guard MIDIObjectGetStringProperty(e, kMIDIPropertyDisplayName, &cf) == noErr,
                  let name = cf?.takeRetainedValue() as String? else { continue }
            if name.contains("G2Nu") || name.contains("G2.1Nu") { return (e, name) }
        }
        return nil
    }
}

public enum MIDIError: Error, CustomStringConvertible {
    case os(OSStatus)
    public var description: String {
        switch self { case .os(let s): "Erro CoreMIDI \(s)" }
    }
}
