import Foundation

// Undoes everything that Stow did in a place, also after you moved things around.
@MainActor
func putEverythingBack() async throws {
    var f = try Fixture("everything")
    var engine = f.engine
    func at(_ path: String) -> URL { f.paths.source.appendingPathComponent(path) }
    func sort(_ names: [String], _ folder: String, by: Sorted.By = .you) throws {
        let result = try engine.sort(names.map { (readFile(at: at($0))!, folder) }, by: by)
        expect(result.failures.isEmpty, "\(names.count) files go into \(folder)")
    }
    func move(_ from: String, _ to: URL) throws {
        try files.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        try files.moveItem(at: at(from), to: to)
    }
    func why(_ name: String) -> String? {
        engine.moved.first { $0.move.name == name }.flatMap { if case .lost(let why) = engine.find($0.move, in: $0.sort) { why } else { nil } }
    }

    let names = ["plain", "edited", "saved", "renamed", "refiled", "home", "trashed", "away", "gone", "project", "twice", "same"]
    for name in names { try f.put("\(name).txt", name) }
    try files.createDirectory(at: at("Taxes"), withIntermediateDirectories: true)
    try Data("mine".utf8).write(to: at("Taxes/mine.txt"))
    await engine.check()
    try sort(["plain.txt", "edited.txt", "saved.txt", "renamed.txt", "twice.txt"], "Work")
    try sort(["refiled.txt", "home.txt", "trashed.txt", "away.txt"], "Legal", by: .stowctl)
    try sort(["gone.txt", "project.txt", "same.txt"], "Money", by: .autoSort)
    // Another file with the same name gets a number. It gets its own name back.
    try move("Work/twice.txt", at("twice.txt"))
    try f.put("same.txt", "second")
    try sort(["same.txt", "twice.txt"], "Money")
    expect(f.has("Money/same 2.txt") && engine.moved.count == names.count + 1, "a file that is sorted again counts once")

    // What you do afterwards
    let pen = try FileHandle(forWritingTo: at("Work/edited.txt"))
    try pen.write(contentsOf: Data("EDITED".utf8)); try pen.close()
    try Data("saved again".utf8).write(to: at("Work/saved.txt"), options: .atomic)
    try move("Work/renamed.txt", at("Work/Passport.txt"))
    try move("Legal/refiled.txt", at("Taxes/2026/refiled.txt"))
    try move("Legal/home.txt", at("home.txt"))
    let outside = f.paths.source.deletingLastPathComponent()
    try move("Legal/trashed.txt", outside.appendingPathComponent(".Trash/trashed.txt"))
    try move("Legal/away.txt", outside.appendingPathComponent("Documents/away.txt"))
    try files.removeItem(at: at("Money/gone.txt"))
    try files.createDirectory(at: at("Site/.git"), withIntermediateDirectories: true)
    try move("Money/project.txt", at("Site/project.txt"))
    try Data().write(to: at("Legal/.DS_Store"))           // Finder leaves this when you look in a folder
    try Data("mine too".utf8).write(to: at("Work/note.txt"))
    try f.put("plain.txt", "a new file with an old name")

    // Much later, after a restart
    engine = Engine(paths: f.paths, place: engine.place) { _, _, _ in .unsure() }
    let board = Board(engine: engine, defaults: UserDefaults(suiteName: "stow-tests")!)
    board.refresh()
    expect(board.canPutAllBack && !f.has("Legal/away.txt"), "you can put everything back after a restart")
    let list = board.everything()
    expect(list.stuck.map(\.name).sorted() == ["away.txt", "gone.txt", "project.txt", "trashed.txt"], "the sheet lists what can't go back")
    expect(why("trashed.txt") == "It is in the Trash." && why("away.txt") == "It is now in Documents." && why("gone.txt") == "Stow can't find it. You may have deleted it."
           && why("project.txt") == "It is now in Site, a code project.", "and why")
    expect(list.back.count == 8 && list.back.first { $0.name == "Passport.txt" }?.note == "In Work. It was renamed.txt"
           && list.back.first { $0.name == "refiled.txt" }?.note == "In 2026, where you moved it", "it says where the others are now")

    board.putAllBack()
    expect(board.failures.isEmpty && board.phase == .start, "everything else goes back")
    expect(f.text("plain.txt") == "a new file with an old name" && f.text("plain 2.txt") == "plain", "nothing is overwritten")
    expect(f.text("edited.txt")?.hasPrefix("EDITED") == true && f.text("saved.txt") == "saved again", "your edits stay")
    expect(f.has("Passport.txt") && !f.has("renamed.txt") && f.has("refiled.txt") && f.has("home.txt") && f.has("twice.txt"), "it finds the files that you renamed and moved")
    expect(Set([f.text("same.txt"), f.text("same 2.txt")]) == ["same", "second"], "two files with one name both come back")
    expect(!f.has("Legal") && !f.has("Money"), "the empty folders go away")
    expect(f.has("Work/note.txt") && f.text("Taxes/mine.txt") == "mine" && f.has("Taxes/2026") && f.has("Site/project.txt"), "your own files and folders stay")
    expect(!board.canPutAllBack && engine.moved.count == 4 && engine.place.made.count == 1, "then there is nothing left to put back")
    await engine.check()
    expect(!f.has("Work/edited.txt") && engine.memory?.kept?.contains(readFile(at: at("edited.txt"))!.id) == true, "and Stow leaves the files alone")

    // On another disk, or after you move to a new Mac, a number can belong to
    // another file.
    f = try Fixture("another disk"); engine = f.engine
    try f.put("a.txt", "a")
    try f.put("Taxes.txt", "yours")
    await engine.check()
    try sort(["a.txt"], "Work")
    let yours = readFile(at: at("Taxes.txt"))!
    try move("Taxes.txt", at("Papers/Taxes.txt"))
    var done = engine.moved[0].move
    try files.removeItem(at: at("Work/a.txt"))
    let id = try engine.history.begin(place: engine.place.id, by: .you)
    done = Move(id: yours.id, name: "a.txt", folder: "Work", target: done.target, born: done.born)
    try engine.history.willMove(done, in: id)
    expect(!engine.canPutAllBack && engine.putAllBack().back.isEmpty && f.has("Papers/Taxes.txt"), "Stow never takes a file that only has the same number")

    // Many random changes. Every file must come home once, with what is in it.
    f = try Fixture("random"); engine = f.engine
    var dice = SystemRandomNumberGenerator()
    for number in 0..<200 { try f.put("\(number % 60 == 0 ? "copy" : "file") \(number).txt", "text \(number)") }
    await engine.check()
    let folders = ["Work", "Legal", "Money", "Home"]
    for round in 0..<400 {
        let loose = try listFiles(f.paths.source).filter(\.sortable)
        if round % 4 == 0, !loose.isEmpty {
            _ = try engine.sort(loose.shuffled(using: &dice).prefix(20).map { ($0, folders.randomElement(using: &dice)!) }, by: .you)
        } else if round % 40 == 1, let last = engine.history.sorts.last { engine.putBack(last) }
        else if round % 60 == 2 { engine = Engine(paths: f.paths, place: engine.place) { _, _, _ in .unsure() }; _ = engine.prepare() }
        else if let folder = (folders + ["Mine"]).filter({ !visibleNames(in: at($0)).isEmpty }).randomElement(using: &dice), let name = visibleNames(in: at(folder)).randomElement(using: &dice) {
            let from = at(folder).appendingPathComponent(name)
            switch round % 4 {
            case 1: try? files.moveItem(at: from, to: at(folder).appendingPathComponent("new \(round).txt"))
            case 2:
                try? files.createDirectory(at: at("Mine"), withIntermediateDirectories: true)
                try? files.moveItem(at: from, to: at("Mine").appendingPathComponent(name))
            default: try? files.moveItem(at: from, to: at(name))
            }
        }
    }
    let result = engine.putAllBack()
    let home = try listFiles(f.paths.source).filter(\.sortable).compactMap { f.text($0.name) }
    expect(result.failures.isEmpty && home.sorted() == (0..<200).map { "text \($0)" }.sorted() && folders.allSatisfy { !f.has($0) },
           "after 400 random changes, all 200 files come home")

    // Stop tidying
    let places = Places(base: f.paths, defaults: UserDefaults(suiteName: "stow-tests-stop")!) { _, _, _ in .unsure() }
    places.history.forget(place: Place.desktopID)
    expect(History(file: f.paths.history).sorts.isEmpty, "Stow forgets the moves of a place that it no longer tidies")
}
