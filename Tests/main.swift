import AppKit

nonisolated(unsafe) var failures = 0
func expect(_ passed: Bool, _ what: String) {
    if !passed { failures += 1 }
    print(passed ? "ok    \(what)" : "FAIL  \(what)")
}

let files = FileManager.default
let root = files.temporaryDirectory.appendingPathComponent("stow-tests-\(UUID().uuidString)")

actor Counter {
    private(set) var count = 0
    func add() { count += 1 }
}

@MainActor
struct Fixture {
    let paths: Paths
    let engine: Engine

    init(_ name: String, settle: TimeInterval = 0, choose: @escaping Engine.Chooser = { _, _, _ in .folder("Work") }) throws {
        let base = root.appendingPathComponent(name)
        paths = Paths(source: base.appendingPathComponent("Desktop"), support: base.appendingPathComponent("Support"), settle: settle)
        try files.createDirectory(at: paths.source, withIntermediateDirectories: true)
        engine = Engine(paths: paths, choose: choose)
        try files.createDirectory(at: paths.support, withIntermediateDirectories: true)
        try saveFolders(defaultFolders, to: paths.folders)      // someone who has used Stow before
    }
    func logged(_ event: String) -> Int {
        ((try? String(contentsOf: paths.log, encoding: .utf8)) ?? "").components(separatedBy: "\"event\":\"\(event)\"").count - 1
    }

    func put(_ name: String, _ text: String = "some words") throws {
        // A plain write keeps the inode of an existing file. `save` replaces it.
        try Data(text.utf8).write(to: paths.source.appendingPathComponent(name))
    }
    func save(_ name: String, _ text: String) throws {
        try Data(text.utf8).write(to: paths.source.appendingPathComponent(name), options: .atomic)
    }
    func has(_ path: String) -> Bool { files.fileExists(atPath: paths.source.appendingPathComponent(path).path) }
    // No folder from Stow's lists is there.
    var madeNone: Bool { (defaultFolders.map(\.name) + ruleFolderNames + ["Balanced"]).allSatisfy { !has($0) } }
    // A folder that Stow made before.
    func make(_ name: String) throws {
        let url = paths.source.appendingPathComponent(name)
        try files.createDirectory(at: url, withIntermediateDirectories: true)
        engine.place.made.insert(fileNumber(of: url)!)
    }
    func text(_ path: String) -> String? { try? String(contentsOf: paths.source.appendingPathComponent(path), encoding: .utf8) }
    var names: [String] { (engine.memory?.suggestions ?? []).map(\.name).sorted() }
    func id(_ name: String) -> UInt64 { engine.memory?.suggestions.first { $0.name == name }?.id ?? 0 }
}

@MainActor
func run() async throws {
    var f = try Fixture("baseline")
    try f.put("old.txt")
    await f.engine.check()
    expect(f.names.isEmpty, "files there at first launch are left alone")
    try f.put("new.txt")
    try f.put("clip.mp4")
    try f.put(".hidden.txt")
    try f.put("half.crdownload")
    try f.put("empty.txt", "")
    try files.createDirectory(at: f.paths.source.appendingPathComponent("A folder"), withIntermediateDirectories: true)
    try files.createSymbolicLink(at: f.paths.source.appendingPathComponent("link.txt"), withDestinationURL: f.paths.source.appendingPathComponent("old.txt"))
    await f.engine.check()
    expect(f.names == ["clip.mp4", "new.txt"], "only finished, visible, normal files are suggested")
    expect(f.has("new.txt") && f.madeNone, "a suggestion moves nothing")
    expect(f.engine.memory?.suggestions.first { $0.name == "clip.mp4" }?.folder == "Videos", "videos are sorted by rule")

    try f.save("old.txt", "edited")
    await f.engine.check()
    expect(!f.names.contains("old.txt"), "an old file saved again is still old")
    try f.save("new.txt", "edited")
    await f.engine.check()
    expect(f.names == ["clip.mp4", "new.txt"], "a suggestion survives a save")
    try files.moveItem(at: f.paths.source.appendingPathComponent("new.txt"), to: f.paths.source.appendingPathComponent("renamed.txt"))
    await f.engine.check()
    expect(f.names == ["clip.mp4", "renamed.txt"], "a suggestion follows a rename")

    try f.make("Work")
    try Data("first".utf8).write(to: f.paths.source.appendingPathComponent("Work/renamed.txt"))
    try f.engine.accept(f.id("renamed.txt"), in: "Work")
    expect(f.text("Work/renamed.txt") == "first", "a move never overwrites")
    expect(f.text("Work/renamed 2.txt") == "edited" && !f.has("renamed.txt"), "a name clash gets a number")

    try files.moveItem(at: f.paths.source.appendingPathComponent("Work/renamed 2.txt"), to: f.paths.source.appendingPathComponent("back.txt"))
    f.engine.reject(f.id("clip.mp4"))
    await f.engine.check()
    expect(f.names.isEmpty && f.has("clip.mp4"), "rejected files and files dragged back stay put")

    let again = Engine(paths: f.paths, choose: { _, _, _ in .folder("Work") })
    await again.check()
    expect(again.memory == f.engine.memory, "a restart remembers everything")

    f = try Fixture("swap")
    await f.engine.check()
    try f.put("a.txt", "mine")
    await f.engine.check()
    let id = f.id("a.txt")
    try files.moveItem(at: f.paths.source.appendingPathComponent("a.txt"), to: f.paths.support.appendingPathComponent("a.txt"))
    try f.put("a.txt", "someone else")
    var refused = false
    do { try f.engine.accept(id, in: "Work") } catch { refused = true }
    expect(refused && f.text("a.txt") == "someone else", "a different file with the same name is not moved")

    f = try Fixture("settle", settle: 600)
    await f.engine.check()
    try f.put("fresh.txt")
    await f.engine.check()
    expect(f.names.isEmpty, "a fresh file waits")
    let listing = try listFiles(f.paths.source)
    expect(f.engine.memory?.ready(in: listing, now: Date() + 601, settle: 600).map(\.name) == ["fresh.txt"], "it is ready after the wait")

    f = try Fixture("unsure") { _, _, _ in .unsure() }
    await f.engine.check()
    try f.put("odd.txt")
    await f.engine.check()
    expect(f.names.isEmpty && f.logged("unsure") == 1 && f.has("odd.txt"), "an unsure file stays put")

    f = try Fixture("later") { _, _, _ in .tryLater }
    await f.engine.check()
    try f.put("wait.txt")
    await f.engine.check()
    expect(f.engine.problem != nil && f.logged("unsure") == 0, "a busy model is reported")
    let retry = Engine(paths: f.paths, choose: { _, _, _ in .folder("Work") })
    await retry.check()
    expect(retry.memory?.suggestions.map(\.name) == ["wait.txt"], "the file keeps its turn")

    f = try Fixture("menu")
    let one = Places(base: f.paths) { _, _, _ in .folder("Work") }
    await one.check()
    try f.put("yes.txt")
    try f.put("no.txt")
    await one.check()
    _ = NSApplication.shared   // menu actions are sent through it
    let app = AppDelegate(places: one)
    func open() -> [String] { app.menuNeedsUpdate(app.menu); return app.menu.items.map(\.title) }
    func click(_ row: String, _ choice: String) {
        guard let choices = app.menu.items.first(where: { $0.title == row })?.submenu,
              let index = choices.items.firstIndex(where: { $0.title == choice }) else { return }
        choices.performActionForItem(at: index)
    }
    expect(Set(open()).isSuperset(of: ["yes.txt to Work", "no.txt to Work", "Recent Sorts"]), "the menu lists suggestions")
    click("yes.txt to Work", "Move to Work")
    click("no.txt to Work", "Leave on Desktop")
    expect(f.has("Work/yes.txt") && !f.has("yes.txt"), "Move to Work moves the file")
    expect(f.has("no.txt"), "Leave on Desktop leaves the file")
    expect(open().contains("Nothing to sort"), "then nothing is waiting")

    f = try Fixture("missing")
    await f.engine.check()
    try f.put("kept.txt")
    await f.engine.check()
    let before = f.engine.memory
    let elsewhere = root.appendingPathComponent("elsewhere")
    try files.moveItem(at: f.paths.source, to: elsewhere)
    await f.engine.check()
    expect(f.engine.trouble == .missing && f.engine.memory == before, "an unreadable Desktop forgets nothing")

    // The window
    f = try Fixture("board") { url, _, _ in url.pathExtension == "odd" ? .unsure(about: "A list of words.") : .folder("Work", about: "A note.") }
    try f.put("old.txt"); try f.put("b.txt"); try f.put("film.mov"); try f.put("x.odd"); try f.put("empty.txt", "")
    try files.createDirectory(at: f.paths.source.appendingPathComponent("Mine"), withIntermediateDirectories: true)
    await f.engine.check()
    let full = UserDefaults(suiteName: "stow-tests-full")!
    full.set("full", forKey: "check")
    let board = Board(engine: f.engine, defaults: full)
    board.settle = 0
    board.modelIssue = { nil }
    board.refresh()
    expect(board.looseCount == 5, "the window counts loose files, old ones too")
    await board.read(thenSort: false)
    expect(board.phase == .dryRun && board.ticked.map(\.name) == ["b.txt", "film.mov", "old.txt"] && board.selection == nil, "a dry run finds a folder for each file")
    expect(Set(board.staying.map(\.note)) == ["Unsure. A list of words.", "Empty file"], "it says why the others stay")
    expect(f.madeNone && f.has("old.txt"), "a dry run moves nothing")
    expect(board.folderNames.suffix(1) == ["Videos"], "a type folder shows once it has files")
    expect(board.headline == "3 files would move" && board.detail == "Nothing has moved yet.", "the headline counts the ticked files")
    expect(board.panel.title == "All files" && board.panel.detail == nil, "the panel starts with every file")
    expect(board.panel.groups.map(\.name) == ["Work", "Videos", "Stay on the Desktop"] && board.panel.rows.count == 5, "each file is listed once, under its folder")
    expect(board.panel.rows.last?.box == .space && board.panel.rows.first?.box == .ticked, "a file with no folder keeps the space of the checkbox")
    expect(board.panel.rows.map(\.note).contains("Sorted by file type") && board.panel.rows.first?.note == "A note.", "each file says why")
    func caption(_ name: String) -> String? { board.tiles.first { $0.name == name }?.caption }
    expect(caption("Desktop") == "2 stay" && caption("Work") == "New, 2 files", "each tile has its count")
    expect(board.tiles.map(\.name) == ["Desktop", "Work", "Videos"] && board.goingTo == 2, "a dry run shows only the folders that get files")
    expect(board.before?.caption == "5 loose files" && board.foldersNow == 0, "beside the place as it is now")
    board.select(.folder("Work"))
    expect(board.panel.title == "Work" && board.panel.rows.count == 2 && board.panel.showsAll, "a click on a folder shows its files")
    board.select(nil)
    board.search = "FILM"
    expect(board.panel.rows.map(\.name) == ["film.mov"], "the search field finds a file in any folder")
    board.search = ""

    func row(_ name: String) -> UInt64 { board.files.first { $0.name == name }?.id ?? 0 }
    board.setTicked(row("b.txt"), false)
    expect(caption("Work") == "New, 1 of 2 files" && caption("Desktop") == "3 stay" && board.headline == "2 files would move", "an unticked file counts as one that stays")
    board.picked = [row("b.txt"), row("old.txt")]
    expect(board.pickedBoxes.sorted { !$0 && $1 } == [false, true], "a selection can be ticked in part")
    board.tickPicked()
    expect(board.pickedBoxes == [true, true], "one command ticks them all")
    board.setTicked(row("b.txt"), false)
    board.setFolder([row("x.odd")], "Legal")
    expect(board.panel.rows.first { $0.name == "x.odd" }?.spoken.hasPrefix("x.odd, to Legal") == true, "VoiceOver says where a file goes")
    var changes = 0
    f.engine.onChange = { changes += 1 }
    board.sort()
    expect(changes <= 2, "a sort of many files saves and draws once")
    expect(f.has("Work/old.txt") && f.has("Videos/film.mov") && f.has("Legal/x.odd"), "sorting moves the ticked files")
    expect(f.has("b.txt") && f.has("empty.txt") && f.has("Mine"), "sorting leaves everything else")
    expect(board.phase == .sorted && board.moves.count == 3 && f.logged("moved") == 3, "the window reports the moves")
    expect(board.staying.map(\.name).contains("b.txt"), "an unticked file is listed as staying")
    expect(board.headline == "Moved 3 files" && caption("Work") == "1 moved" && caption("Desktop") == "2 left", "the tiles show what moved")
    expect(board.selection == .place && board.panel.rows.map(\.note).contains("Your choice"), "the panel shows what is left")
    board.select(.folder("Work"))
    expect(board.panel.rows.map(\.note) == ["A note."] && board.panel.rows[0].hasMenu == false, "a moved file keeps its note")
    board.undo()
    expect(f.has("old.txt") && f.has("film.mov") && f.has("x.odd") && f.madeNone, "undo puts everything back")
    expect(board.failures.isEmpty && !board.canUndo, "undo leaves no errors")
    expect(board.phase == .start && caption("Desktop") == "5 files" && caption("Work") == nil, "undo goes back to the start screen")
    await board.read(thenSort: false)
    expect(board.ticked.isEmpty && board.files(in: "Work").count == 2, "files you kept or put back start unticked")
    expect(board.headline == "You kept 3 files here before" && caption("Work") == nil && board.panel.groups.first?.name == "Work", "the headline says why nothing would move")
    expect(board.panel.rows.contains { $0.note == "You kept this here. A note." }, "and they say so")
    try f.put("c.txt")
    await board.read(thenSort: true)
    expect(board.moves.map(\.name) == ["c.txt"] && f.has("b.txt"), "Sort Now moves new files and leaves kept ones")
    try f.put("c.txt", "in the way")
    board.undo()
    expect(f.text("c.txt") == "in the way" && f.text("c 2.txt") == "some words", "undo never overwrites")

    try board.save(Folder(name: "Recipes", description: "recipes"), replacing: "Home")
    expect(board.folders.map(\.name).contains("Recipes") && !board.folders.map(\.name).contains("Home"), "a folder can be renamed")
    expect(board.nameProblem("recipes", replacing: nil) != nil && board.nameProblem("a/b", replacing: nil) != nil, "bad folder names are refused")
    try board.remove("Recipes")
    expect(try loadFolders(from: f.paths.folders).count == defaultFolders.count - 1, "a folder can be removed")

    let window = makeWindow(Places(base: f.paths) { _, _, _ in .unsure() })
    window.setFrameAutosaveName("")
    for width in [720, 960, 1400] {
        window.setContentSize(NSSize(width: width, height: 500))
        window.contentView?.layoutSubtreeIfNeeded()
    }
    expect(window.contentView!.fittingSize.width.isFinite, "the window lays out at every width")

    let older = #"{"known":[1],"names":{},"suggestions":[],"moved":0,"rejected":0,"unsure":2}"#
    expect(try JSONDecoder().decode(Memory.self, from: Data(older.utf8)).known == [1], "memory from the trial still loads")
    let last = #"{"known":[1],"kept":[1],"names":{"a":1},"suggestions":[{"id":1,"name":"a","folder":"Work"}],"moved":0,"rejected":0,"unsure":2}"#
    expect(try JSONDecoder().decode(Memory.self, from: Data(last.utf8)).suggestions[0].folder == "Work", "memory from before auto-sort still loads")

    full.removePersistentDomain(forName: "stow-tests-full")

    try await quickAndFull()
    try await autoSort()
    try await severalPlaces()
    try await yourFolders()
    try await tileGroups()
    try await slider()
    try await autoSortBroad()
    try await sameNames()
    try await putEverythingBack()
    try await safety()
    try await command()

    let slow = try Fixture("cancel") { _, _, _ in try? await Task.sleep(for: .milliseconds(200)); return .folder("Work") }
    try slow.put("a.txt")
    await slow.engine.check()
    let cancelled = Board(engine: slow.engine)
    cancelled.settle = 0
    cancelled.start(thenSort: true)
    try await Task.sleep(for: .milliseconds(50))
    cancelled.cancel()
    try await Task.sleep(for: .milliseconds(400))
    expect(cancelled.phase == .start && slow.has("a.txt"), "Cancel stops Sort Now before anything moves")

    let stuck = try Fixture("stuck")
    for number in 1...5 { try stuck.put("\(number).txt") }
    await stuck.engine.check()
    let blocked = Board(engine: stuck.engine)
    blocked.settle = 0
    blocked.modelIssue = { nil }
    await blocked.read(thenSort: false)
    for number in 1...5 { try files.removeItem(at: stuck.paths.source.appendingPathComponent("\(number).txt")) }
    blocked.sort()
    expect(blocked.headline == "No files moved" && blocked.notices.count == 4 && blocked.notices.last == "2 more files did not move.", "many failures are cut short")
    let saved = [f.paths.memory, f.paths.log].compactMap { try? String(contentsOf: $0, encoding: .utf8) }.joined()
    expect(saved.contains("c.txt") && !saved.contains("A note."), "what the model says about a file is never saved")

    let list = root.appendingPathComponent("folders.json")
    try Data(#"[{"name":"../Up","description":""},{"name":".x","description":""},{"name":"Ok","description":""},{"name":"ok","description":""}]"#.utf8).write(to: list)
    expect(try loadFolders(from: list).map(\.name) == ["Ok"], "unsafe and repeated folder names are ignored")
    expect(ruleFolder(for: "card.LIQUID", folders: defaultFolders) == "Code", "code files are sorted by rule")
    expect(ruleFolder(for: "card.liquid", folders: []) == nil, "the code rule needs a Code folder")
    expect(!stripTags("<style>a{}</style><p>Hello</p><script>x()</script>").contains("x()"), "scripts are stripped from HTML")
    expect(numbered("a.tar.gz", 2) == "a.tar 2.gz" && numbered("README", 3) == "README 3", "numbered names keep the extension")
}

actor Asked {
    private(set) var list: [String] = []
    private(set) var most = 0
    private var now = 0
    func begin(_ name: String, _ check: Check) { list.append("\(name) \(check.rawValue)"); now += 1; most = max(most, now) }
    func end() { now -= 1 }
    func clear() { list = []; most = 0 }
}

// Going by the name, then reading what is inside.
@MainActor
func quickAndFull() async throws {
    let asked = Asked()
    let f = try Fixture("quick") { url, _, check in
        let name = url.lastPathComponent
        await asked.begin(name, check)
        try? await Task.sleep(for: .milliseconds(name.hasPrefix("a") ? 60 : 20))
        await asked.end()
        if name == "sheet.xlsx" { return check == .full ? .unsure() : .folder("Money") }
        if name.hasPrefix("bill") { return .folder("Money", about: check == .full ? "A bill." : "") }
        if name.hasPrefix("cake") { return .noFit(about: check == .full ? "A recipe." : "") }
        return check == .quick || name == "scan3.txt" ? .unsure() : name == "scan2.txt" ? .noFit(about: "A bread recipe.") : .folder("Work", about: "A plan.")
    }
    for name in ["a.txt", "bill.txt", "cake.txt", "scan1.txt", "scan2.txt", "scan3.txt", "film.mov"] { try f.put(name) }
    await f.engine.check()
    let store = UserDefaults(suiteName: "stow-tests-quick")!
    store.removePersistentDomain(forName: "stow-tests-quick")
    let board = Board(engine: f.engine, defaults: store)
    board.settle = 0
    board.modelIssue = { nil }
    board.suggest = { files, _ in
        let cakes = files.filter { $0.name.hasPrefix("cake") || !$0.about.isEmpty }.map(\.id)
        return [FolderIdea(folder: Folder(name: "Recipes", description: "recipes"), files: cakes)]
    }
    expect(board.check == .quick, "a dry run goes by names until you change it")
    await board.read(thenSort: false)
    let names = await asked.list
    expect(names.allSatisfy { $0.hasSuffix("quick") } && names.count == 6, "a quick check asks about each name once, and not about file types")
    expect(await asked.most == 3, "three files are checked at once")
    expect(board.files.map(\.name) == ["a.txt", "bill.txt", "cake.txt", "film.mov", "scan1.txt", "scan2.txt", "scan3.txt"], "the files keep their order")
    expect(board.detail == "Checked by name. Nothing has moved yet.", "the window says how it checked")
    expect(board.toLook.map(\.name) == ["a.txt", "scan1.txt", "scan2.txt", "scan3.txt"], "files that a quick check left can be read")
    expect(board.staying.first?.note == "Unsure from the name", "and they say why")

    let bill = board.files.first { $0.name == "bill.txt" }!.id
    board.setTicked(bill, false)
    let mine = board.files.first { $0.name == "a.txt" }!.id
    board.setFolder(mine, "Legal")
    await asked.clear()
    await board.readRest()
    expect(await asked.list.sorted() == ["scan1.txt full", "scan2.txt full", "scan3.txt full", "scan3.txt quick"], "Check Contents reads only those files")
    expect(board.files.first { $0.id == bill }?.ticked == false && board.files.first { $0.id == mine }?.folder == "Legal", "your changes stay")
    expect(board.files(in: "Work").map(\.name) == ["scan1.txt"] && board.files(in: "Recipes").count == 2, "the files it knows now have a folder")
    expect(board.toLook.isEmpty && board.detail == "Nothing has moved yet." && board.phase == .dryRun, "there is nothing left to read")
    expect(f.madeNone, "Check Contents moves nothing")

    await board.read(thenSort: false)
    board.lookInside()
    try await Task.sleep(for: .milliseconds(5))
    expect(board.isReading && board.headline == "Reading your files", "Check Contents shows its progress")
    board.cancel()
    try await Task.sleep(for: .milliseconds(150))
    expect(board.phase == .dryRun && !board.ticked.isEmpty && board.toLook.count == 4, "Cancel goes back to the dry run")

    board.setCheck(.full)
    let other = Board(engine: f.engine, defaults: store)
    expect(other.check == .full, "the choice is remembered, for every place")
    try f.put("sheet.xlsx")
    await asked.clear()
    await board.read(thenSort: false)
    expect(await asked.list.filter { $0.hasSuffix("quick") }.sorted() == ["scan3.txt quick", "sheet.xlsx quick"], "a full check reads the files")
    expect(board.files(in: "Money").map(\.name).contains("sheet.xlsx") && board.toLook.isEmpty, "it goes by the name when it can't read one")
    store.removePersistentDomain(forName: "stow-tests-quick")

    let auto = try Fixture("quietly") { url, _, check in check == .full ? .unsure() : .folder("Work") }
    await auto.engine.check()
    auto.engine.place.set(.onArrival)
    try await Task.sleep(for: .milliseconds(20))
    try auto.put("sheet.xlsx")
    await auto.engine.check()
    expect(auto.has("sheet.xlsx") && auto.madeNone, "auto-sort never goes by the name alone")

    expect(["Screenshot 2.png", "scan0003.pdf", "20261204_113355.pdf", "Copy of draft v2.docx"].allSatisfy(saysNothing), "names with only empty words need no model")
    expect(!["IMG_2041.HEIC", "Invoice 2041.pdf", "Beach.jpg", "請求書.pdf"].contains(where: saysNothing), "other names do")

    let page = auto.paths.support.appendingPathComponent("page.txt")
    try Data("words".utf8).write(to: page)
    expect(readFacts(of: page).isEmpty, "a file with no details has none")
    let from = try PropertyListSerialization.data(fromPropertyList: ["https://bank.example.com/file?token=secret"], format: .binary, options: 0)
    _ = from.withUnsafeBytes { setxattr(page.path, "com.apple.metadata:kMDItemWhereFroms", $0.baseAddress, from.count, 0, 0) }
    expect(readFacts(of: page) == "downloaded from bank.example.com", "only the site is kept of a download address")
}

// What Stow does with nobody looking.
@MainActor
func autoSort() async throws {
    let answer: Engine.Chooser = { url, _, _ in url.pathExtension == "odd" ? .unsure(about: "A secret.") : .folder("Work", about: "A secret.") }
    var f = try Fixture("arrival", choose: answer)
    try f.put("old.txt")
    await f.engine.check()
    try f.put("before.txt")
    f.engine.place.set(.onArrival)
    try await Task.sleep(for: .milliseconds(20))
    try f.put("after.txt"); try f.put("what.odd"); try f.put("film.mov"); try f.put("empty.txt", "")
    await f.engine.check()
    expect(f.has("Work/after.txt") && f.has("Videos/film.mov"), "auto-sort moves files that arrive after you turn it on")
    expect(f.has("old.txt") && f.has("before.txt") && f.has("empty.txt"), "it leaves files from before")
    expect(f.names == ["before.txt", "what.odd"], "files it may not move or is unsure about wait for you")
    expect(f.engine.memory?.suggestions.first { $0.name == "what.odd" }?.folder == nil, "an unsure file has no folder")
    try files.moveItem(at: f.paths.source.appendingPathComponent("what.odd"), to: f.paths.source.appendingPathComponent("who.odd"))
    await f.engine.check()
    expect(f.names == ["before.txt", "who.odd"] && f.logged("unsure") == 1, "an unsure file is asked about once and follows a rename")
    try f.engine.accept(f.id("who.odd"), in: "Legal")
    expect(f.has("Legal/who.odd"), "you can choose its folder")

    let restarted = Engine(paths: f.paths, place: f.engine.place, choose: answer)
    await restarted.check()
    let mine = restarted.history.sorts.filter { $0.by == .autoSort }
    expect(mine.flatMap(\.moves).map(\.name).sorted() == ["after.txt", "film.mov"], "auto-sort remembers its moves after a restart")
    expect(History(file: f.paths.history).sorts.flatMap(\.moves).count == 3, "and so does its history")
    mine.forEach { restarted.putBack($0) }
    await restarted.check()
    expect(f.has("after.txt") && f.has("film.mov") && !restarted.history.sorts.contains { $0.by == .autoSort && !$0.moves.isEmpty }, "a file you put back is not sorted again")
    let text = [f.paths.memory, f.paths.log, f.paths.history].compactMap { try? String(contentsOf: $0, encoding: .utf8) }.joined()
    expect(text.contains("after.txt") && !text.contains("A secret."), "auto-sort saves nothing the model says")

    f = try Fixture("window", choose: answer)
    await f.engine.check()
    f.engine.place.set(.onArrival)
    try f.put("a.txt")
    let board = Board(engine: f.engine)
    board.settle = 0
    await board.read(thenSort: false)
    await f.engine.check()
    expect(f.has("a.txt") && f.names.isEmpty, "auto-sort leaves the files of an open dry run alone")
    board.reset()
    await f.engine.check()
    expect(f.has("Work/a.txt"), "and sorts them when you close it")

    f = try Fixture("mind") { _, _, _ in try? await Task.sleep(for: .milliseconds(100)); return .folder("Work") }
    await f.engine.check()
    f.engine.place.set(.onArrival)
    try f.put("a.txt")
    var engine = f.engine
    let running = Task { await engine.check() }
    try await Task.sleep(for: .milliseconds(30))
    f.engine.place.set(.off)
    await running.value
    expect(f.has("a.txt") && f.names == ["a.txt"], "turning it off stops a move that has not happened yet")

    f = try Fixture("full", choose: answer)
    await f.engine.check()
    f.engine.place.set(.onArrival)
    try f.put("a.txt")
    try Data().write(to: f.paths.source.appendingPathComponent("Work"))      // a file stands where the folder should go
    await f.engine.check()
    expect(f.has("a.txt") && f.names == ["a.txt"], "a move that fails becomes a suggestion")

    // Schedules
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/London")!
    func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date { calendar.date(from: DateComponents(year: 2027, month: 3, day: day, hour: hour, minute: minute))! }
    var place = Place(id: "x", path: "/tmp/x")
    place.set(.scheduled, now: date(1, 20))     // a Monday, after 18:00
    expect(!place.isDue(now: date(1, 21), calendar: calendar) && !place.isDue(now: date(2, 17), calendar: calendar), "a schedule does not run for a time before you set it")
    expect(place.isDue(now: date(2, 18, 1), calendar: calendar), "it is due after the planned time")
    expect(place.isDue(now: date(4, 9), calendar: calendar), "a missed run is still due after sleep")
    place.ran(at: date(4, 9))
    expect(!place.isDue(now: date(4, 9, 1), calendar: calendar) && place.isDue(now: date(4, 18, 1), calendar: calendar), "it runs once, then waits for the next time")
    place.set(Schedule(weekday: 6, hour: 9, minute: 30), now: date(4, 19))
    expect(!place.isDue(now: date(5, 9), calendar: calendar) && place.isDue(now: date(5, 10), calendar: calendar), "a weekly schedule runs on its day")
    place.set(Schedule(hour: 1, minute: 30), now: date(27, 12))
    expect(place.isDue(now: date(28, 9), calendar: calendar), "it runs on the night the clocks change")

    actor Busy { var isBusy = true; func free() { isBusy = false } }
    let busy = Busy()
    f = try Fixture("schedule") { url, folders, check in await busy.isBusy ? .tryLater : await answer(url, folders, check) }
    try f.put("old.txt"); try f.put("left.txt"); try f.put("old.odd")
    await f.engine.check()
    engine = f.engine
    engine.keep([readFile(at: f.paths.source.appendingPathComponent("left.txt"))!.id])
    engine.place.set(.scheduled)
    try await Task.sleep(for: .milliseconds(20))
    try f.put("new.txt")
    let due = Date() + 24 * 3600 + 60
    await engine.check()
    expect(f.has("new.txt") && f.names.isEmpty, "with a schedule, a new file waits for its time")
    await engine.check(now: due)
    expect(f.has("new.txt") && engine.place.isDue(now: due), "with the model busy, the run is not over")
    await busy.free()
    await engine.check(now: due)
    expect(f.has("Work/new.txt") && f.has("old.txt") && !engine.place.isDue(now: due), "the run sorts the new files, then is over")
    engine.place.set(includesOlder: true)
    await engine.check(now: due + 24 * 3600)
    expect(f.has("Work/old.txt") && f.has("left.txt"), "Include older files sorts the old ones, but not those you left")
    await engine.check(now: due + 48 * 3600)
    expect(f.names == ["old.odd"] && f.logged("unsure") == 1, "an unsure file is not asked about in each run")
}

@MainActor
func severalPlaces() async throws {
    let f = try Fixture("places")
    let base = f.paths.source.deletingLastPathComponent()
    let store = UserDefaults(suiteName: "stow-tests-places")!
    let places = Places(base: f.paths, defaults: store) { url, _, _ in url.pathExtension == "odd" ? .unsure() : .folder("Work") }
    expect(places.all.map(\.name) == ["Desktop"] && places.all[0].autoSort == .off, "Stow starts with the Desktop, and auto-sort off")
    let inbox = base.appendingPathComponent("Inbox")
    try files.createDirectory(at: inbox, withIntermediateDirectories: true)
    try Data("x".utf8).write(to: inbox.appendingPathComponent("there.txt"))
    try places.add(inbox)
    let id = places.current
    let board = places.board
    board.modelIssue = { nil }
    board.refresh()
    expect(board.headline == "1 file in Inbox" && board.panel.title == "In Inbox" && board.tiles[0].name == "Inbox", "the window names the folder it shows")
    await places.check()
    expect(places.engine(id)?.memory?.suggestions.isEmpty == true, "files there when you add a folder are left alone")

    func refuses(_ url: URL) -> Bool { do { try places.add(url); return false } catch { return true } }
    let code = base.appendingPathComponent("Code"), inCode = code.appendingPathComponent("Sources")
    try files.createDirectory(at: inCode, withIntermediateDirectories: true)
    try files.createDirectory(at: code.appendingPathComponent(".git"), withIntermediateDirectories: true)
    try files.createDirectory(at: f.paths.source.appendingPathComponent("Work/2026"), withIntermediateDirectories: true)
    places.engine(Place.desktopID)!.place.made = [fileNumber(of: f.paths.source.appendingPathComponent("Work"))!]
    let home = files.homeDirectoryForCurrentUser
    expect([inbox, code, inCode, f.paths.source.appendingPathComponent("Work"), f.paths.source.appendingPathComponent("Work/2026"), home, home.appendingPathComponent("Library/Caches"),
            URL(fileURLWithPath: "/"), URL(fileURLWithPath: "/Applications")].allSatisfy(refuses) && places.all.count == 2, "unsafe folders are refused")

    places.change(id) { $0.set(.onArrival) }
    try await Task.sleep(for: .milliseconds(20))
    try Data("x".utf8).write(to: inbox.appendingPathComponent("new.txt"))
    try Data("x".utf8).write(to: inbox.appendingPathComponent("new.odd"))
    try f.put("desk.txt")
    await places.check()
    await places.check()
    let sorted = files.fileExists(atPath: inbox.appendingPathComponent("Work/new.txt").path)
    expect(sorted && f.has("desk.txt") && !f.has("Work/desk.txt"), "auto-sort works in one folder and not in the other")

    let app = AppDelegate(places: places)
    app.menuNeedsUpdate(app.menu)
    let titles = app.menu.items.map(\.title)
    expect(["Desktop", "desk.txt to Work", "Inbox", "new.odd, unsure", "Recent Sorts"].allSatisfy(titles.contains), "the menu lists both folders")
    let unsure = app.menu.items.first { $0.title == "new.odd, unsure" }?.submenu?.items.map(\.title) ?? []
    expect(unsure.contains("Move to Money") && unsure.contains("Leave in Inbox"), "an unsure file offers your folders")
    let recent = app.menu.items.first { $0.title == "Recent Sorts" }?.submenu?.items.first
    expect(recent?.title.hasPrefix("1 file from Inbox, today at") == true, "Recent Sorts says what, where and when")
    expect(recent?.submenu?.items.map(\.title) == ["Moved by auto-sort", "Put Back", "", "new.txt to Work"], "it says who moved the file")
    recent?.submenu?.performActionForItem(at: 1)
    expect(files.fileExists(atPath: inbox.appendingPathComponent("new.txt").path), "Put Back puts the file back")

    let again = Places(base: f.paths, defaults: store) { _, _, _ in .unsure() }
    expect(again.all == places.all && again.all[1].autoSort == .onArrival, "a restart remembers the folders and their settings")

    let renamed = base.appendingPathComponent("Inbox 2")
    try files.moveItem(at: inbox, to: renamed)
    places.board.refresh()
    expect(places.board.trouble == .missing, "a renamed folder is missing")
    try places.relocate(id, to: renamed)
    expect(places.board.trouble == nil && places.all[1].name == "Inbox 2" && places.all[1].autoSort == .onArrival, "Find Folder keeps its settings")
    try places.relocate(id, to: { try files.moveItem(at: renamed, to: inbox); return inbox }())

    let desk = places.board(Place.desktopID)
    desk.settle = 0
    await desk.read(thenSort: false)
    try places.board(id).save(Folder(name: "Office", description: "work"), replacing: "Work")
    expect(desk.phase == .start && desk.folderNames.contains("Office"), "renaming a folder ends a dry run in another place")

    let memory = places.engine(id)!.paths.memory
    expect(files.fileExists(atPath: memory.path) && memory != f.paths.memory, "each place has its own memory")
    places.remove(id)
    expect(places.all.count == 1 && places.current == Place.desktopID && !files.fileExists(atPath: memory.path) && files.fileExists(atPath: inbox.appendingPathComponent("new.txt").path), "Stop Tidying forgets the folder and keeps its files")
    places.remove(Place.desktopID)
    expect(places.all.count == 1, "the Desktop stays")

    expect(places.showsSidebar, "the sidebar shows at first")
    places.showsSidebar = false
    expect(!Places(base: f.paths, defaults: store) { _, _, _ in .unsure() }.showsSidebar, "a hidden sidebar stays hidden")

    places.change(Place.desktopID) { $0.set(.onArrival) }
    try Data("not json".utf8).write(to: f.paths.places)
    let safe = Places(base: f.paths, defaults: store) { _, _, _ in .unsure() }
    expect(safe.all.count == 1 && safe.all[0].autoSort == .off, "with damaged settings, auto-sort is off")
    store.removePersistentDomain(forName: "stow-tests-places")
}

try files.createDirectory(at: root, withIntermediateDirectories: true)
defer { try? files.removeItem(at: root) }
do { try await run() } catch { failures += 1; print("FAIL  \(error)") }
print(failures == 0 ? "All tests passed" : "\(failures) failed")
try? files.removeItem(at: root)
exit(failures == 0 ? 0 : 1)
