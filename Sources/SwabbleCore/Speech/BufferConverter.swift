@preconcurrency import AVFoundation
import Foundation

final class BufferConverter {
    /// The converter may request input more than once during a synchronous conversion.
    private final class Input: @unchecked Sendable {
        var consumed = false
    }

    enum ConverterError: Swift.Error {
        case failedToCreateConverter
        case failedToCreateConversionBuffer
        case conversionFailed(NSError?)
    }

    private var converter: AVAudioConverter?

    func convert(_ buffer: AVAudioPCMBuffer, to format: AVAudioFormat) throws -> AVAudioPCMBuffer {
        let inputFormat = buffer.format
        if inputFormat == format {
            return buffer
        }
        if converter?.inputFormat != inputFormat || converter?.outputFormat != format {
            converter = AVAudioConverter(from: inputFormat, to: format)
            converter?.primeMethod = .none
        }
        guard let converter else { throw ConverterError.failedToCreateConverter }

        let sampleRateRatio = converter.outputFormat.sampleRate / converter.inputFormat.sampleRate
        let scaledInputFrameLength = Double(buffer.frameLength) * sampleRateRatio
        let frameCapacity = AVAudioFrameCount(scaledInputFrameLength.rounded(.up))
        guard let conversionBuffer = AVAudioPCMBuffer(pcmFormat: converter.outputFormat, frameCapacity: frameCapacity)
        else {
            throw ConverterError.failedToCreateConversionBuffer
        }

        var nsError: NSError?
        let input = Input()
        let status = converter.convert(to: conversionBuffer, error: &nsError) { _, statusPtr in
            if input.consumed {
                statusPtr.pointee = .noDataNow
                return nil
            }
            input.consumed = true
            statusPtr.pointee = .haveData
            return buffer
        }
        if status == .error {
            throw ConverterError.conversionFailed(nsError)
        }
        return conversionBuffer
    }
}
