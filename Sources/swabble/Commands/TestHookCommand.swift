import Commander
import Foundation
import Swabble

struct TestHookCommand: CLICommand {
    @Argument(help: "Text to send to hook") var text: String
    @OptionGroup var config: ConfigOptions

    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "test-hook", abstract: "Invoke the configured hook with text")
    }

    init() {}

    init(parsed: ParsedValues) {
        self.init()
        text = parsed.positional[0]
        config = ConfigOptions(parsed: parsed)
    }

    func run() async throws {
        var cfg = try ConfigLoader.load(at: config.url)
        // This command validates hook wiring explicitly, independent of daemon gating.
        cfg.hook.minCharacters = 0
        cfg.hook.cooldownSeconds = 0
        let runner = HookRunner(config: cfg)
        _ = try await runner.run(job: HookJob(text: text, timestamp: Date()))
        print("hook invoked")
    }
}
