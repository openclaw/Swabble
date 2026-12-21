import CoreMedia
import Foundation

public enum OutputFormat: String {
    case txt
    case srt

    public var needsAudioTimeRange: Bool { self == .srt }

    public func text(for transcript: AttributedString, maxLength: Int) -> String {
        switch self {
        case .txt:
            String(transcript.characters)
        case .srt:
            transcript.sentences(maxLength: maxLength).enumerated().compactMap { index, sentence in
                guard let time = sentence.audioTimeRange else { return nil }
                let text = String(sentence.characters).trimmingCharacters(in: .whitespacesAndNewlines)
                return """
                \(index + 1)
                \(timestamp(time.start)) --> \(timestamp(time.end))
                \(text)
                """
            }.joined(separator: "\n\n")
        }
    }

    private func timestamp(_ time: CMTime) -> String {
        let ms = time.convertScale(1000, method: .roundTowardZero).value
        let seconds = ms / 1000
        return String(format: "%02lld:%02lld:%02lld,%03lld", seconds / 3600, seconds / 60 % 60, seconds % 60, ms % 1000)
    }
}
