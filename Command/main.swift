// stowctl: asks the Stow app to do the work, and prints its answer. It never
// reads or moves your files itself, so macOS asks you only about Stow.

import Foundation

func printError(_ text: String) { FileHandle.standardError.write(Data((text + "\n").utf8)) }

@MainActor func finish(_ reply: Reply, json: Bool) -> Never {
    if json { print(reply.json) } else {
        if !reply.text.isEmpty { print(reply.text) }
        if let error = reply.error { printError("stowctl: \(printable(error))") }
    }
    exit(reply.isGood ? 0 : 1)
}

// The app that this command is inside. A link to the command leads here too.
func ownApp() -> URL? {
    guard let command = Bundle.main.executableURL?.resolvingSymlinksInPath() else { return nil }
    let app = command.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    return app.pathExtension == "app" ? app : nil
}

let arguments = Array(CommandLine.arguments.dropFirst())
var json = arguments.contains("--json")
let command: Command
do {
    (command, json) = try parse(arguments, in: FileManager.default.currentDirectoryPath)
} catch {
    let text = (error as? Usage)?.text ?? "Try: stowctl help"
    if json { print(Reply(error: text).json) } else { printError("stowctl: \(text)") }
    exit(2)
}

let request: Request
switch command {
case .help:
    print(help)
    exit(0)
case .guide:
    guard let file = ownApp()?.appendingPathComponent("Contents/Resources/agents.md"),
          let guide = try? String(contentsOf: file, encoding: .utf8) else { finish(Reply(error: "The instructions are missing from Stow."), json: json) }
    print(guide)
    exit(0)
case .ask(let ask): request = ask
}

// Tests set STOW_SUPPORT. The command then never opens the real app.
let test = ProcessInfo.processInfo.environment["STOW_SUPPORT"]
let support = test.map { URL(fileURLWithPath: $0, isDirectory: true) }
    ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Stow", isDirectory: true)
let path = support.appendingPathComponent(Socket.name).path

@MainActor func reach() -> Int32 {
    var isOpening = false
    for _ in 0..<100 {
        switch Socket.connect(path) {
        case .success(let handle): return handle
        case .failure(let error) where [.EPERM, .EACCES].contains(error.code):
            finish(Reply(error: "macOS or a sandbox does not let this command reach Stow. If an agent runs it, let the agent run stowctl outside its sandbox."), json: json)
        case .failure(let error) where ![.ENOENT, .ECONNREFUSED].contains(error.code):
            finish(Reply(error: "Stow can't be reached. \(error.localizedDescription)"), json: json)
        case .failure: break
        }
        if test != nil { finish(Reply(error: "Stow is not open."), json: json) }
        if !isOpening {
            isOpening = true
            guard let app = ownApp() else { finish(Reply(error: "Stow is not open."), json: json) }
            let open = Process()
            open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            open.arguments = ["-g", app.path, "--args", "--from-command"]
            open.standardError = FileHandle.nullDevice
            try? open.run()
            open.waitUntilExit()
            guard open.terminationStatus == 0 else { finish(Reply(error: "Stow did not open. Open it yourself, then try again."), json: json) }
        }
        usleep(100_000)
    }
    finish(Reply(error: "Stow does not answer. Choose Command Line Tool… in its menu bar menu and install it again."), json: json)
}

let handle = reach()
guard let line = try? JSONEncoder().encode(request), Socket.write(line + Data("\n".utf8), to: handle) else {
    finish(Reply(error: "Stow stopped before it answered."), json: json)
}
let showsProgress = isatty(STDERR_FILENO) == 1
var reply: Reply?
Socket.readLines(from: handle, most: 64_000_000) { line in
    switch try? JSONDecoder().decode(Message.self, from: line) {
    case .progress(let done, let total):
        if showsProgress { FileHandle.standardError.write(Data("\r\(done) of \(total)\(done == total ? "\n" : "")".utf8)) }
        return true
    case .reply(let answer):
        reply = answer
        return false
    case nil: return false
    }
}
finish(reply ?? Reply(error: "Stow stopped before it answered. Run stowctl status to see where things are."), json: json)
