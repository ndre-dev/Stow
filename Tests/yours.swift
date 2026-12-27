// The folders that were in a place before Stow, and that you let it use.

import Foundation

@MainActor
func yourFolders() async throws {
    let f = try Fixture("yours")
    let store = UserDefaults(suiteName: "stow-tests-yours")!
    defer { store.removePersistentDomain(forName: "stow-tests-yours") }
    func at(_ path: String) -> URL { f.paths.source.appendingPathComponent(path) }
    func make(_ path: String) throws { try files.createDirectory(at: at(path), withIntermediateDirectories: true) }
    for name in ["Invoices", "Work", "Movies", "Empty", "Project/.git", "Tool.app/Contents", ".secret", "Inbox"] { try make(name) }
    try f.put("Invoices/a.txt", "yours")
    try files.createSymbolicLink(at: at("Link"), withDestinationURL: at("Invoices"))

    let places = Places(base: f.paths, defaults: store) { url, folders, _ in
        .folder(url.lastPathComponent.hasPrefix("w") ? "Work" : url.lastPathComponent.hasPrefix("m") ? "Money" : folders.first?.name ?? "Work")
    }
    try places.add(at("Inbox"))
    places.select(Place.desktopID)
    let board = places.board, engine = board.engine
    board.settle = 0
    board.modelIssue = { nil }
    board.suggest = { _, _ in [] }
    board.refresh()
    await places.check()
    let here = places.foldersHere(Place.desktopID)
    expect(here.map(\.name) == ["Empty", "Inbox", "Invoices", "Movies", "Project", "Work"], "links, apps and hidden folders are not offered")
    expect(here.filter { $0.refusal != nil }.map(\.name) == ["Inbox", "Project"], "a code project and a folder that Stow tidies are refused")
    expect(here.first { $0.name == "Invoices" }?.inside == 1, "it says how much is inside")
    expect(!board.folders.contains { $0.isYours == true }, "Stow uses none of your folders until you choose")

    let before = try Data(contentsOf: f.paths.folders)
    board.use(["Invoices", "Work", "Movies", "Empty"].map { Folder(name: $0, description: "things") })
    expect(board.folderNames.prefix(4) == ["Invoices", "Work", "Movies", "Empty"] && board.folderNames.filter { $0 == "Work" }.count == 1, "yours come first, and replace a shared folder with the same name")
    expect(try Data(contentsOf: f.paths.folders) == before, "the shared list stays as it is")
    expect(!places.board(places.all[1].id).folders.contains { $0.isYours == true }, "another place does not get them")
    expect(board.detail == "Stow adds files to 4 of your folders and leaves the others alone.", "the window says so")
    let again = Places(base: f.paths, defaults: store) { _, _, _ in .unsure() }
    expect(again.all == places.all && again.all[0].yours.count == 4, "a restart remembers them")

    try f.put("a.txt", "new")
    try f.put("w.txt")
    try f.put("clip.mp4")
    await board.read(thenSort: false)
    expect(board.panel.groups.filter(\.isYours).count == 3, "the dry run says which folders are yours")
    board.sort()
    expect(f.text("Invoices/a.txt") == "yours" && f.text("Invoices/a 2.txt") == "new", "a file goes straight into your folder, and overwrites nothing")
    expect(f.has("Work/w.txt") && f.has("Movies/clip.mp4") && !f.has("Videos") && places.all[0].made.isEmpty, "Stow makes no folder for these")
    expect(board.detail == "They are in their folders on your Desktop.", "the window says where they are")

    // Stow has to find them again when you stop using the folders.
    board.reset()
    board.use([])
    expect(board.canUndo, "an undo still works when Stow no longer uses the folders")
    board.undo()
    expect(f.has("a.txt") && f.has("w.txt") && f.has("clip.mp4") && f.text("Invoices/a.txt") == "yours", "it puts back only what Stow moved")
    expect(["Invoices", "Work", "Movies", "Empty"].allSatisfy(f.has), "your folders stay, also the empty ones")

    try f.put("m.txt")
    board.use([Folder(name: "Empty", description: "things")])
    await board.read(thenSort: false)
    for file in board.files { board.setFolder(file.id, file.name == "m.txt" ? "Money" : "Empty") }
    board.sort()
    expect(f.has("Money/m.txt") && f.has("Empty/a.txt") && places.all[0].made.count == 1, "one sort can use both kinds")
    board.undo()
    expect(f.has("m.txt") && f.has("a.txt") && f.has("Empty") && !f.has("Money") && places.all[0].made.isEmpty, "an undo takes away the folders that Stow made, and not yours")

    await board.read(thenSort: false)
    for file in board.files { board.setFolder(file.id, "Empty") }
    try files.moveItem(at: at("Empty"), to: at("Renamed"))
    board.sort()
    expect(f.has("a.txt") && !f.has("Empty") && board.moves.isEmpty && !board.failures.isEmpty, "a folder that is gone is not made again, and the files stay")
    try files.createSymbolicLink(at: at("Empty"), withDestinationURL: at("Renamed"))
    board.reset()
    expect(!board.folderNames.contains("Empty") && board.problem?.contains("can't find your folder Empty") == true, "the window says which folder is gone")
    expect((try? engine.sort([(readFile(at: at("a.txt"))!, "Empty")], by: .you))?.moves.isEmpty == true && f.has("a.txt"), "a link in its place is refused")
    try files.removeItem(at: at("Empty"))

    board.use([Folder(name: "Invoices", description: "bills"), Folder(name: "Work", description: "work")])
    try board.save(Folder(name: "Other", description: "bills and receipts"), replacing: "Invoices")
    expect(board.folders.first?.name == "Invoices" && board.folders.first?.description == "bills and receipts" && board.shared.count == defaultFolders.count, "you can say what goes in it, but not rename it")
    try board.save(Folder(name: "Recipes", description: "food"), replacing: nil)
    expect(try loadFolders(from: f.paths.folders).map(\.name) == defaultFolders.map(\.name) + ["Recipes"], "a new folder saves none of yours in the shared list")
    try board.remove("Work")
    expect(board.place.yours.map(\.name) == ["Invoices"] && f.has("Work") && board.folders.named("Work") == nil && board.others.contains { $0.name == "Work" }, "Stop Using keeps the folder, and Stow no longer uses the name")

    var refused = false
    do { try places.add(at("Invoices")) } catch { refused = true }
    expect(refused, "Stow does not tidy a folder that it sorts into")

    places.change(Place.desktopID) { $0.set(.onArrival) }
    try await Task.sleep(for: .milliseconds(20))
    try f.put("new.txt")
    await places.check()
    await places.check()
    expect(f.has("Invoices/new.txt"), "auto-sort uses your folder")
    expect(places.putBack(places.history.sorts.last!.id).isEmpty && f.has("new.txt"), "and it can be put back")
    places.change(Place.desktopID) { $0.set(.off) }
    try f.put("late.txt")
    await places.check()
    await places.check()
    expect(engine.memory?.suggestions.first { $0.name == "late.txt" }?.folder == "Invoices", "the menu bar suggests it")
    board.use([])
    expect(engine.memory?.suggestions.first { $0.name == "late.txt" }.map { $0.folder == nil } == true, "a suggestion for a folder you took away asks you again")

    board.use([Folder(name: "Invoices", description: "bills")])
    let commands = Commands(places: places)
    commands.settle = 0
    commands.modelIssue = { nil }
    let list = await commands.answer(.folders).folders
    expect(list?.last == .init(name: "Invoices", about: "bills", place: "Desktop"), "stowctl lists it, with its place")
    let moved = await commands.answer(.move(path: at("late.txt").path, folder: "invoices"))
    expect(moved.moved?.first?.path == at("Invoices/late.txt").path && f.has("Invoices/late.txt"), "stowctl moves a file into it")
    _ = await commands.answer(.undo)
    expect(f.has("late.txt"), "and puts it back")

    let both = [Folder(name: "Bills", description: "", isYours: true), Folder(name: "Trips", description: "", isYours: true), Folder(name: "Money", description: ""), Folder(name: "Work", description: "")]
    actor Asked {
        var lists: [[String]] = []
        func next(_ folders: [Folder], _ answers: [String]) -> String { lists.append(folders.map(\.name)); return answers[lists.count - 1] }
    }
    var asked: [[String]] = []
    func tie(_ first: String, _ second: String, _ answers: String...) async throws -> String? {
        let log = Asked()
        let answer = try await settle(first, second, both) { await log.next($0, answers) }
        asked = await log.lists
        return answer
    }
    expect(try await tie("Money", "Bills", "Bills", "Bills") == "Bills" && asked == [["Money", "Bills"], ["Bills", "Money"]], "a tie with a folder of yours is asked again, in both orders")
    expect(try await tie("Money", "Bills", "Bills", "Money") == nil, "and stays unsure without two equal answers")
    expect(try await tie("Money", "Work") == nil && asked.isEmpty, "a tie between shared folders stays unsure")
    expect(try await tie("Bills", noFolder) == nil && asked.isEmpty, "and so does one with no folder")
    expect(try await tie("Work", "Work") == "Work", "two equal answers need no more")
    let named = ["Invoices", "Client Birch", "Birch photos", "Recipes", "New folder"].map { Folder(name: $0, description: "", isYours: true) } + [Folder(name: "Money", description: "")]
    expect(folderInName("Invoice Oak.pdf", named) == "Invoices" && folderInName("soup_recipe.txt", named) == "Recipes", "a quick check finds your folder by a word in the name")
    expect(["Birch logo.png", "New client folder.txt", "money.txt", "Tax return.pdf"].allSatisfy { folderInName($0, named) == nil }, "but not by a common word, or one that two folders have")
    expect(ruleFolder(for: "a.mp4", folders: [Folder(name: "clips", description: "", isYours: true)]) == "clips" && ruleFolder(for: "a.mp4", folders: [Folder(name: "Clips", description: "")]) == "Videos", "videos go to your folder for them")

    let old = #"[{"id":"desktop","path":"/x","autoSort":"off","schedule":{"hour":18,"minute":0},"includesOlder":false}]"#
    expect(try JSONDecoder().decode([Place].self, from: Data(old.utf8)).first?.yours.isEmpty == true, "settings from an older Stow still load")
    let move = #"{"id":1,"name":"a","folder":"Work","target":"file:///x/Work/a"}"#
    expect(try JSONDecoder().decode(Move.self, from: Data(move.utf8)).folder == "Work", "and so does its history")
}

// The tiles: what is there, and in a run what would be there.
@MainActor
func tileGroups() async throws {
    let f = try Fixture("groups")
    let store = UserDefaults(suiteName: "stow-tests-groups")!
    defer { store.removePersistentDomain(forName: "stow-tests-groups") }
    for name in ["Bills", "Trips", "Money", "Site/.git"] { try files.createDirectory(at: f.paths.source.appendingPathComponent(name), withIntermediateDirectories: true) }
    try Data("x".utf8).write(to: f.paths.source.appendingPathComponent("Trips/a.txt"))
    try f.put("w.txt")
    try f.put("clip.mp4")
    let places = Places(base: f.paths, defaults: store) { _, _, _ in .folder("Work") }
    await places.check()       // Stow's first look, as when it opens
    let board = places.board
    board.settle = 0
    board.modelIssue = { nil }
    board.suggest = { _, _ in [] }
    board.refresh()
    func group(_ kind: TileGroup.Kind) -> [String] { board.tileGroups.first { $0.id == kind }?.tiles.map(\.name) ?? [] }
    func tile(_ name: String, _ kind: TileGroup.Kind) -> Tile? { board.tileGroups.first { $0.id == kind }?.tiles.first { $0.name == name } }
    expect(group(.here) == ["Desktop", "Bills", "Money", "Site", "Trips"] && group(.after).isEmpty && board.before == nil, "the start screen has only what is there")
    expect(tile("Bills", .here)?.look == .off && tile("Bills", .here)?.caption == "Not used", "each tile says which it is")
    expect(tile("Money", .here)?.id == .other("Money"), "Stow does not offer to make a second Money")
    board.select(.other("Money"))
    expect(board.panel.detail?.hasSuffix("Stow won't make a second Money, so files for it stay where they are.") == true, "and says so")

    board.select(.other("Site"))
    expect(board.panel.unused == nil && board.panel.detail == "Stow can't use this folder. A code project.", "a folder that can't be used says why")
    board.select(.other("Trips"))
    expect(board.panel.unused == "Trips" && board.panel.detail == "Your own folder on your Desktop. It has 1 inside, and Stow doesn't put files in it.", "another one can be used")
    await board.adopt("Site")
    expect(board.place.yours.isEmpty, "a code project is refused")
    await board.adopt("Money")
    expect(board.selection == .folder("Money") && tile("Money", .here)?.look == .closed && board.place.yours.first?.description == defaultFolders.named("Money")?.description, "the button lets Stow use a folder")

    await board.read(thenSort: false)
    expect(group(.here).isEmpty && group(.after) == ["Desktop", "Work", "Videos"], "a run shows only the folders that get files")
    expect(board.before?.caption == "2 loose files" && board.foldersNow == 4, "and what is there now")
    expect(tile("Work", .after)?.caption == "New, 1 file" && tile("Videos", .after)?.caption == "New, 1 file" && !f.has("Work") && !f.has("Videos"), "a dry run says which folders are new, and makes none")
    expect(board.panel.groups.filter(\.isNew).map(\.name) == ["Work", "Videos"], "so does the list")
    board.sort()
    expect(group(.here) == ["Desktop", "Work", "Videos"], "a sort shows the folders that got files")
    board.reset()
    expect(group(.here).prefix(4) == ["Desktop", "Money", "Work", "Videos"] && tile("Videos", .here)?.caption == "1 inside", "they stay there on the start screen")
    board.undo()
    expect(!group(.here).contains("Work"), "an undo takes them away again")

    for n in 0..<20 { try files.createDirectory(at: f.paths.source.appendingPathComponent("More \(n)"), withIntermediateDirectories: true) }
    board.refresh()
    expect(board.others.count == 23 && group(.here).count == 2 + Board.mostOthers, "a place with many folders shows some of them")
    try files.removeItem(at: f.paths.source.appendingPathComponent("Bills"))
    board.select(.other("Bills"))
    board.refresh()
    expect(board.selection == .place, "a folder that is gone is not selected")

    let grid: [[Selection]] = [[.place, .other("a"), .other("b"), .other("c")], [.folder("d")], [.folder("e"), .folder("f")]]
    func go(_ from: Selection, _ step: Step) -> Selection? { nextTile(in: grid, from: from, step, columns: 3) }
    expect(go(.place, .down) == .other("c") && go(.other("c"), .down) == .folder("d") && go(.folder("f"), .up) == .folder("d") && go(.other("b"), .down) == .other("c"), "up and down go from group to group")
    expect(go(.other("c"), .right) == .folder("d") && go(.place, .left) == nil && go(.folder("f"), .down) == nil, "left and right go through all of them")
}

// Stow makes its folders next to yours, so it must never take one of yours for its own.
@MainActor
func sameNames() async throws {
    let f = try Fixture("same names") { url, folders, _ in
        folders.named(url.pathExtension == "w" ? "Work" : "Legal").map { .folder($0.name) } ?? .unsure()
    }
    let engine = f.engine
    func at(_ path: String) -> URL { f.paths.source.appendingPathComponent(path) }
    func sort(_ name: String, _ folder: String) throws -> Engine.Result { try engine.sort([(readFile(at: at(name))!, folder)], by: .you) }
    try files.createDirectory(at: at("work"), withIntermediateDirectories: true)      // small letters, as you may have it
    try files.createDirectory(at: at("Videos"), withIntermediateDirectories: true)
    await engine.check()
    for name in ["a.w", "b.w", "c.x", "d.x", "clip.mp4"] { try f.put(name) }
    expect(engine.standing(of: "Work") == .taken && engine.standing(of: "Legal") == .free, "Stow knows a folder that it did not make")
    expect(try !engine.folders().contains { $0.name == "Work" } && !engine.destinations().contains("Videos"), "it does not choose that one")
    let clip = await engine.look(readFile(at: at("clip.mp4"))!, try engine.folders(), .quick).answer
    expect(clip == .taken("You already have a folder named Videos on your Desktop, and Stow doesn't use it."), "a video stays, and Stow says why")
    let stale = Engine(paths: f.paths) { _, _, _ in .folder("Work") }
    let late = await stale.look(readFile(at: at("a.w"))!, [], .full).answer
    expect(late == .taken("You already have a folder named Work on your Desktop, and Stow doesn't use it."), "nor does a dry run promise it")
    let blocked = try sort("a.w", "Work")
    expect(blocked.moves.isEmpty && blocked.failures.count == 1 && f.has("a.w") && visibleNames(in: at("work")).isEmpty, "no file goes into it, whoever asks")

    let first = try sort("c.x", "Legal")
    expect(f.has("Legal/c.x") && engine.standing(of: "Legal") == .made, "Stow makes a folder straight in the place, and remembers it")
    let next = Engine(paths: f.paths, place: engine.place) { _, _, _ in .unsure() }
    expect(next.standing(of: "Legal") == .made, "also after a restart")

    // You take Stow's folder away and make your own.
    try files.moveItem(at: at("Legal"), to: at("Old papers"))
    try files.createDirectory(at: at("Legal"), withIntermediateDirectories: true)
    expect(engine.standing(of: "Legal") == .taken, "a new folder with the same name is yours")
    expect(try sort("d.x", "Legal").moves.isEmpty && f.has("d.x"), "so nothing goes into it")
    engine.putBack(engine.history.sorts.first { $0.id == first.sort }!)
    expect(f.has("Legal") && f.has("c.x"), "an undo finds the file, and leaves your empty folder")

    // A move that fails leaves no empty folder.
    let gone = readFile(at: at("b.w"))!
    try files.removeItem(at: at("b.w"))
    expect(try engine.sort([(gone, "Home")], by: .you).failures.count == 1 && !f.has("Home") && engine.place.made.count == 1, "a move that fails takes its new folder away")
}
