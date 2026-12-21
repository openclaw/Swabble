import Commander
import Foundation
import Swabble

struct SetupCommand: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "setup", abstract: "Write default config")
    }

    @OptionGroup var config: ConfigOptions
    @Flag(name: .long("force"), help: "Replace an existing config") var force = false

    init() {}
    init(parsed: ParsedValues) {
        self.init()
        config = ConfigOptions(parsed: parsed)
        force = parsed.flags.contains("force")
    }

    func run() async throws {
        let target = config.url ?? SwabbleConfig.defaultPath
        if FileManager.default.fileExists(atPath: target.path), !force {
            throw ValidationError("config already exists at \(target.path); use --force to replace it")
        }
        try ConfigLoader.save(SwabbleConfig(), at: target)
        print("wrote config to \(target.path)")
    }
}
