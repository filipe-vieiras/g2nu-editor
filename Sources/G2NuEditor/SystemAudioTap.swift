import AVFoundation
import CoreAudio
import Foundation
import G2NuKit

/// Escuta o áudio que o Mac está tocando (todas as saídas), com um "tap" do
/// Core Audio. O macOS pede a permissão de captura de áudio do sistema na
/// primeira vez. Nada é gravado em disco: as amostras vão direto para `onSamples`.
@available(macOS 14.2, *)
final class SystemAudioTap {
    enum TapError: LocalizedError {
        case status(String, OSStatus)
        var errorDescription: String? {
            switch self {
            case .status(let what, let s): L("Não foi possível %@ (erro %ld). Verifique a permissão em Ajustes do Sistema › Privacidade e Segurança › Gravação de Tela e Áudio do Sistema.", L(what), Int(s))
            }
        }
    }

    /// Chamado na thread de áudio com os canais esquerdo e direito.
    var onSamples: ((UnsafeBufferPointer<Float>, UnsafeBufferPointer<Float>?) -> Void)?
    private(set) var sampleRate: Double = 48_000

    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "g2nu.audiotap", qos: .userInitiated)

    func start() throws {
        let desc = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        desc.uuid = UUID()
        desc.muteBehavior = .unmuted
        desc.isPrivate = true
        desc.name = "G2Nu Editor"

        var err = AudioHardwareCreateProcessTap(desc, &tapID)
        guard err == noErr else { throw TapError.status("criar a captura de áudio", err) }

        var asbd = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        err = AudioObjectGetPropertyData(tapID, &addr, 0, nil, &size, &asbd)
        guard err == noErr else { stop(); throw TapError.status("ler o formato do áudio", err) }
        sampleRate = asbd.mSampleRate
        guard let format = AVAudioFormat(streamDescription: &asbd) else { stop(); throw TapError.status("entender o formato do áudio", -1) }

        let outputUID = try Self.defaultOutputUID()
        let aggregate: [String: Any] = [
            kAudioAggregateDeviceNameKey: "G2Nu Editor Tap",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapDriftCompensationKey: true, kAudioSubTapUIDKey: desc.uuid.uuidString]],
        ]
        err = AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &aggregateID)
        guard err == noErr else { stop(); throw TapError.status("preparar a captura", err) }

        err = AudioDeviceCreateIOProcIDWithBlock(&procID, aggregateID, queue) { [weak self] _, input, _, _, _ in
            guard let self, let cb = self.onSamples,
                  let buffer = AVAudioPCMBuffer(pcmFormat: format, bufferListNoCopy: input, deallocator: nil),
                  let ch = buffer.floatChannelData else { return }
            let frames = Int(buffer.frameLength)
            guard frames > 0 else { return }
            if format.isInterleaved {
                // Desintercala para dois buffers.
                let n = Int(format.channelCount)
                var l = [Float](repeating: 0, count: frames), r = [Float](repeating: 0, count: frames)
                for i in 0..<frames { l[i] = ch[0][i * n]; r[i] = ch[0][i * n + (n > 1 ? 1 : 0)] }
                l.withUnsafeBufferPointer { lp in r.withUnsafeBufferPointer { rp in cb(lp, rp) } }
            } else {
                let left = UnsafeBufferPointer(start: ch[0], count: frames)
                let right = format.channelCount > 1 ? UnsafeBufferPointer(start: ch[1], count: frames) : nil
                cb(left, right)
            }
        }
        guard err == noErr else { stop(); throw TapError.status("ligar a captura", err) }
        err = AudioDeviceStart(aggregateID, procID)
        guard err == noErr else { stop(); throw TapError.status("iniciar a captura", err) }
    }

    func stop() {
        if aggregateID != kAudioObjectUnknown {
            if let procID {
                AudioDeviceStop(aggregateID, procID)
                AudioDeviceDestroyIOProcID(aggregateID, procID)
            }
            AudioHardwareDestroyAggregateDevice(aggregateID)
        }
        if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID) }
        procID = nil
        aggregateID = AudioObjectID(kAudioObjectUnknown)
        tapID = AudioObjectID(kAudioObjectUnknown)
    }

    deinit { stop() }

    private static func defaultOutputUID() throws -> String {
        var device = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultSystemOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var err = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &device)
        guard err == noErr else { throw TapError.status("achar a saída de áudio", err) }
        var uid: Unmanaged<CFString>?
        size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        addr.mSelector = kAudioDevicePropertyDeviceUID
        err = AudioObjectGetPropertyData(device, &addr, 0, nil, &size, &uid)
        guard err == noErr, let uid else { throw TapError.status("identificar a saída de áudio", err) }
        return uid.takeRetainedValue() as String
    }
}
