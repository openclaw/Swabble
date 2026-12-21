import CoreMedia
import Foundation
import Testing
import Swabble

private func timed(_ text: String, from start: Int64, to end: Int64) -> AttributedString {
    var attributes = AttributeContainer()
    attributes[AttributeScopes.SpeechAttributes.TimeRangeAttribute.self] = CMTimeRange(
        start: CMTime(value: start, timescale: 1000),
        end: CMTime(value: end, timescale: 1000)
    )
    return AttributedString(text, attributes: attributes)
}

@Test
func subtitleLengthIncludesSpacesAndPunctuation() {
    let phrase = timed("alpha, ", from: 0, to: 500) + timed("beta", from: 500, to: 1000)
    #expect(OutputFormat.srt.text(for: phrase, maxLength: 10) == """
    1
    00:00:00,000 --> 00:00:00,500
    alpha,

    2
    00:00:00,500 --> 00:00:01,000
    beta
    """)
    #expect(OutputFormat.srt.text(for: phrase, maxLength: 11).hasSuffix("alpha, beta"))
    #expect(OutputFormat.txt.text(for: phrase, maxLength: 1) == "alpha, beta")
}

@Test
func subtitleTimestampsKeepExactMilliseconds() {
    let phrase = timed("Café", from: 1001, to: 3601001)
    #expect(OutputFormat.srt.text(for: phrase, maxLength: 3) == """
    1
    00:00:01,001 --> 01:00:01,001
    Café
    """)
    #expect(AttributedString("untimed").sentences().isEmpty)
}

@Test(arguments: ["(dog)", "“dog”", "\"dog\""])
func subtitleBreakKeepsOpeningPunctuationWithItsWord(_ word: String) {
    let phrase = timed("alpha ", from: 0, to: 500) + timed(word, from: 500, to: 1000)
    let cues = phrase.sentences(maxLength: 5).map { String($0.characters) }
    #expect(cues == ["alpha", word])
}
