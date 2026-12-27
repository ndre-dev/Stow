// What can go wrong around a move: damaged files, a crash, a choice that you
// make while the model is reading, and a clock that was wrong.

import Foundation

@MainActor
func safety() async throws {
    func file(_ f: Fixture, _ name: String) -> LooseFile { readFile(at: f.paths.source.appendingPathComponent(name))! }

    // Memory
    var f = try Fixture("locked")
    try f.put("left.txt")
    await f.engine.check()
    f.engine.keep([file(f, "left.txt").id])
    let saved = try Data(contentsOf: f.paths.memory)
    try files.setAttributes([.posixPermissions: 0], ofItemAtPath: f.paths.memory.path)
    let locked = Engine(paths: f.paths) { _, _, _ in .folder("Work") }
    await locked.check()
    try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: f.paths.memory.path)
    expect(try locked.problem != nil && Data(contentsOf: f.paths.memory) == saved, "memory that can't be read is not replaced")

    try saved.prefix(20).write(to: f.paths.memory)
    let damaged = Engine(paths: f.paths) { _, _, _ in .folder("Work") }
    damaged.place.set(.scheduled)
    damaged.place.set(includesOlder: true)
    await damaged.check(now: Date() + 25 * 3600)
    expect(f.has("left.txt") && damaged.problem != nil, "with damaged memory, auto-sort moves none of the files that are there")

    // A choice while the model reads
    f = try Fixture("meanwhile") { _, _, _ in try? await Task.sleep(for: .milliseconds(100)); return .folder("Work") }
    await f.engine.check()
    f.engine.place.set(.onArrival)
    try await Task.sleep(for: .milliseconds(20))
    try f.put("mine.txt")
    let engine = f.engine
    let running = Task { await engine.check() }
    try await Task.sleep(for: .milliseconds(30))
    engine.keep([file(f, "mine.txt").id])
    await running.value
    expect(f.has("mine.txt") && f.madeNone, "a file you keep while the model reads it stays")

    let asked = Counter()
    f = try Fixture("busy") { _, _, _ in await asked.add(); return .tryLater }
    await f.engine.check()
    for number in 1...5 { try f.put("\(number).txt") }
    await f.engine.check()
    expect(await asked.count == 1, "a busy model is asked once, not once for each file")

    // Two names for one file
    f = try Fixture("links")
    try f.put("a.txt"); try f.put("c.txt")
    try files.linkItem(at: f.paths.source.appendingPathComponent("a.txt"), to: f.paths.source.appendingPathComponent("b.txt"))
    let linked = Board(engine: f.engine, defaults: UserDefaults(suiteName: "stow-tests-links")!)
    linked.settle = 0
    linked.modelIssue = { nil }
    await linked.read(thenSort: false)
    expect(linked.phase == .dryRun && linked.files.map(\.name) == ["c.txt"], "a file with two names stays, and does not stop a dry run")

    // Access that comes later
    f = try Fixture("denied")
    try f.put("a.txt")
    try files.setAttributes([.posixPermissions: 0], ofItemAtPath: f.paths.source.path)
    await f.engine.check()
    let late = Board(engine: f.engine, defaults: UserDefaults(suiteName: "stow-tests-links")!)
    late.settle = 0
    late.modelIssue = { nil }
    expect(f.engine.problem != nil && f.engine.memory == nil, "without access, Stow says so")
    try files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: f.paths.source.path)
    await late.read(thenSort: false)
    expect(late.phase == .dryRun && late.ticked.map(\.name) == ["a.txt"], "a dry run works as soon as you give access")

    // Auto-sort with no model
    f = try Fixture("off") { _, _, _ in .tryLater }
    await f.engine.check()
    f.engine.place.set(.onArrival)
    try await Task.sleep(for: .milliseconds(20))
    for name in ["a.txt", "b.jpg", "clip.mp4", "pack.zip"] { try f.put(name) }
    f.engine.modelIssue = { "Apple Intelligence is turned off" }
    await f.engine.check()
    expect(f.has("a.txt") && f.has("b.jpg") && !f.has("clip.mp4") && !f.has("pack.zip"), "with no model, auto-sort still sorts by file type")
    expect(f.engine.problem == "Apple Intelligence is turned off", "and says why the others stay")
    f.engine.breadth = { .broad }
    await f.engine.check()
    expect(f.has("Documents/a.txt") && f.has("Pictures/b.jpg"), "with Broad it needs no model")

    // The clock
    var place = Place(id: "x", path: "/tmp/x")
    place.set(.scheduled, now: Date() + 400 * 24 * 3600)
    place.correct(now: Date())
    expect(place.isDue(now: Date() + 25 * 3600), "a clock that was ahead does not stop auto-sort")

    // Putting back
    f = try Fixture("history")
    try f.put("a.txt"); try f.put("b.txt")
    _ = f.engine.prepare()
    let result = try f.engine.sort([(file(f, "a.txt"), "Work"), (file(f, "b.txt"), "Work")], by: .you)
    expect(result.moves.count == 2, "two files move as one sort")
    // A crash: nothing is closed or saved, and the last line is cut short.
    let end = try FileHandle(forWritingTo: f.paths.history)
    try end.seekToEnd()
    try end.write(contentsOf: Data(#"{"sort":"x","mo"#.utf8))
    try end.close()
    let after = Engine(paths: f.paths, place: f.engine.place) { _, _, _ in .folder("Work") }
    _ = after.prepare()
    let known = after.history.sorts
    expect(known.count == 1 && known[0].moves.count == 2, "a crash loses no undo")
    try Data("edited".utf8).write(to: f.paths.source.appendingPathComponent("Work/a.txt"), options: .atomic)
    try f.put("c.txt")
    _ = try after.sort([(file(f, "c.txt"), "Legal")], by: .you)
    expect(History(file: f.paths.history).sorts.last?.moves.map(\.name) == ["c.txt"], "the line after a damaged one is good")
    after.history.sorts.reversed().forEach { after.putBack($0) }
    expect(f.text("a.txt") == "edited" && f.has("b.txt") && f.madeNone, "a file you edited since goes back too, and the new folders go away")
    expect(History(file: f.paths.history).sorts.isEmpty, "a sort that is put back is over")

    f = try Fixture("blocked")
    try f.put("a.txt")
    _ = f.engine.prepare()
    try Data().write(to: f.paths.source.appendingPathComponent("Work"))
    let none = try f.engine.sort([(file(f, "a.txt"), "Work")], by: .you)
    expect(none.moves.isEmpty && none.failures.count == 1 && History(file: f.paths.history).sorts.isEmpty, "a move that fails can't be put back")

    f = try Fixture("full disk")
    try f.put("a.txt")
    _ = f.engine.prepare()
    try files.createDirectory(at: f.paths.history, withIntermediateDirectories: true)   // Stow can't write here
    let moved = try? f.engine.sort([(file(f, "a.txt"), "Work")], by: .you)
    expect(moved == nil && f.has("a.txt"), "nothing moves when Stow can't write it down")

    // Undo, after Done
    f = try Fixture("later undo")
    try f.put("a.txt")
    await f.engine.check()
    let store = UserDefaults(suiteName: "stow-tests")!
    let board = Board(engine: f.engine, defaults: store)
    board.settle = 0
    board.modelIssue = { nil }
    await board.read(thenSort: true)
    board.reset()
    expect(board.phase == .start && board.canUndo && f.has("Work/a.txt"), "Done keeps the undo")
    board.undo()
    expect(f.has("a.txt") && !board.canUndo, "Undo Sort works later too")

    // Another file has the name of the one that Stow moved
    f = try Fixture("other file")
    try f.put("a.txt")
    await f.engine.check()
    let other = Board(engine: f.engine, defaults: store)
    other.settle = 0
    other.modelIssue = { nil }
    await other.read(thenSort: true)
    other.reset()
    let there = f.paths.source.appendingPathComponent("Work/a.txt")
    try files.removeItem(at: there)
    try Data("another file".utf8).write(to: there)
    try files.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -86400)], ofItemAtPath: there.path)
    expect(!other.canUndo && f.engine.putBack(f.engine.history.sorts.last!).failures.count == 1 && f.has("Work/a.txt") && !f.has("a.txt"),
           "undo leaves a file that you put there under the same name")

    // A new person
    let base = root.appendingPathComponent("new person")
    let paths = Paths(source: base.appendingPathComponent("Desktop"), support: base.appendingPathComponent("Support"), settle: 0)
    try files.createDirectory(at: paths.source, withIntermediateDirectories: true)
    store.removePersistentDomain(forName: "stow-tests")
    let places = Places(base: paths, defaults: store) { _, _, _ in .folder("Work") }
    await places.check()
    expect(!places.isWelcomed && !files.fileExists(atPath: paths.support.path), "Stow looks at nothing before you continue")
    places.welcome()
    expect(places.isWelcomed && Places(base: paths, defaults: store) { _, _, _ in .unsure() }.isWelcomed, "it welcomes you once")
    store.removePersistentDomain(forName: "stow-tests")
}
