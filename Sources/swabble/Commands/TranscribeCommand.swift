import AVFoundation
import Commander
import Foundation
import Speech
import Swabble

struct TranscribeCommand: CLICommand {
    @Argument(help: "Path to audio/video file") var inputFile: String
    @Option(name: .long("locale"), help: "Locale identifier", parsing: .singleValue) var locale: String = Locale.current
        .identifier
    @Flag(help: "Censor etiquette-sensitive content") var censor: Bool = false
    @Option(name: .long("output"), help: "Output file path") var outputFile: String?
    @Option(name: .long("format"), help: "Output format txt|srt") var format: String = "txt"
    @Option(name: .long("max-length"), help: "Max sentence length for srt") var maxLength: Int = 40

    static var commandDescription: CommandDescription {
        CommandDescription(
            commandName: "transcribe",
            abstract: "Transcribe a media file locally",
        )
    }

    init() {}

    init(parsed: ParsedValues) throws {
        self.init()
        inputFile = parsed.positional[0]
        locale = parsed.options["locale"]?.last ?? locale
        censor = parsed.flags.contains("censor")
        outputFile = parsed.options["outputFile"]?.last
        format = parsed.options["format"]?.last ?? format
        if let value = parsed.options["maxLength"]?.last {
            guard let length = Int(value) else { throw ValidationError("max length must be an integer") }
            maxLength = length
        }
    }

    func run() async throws {
        guard let outputFormat = OutputFormat(rawValue: format) else {
            throw ValidationError("unsupported output format '\(format)'; expected txt or srt")
        }
        if outputFormat == .srt, maxLength <= 0 {
            throw ValidationError("max length must be positive for srt output, got \(maxLength)")
        }
        let fileURL = URL(fileURLWithPath: inputFile)
        let audioFile = try AVAudioFile(forReading: fileURL)
        let requestedLocale = Locale(identifier: locale)
        guard let supportedLocale = await SpeechTranscriber.supportedLocale(equivalentTo: requestedLocale) else {
            throw ValidationError("unsupported speech locale '\(locale)'")
        }
        let transcriber = SpeechTranscriber(
            locale: supportedLocale,
            transcriptionOptions: censor ? [.etiquetteReplacements] : [],
            reportingOptions: [],
            attributeOptions: outputFormat.needsAudioTimeRange ? [.audioTimeRange] : [],
        )
        try await SpeechAssets.ensureInstalled(for: [transcriber])
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.start(inputAudioFile: audioFile, finishAfterFile: true)

        var transcript: AttributedString = ""
        for try await result in transcriber.results {
            transcript += result.text
        }

        let output = outputFormat.text(for: transcript, maxLength: maxLength)
        if let path = outputFile {
            try output.write(to: URL(fileURLWithPath: path), atomically: false, encoding: .utf8)
        } else {
            print(output)
        }
    }
}
