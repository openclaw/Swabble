import AVFoundation
import Commander
import Foundation
import Swabble

struct MicCommand: CLICommand {
    static var children: [any CLICommand.Type] { [MicList.self, MicSet.self] }

    static var commandDescription: CommandDescription {
        CommandDescription(
            commandName: "mic",
            abstract: "Microphone management",
        )
    }
}

struct MicList: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "list", abstract: "List input devices")
    }

    static var devices: [AVCaptureDevice] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.microphone, .external],
            mediaType: .audio,
            position: .unspecified,
        ).devices
    }

    func run() async throws {
        let devices = Self.devices
        if devices.isEmpty {
            print("no audio inputs found")
            return
        }
        for (idx, device) in devices.enumerated() {
            print("[\(idx)] \(device.localizedName)")
        }
    }
}

struct MicSet: CLICommand {
    @Argument(help: "Device index from list") var index: Int
    @OptionGroup var config: ConfigOptions

    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "set", abstract: "Save preferred input device index")
    }

    init() {}
    init(parsed: ParsedValues) throws {
        self.init()
        guard let value = parsed.positional.first, let index = Int(value) else {
            throw ValidationError("Device index must be an integer")
        }
        self.index = index
        config = ConfigOptions(parsed: parsed)
    }

    func run() async throws {
        var cfg = try ConfigLoader.load(at: config.url)
        cfg.audio.deviceIndex = index
        try ConfigLoader.save(cfg, at: config.url)
        print("saved preferred device index \(index); serve currently uses the system default input")
    }
}
