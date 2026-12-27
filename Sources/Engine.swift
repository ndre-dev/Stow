// Checks one place, collects suggestions, and moves files: the ones you accept,
// and new ones when auto-sort is on.

import Foundation

struct Paths {
    let source: URL           // the folder with the loose files
    let support: URL
    let settle: TimeInterval
    var memoryName = "memory"

    var folders: URL { support.appendingPathComponent("folders.json") }
    var memory: URL { support.appendingPathComponent("\(memoryName).json") }
    var places: URL { support.appendingPathComponent("places.json") }
    var log: URL { support.appendingPathComponent("log.jsonl") }
    var history: URL { support.appendingPathComponent("history.jsonl") }

    // `-desktop`, `-support` and `-settle` point a test run at other folders.
    // Only the launch arguments count, so a saved setting can't do it.
    static func fromArguments() -> Paths {
        let home = FileManager.default.homeDirectoryForCurrentUser
        func url(_ key: String, _ fallback: String) -> URL {
            argument(key).map { URL(fileURLWithPath: $0, isDirectory: true) }
                ?? home.appendingPathComponent(fallback, isDirectory: true)
        }
        return Paths(source: url("desktop", "Desktop"),
                     support: url("support", "Library/Application Support/Stow"),
                     settle: argument("settle").flatMap(TimeInterval.init) ?? 600)
    }

    func with(_ place: Place) -> Paths {
        Paths(source: place.url, support: support, settle: settle, memoryName: place.isDesktop ? "memory" : "memory-\(place.id)")
    }
}

func argument(_ key: String) -> String? {
    UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)[key].map { "\($0)" }
}

enum Trouble { case denied, missing }

struct Move: Codable, Equatable, Sendable {
    let id: UInt64
    let name: String
    let folder: String
    let target: URL
    var born: Int64?        // tells the file from another one that has its number now
}

@MainActor
final class Engine {
    typealias Chooser = @Sendable (URL, [Folder], Check) async -> Answer

    let paths: Paths
    var place: Place { didSet { if place != oldValue { onPlaceChange(place) } } }
    var onPlaceChange: (Place) -> Void = { _ in }
    var held: Set<UInt64> = []        // files in an open dry run. Auto-sort waits for these
    var onChange: () -> Void = {}
    var breadth: () -> Breadth = { .balanced }
    var modelIssue: () -> String? = modelProblem
    var onAutoSort: (Sorted) -> Void = { _ in }
    let history: History
    private(set) var memory: Memory?
    private(set) var problem: String?
    private(set) var trouble: Trouble?
    private var isRetired = false
    private var checking = false
    private var memoryWasDamaged = false
    private let choose: Chooser

    init(paths: Paths, place: Place? = nil, history: History? = nil, choose: @escaping Chooser) {
        self.history = history ?? History(file: paths.history)
        self.paths = paths
        self.place = place ?? Place(id: Place.desktopID, path: paths.source.path)
        self.choose = choose
    }

    // Lists the files and brings the memory up to date. A move needs this first,
    // or Stow would not remember it. nil when the folder can't be read.
    func prepare(now: Date = Date()) -> [LooseFile]? {
        guard !isRetired else { return nil }
        problem = nil
        do {
            try FileManager.default.createDirectory(at: paths.support, withIntermediateDirectories: true)
        } catch {
            problem = "Stow can't write to its support folder"
            return nil
        }

        defer { try? logFile?.close(); logFile = nil }
        let files: [LooseFile]
        do {
            files = try listFiles(paths.source)
            trouble = nil
        } catch {
            // Stop here. A failed listing must not count as an empty folder.
            trouble = FileManager.default.fileExists(atPath: paths.source.path) ? .denied : .missing
            problem = trouble == .denied ? "Stow can't read \(place.called)" : "Stow can't find \(place.called)"
            return nil
        }

        if memory == nil {
            do {
                memory = try loadMemory(files)
            } catch {
                // Do not start again: that would forget which files you left.
                problem = "Stow can't read its memory of \(place.called)"
                return nil
            }
        }
        if memoryWasDamaged { problem = "Stow's memory was damaged. It leaves the files that are here now" }
        for gone in memory?.update(from: files) ?? [] { log("gone", gone.name, gone.folder) }
        save()
        return files
    }

    // The folders for this place: yours that are there now, then the shared ones, then
    // the ones from the slider. One that has the name of a folder you did not choose
    // is not among them.
    func folders() throws -> [Folder] {
        let list = try loadFolders(from: paths.folders).with(yours: place.yours, isThere: isThere).filter { standing(of: $0.name) != .taken }
        return list + place.added.filter { list.named($0.name) == nil && standing(of: $0.name) == .made }
    }
    // Every name that a file can go to here.
    func destinations() throws -> [String] {
        let list = try folders().destinations.filter { standing(of: $0) != .taken }
        return list + kindFolders.filter { kind in standing(of: kind) == .made && !list.contains { $0.lowercased() == kind.lowercased() } }
    }

    // Remembers what goes in the new folders of a sort. The ones that are gone go.
    func add(_ new: [Folder]) {
        guard !new.isEmpty else { return }
        place.added = place.added.filter { new.named($0.name) == nil && standing(of: $0.name) == .made } + new
    }

    // With Broad, a file goes to the folder for its kind. A folder that is already
    // here still gets its files.
    func widen(_ file: LooseFile, _ answer: Answer) -> Answer {
        var about = ""
        switch answer {
        case .folder(let name, _) where [.yours, .made].contains(standing(of: name)): return answer
        case .folder(_, let said), .unsure(let said), .noFit(let said): about = said
        case .taken, .tryLater: break
        }
        guard let kind = kindFolder(for: file.name) else { return answer }
        return standing(of: kind) == .taken ? .taken(clash(kind)) : .folder(kind, about: about)
    }

    // Stow puts files straight in the place, next to your own folders. So before it
    // uses a name, it has to know whose folder that is.
    enum Standing { case yours, made, free, taken }

    func standing(of folder: String) -> Standing {
        if place.yours.named(folder) != nil { return .yours }
        var info = stat()
        guard lstat(directory(for: folder).path, &info) == 0 else { return .free }
        return (info.st_mode & S_IFMT) == S_IFDIR && place.made.contains(info.st_ino) ? .made : .taken
    }

    private func clash(_ folder: String) -> String {
        isFolder(directory(for: folder)) ? "You already have a folder named \(folder) \(place.here), and Stow doesn't use it."
            : "There is already something else named \(folder) \(place.here)."
    }

    private func isThere(_ folder: Folder) -> Bool { isFolder(paths.source.appendingPathComponent(folder.name)) }
    var missing: [String] { place.yours.filter { !isThere($0) }.map(\.name) }

    // Where files for a folder go.
    func directory(for folder: String) -> URL {
        paths.source.appendingPathComponent(place.yours.named(folder)?.name ?? folder, isDirectory: true)
    }

    // A file that waits for a folder you took away needs a new choice.
    func use(_ yours: [Folder]) {
        let gone = Set(place.yours.filter { yours.named($0.name) == nil }.map(\.name))
        place.yours = yours
        guard let memory else { return }
        self.memory?.suggestions = memory.suggestions.map { one in
            one.folder.map(gone.contains) == true ? Suggestion(id: one.id, name: one.name, folder: nil) : one
        }
        finish()
    }

    func check(now: Date = Date()) async {
        guard !checking, !isRetired else { return }
        checking = true
        defer { checking = false; onChange() }
        guard let files = prepare(now: now) else { return }

        let folders: [Folder]
        do {
            folders = try self.folders()
        } catch {
            problem = "folders.json has a mistake in it"
            return
        }

        place.correct(now: now)
        let isRun = place.autoSort == .scheduled
        if isRun, !place.isDue(now: now) { return }
        var isComplete = true
        var moved: String?
        for file in waiting(in: files, now: now) {
            // With the model busy, the other files would get the same answer. The
            // ones that need no model still have their turn.
            if !isComplete, !needsNoModel(file, folders) { continue }
            if !(await handle(file, folders, &moved)) { isComplete = false }
        }
        if let moved, let sort = history.sorts.last(where: { $0.id == moved }), !sort.moves.isEmpty { onAutoSort(sort) }
        // With the model busy, the run goes on at the next check.
        if isRun, isComplete, place.autoSort == .scheduled { place.ran(at: now) }
    }

    private var sortsWithoutModel: Bool { breadth() == .broad && modelIssue() != nil }

    private func needsNoModel(_ file: LooseFile, _ folders: [Folder]) -> Bool {
        ruleFolder(for: file.name, folders: folders) != nil || (sortsWithoutModel && kindFolder(for: file.name) != nil)
    }

    private func waiting(in files: [LooseFile], now: Date) -> [LooseFile] {
        guard let memory else { return [] }
        // A run at a set time would otherwise leave a file from the last 10
        // minutes until the next day.
        let settle = place.autoSort == .scheduled ? min(60, paths.settle) : paths.settle
        guard place.autoSort == .scheduled, place.includesOlder else { return memory.ready(in: files, now: now, settle: settle) }
        let left = (memory.kept ?? []).union(memory.suggestions.map(\.id))
        return files.filter { !left.contains($0.id) && isFinished($0, now: now, settle: settle) }
    }

    // Returns false when the model could not answer, so the file keeps its turn.
    private func handle(_ file: LooseFile, _ folders: [Folder], _ sort: inout String?) async -> Bool {
        if place.mayMove(file), held.contains(file.id) { return true }
        let url = paths.source.appendingPathComponent(file.name)
        let (found, byRule) = await folder(for: file, folders, .full)
        // With the model busy, the file waits: a folder that is here may be the one.
        // With no model at all, the kind of file is all there is to go by.
        let answer = breadth() == .broad && (found != .tryLater || sortsWithoutModel) ? widen(file, found) : found
        // The file, your settings or the window may have changed while the model
        // was reading.
        guard !isRetired, readFile(at: url) == file, memory?.kept?.contains(file.id) != true else { return true }
        let mayMove = place.mayMove(file)
        if mayMove, held.contains(file.id) { return true }

        switch answer {
        case .tryLater:
            problem = modelIssue() ?? "The model is busy. Stow will try again"
            return false
        case .unsure, .noFit, .taken:
            log("unsure", file.name, nil)
            // You asked Stow to do the sorting, so it says which files are left.
            if place.autoSort != .off { memory?.suggestions.append(Suggestion(id: file.id, name: file.name, folder: nil)) }
        case .folder(let folder, _):
            if mayMove {
                do {
                    let id = try sort ?? history.begin(place: place.id, by: .autoSort)
                    sort = id
                    _ = try move(file.id, file.name, to: folder, in: id, by: .autoSort)
                    finish()
                    return true
                } catch { if !(error is MoveError) { problem = "Stow can't save what it has done" } }
            }
            // A move that fails becomes a suggestion, so Stow does not try it
            // again every minute.
            memory?.suggestions.append(Suggestion(id: file.id, name: file.name, folder: folder))
            log("suggested", file.name, folder, by: byRule ? "rule" : "model")
        }
        memory?.known.insert(file.id)
        save()
        onChange()
        return true
    }

    // Another engine takes over this place.
    func stop() { isRetired = true }

    // Stow no longer tidies this place.
    func retire() {
        isRetired = true
        try? FileManager.default.removeItem(at: paths.memory)
    }

    func folder(for file: LooseFile, _ folders: [Folder], _ check: Check) async -> (answer: Answer, byRule: Bool) {
        if let rule = ruleFolder(for: file.name, folders: folders) {
            return standing(of: rule) == .taken ? (.taken(clash(rule)), true) : (.folder(rule), true)
        }
        let answer = await choose(paths.source.appendingPathComponent(file.name), folders, check)
        // You can make a folder with that name while the model reads.
        if case .folder(let name, _) = answer, standing(of: name) == .taken { return (.taken(clash(name)), false) }
        return (answer, false)
    }

    // For a dry run. Stow can't read some kinds of file, such as spreadsheets, so
    // a full check then goes by the name. Auto-sort never does.
    func look(_ file: LooseFile, _ folders: [Folder], _ check: Check) async -> (answer: Answer, byRule: Bool) {
        let first = await folder(for: file, folders, check)
        return check == .full && first.answer == .unsure() ? await folder(for: file, folders, .quick) : first
    }

    // The same, with the folders of the slider. Specific needs every file at once, so
    // only the window has it.
    func plan(_ file: LooseFile, _ folders: [Folder], _ check: Check) async -> (answer: Answer, byRule: Bool) {
        let found = await look(file, folders, check)
        return breadth() == .broad ? (widen(file, found.answer), found.byRule) : found
    }

    func accept(_ id: UInt64, in folder: String) throws {
        guard let suggestion = memory?.suggestions.first(where: { $0.id == id }) else { return }
        let sort = try history.begin(place: place.id, by: .you)
        defer { finish() }
        _ = try move(id, suggestion.name, to: folder, in: sort, by: .you)
    }

    func reject(_ id: UInt64) {
        guard let suggestion = memory?.suggestions.first(where: { $0.id == id }) else { return }
        memory?.keep(id)
        log("rejected", suggestion.name, suggestion.folder)
        finish()
    }

    // Remembers files you unticked, so they start unticked next time.
    func keep(_ ids: [UInt64]) {
        guard !ids.isEmpty else { return }
        ids.forEach { memory?.keep($0) }
        finish()
    }

    // MARK: Moving

    struct Result {
        let sort: String
        var moves: [Move] = []
        var failures: [(file: LooseFile, folder: String, why: Error)] = []
    }

    // Moves many files as one sort. It saves its memory once, at the end. The
    // history has every move before it happens, so a crash loses no undo.
    func sort(_ files: [(file: LooseFile, folder: String)], by: Sorted.By, onlyUnchanged: Bool = false) throws -> Result {
        var result = Result(sort: try history.begin(place: place.id, by: by))
        defer { finish() }
        for (file, folder) in files {
            do {
                if onlyUnchanged, readFile(at: paths.source.appendingPathComponent(file.name)) != file { throw MoveError.changed(file.name) }
                result.moves.append(try move(file.id, file.name, to: folder, in: result.sort, by: by))
            } catch { result.failures.append((file, folder, error)) }
        }
        return result
    }

    private func move(_ id: UInt64, _ name: String, to folder: String, in sort: String, by: Sorted.By) throws -> Move {
        let into = directory(for: folder)
        var new: UInt64?
        switch standing(of: folder) {
        case .made: break
        // Never make a folder of yours. If it is gone, it has moved or has a new name.
        case .yours: guard isFolder(into) else { throw MoveError.failed(name, "The folder \(folder) is no longer there.") }
        case .taken: throw MoveError.failed(name, clash(folder))
        case .free: new = try make(into, for: name)
        }
        let born = readFile(at: paths.source.appendingPathComponent(name))?.born
        func planned(_ target: URL) -> Move { Move(id: id, name: name, folder: into.lastPathComponent, target: target, born: born) }
        do {
            let target = try moveFile(paths.source.appendingPathComponent(name), id: id, into: into, as: name) {
                try history.willMove(planned($0), in: sort)
            }
            memory?.keep(id)
            memory?.names[name] = nil
            log("moved", name, folder, by: by == .you ? nil : by.rawValue, to: target)
            return planned(target)
        } catch {
            history.didPutBack(id, in: sort)
            if new != nil { unmake(into) }
            throw error
        }
    }

    // mkdir fails when the name is taken, so Stow never takes a folder of yours for
    // its own. Its number on the disk tells the two apart later.
    @discardableResult
    private func make(_ folder: URL, for name: String) throws -> UInt64 {
        guard mkdir(folder.path, 0o777) == 0, let id = fileNumber(of: folder) else { throw MoveError.failed(name, String(cString: strerror(errno))) }
        place.made.insert(id)
        return id
    }

    // Takes away a folder that Stow made, when nothing is left in it. Finder's own
    // hidden file with the look of the folder doesn't count.
    private func unmake(_ folder: URL) {
        guard let id = fileNumber(of: folder), place.made.contains(id), place.yours.named(folder.lastPathComponent) == nil else { return }
        if (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) == [".DS_Store"] { unlink(folder.appendingPathComponent(".DS_Store").path) }
        if rmdir(folder.path) == 0 { place.made.remove(id) }
    }

    // MARK: Putting back

    enum Now: Equatable {
        case at(URL, LooseFile)     // it can go back
        case back                   // it is loose in the place again
        case lost(String)           // why it can't go back
    }

    // Where Stow put the file. The place itself can have moved since.
    private func target(of move: Move) -> URL {
        paths.source.appendingPathComponent(move.folder, isDirectory: true).appendingPathComponent(move.target.lastPathComponent)
    }

    // Finds a file that Stow moved, also when you moved or renamed it since. The
    // disk finds a file by its number. On another disk, that number can belong to
    // another file, so the time it was made has to match too.
    func find(_ move: Move, in sort: Sorted) -> Now {
        let target = target(of: move)
        let there = readFile(at: target)
        if let there, there.id == move.id || there.born == move.born { return state(there, at: target) }
        if let born = move.born, let path = currentPath(of: move.id, onDiskOf: paths.source),
           let file = readFile(at: URL(fileURLWithPath: path)), file.id == move.id, file.born == born {
            return state(file, atPath: path)
        }
        // Many apps save a document as a new file with the old name. So a new file
        // counts when it was saved after the sort. An older one is another file
        // that you put there.
        let start = sort.date.timeIntervalSince1970.rounded(.down)       // file dates have whole seconds
        if let there, there.modified.timeIntervalSince1970 >= start, history.isNewest(move, in: sort) { return state(there, at: target) }
        return .lost("Stow can't find it. You may have deleted it.")
    }

    private func state(_ file: LooseFile, at url: URL) -> Now {
        file.sortable ? .at(url, file) : .lost("It is hidden, has a hard link, or is not downloaded from iCloud.")
    }

    private func state(_ file: LooseFile, atPath path: String) -> Now {
        var info = stat()
        guard stat(paths.source.path, &info) == 0, let root = currentPath(of: info.st_ino, onDiskOf: paths.source) else { return .lost("Stow can't find it.") }
        guard path.hasPrefix(root + "/") else {
            if path.contains("/.Trash") { return .lost("It is in the Trash.") }
            return .lost("It is now in \(URL(fileURLWithPath: path).deletingLastPathComponent().lastPathComponent).")
        }
        let parts = path.dropFirst(root.count + 1).split(separator: "/").map(String.init)
        guard parts.count > 1 else { return .back }
        // Taking a file out of an app or a code project would break it.
        var folder = paths.source
        for part in parts.dropLast() {
            folder.appendPathComponent(part, isDirectory: true)
            if part.hasPrefix(".") || (try? folder.resourceValues(forKeys: [.isPackageKey]))?.isPackage == true { return .lost("It is now in \(part).") }
            if FileManager.default.fileExists(atPath: folder.appendingPathComponent(".git").path) { return .lost("It is now in \(part), a code project.") }
        }
        return state(file, at: folder.appendingPathComponent(parts[parts.count - 1]))
    }

    func url(of move: Move, in sort: Sorted) -> URL { if case .at(let url, _) = find(move, in: sort) { url } else { target(of: move) } }
    func canPutBack(_ move: Move, in sort: Sorted) -> Bool { if case .at = find(move, in: sort) { true } else { false } }

    typealias Return = (back: [(move: Move, target: URL)], failures: [(move: Move, why: Error)])

    @discardableResult
    func putBack(_ sort: Sorted, only id: UInt64? = nil) -> Return {
        putBack(sort.moves.reversed().filter { id == nil || $0.id == id }.map { (sort, $0) })
    }

    // Every move here that has not gone back, the newest first.
    var moved: [(sort: Sorted, move: Move)] {
        history.sorts.reversed().filter { $0.place == place.id }.flatMap { sort in sort.moves.reversed().map { (sort, $0) } }
    }
    var canPutAllBack: Bool { moved.contains { canPutBack($0.move, in: $0.sort) } }

    // Undoes everything that Stow did here. What you did yourself stays.
    func putAllBack() -> Return {
        guard prepare() != nil else { return ([], moved.map { ($0.move, MoveError.failed($0.move.name, "\(problem ?? "Stow can't read \(place.called)").")) }) }
        let result = putBack(moved)
        for name in (try? FileManager.default.contentsOfDirectory(atPath: paths.source.path)) ?? [] { unmake(paths.source.appendingPathComponent(name)) }
        finish()
        return result
    }

    private func putBack(_ moves: [(sort: Sorted, move: Move)]) -> Return {
        var result: Return = ([], [])
        for (sort, done) in moves {
            switch find(done, in: sort) {
            case .back: history.didPutBack(done.id, in: sort.id)
            case .lost(let why): result.failures.append((done, MoveError.lost(done.name, why)))
            case .at(let from, let file):
                do {
                    // A name that you gave it since stays.
                    let name = from.lastPathComponent == done.target.lastPathComponent ? done.name : from.lastPathComponent
                    let to = try moveFile(from, id: file.id, into: paths.source, as: name)
                    memory?.keep(file.id)
                    history.didPutBack(done.id, in: sort.id)
                    log("undone", done.name, done.folder, to: to)
                    result.back.append((done, to))
                } catch { result.failures.append((done, error)) }
            }
        }
        for folder in Set(moves.map(\.move.folder)) { unmake(paths.source.appendingPathComponent(folder, isDirectory: true)) }
        finish()
        return result
    }

    // You have seen the warning in the menu, so it can go.
    func sawDamage() {
        guard memoryWasDamaged else { return }
        memoryWasDamaged = false
        problem = nil
        onChange()
    }

    private func finish() {
        try? logFile?.close()
        logFile = nil
        save()
        onChange()
    }

    // Only a missing file means that Stow is new here. A damaged one is set aside,
    // and then every file that is there counts as one you left.
    private func loadMemory(_ files: [LooseFile]) throws -> Memory {
        let data: Data
        do { data = try Data(contentsOf: paths.memory) } catch CocoaError.fileReadNoSuchFile { return Memory(baseline: files) }
        if let saved = try? JSONDecoder().decode(Memory.self, from: data) { return saved }
        let aside = paths.support.appendingPathComponent("\(paths.memoryName)-unreadable-\(Int(Date().timeIntervalSince1970)).json")
        try FileManager.default.moveItem(at: paths.memory, to: aside)
        memoryWasDamaged = true
        var fresh = Memory(baseline: files)
        fresh.kept = fresh.known
        return fresh
    }

    private var lastSaved: Memory?

    private func save() {
        guard let memory, memory != lastSaved, !isRetired else { return }
        do {
            try JSONEncoder().encode(memory).write(to: paths.memory, options: .atomic)
            lastSaved = memory
        } catch {
            problem = "Stow can't save what it has done"
        }
    }

    private func log(_ event: String, _ file: String, _ folder: String?, by: String? = nil, to: URL? = nil) {
        var entry = ["time": Date().formatted(.iso8601), "event": event, "file": file]
        entry["folder"] = folder
        entry["by"] = by
        entry["to"] = to?.path
        if !place.isDesktop { entry["place"] = place.path }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let line = try? encoder.encode(entry) else { return }
        if !FileManager.default.fileExists(atPath: paths.log.path) {
            FileManager.default.createFile(atPath: paths.log.path, contents: nil)
        }
        if logFile == nil { logFile = try? FileHandle(forWritingTo: paths.log) }
        _ = try? logFile?.seekToEnd()
        try? logFile?.write(contentsOf: line + Data("\n".utf8))
    }
    // An agent has seen the names of these files.
    func noteCommand(_ what: String) { log(what, place.name, nil); finish() }

    private var logFile: FileHandle?      // open during one sort only
}
