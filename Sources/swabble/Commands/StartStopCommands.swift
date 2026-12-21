import Commander
import Foundation

struct StartCommand: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "start", abstract: "Start swabble (foreground placeholder)")
    }

    func run() async throws {
        print("start: launchd helper not implemented; run 'swabble serve' instead")
    }
}

struct StopCommand: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "stop", abstract: "Stop swabble (placeholder)")
    }

    func run() async throws {
        print("stop: launchd helper not implemented yet")
    }
}

struct RestartCommand: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "restart", abstract: "Restart swabble (placeholder)")
    }

    func run() async throws {
        print("restart: launchd helper not implemented yet")
    }
}
