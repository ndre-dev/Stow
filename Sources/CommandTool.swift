// Puts `stowctl`, and `stow` if you want the short name, where a terminal
// finds them. Both are links to the program inside Stow.app.

import Foundation

struct CommandTool {
    static let name = "stowctl", shortName = "stow"
    private static let inside = "/Contents/Helpers/stowctl"

    var bin = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".local/bin", isDirectory: true)
    var program = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/stowctl")

    // `-bin` points a test run at another folder.
    static func fromArguments() -> CommandTool {
        var tool = CommandTool()
        if let path = argument("bin") { tool.bin = URL(fileURLWithPath: path, isDirectory: true) }
        return tool
    }

    var isInstalled: Bool { target(Self.name) == program.path }
    var hasShortName: Bool { target(Self.shortName) == program.path }

    private func link(_ name: String) -> URL { bin.appendingPathComponent(name) }
    private func target(_ name: String) -> String? { try? FileManager.default.destinationOfSymbolicLink(atPath: link(name).path) }

    // A link from this Stow, or from one that was somewhere else.
    private func isOurs(_ name: String) -> Bool { target(name)?.hasSuffix(".app" + Self.inside) == true }
    private func isTaken(_ name: String) -> Bool { !isOurs(name) && (try? FileManager.default.attributesOfItem(atPath: link(name).path)) != nil }

    // Another program called `stow`, such as GNU Stow. nil when there is none.
    var otherStow: String? {
        if isTaken(Self.shortName) { return link(Self.shortName).path }
        return ["/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin", "/usr/bin"].map { $0 + "/" + Self.shortName }
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    // Whether your shell settings name the folder. Running the shell to ask it
    // would run everything in those files.
    var isOnPath: Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [".zshrc", ".zprofile", ".zshenv", ".profile", ".bash_profile", ".bashrc", ".config/fish/config.fish"].contains {
            (try? String(contentsOf: home.appendingPathComponent($0), encoding: .utf8))?.contains(".local/bin") == true
        }
    }

    func install(shortName: Bool) throws {
        guard FileManager.default.isExecutableFile(atPath: program.path) else { throw PlaceError.refused("This copy of Stow has no command in it.") }
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        if isTaken(Self.name) { throw PlaceError.refused("\(link(Self.name).path) belongs to another program, so Stow left it alone.") }
        try put(Self.name)
        if shortName {
            if isTaken(Self.shortName) { throw PlaceError.refused("\(link(Self.shortName).path) belongs to another program, so Stow left it alone. stowctl works.") }
            try put(Self.shortName)
        } else { take(Self.shortName) }
    }

    func remove() { [Self.name, Self.shortName].forEach(take) }

    private func put(_ name: String) throws {
        take(name)
        try FileManager.default.createSymbolicLink(atPath: link(name).path, withDestinationPath: program.path)
    }
    private func take(_ name: String) {
        if isOurs(name) { try? FileManager.default.removeItem(at: link(name)) }
    }
}
