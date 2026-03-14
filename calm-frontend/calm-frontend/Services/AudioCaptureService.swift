import AVFoundation
import Foundation

/// Captures microphone audio at 16kHz mono PCM Float32 and emits 2-second chunks.
final class AudioCaptureService {
    private let engine = AVAudioEngine()
    private let chunkDuration: Double = 2.0
    private var sampleRate: Double = 16000
    private var buffer = Data()
    private var bufferSampleCount = 0

    var onChunk: ((Data) -> Void)?

    private var targetSampleCount: Int {
        Int(sampleRate * chunkDuration)
    }

    func start() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true)

        let inputNode = engine.inputNode
        let inputFormat = inputNode.outputFormat(forBus: 0)

        // Desired format: 16kHz mono Float32
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: 1,
            interleaved: false
        ) else {
            throw AudioError.formatUnavailable
        }

        // Install tap on input — convert from device format to 16kHz mono
        inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, _ in
            guard let self else { return }
            self.processBuffer(buffer, inputFormat: inputFormat, targetFormat: targetFormat)
        }

        try engine.start()
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        buffer = Data()
        bufferSampleCount = 0
        try? AVAudioSession.sharedInstance().setActive(false)
    }

    // MARK: - Private

    private func processBuffer(_ inputBuffer: AVAudioPCMBuffer, inputFormat: AVAudioFormat, targetFormat: AVAudioFormat) {
        guard let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else { return }

        let frameCapacity = AVAudioFrameCount(
            Double(inputBuffer.frameLength) * targetFormat.sampleRate / inputFormat.sampleRate
        )
        guard let convertedBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: frameCapacity) else { return }

        var error: NSError?
        var inputConsumed = false
        converter.convert(to: convertedBuffer, error: &error) { _, outStatus in
            if inputConsumed {
                outStatus.pointee = .noDataNow
                return nil
            }
            inputConsumed = true
            outStatus.pointee = .haveData
            return inputBuffer
        }

        if error != nil { return }

        guard let channelData = convertedBuffer.floatChannelData?[0] else { return }
        let frameCount = Int(convertedBuffer.frameLength)
        let bytes = Data(bytes: channelData, count: frameCount * MemoryLayout<Float>.size)

        buffer.append(bytes)
        bufferSampleCount += frameCount

        if bufferSampleCount >= targetSampleCount {
            let chunk = buffer
            buffer = Data()
            bufferSampleCount = 0
            onChunk?(chunk)
        }
    }
}

enum AudioError: Error {
    case formatUnavailable
}
