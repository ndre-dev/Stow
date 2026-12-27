// Broad, Balanced and Specific, and what becomes of the new folders.

import Foundation

@MainActor
func slider() async throws {
    let store = UserDefaults(suiteName: "stow-tests-slider")!
    store.removePersistentDomain(forName: "stow-tests-slider")
    defer { store.removePersistentDomain(forName: "stow-tests-slider") }
    let answer: Engine.Chooser = { url, _, _ in
        let name = url.lastPathComponent
        if name.hasPrefix("bill") || name.hasPrefix("pay") { return .folder("Money") }
        return name.hasPrefix("cake") || name.hasPrefix("bread") ? .noFit(about: "a recipe") : name.hasPrefix("work") ? .folder("Work") : .unsure()
    }
    let f = try Fixture("slider", choose: answer)
    for name in ["bill1.pdf", "bill2.pdf", "payslip1.pdf", "payslip2.pdf", "cake.txt", "bread.txt", "work.txt", "odd.png", "film.mov", "font.ttf", "my bill.rtf"] { try f.put(name) }
    let places = Places(base: f.paths, defaults: store, choose: answer)
    await places.check()
    let board = places.board
    board.settle = 0
    board.modelIssue = { nil }
    let asked = Counter()
    let suggest: @Sendable ([Unplaced], [String]) async -> [FolderIdea]? = { files, _ in
        await asked.add()
        try? await Task.sleep(for: .milliseconds(20))
        return [FolderIdea(folder: Folder(name: "Recipes", description: "about Recipes"), files: files.map(\.id))]
    }
    board.suggest = suggest
    func tiles() -> [String] { board.tiles.dropFirst().map(\.name).sorted() }

    await board.read(thenSort: false)
    expect(board.breadth == .balanced && tiles() == ["Money", "Recipes", "Videos", "Work"], "Balanced has a folder for each subject, also a new one")
    expect(board.files(in: "Recipes").allSatisfy(\.ticked) && board.ticked.count == 8 && board.staying.count == 3, "files for a new folder are ticked like the others")
    expect(try loadFolders(from: f.paths.folders).count == defaultFolders.count && f.madeNone, "a dry run adds nothing to your folder list")

    board.setBreadth(.broad)
    expect(tiles() == ["Documents", "Pictures", "Videos and audio"] && !board.isThinking, "Broad has a folder for each kind of file, at once")
    expect(board.staying.map(\.name) == ["font.ttf"], "it also takes the files that Stow was unsure about")

    board.setBreadth(.specific)
    expect(tiles() == ["Bills", "Payslips", "Recipes", "Videos", "Work"] && board.files(in: "Bills").contains { $0.name == "my bill.rtf" } && !board.isThinking, "Specific splits a folder by the words that names share, at once")
    expect(await asked.count == 1, "it does not ask the model again")
    board.setBreadth(.balanced)
    expect(tiles() == ["Money", "Recipes", "Videos", "Work"] && !board.isThinking, "going back to a step is instant")
    expect(Board(engine: board.engine, defaults: store).breadth == .balanced, "the slider is remembered")

    // Your own choices stay at every step.
    func id(_ name: String) -> UInt64 { board.files.first { $0.name == name }!.id }
    board.setTicked(id("bill1.pdf"), false)
    board.setFolder(id("payslip1.pdf"), "Legal")
    board.setFolder(id("cake.txt"), nil)
    board.setBreadth(.broad)
    expect(board.files.first { $0.name == "bill1.pdf" }?.ticked == false && board.files(in: "Legal").map(\.name) == ["payslip1.pdf"] && board.staying.map(\.name).contains("cake.txt"), "the slider leaves what you chose")
    board.select(.folder("Pictures"))
    board.setBreadth(.balanced)
    expect(board.selection == nil && !tiles().contains("Pictures"), "a folder that goes away is not selected")
    board.select(.folder("Recipes"))
    board.setTicked(id("bread.txt"), false)
    expect(tiles().contains("Recipes"), "a folder that you untick stays while you look at it")
    board.select(nil)
    expect(!tiles().contains("Recipes") && board.panel.groups.contains { $0.name == "Recipes" }, "then only the list has it")
    board.setTicked(id("bread.txt"), true)
    board.leaveOut("Work")
    expect(board.staying.map(\.name).contains("work.txt") && !tiles().contains("Work"), "a new folder can be left out")
    try board.save(Folder(name: "Trips", description: "trips"), replacing: nil)
    board.select(nil)
    expect(tiles().contains("Trips") && board.tiles.first { $0.name == "Trips" }?.caption == "New, no files", "a folder you make in a dry run stays, so you can drag files to it")

    // With no model, Broad still sorts by the kind of file.
    let off = try Fixture("slider-off") { _, _, _ in .tryLater }
    for name in ["letter.pdf", "beach.jpg"] { try off.put(name) }
    await off.engine.check()
    let alone = Board(engine: off.engine, defaults: store)
    alone.settle = 0
    alone.modelIssue = { "Apple Intelligence is turned off" }
    alone.suggest = { _, _ in nil }
    await alone.read(thenSort: false)
    expect(alone.breadth == .balanced && alone.ticked.isEmpty, "with no model, Balanced leaves the files it cannot read")
    alone.setBreadth(.broad)
    expect(alone.ticked.compactMap(\.folder).sorted() == ["Documents", "Pictures"] && !alone.isThinking, "Broad still sorts them by their kind")
    alone.setBreadth(.balanced)

    // A new folder counts while it is there.
    board.sort()
    expect(f.has("Recipes/bread.txt") && f.has("Money/payslip2.pdf") && board.place.added.map(\.name) == ["Recipes"], "a sort makes the new folder and remembers what goes in it")
    expect(board.folders.named("Recipes")?.description == "about Recipes" && !board.others.contains { $0.name == "Recipes" }, "Stow uses it from then on")
    expect(!(try loadFolders(from: f.paths.folders).contains { $0.name == "Recipes" }), "in this place only")
    try board.save(Folder(name: "Recipes", description: "cakes and bread"), replacing: "Recipes")
    expect(board.folders.named("Recipes")?.description == "cakes and bread", "you can change what goes in it")
    try f.put("bill9.pdf"); try f.put("doc.pdf")
    await board.read(thenSort: false)
    board.setBreadth(.broad)
    expect(board.files(in: "Money").contains { $0.name == "bill9.pdf" } && board.files(in: "Documents").contains { $0.name == "doc.pdf" }, "at every step, a folder that is here keeps its files")
    let again = Places(base: f.paths, defaults: store, choose: answer)
    expect(again.board.engine.place.added.count == 1 && again.board.engine.breadth() == .broad, "a restart remembers both")
    board.reset()
    _ = board.engine.putAllBack()
    board.refresh()
    expect(board.folders.named("Recipes") == nil && !board.destinations.contains("Recipes") && !f.has("Recipes"), "when the folder goes, Stow forgets it")

    // Sort Now does what the dry run shows.
    let quick = try Fixture("direct", choose: answer)
    try quick.put("cake.txt"); try quick.put("odd.png")
    await quick.engine.check()
    store.set(Breadth.balanced.rawValue, forKey: "breadth")
    let direct = Board(engine: quick.engine, defaults: store)
    direct.settle = 0
    direct.modelIssue = { nil }
    direct.suggest = suggest
    await direct.read(thenSort: true)
    expect(quick.has("Recipes/cake.txt") && quick.has("odd.png") && direct.moves.count == 1, "Sort Now makes the same new folders as a dry run")
    direct.undo()
    expect(quick.has("cake.txt") && !quick.has("Recipes"), "and an undo takes them away")

    // A newer step wins, and a drag past a step does not ask for it.
    let drag = try Fixture("drag", choose: answer)
    for name in ["bill1.pdf", "bill2.pdf", "payslip1.pdf", "payslip2.pdf", "cake.txt"] { try drag.put(name) }
    await drag.engine.check()
    store.set(Breadth.broad.rawValue, forKey: "breadth")
    let slow = Board(engine: drag.engine, defaults: store)
    slow.settle = 0
    slow.modelIssue = { nil }
    slow.suggest = suggest
    await slow.read(thenSort: false)
    let before = await asked.count
    slow.setBreadth(.balanced)
    slow.setBreadth(.specific)
    expect(slow.isThinking && slow.files(in: "Bills").count == 2, "what Stow knows shows while it looks for more")
    slow.setBreadth(.broad)
    try await Task.sleep(for: .milliseconds(400))
    expect(await asked.count == before && !slow.isThinking && slow.files(in: "Documents").count == 5, "a drag past a step does not ask for it")

    func groups(_ names: [String], not parent: String = "") -> [String] {
        groupsByWord(names.enumerated().map { (UInt64($0.offset), $0.element) }, not: parent).map { group in "\(group.name) \(group.files.count)" }.sorted()
    }
    expect(groups(["Payslip Oct 2026.pdf", "payslip-nov.pdf", "Water bill.pdf"]) == ["Payslips 2"], "files that share a word go together, and the rest stay")
    expect(groups(["Sam CV.pdf", "Sam_CV_2.pdf", "CV template.docx"]) == ["CVs 3"], "the word for the kind of file wins")
    expect(groups(["Acme project brief.docx", "Birch project brief v2.docx", "Acme kickoff notes.md", "Weekly notes.md"]) == ["Notes 2", "Project Briefs 2"], "a word that they all have beside it is in the name")
    expect(groups(["Solicitor letter 3 Nov.pdf", "Solicitor letter 19 Nov.pdf"], not: "Legal") == ["Solicitor Letters 2"], "months and numbers say nothing")
    expect(groups(["Screenshot 2026-11-02 at 10.12.png", "Screenshot 2026-11-03 at 09.40.png", "IMG_1.jpg", "IMG_2.jpg"]) == ["Screenshots 2"], "nor do camera names")
    expect(groups(["Design brief.pdf", "Design plan.pdf"], not: "Design").isEmpty, "the name of the folder itself says nothing new")
    expect(groups(["Acme plan.pdf", "Acme budget.pdf"]) == ["Acme 2"], "a name stays as it is")
    expect(groups([]).isEmpty && groups(["1.pdf", "2.pdf"]).isEmpty, "names with no words are left")

    expect(["a.pdf", "b.docx", "c.md", "d.csv", "e.pages", "f.xlsx", "g.html", "h.pptx"].allSatisfy { kindFolder(for: $0) == "Documents" }, "Broad knows documents")
    expect(["a.heic", "b.PNG", "c.svg", "d.webp"].allSatisfy { kindFolder(for: $0) == "Pictures" } && kindFolder(for: "a.mp3") == "Videos and audio" && kindFolder(for: "a.py") == "Code" && kindFolder(for: "a.dmg") == "Installers and archives", "and the other kinds")
    expect(kindFolder(for: "a.ttf") == nil && kindFolder(for: "README") == nil, "it leaves a kind that no folder is for")
}

@MainActor
func autoSortBroad() async throws {
    let f = try Fixture("wide") { _, _, _ in .folder("Money") }
    await f.engine.check()
    f.engine.breadth = { .broad }
    f.engine.place.set(.onArrival)
    try await Task.sleep(for: .milliseconds(20))
    try f.put("a.pdf")
    try files.createDirectory(at: f.paths.source.appendingPathComponent("Pictures"), withIntermediateDirectories: true)
    try f.put("b.png")
    await f.engine.check()
    expect(f.has("Documents/a.pdf") && !f.has("Money"), "auto-sort follows the slider")
    expect(f.has("b.png") && !f.has("Pictures/b.png"), "and never uses a folder of yours that you did not choose")

    // The command makes the folders that its plan lists.
    let g = try Fixture("wide-command") { _, _, _ in .folder("Money") }
    let store = UserDefaults(suiteName: "stow-tests-wide")!
    store.removePersistentDomain(forName: "stow-tests-wide")
    defer { store.removePersistentDomain(forName: "stow-tests-wide") }
    store.set(Breadth.broad.rawValue, forKey: "breadth")
    for name in ["a.pdf", "b.png"] { try g.put(name) }
    let places = Places(base: g.paths, defaults: store) { _, _, _ in .folder("Money") }
    await places.check()
    let commands = Commands(places: places)
    commands.settle = 0
    let plan = await commands.answer(.plan(place: nil, full: false, details: false))
    let sorted = await commands.answer(.sort(plan: plan.plan?.id ?? "", except: []))
    expect(sorted.isGood && g.has("Documents/a.pdf") && g.has("Pictures/b.png"), "stowctl sort makes the folders in a Broad plan")
}
