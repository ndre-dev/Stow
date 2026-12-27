// Stow: sorts the loose files on the Desktop, and in other folders you choose.
// It moves files when you sort them in the window, when you accept a suggestion,
// and by itself in the places where you turn auto-sort on.

import AppKit

let chooseWithModel: Engine.Chooser = { url, folders, check in
    if modelProblem() != nil { return .tryLater }
    let name = url.lastPathComponent
    if check == .quick { return await chooseByName(name, folders: folders) }
    let (content, facts) = await Task.detached { (readContent(of: url), readFacts(of: url)) }.value
    return await chooseFolder(name: name, content: content, facts: facts, folders: folders)
}

let paths = Paths.fromArguments()

// Two copies of Stow would write over each other's memory. macOS lets go of the
// lock when Stow ends, also after a crash.
try? FileManager.default.createDirectory(at: paths.support, withIntermediateDirectories: true)
let lock = open(paths.support.appendingPathComponent("stow.lock").path, O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
if lock >= 0, flock(lock, LOCK_EX | LOCK_NB) != 0 {
    // Bring the window of the other copy to the front, unless `stowctl` asked.
    let other = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").first { $0.processIdentifier != getpid() }
    if !CommandLine.arguments.contains("--from-command"), let url = other?.bundleURL {
        let isDone = DispatchSemaphore(value: 0)
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, _ in isDone.signal() }
        _ = isDone.wait(timeout: .now() + 3)
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate(places: Places(base: paths, choose: chooseWithModel), notifier: Bundle.main.bundleIdentifier == nil ? nil : Notifier())
app.delegate = delegate
app.setActivationPolicy(.accessory)   // the window adds a Dock icon while it is open
app.run()
