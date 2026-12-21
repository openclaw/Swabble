import Commander
import Foundation

@MainActor
protocol CLICommand: ParsableCommand {
    init(parsed: ParsedValues) throws
    static var children: [any CLICommand.Type] { get }
}

extension CLICommand {
    init(parsed _: ParsedValues) {
        self.init()
    }

    static var children: [any CLICommand.Type] { [] }

    static func descriptor() -> CommandDescriptor {
        let description = commandDescription
        return CommandDescriptor(
            name: description.commandName ?? "",
            abstract: description.abstract,
            discussion: description.discussion,
            signature: CommandSignature.describe(Self()),
            subcommands: children.map { $0.descriptor() },
        )
    }
}

struct ConfigOptions: CommanderParsable {
    @Option(name: .long("config"), help: "Path to config JSON") var configPath: String?

    var url: URL? {
        configPath.map { URL(fileURLWithPath: $0) }
    }

    init() {}

    init(parsed: ParsedValues) {
        configPath = parsed.options["configPath"]?.last
    }
}

struct SwabbleCommand: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(
            commandName: "swabble",
            abstract: "Speech hook daemon",
            discussion: "Local wake-word → SpeechTranscriber → hook",
        )
    }

    static var children: [any CLICommand.Type] {
        [
            ServeCommand.self, TranscribeCommand.self, TestHookCommand.self,
            MicCommand.self, ServiceRootCommand.self, DoctorCommand.self,
            SetupCommand.self, HealthCommand.self, TailLogCommand.self,
            StartCommand.self, StopCommand.self, RestartCommand.self, StatusCommand.self,
        ]
    }

    static func dispatch(_ invocation: CommandInvocation) async throws {
        var command: any CLICommand.Type = Self.self
        for name in invocation.path.dropFirst() {
            guard let child = command.children.first(where: { $0.commandDescription.commandName == name }) else {
                throw CommanderProgramError.unknownCommand(name)
            }
            command = child
        }
        var instance = try command.init(parsed: invocation.parsedValues)
        try await instance.run()
    }
}
