import Commander
import Foundation
import Swabble

struct ServiceRootCommand: CLICommand {
    static var children: [any CLICommand.Type] { [ServiceInstall.self, ServiceUninstall.self, ServiceStatus.self] }

    static var commandDescription: CommandDescription {
        CommandDescription(
            commandName: "service",
            abstract: "launchd helper",
        )
    }
}

private enum LaunchdHelper {
    static let label = "com.swabble.agent"

    static var plistURL: URL {
        if let override = ProcessInfo.processInfo.environment["SWABBLE_LAUNCH_AGENTS_DIR"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
                .appendingPathComponent("\(label).plist")
        }
        return FileManager.default
            .homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static func writePlist(executable: String) throws {
        try FileManager.default.createDirectory(
            at: plistURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": [executable, "serve"],
            "RunAtLoad": true,
            "KeepAlive": true,
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: plistURL)
    }
}

struct ServiceInstall: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "install", abstract: "Install user launch agent")
    }

    func run() async throws {
        let exe = try absoluteExecutablePath()
        try LaunchdHelper.writePlist(executable: exe)
        print("launchctl load -w \(LaunchdHelper.plistURL.path)")
    }
}

struct ServiceUninstall: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "uninstall", abstract: "Remove launch agent")
    }

    func run() async throws {
        try FileSystem.removeItemIgnoringNotFound(at: LaunchdHelper.plistURL)
        print("launchctl bootout gui/$(id -u)/\(LaunchdHelper.label)")
    }
}

struct ServiceStatus: CLICommand {
    static var commandDescription: CommandDescription {
        CommandDescription(commandName: "status", abstract: "Show launch agent status")
    }

    func run() async throws {
        if FileManager.default.fileExists(atPath: LaunchdHelper.plistURL.path) {
            print("plist present at \(LaunchdHelper.plistURL.path)")
        } else {
            print("launchd plist not installed")
        }
    }
}
