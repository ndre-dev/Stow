// The stowctl command: its arguments, what it may do, the socket and the installer.

import Foundation

@MainActor
func command() async throws {
    // Arguments
    func ask(_ words: String...) -> Request? {
        guard case .ask(let request)? = try? parse(words, in: "/tmp/here").command else { return nil }
        return request
    }
    expect(ask("plan") == .plan(place: nil, full: false, details: false), "plan goes by names, and uses the Desktop")
    expect(ask("plan", "downloads", "--full", "--details", "--json") == .plan(place: "downloads", full: true, details: true), "plan takes a place and options")
    expect(ask("sort", "abcd", "--except", "-a.txt", "--except", "b.txt") == .sort(plan: "abcd", except: ["-a.txt", "b.txt"]), "sort can leave files")
    expect(ask("move", "a.txt", "Money") == .move(path: "/tmp/here/a.txt", folder: "Money"), "a file name is read from where you are")
    expect(ask("move", "--", "-a.txt", "Money") == .move(path: "/tmp/here/-a.txt", folder: "Money"), "-- allows a name that starts with a dash")
    expect(ask("plan", "--quick", "--full") == nil && ask("plan", "--details") == nil && ask("sort") == nil && ask("sort", "a", "b") == nil, "unclear commands are refused")
    expect(ask("undo", "--force") == nil && ask("-D", "vim") == nil && ask("vim") == nil && ask("plan", "--except", "a") == nil, "options that do not exist are refused")
    expect(printable("a\u{1B}[2J\u{202E}fdp.exe\n") == "a\u{FFFD}[2J\u{FFFD}fdp.exe\u{FFFD}", "a file name can't change the terminal")

    // Plan and sort
    let f = try Fixture("cli")
    let store = UserDefaults(suiteName: "stow-tests-cli")!
    store.removePersistentDomain(forName: "stow-tests-cli")
    let places = Places(base: f.paths, defaults: store) { url, _, check in
        if url.pathExtension == "odd" { return .unsure(about: check == .full ? "A secret list." : "") }
        if url.pathExtension == "xlsx" { return check == .full ? .unsure() : .folder("Money") }
        return .folder("Work", about: check == .full ? "A secret plan." : "")
    }
    let commands = Commands(places: places)
    commands.settle = 0
    commands.modelIssue = { nil }
    try f.put("a.txt"); try f.put("b.txt"); try f.put("c.odd"); try f.put("film.mov"); try f.put("empty.txt", "")
    let status = await commands.answer(.status)
    expect(status.places?.map(\.name) == ["Desktop"] && status.places?[0].files == 5 && status.places?[0].autoSort == "off", "status counts the loose files")
    var steps: [Int] = []
    let first = await commands.answer(.plan(place: "desktop", full: false, details: false)) { done, _ in steps.append(done) }
    expect(first.plan?.moves.map(\.name) == ["a.txt", "b.txt", "film.mov"] && first.plan?.left.map(\.name) == ["c.odd", "empty.txt"], "a plan lists what moves and what stays")
    expect(steps.last == 5 && f.madeNone, "a plan shows its progress and moves nothing")
    let full = await commands.answer(.plan(place: nil, full: true, details: false))
    expect(!full.json.contains("secret") && !full.text.contains("secret"), "what is in a file is not printed unless you ask")
    let open = await commands.answer(.plan(place: nil, full: true, details: true))
    expect(open.plan?.moves[0].details == "A secret plan." && open.text.contains("A secret list."), "--details prints it")

    let id = first.plan!.id
    let wrong = await commands.answer(.sort(plan: id, except: ["typo.txt"]))
    expect(wrong.error != nil && f.madeNone, "a wrong name after --except moves nothing")
    try f.put("later.txt")
    try f.save("b.txt", "changed since")
    let sorted = await commands.answer(.sort(plan: id, except: ["film.mov"]))
    expect(sorted.moved?.map(\.name) == ["a.txt"] && f.has("Work/a.txt"), "sort moves what the plan listed")
    expect(sorted.failed?.map(\.name) == ["b.txt"] && !sorted.isGood && f.has("b.txt"), "a file that changed after the plan stays")
    expect(f.has("later.txt") && f.has("film.mov"), "new files and the ones you leave stay too")
    expect(await commands.answer(.sort(plan: id, except: [])).error != nil, "a plan works once")
    expect(places.history.sorts.last?.by == .stowctl, "Stow remembers the move")
    expect((try? String(contentsOf: f.paths.log, encoding: .utf8))?.contains(#""by":"stowctl""#) == true, "the log says who asked")

    let restarted = Commands(places: Places(base: f.paths, defaults: store) { _, _, _ in .folder("Work") })
    let back = await restarted.answer(.undo)
    expect(back.putBack?.map(\.name) == ["a.txt"] && f.has("a.txt") && f.madeNone, "undo works after a restart")
    expect(await restarted.answer(.undo).error != nil, "and only once")
    let again = await commands.answer(.plan(place: nil, full: false, details: false))
    expect(again.plan?.left.first { $0.name == "a.txt" }?.why == "You kept this here", "a file that was put back is not planned again")

    // One file
    func path(_ name: String) -> String { f.paths.source.appendingPathComponent(name).path }
    expect(await commands.answer(.move(path: path("c.odd"), folder: "money")).moved?.first?.folder == "Money" && f.has("Money/c.odd"), "move takes a file to your folder")
    expect(await commands.answer(.move(path: path("a.txt"), folder: "../Up")).error != nil && f.has("a.txt"), "move takes only a folder from your list")
    expect(await commands.answer(.move(path: path("Money/c.odd"), folder: "Work")).error != nil, "move takes only a loose file")
    expect(await commands.answer(.move(path: f.paths.folders.path, folder: "Work")).error != nil, "a file outside your places is refused")
    expect(await commands.answer(.move(path: path("nothing.txt"), folder: "Work")).error != nil, "so is one that is not there")
    try files.createSymbolicLink(at: f.paths.source.appendingPathComponent("link.txt"), withDestinationURL: f.paths.folders)
    expect(await commands.answer(.move(path: path("link.txt"), folder: "Work")).error != nil && files.fileExists(atPath: f.paths.folders.path), "and a link")

    // The window
    let board = places.board
    board.settle = 0
    board.modelIssue = { nil }
    await board.read(thenSort: false)
    let shown = board.files
    expect(await commands.answer(.move(path: path("later.txt"), folder: "Work")).error?.contains("open dry run") == true && f.has("later.txt"), "files in an open dry run stay")
    expect(await commands.answer(.plan(place: nil, full: true, details: false)).plan != nil && board.files == shown && board.check == .quick, "a plan leaves the window alone")
    expect(await commands.answer(.addFolder(name: "Recipes", about: "recipes", imagesOnly: false)).isGood, "a folder can be added")
    expect(board.phase == .dryRun && board.folders.last?.name == "Recipes" && board.files == shown, "and the dry run in the window stays open")
    for name in ["recipes", "../x", ".hidden", "Videos"] {
        expect(await commands.answer(.addFolder(name: name, about: "", imagesOnly: false)).error != nil, "a folder named \(name) is refused")
    }
    expect(await commands.answer(.folders).folders?.last?.about == "recipes", "folders lists them")
    board.cancel()

    // More than one place
    let one = f.paths.support.appendingPathComponent("one/Inbox"), two = f.paths.support.appendingPathComponent("two/Inbox")
    for folder in [one, two] { try files.createDirectory(at: folder, withIntermediateDirectories: true); try places.add(folder) }
    expect(await commands.answer(.plan(place: "inbox", full: false, details: false)).error?.contains("more than one") == true, "two places with one name need a path")
    try Data("words".utf8).write(to: two.appendingPathComponent("x.txt"))
    let inbox = await commands.answer(.plan(place: two.path, full: false, details: false))
    expect(inbox.plan?.moves.map(\.name) == ["x.txt"], "a path picks one")
    expect(await commands.answer(.plan(place: "/etc", full: false, details: false)).error != nil, "a folder that is not a place is refused")
    places.remove(places.list.first { $0.place.path == two.path || $0.paths.source.resolvingSymlinksInPath() == two.resolvingSymlinksInPath() }!.place.id)
    expect(await commands.answer(.sort(plan: inbox.plan!.id, except: [])).error != nil && files.fileExists(atPath: two.appendingPathComponent("x.txt").path), "a plan ends with its place")
    let kept = ((try? files.contentsOfDirectory(at: f.paths.support, includingPropertiesForKeys: nil)) ?? []).compactMap { try? String(contentsOf: $0, encoding: .utf8) }.joined()
    expect(!kept.contains("secret"), "what the model says is never saved")
    store.removePersistentDomain(forName: "stow-tests-cli")

    try await socketTest(commands)
    try installer()
}

@MainActor
private func socketTest(_ commands: Commands) async throws {
    // A socket path has to be short, so this one is not inside the test folder.
    let folder = URL(fileURLWithPath: "/tmp/stow-\(UUID().uuidString.prefix(8))")
    try files.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? files.removeItem(at: folder) }
    let url = folder.appendingPathComponent(Socket.name)
    let stopped = Counter()
    let (result, server) = CommandServer.start(at: url) { request, progress in
        guard case .plan = request else { return await commands.answer(request) }
        for step in 1...100 {
            progress(step, 100)
            try? await Task.sleep(for: .milliseconds(10))
            if Task.isCancelled { await stopped.add(); return Reply(error: "Stopped.") }
        }
        return Reply(note: "done")
    }
    expect(result == .on, "Stow answers on a socket")
    let mode = (try files.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int) ?? 0
    expect(mode & 0o077 == 0, "only you can use it")
    expect(CommandServer.start(at: url) { _, _ in Reply() }.0 == .taken, "a second copy of Stow sees the first")

    func talk(_ line: Data, leaveAfter: Int = .max) async -> [Message] {
        await Task.detached {
            guard case .success(let handle) = Socket.connect(url.path) else { return [] }
            defer { close(handle) }
            _ = Socket.write(line, to: handle)
            var got: [Message] = []
            Socket.readLines(from: handle, most: 1_000_000) { data in
                if let message = try? JSONDecoder().decode(Message.self, from: data) { got.append(message) }
                if case .reply? = got.last { return false }
                return got.count < leaveAfter
            }
            return got
        }.value
    }
    func line(_ request: Request) throws -> Data { try JSONEncoder().encode(request) + Data("\n".utf8) }
    if case .reply(let reply)? = await talk(try line(.folders)).last { expect(reply.folders?.isEmpty == false, "a command gets its answer") } else { expect(false, "a command gets its answer") }
    if case .reply(let reply)? = await talk(Data("nonsense\n".utf8)).last { expect(reply.error != nil, "nonsense gets an error") } else { expect(false, "nonsense gets an error") }
    _ = await talk(try line(.plan(place: nil, full: false, details: false)), leaveAfter: 3)
    try await Task.sleep(for: .milliseconds(200))
    expect(await stopped.count == 1, "stopping the command stops its work")
    server?.stop()
    expect(!files.fileExists(atPath: url.path), "the socket goes away with Stow")
}

@MainActor
private func installer() throws {
    let base = root.appendingPathComponent("tool")
    let program = base.appendingPathComponent("Stow.app/Contents/Helpers/stowctl")
    try files.createDirectory(at: program.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("#!/bin/sh\n".utf8).write(to: program)
    try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: program.path)
    let tool = CommandTool(bin: base.appendingPathComponent("bin"), program: program)
    expect(!tool.isInstalled, "the command is not there until you install it")
    try tool.install(shortName: false)
    expect(tool.isInstalled && !tool.hasShortName, "it can go in with one name")
    try tool.install(shortName: true)
    expect(tool.isInstalled && tool.hasShortName && tool.otherStow == nil, "or with both")
    var moved = tool
    moved.program = base.appendingPathComponent("New/Stow.app/Contents/Helpers/stowctl")
    try files.createDirectory(at: moved.program.deletingLastPathComponent(), withIntermediateDirectories: true)
    try files.copyItem(at: program, to: moved.program)
    expect(!moved.isInstalled, "a copy of Stow somewhere else is not the installed one")
    try moved.install(shortName: false)
    expect(moved.isInstalled && !moved.hasShortName, "and can take over the names")
    moved.remove()
    expect(try files.contentsOfDirectory(atPath: tool.bin.path).isEmpty, "Remove takes both names away")

    let other = tool.bin.appendingPathComponent("stow")
    try Data("GNU".utf8).write(to: other)
    try? tool.install(shortName: true)
    expect(tool.isInstalled && (try? String(contentsOf: other, encoding: .utf8)) == "GNU", "another program called stow is left alone")
    expect(tool.otherStow == other.path, "and Stow says so")
    tool.remove()
    expect(files.fileExists(atPath: other.path), "Remove leaves it too")
}
