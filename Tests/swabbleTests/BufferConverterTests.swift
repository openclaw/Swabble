import AVFoundation
import Testing
@testable import Swabble

@Test
func converterPassesThroughMatchingFormatsAndRebuildsForANewRate() throws {
    let converter = BufferConverter()
    let source = try #require(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1))
    let input = try #require(AVAudioPCMBuffer(pcmFormat: source, frameCapacity: 4800))
    input.frameLength = input.frameCapacity
    let samples = try #require(input.floatChannelData?[0])
    samples.update(repeating: 0, count: Int(input.frameLength))
    #expect(try converter.convert(input, to: source) === input)
    for rate in [16000.0, 16000.0, 24000.0] {
        let target = try #require(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1))
        let output = try converter.convert(input, to: target)
        #expect(output.format == target)
        #expect(output.frameLength > 0)
        #expect(output.frameCapacity == AVAudioFrameCount(rate / 10))
    }
}
