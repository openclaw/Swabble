import CoreMedia
import Foundation
import NaturalLanguage

public extension AttributedString {
    func sentences(maxLength: Int? = nil) -> [AttributedString] {
        let string = String(characters)
        let sentences = NLTokenizer(unit: .sentence)
        sentences.string = string
        let words = NLTokenizer(unit: .word)
        words.string = string

        return sentences.tokens(for: string.startIndex ..< string.endIndex).flatMap { range in
            guard let maxLength, string[range].count > maxLength else { return [range] }
            return subtitleRanges(in: string, sentence: range, words: words, maxLength: maxLength)
        }.compactMap { range in
            guard let indices = Range<AttributedString.Index>(range, in: self) else { return nil }
            let sentence = self[indices]
            let times = sentence.runs.compactMap { run -> CMTimeRange? in
                guard self[run.range].characters.contains(where: { !$0.isWhitespace }) else { return nil }
                return run.audioTimeRange
            }
            guard let first = times.first, let last = times.last else { return nil }
            var attributes = AttributeContainer()
            attributes[AttributeScopes.SpeechAttributes.TimeRangeAttribute.self] = CMTimeRange(
                start: first.start,
                end: last.end,
            )
            return AttributedString(sentence.characters, attributes: attributes)
        }
    }
}

private func subtitleRanges(
    in string: String,
    sentence: Range<String.Index>,
    words: NLTokenizer,
    maxLength: Int,
) -> [Range<String.Index>] {
    let tokens = words.tokens(for: sentence)
    let starts = zip(tokens, tokens.dropFirst()).map { previous, next in
        // Split at the space in "alpha, (dog)" so each word keeps its punctuation.
        let gap = string[previous.upperBound ..< next.lowerBound]
        if let space = gap.lastIndex(where: \.isWhitespace) {
            return string.index(after: space)
        }
        return gap.firstIndex { character in
            character.unicodeScalars.contains { scalar in
                let category = scalar.properties.generalCategory
                return category == .openPunctuation || category == .initialPunctuation
            }
        } ?? next.lowerBound
    }
    var ranges: [Range<String.Index>] = []
    var start = sentence.lowerBound
    var previousEnd = start
    var wordStart = start
    var length = 0
    for boundary in starts + [sentence.upperBound] {
        var end = boundary
        while end > wordStart, string[string.index(before: end)].isWhitespace {
            end = string.index(before: end)
        }
        length += string[previousEnd ..< end].count
        if wordStart > start, length > maxLength {
            ranges.append(start ..< previousEnd)
            start = wordStart
            length = string[start ..< end].count
        }
        wordStart = boundary
        previousEnd = end
    }
    ranges.append(start ..< sentence.upperBound)
    return ranges
}
