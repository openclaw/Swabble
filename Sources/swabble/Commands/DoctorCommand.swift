import Commander
import Foundation
import Speech
import Swabble

struct DoctorCommand: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "doctor", abstract: "Check Speech permission and config")
    }

    @OptionGroup var config: ConfigOptions

    init() {}
    init(parsed: ParsedValues) {
        self.init()
        config = ConfigOptions(parsed: parsed)
    }

    func run() async throws {
        let auth = SFSpeechRecognizer.authorizationStatus()
        print("Speech auth: \(auth)")
        do {
            _ = try ConfigLoader.load(at: config.url)
            print("Config: OK")
        } catch {
            print("Config missing or invalid; run setup")
        }
        print("Mics found: \(MicList.devices.count)")
    }
}
