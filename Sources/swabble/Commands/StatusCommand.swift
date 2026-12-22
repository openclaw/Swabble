import Commander
import Foundation
import Swabble

struct StatusCommand: CLICommand {
    private struct Status: Encodable {
        let wakeEnabled: Bool
        let wakeWord: String
        let transcripts: [String]
    }

    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "status", abstract: "Show daemon state")
    }

    @OptionGroup var config: ConfigOptions
    @Flag(
        names: [.long("json"), .short("j"), .long("json-output")],
        help: "Emit machine-readable JSON output",
    ) private var jsonOutput = false

    init() {}
    init(parsed: ParsedValues) {
        self.init()
        config = ConfigOptions(parsed: parsed)
        jsonOutput = parsed.flags.contains("jsonOutput")
    }

    func run() async throws {
        let cfg: SwabbleConfig? = if let url = config.url {
            try ConfigLoader.load(at: url)
        } else {
            try? ConfigLoader.load(at: nil)
        }
        let wake = cfg?.wake.word ?? "clawd"
        let wakeEnabled = cfg?.wake.enabled ?? false
        let latest = await Array(TranscriptsStore.shared.latest().suffix(3))
        if jsonOutput {
            let payload = Status(wakeEnabled: wakeEnabled, wakeWord: wake, transcripts: latest)
            var data = try JSONEncoder().encode(payload)
            data.append(0x0A)
            try FileHandle.standardOutput.write(contentsOf: data)
            return
        }
        print("wake: \(wakeEnabled ? wake : "disabled")")
        if latest.isEmpty {
            print("transcripts: (none yet)")
        } else {
            print("last transcripts:")
            latest.forEach { print("- \($0)") }
        }
    }
}
