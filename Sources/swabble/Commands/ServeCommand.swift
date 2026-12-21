import Commander
import Foundation
import Swabble

struct ServeCommand: CLICommand {
    @OptionGroup var config: ConfigOptions
    @Flag(name: .long("no-wake"), help: "Disable wake word") var noWake: Bool = false

    static var commandDescription: CommandDescription {
        CommandDescription(
            commandName: "serve",
            abstract: "Run swabble in the foreground",
        )
    }

    init() {}

    init(parsed: ParsedValues) {
        self.init()
        noWake = parsed.flags.contains("noWake")
        config = ConfigOptions(parsed: parsed)
    }

    func run() async throws {
        var cfg = try ConfigLoader.loadOrCreateIfMissing(at: config.url)
        if noWake {
            cfg.wake.enabled = false
        }

        let logger = Logger(level: LogLevel(configValue: cfg.logging.level) ?? .info)
        logger.info("swabble serve starting (wake: \(cfg.wake.enabled ? cfg.wake.word : "disabled"))")
        let pipeline = SpeechPipeline()
        let runner = HookRunner(config: cfg)
        let transcripts = TranscriptsStore(limit: cfg.transcripts.maxEntries)
        do {
            let stream = try await pipeline.start(
                localeIdentifier: cfg.speech.localeIdentifier,
                etiquette: cfg.speech.etiquetteReplacements,
            )
            for try await seg in stream {
                if cfg.wake.enabled {
                    guard Self.matchesWake(text: seg.text, cfg: cfg) else { continue }
                }
                let stripped = Self.stripWake(text: seg.text, cfg: cfg)
                let job = HookJob(text: stripped, timestamp: Date())
                let didRun = try await runner.run(job: job)
                if didRun, cfg.transcripts.enabled {
                    do {
                        try await transcripts.append(text: stripped)
                    } catch {
                        logger.warn("could not persist transcript: \(error)")
                    }
                }
                if seg.isFinal {
                    logger.info("final: \(stripped)")
                } else {
                    logger.debug("partial: \(stripped)")
                }
            }
        } catch {
            logger.error("serve error: \(error)")
            throw error
        }
    }

    private static func matchesWake(text: String, cfg: SwabbleConfig) -> Bool {
        let lowered = text.lowercased()
        if lowered.contains(cfg.wake.word.lowercased()) {
            return true
        }
        return cfg.wake.aliases.contains(where: { lowered.contains($0.lowercased()) })
    }

    private static func stripWake(text: String, cfg: SwabbleConfig) -> String {
        var out = text
        out = out.replacingOccurrences(of: cfg.wake.word, with: "", options: [.caseInsensitive])
        for alias in cfg.wake.aliases {
            out = out.replacingOccurrences(of: alias, with: "", options: [.caseInsensitive])
        }
        return out.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
