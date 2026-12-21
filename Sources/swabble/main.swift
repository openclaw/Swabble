import Commander
import Foundation

@MainActor
private func runCLI() async -> Int32 {
    do {
        let rawArguments = Array(CommandLine.arguments.dropFirst())
        if rawArguments == ["--version"] {
            print(SwabbleVersion.current)
            return 0
        }
        let root = SwabbleCommand.descriptor()
        if let help = CLIHelp.render(arguments: rawArguments, root: root) {
            print(help)
            return 0
        }
        let program = Program(descriptors: [root])
        // The OS supplies the executable path as argv[0]; route the remaining tail
        // from the `swabble` root command so routing is independent of install path.
        let invocation = try program.resolve(arguments: [root.name] + rawArguments)
        try await SwabbleCommand.dispatch(invocation)
        return 0
    } catch {
        fputs("error: \(error)\n", stderr)
        return 1
    }
}

let exitCode = await runCLI()
exit(exitCode)
