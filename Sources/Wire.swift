// What `stowctl` and Stow say to each other, and how the command reads its
// arguments and prints an answer. Both programs are built with this file.

import Foundation

enum Request: Codable, Equatable, Sendable {
    case status
    case plan(place: String?, full: Bool, details: Bool)
    case sort(plan: String, except: [String])
    case move(path: String, folder: String)
    case undo
    case folders
    case addFolder(name: String, about: String, imagesOnly: Bool)
}

struct Reply: Codable, Equatable, Sendable {
    struct PlaceInfo: Codable, Equatable, Sendable {
        let name: String
        let path: String
        var files: Int?           // nil when Stow can't read the folder
        let autoSort: String
        var problem: String?
    }
    struct File: Codable, Equatable, Sendable {
        let name: String
        var folder: String?
        var why: String?
        var details: String?      // what the model saw. Only when asked for
        var path: String?         // where the file is now
    }
    struct Plan: Codable, Equatable, Sendable {
        let id: String
        let place: String
        let check: String
        let moves: [File]
        let left: [File]
    }
    struct FolderInfo: Codable, Equatable, Sendable {
        let name: String
        let about: String
        var place: String?        // for a folder that only this place uses
    }

    var error: String?
    var note: String?
    var places: [PlaceInfo]?
    var plan: Plan?
    var moved: [File]?
    var putBack: [File]?
    var failed: [File]?
    var folders: [FolderInfo]?

    var isGood: Bool { error == nil && failed?.isEmpty != false }
}

// One line of JSON each: any number of `progress` lines, then the `reply`.
enum Message: Codable, Equatable, Sendable {
    case progress(done: Int, total: Int)
    case reply(Reply)

    var line: Data { ((try? JSONEncoder().encode(self)) ?? Data()) + Data("\n".utf8) }
}

// MARK: Arguments

struct Usage: Error, Equatable { let text: String }

enum Command: Equatable {
    case ask(Request)
    case help
    case guide
}

func parse(_ arguments: [String], in directory: String) throws -> (command: Command, json: Bool) {
    var words: [String] = [], flags: Set<String> = [], except: [String] = []
    var rest = arguments[...]
    while let next = rest.popFirst() {
        switch next {
        case "--": words += rest; rest = []
        case "--except":
            guard let name = rest.popFirst() else { throw Usage(text: "--except needs a file name.") }
            except.append(name)
        case "-h": flags.insert("--help")
        case _ where next.hasPrefix("-"): flags.insert(next)
        default: words.append(next)
        }
    }
    let json = flags.remove("--json") != nil
    if flags.contains("--help") || words.isEmpty { return (.help, json) }

    let name = words.removeFirst()
    func check(_ allowed: Set<String>, words count: ClosedRange<Int>, _ usage: String) throws {
        if let odd = flags.subtracting(allowed).sorted().first { throw Usage(text: "stowctl \(name) has no \(odd) option.") }
        if !except.isEmpty, name != "sort" { throw Usage(text: "stowctl \(name) has no --except option.") }
        if !count.contains(words.count) { throw Usage(text: "Use: stowctl \(usage)") }
    }
    func absolute(_ path: String) -> String {
        let full = (path as NSString).expandingTildeInPath
        return URL(fileURLWithPath: full, relativeTo: URL(fileURLWithPath: directory, isDirectory: true)).standardizedFileURL.path
    }

    switch name {
    case "help":
        return (.help, json)
    case "guide":
        try check([], words: 0...0, "guide")
        return (.guide, json)
    case "status":
        try check([], words: 0...0, "status")
        return (.ask(.status), json)
    case "plan":
        try check(["--quick", "--full", "--details"], words: 0...1, "plan [place] [--quick | --full] [--details]")
        if flags.isSuperset(of: ["--quick", "--full"]) { throw Usage(text: "Choose --quick or --full.") }
        if flags.contains("--details"), !flags.contains("--full") { throw Usage(text: "--details needs --full. A quick check does not read the files.") }
        let place = words.first.map { $0.contains("/") || $0 == "." ? absolute($0) : $0 }
        return (.ask(.plan(place: place, full: flags.contains("--full"), details: flags.contains("--details"))), json)
    case "sort":
        try check([], words: 1...1, "sort <plan> [--except <file>]...")
        return (.ask(.sort(plan: words[0], except: except)), json)
    case "move":
        try check([], words: 2...2, "move <file> <folder>")
        return (.ask(.move(path: absolute(words[0]), folder: words[1])), json)
    case "undo":
        try check([], words: 0...0, "undo")
        return (.ask(.undo), json)
    case "folders" where words.first == "add":
        try check(["--images-only"], words: 3...3, "folders add <name> <description> [--images-only]")
        return (.ask(.addFolder(name: words[1], about: words[2], imagesOnly: flags.contains("--images-only"))), json)
    case "folders":
        try check([], words: 0...0, "folders, or: stowctl folders add <name> <description>")
        return (.ask(.folders), json)
    default:
        throw Usage(text: "There is no \"\(printable(name))\" command. Try: stowctl help")
    }
}

let help = """
    stowctl asks the Stow app to sort loose files into your folders.

      stowctl status                         your places, and how many loose files they have
      stowctl plan [place]                   where each file would go. Nothing moves
          --quick                            go by the file names (the default)
          --full                             read the files, which takes about three times as long
          --details                          with --full: say what is in each file
      stowctl sort <plan>                    move the files in a plan
          --except <file>                    leave this file. You can repeat it
      stowctl move <file> <folder>           move one file to one of your folders
      stowctl undo                           put back the last sort or move from stowctl
      stowctl folders                        list your folders
      stowctl folders add <name> <description>
          --images-only                      keep text files out of it
      stowctl guide                          instructions for Claude, Codex and other agents

    A place is the Desktop, or a folder you added in Stow. Without a place, plan uses the Desktop.
    Add --json to any command for JSON. This is not GNU Stow.
    """

// MARK: Printing

// A file name can hold codes that change the terminal, or hide its real end.
func printable(_ text: String) -> String {
    String(String.UnicodeScalarView(text.unicodeScalars.map {
        [.control, .format, .lineSeparator, .paragraphSeparator].contains($0.properties.generalCategory) ? "\u{FFFD}" : $0
    }))
}

extension Reply {
    var text: String {
        var lines: [String] = []
        func many(_ count: Int) -> String { count == 1 ? "1 file" : "\(count) files" }
        func add(_ title: String, _ files: [File]) {
            lines.append("\(printable(title)) (\(files.count))")
            for file in files {
                let more = [file.why, file.details].compactMap(\.self).filter { !$0.isEmpty }.map(printable).joined(separator: ". ")
                lines.append("  \(printable(file.name))" + (more.isEmpty ? "" : ": \(more)"))
            }
        }
        func addByFolder(_ files: [File]) {
            var names: [String] = []
            for file in files { if let folder = file.folder, !names.contains(folder) { names.append(folder) } }
            for name in names { add(name, files.filter { $0.folder == name }) }
        }

        for place in places ?? [] {
            let count = place.files.map(many) ?? "can't be read"
            lines.append("\(printable(place.name)): \(count), auto-sort \(place.autoSort)")
            lines.append("  \(printable(place.path))")
            if let problem = place.problem { lines.append("  \(printable(problem))") }
        }
        for folder in folders ?? [] { lines.append("\(printable(folder.name))\(folder.place.map { " (only in \(printable($0)))" } ?? ""): \(printable(folder.about))") }
        if let plan {
            lines.append("Plan \(plan.id) for \(printable(plan.place)), \(plan.check == "quick" ? "checked by name" : "checked by contents"). Nothing has moved.")
            addByFolder(plan.moves)
            if !plan.left.isEmpty { add("Stays where it is", plan.left) }
            lines.append(plan.moves.isEmpty ? "No files to move." : "To move \(many(plan.moves.count)): stowctl sort \(plan.id)")
        }
        if let moved {
            lines.append("Moved \(many(moved.count)).")
            addByFolder(moved)
        }
        if let putBack { add("Put back", putBack) }
        if let failed, !failed.isEmpty { add("Did not move", failed) }
        if let note { lines.append(printable(note)) }
        return lines.joined(separator: "\n")
    }

    var json: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return (try? encoder.encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? "{}"
    }
}

// MARK: The socket

enum Socket {
    static let name = "command.sock"

    // The path has to fit in 104 bytes. nil when it does not.
    static func address(_ path: String) -> sockaddr_un? {
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8) + [0]
        guard bytes.count <= MemoryLayout.size(ofValue: address.sun_path) else { return nil }
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes) }
        return address
    }

    static func make() -> Int32 {
        let handle = socket(AF_UNIX, SOCK_STREAM, 0)
        guard handle >= 0 else { return -1 }
        prepare(handle)
        return handle
    }

    // Without NOSIGPIPE, a command that stops early would end Stow too.
    static func prepare(_ handle: Int32) {
        var on: Int32 = 1
        setsockopt(handle, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        _ = fcntl(handle, F_SETFD, FD_CLOEXEC)
    }

    // The open socket, or the reason there is none.
    static func connect(_ path: String) -> Result<Int32, POSIXError> {
        guard var address = address(path) else { return .failure(POSIXError(.ENAMETOOLONG)) }
        let handle = make()
        let result = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(handle, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
        }
        if result == 0 { return .success(handle) }
        let code = POSIXErrorCode(rawValue: errno) ?? .EIO
        if handle >= 0 { close(handle) }
        return .failure(POSIXError(code))
    }

    static func write(_ data: Data, to handle: Int32) -> Bool {
        data.withUnsafeBytes { bytes in
            var sent = 0
            while sent < bytes.count {
                let count = Darwin.write(handle, bytes.baseAddress! + sent, bytes.count - sent)
                if count < 0, errno == EINTR { continue }
                guard count > 0 else { return false }
                sent += count
            }
            return true
        }
    }

    // Calls `got` for each line until it returns false or the other side stops.
    static func readLines(from handle: Int32, most: Int, _ got: (Data) -> Bool) {
        var waiting = Data()
        var buffer = [UInt8](repeating: 0, count: 65_536)
        while true {
            let count = read(handle, &buffer, buffer.count)
            if count < 0, errno == EINTR { continue }
            guard count > 0, waiting.count + count <= most else { return }
            waiting.append(contentsOf: buffer[0..<count])
            while let end = waiting.firstIndex(of: 10) {
                let line = Data(waiting[waiting.startIndex..<end])
                waiting.removeSubrange(waiting.startIndex...end)
                if !got(line) { return }
            }
        }
    }
}
