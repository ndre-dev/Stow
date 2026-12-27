// Does what `stowctl` asks. It has its own dry runs, so the window keeps
// what it shows. It can't delete a file, change auto-sort or add a place.

import Foundation

@MainActor
final class Commands {
    private struct Plan {
        let place: String
        let moves: [(file: LooseFile, folder: String)]
    }
    private let places: Places
    private var plans: [(id: String, plan: Plan)] = []      // in memory only, newest last
    private var isBusy = false
    var settle: TimeInterval = 5
    var modelIssue: () -> String? = modelProblem

    init(places: Places) { self.places = places }

    func answer(_ request: Request, progress: @escaping (Int, Int) -> Void = { _, _ in }) async -> Reply {
        guard places.isWelcomed else { return Reply(error: "Open Stow once first.") }
        if isBusy { return Reply(error: "Stow is busy with another stowctl command. Try again when it is done.") }
        isBusy = true
        defer { isBusy = false }
        do {
            switch request {
            case .status: return status()
            case .plan(let place, let full, let details): return try await plan(place, full ? .full : .quick, details, progress)
            case .sort(let id, let except): return try sort(id, except)
            case .move(let path, let folder): return try move(path, folder)
            case .undo: return try undo()
            case .folders:
                let own = places.list.flatMap { engine in engine.place.yours.map { Reply.FolderInfo(name: $0.name, about: $0.description, place: engine.place.name) } }
                return Reply(folders: try folders().map { .init(name: $0.name, about: $0.description) } + own)
            case .addFolder(let name, let about, let imagesOnly):
                try places.addFolder(Folder(name: name, description: about, imagesOnly: imagesOnly ? true : nil))
                return Reply(note: "Added \(name) to your folders.")
            }
        } catch {
            return Reply(error: error.localizedDescription)
        }
    }

    private func refuse(_ why: String) -> PlaceError { .refused(why) }

    // The shared ones, or every one that a place can use.
    private func folders(of engine: Engine? = nil) throws -> [Folder] {
        do { return try engine?.folders() ?? loadFolders(from: places.base.folders) } catch { throw refuse("folders.json has a mistake in it.") }
    }

    // MARK: Looking

    private func status() -> Reply {
        Reply(places: places.list.map { engine in
            let place = engine.place
            let count = (try? listFiles(engine.paths.source))?.filter(\.sortable).count
            let auto = switch place.autoSort {
            case .off: "off"
            case .onArrival: "on"
            case .scheduled: place.schedule.title()
            }
            return .init(name: place.name, path: place.path, files: count, autoSort: auto,
                         problem: count == nil ? "Stow can't read this folder." : engine.held.isEmpty ? nil : "The window has an open dry run here.")
        })
    }

    private func engine(_ wanted: String?) throws -> Engine {
        guard let wanted else { return places.list[0] }
        let found = places.list.filter {
            wanted.hasPrefix("/") ? same($0.place.url, URL(fileURLWithPath: wanted)) : $0.place.name.lowercased() == wanted.lowercased()
        }
        if found.count > 1 { throw refuse("You have more than one \(wanted). Use its path: \(found.map(\.place.path).joined(separator: ", "))") }
        guard let engine = found.first else {
            throw refuse("Stow doesn't tidy \(wanted). It tidies \(places.list.map(\.place.name).joined(separator: ", ")). Add a folder in the Stow window.")
        }
        return engine
    }

    private func same(_ a: URL, _ b: URL) -> Bool {
        a.resolvingSymlinksInPath().standardizedFileURL.path == b.resolvingSymlinksInPath().standardizedFileURL.path
    }

    private func plan(_ wanted: String?, _ check: Check, _ details: Bool, _ progress: @escaping (Int, Int) -> Void) async throws -> Reply {
        let engine = try engine(wanted)
        guard let listing = engine.prepare() else { throw refuse("\(engine.problem ?? "Stow can't read this folder").") }
        let folders = try folders(of: engine)
        let files = listing.filter(\.sortable).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }

        var found: [UInt64: (folder: String?, why: Reason?, about: String)] = [:]
        for file in files where !isFinished(file, now: Date(), settle: settle) {
            found[file.id] = (nil, file.size == 0 ? .empty : .changing, "")
        }
        progress(found.count, files.count)
        await threeAtOnce(files.filter { found[$0.id] == nil }, { await engine.plan($0, folders, check) }, then: { file, result in
            let wasLeft = engine.memory?.kept?.contains(file.id) == true
            found[file.id] = switch result.answer {
            case .folder(let name, let about): (name, wasLeft ? .leftBefore : result.byRule ? .byType : nil, about)
            case .unsure(let about): (nil, check == .quick ? .vagueName : .unsure, about)
            case .noFit(let about): (nil, .noFit, about)
            case .taken(let why): (nil, .taken, why)
            case .tryLater: (nil, .notReady, "")
            }
            progress(found.count, files.count)
        })
        if Task.isCancelled { throw refuse("Stopped.") }

        func info(_ file: LooseFile) -> Reply.File {
            let one = found[file.id]
            return .init(name: file.name, folder: one?.folder, why: one?.why?.rawValue, details: details && one?.about.isEmpty == false ? one?.about : nil)
        }
        // A file you left before stays, as with Sort Now.
        let moving = files.filter { found[$0.id]?.folder != nil && found[$0.id]?.why != .leftBefore }
        let ids = Set(moving.map(\.id))
        let id = newID()
        engine.noteCommand("stowctl plan")
        plans.append((id, Plan(place: engine.place.id, moves: moving.map { ($0, found[$0.id]!.folder!) })))
        plans = plans.suffix(10)
        return Reply(note: modelIssue().map { "\($0). Stow can still sort by type." },
                     plan: .init(id: id, place: engine.place.name, check: check.rawValue,
                                 moves: moving.map(info), left: files.filter { !ids.contains($0.id) }.map(info)))
    }

    // Four letters that are hard to misread. "sort" needs one from a real plan.
    private func newID() -> String {
        while true {
            let id = String((0..<4).map { _ in "abcdefghjkmnpqrstuvwxyz".randomElement()! })
            if !plans.contains(where: { $0.id == id }) { return id }
        }
    }

    // MARK: Moving

    private func sort(_ id: String, _ except: [String]) throws -> Reply {
        guard let plan = plans.first(where: { $0.id == id.lowercased() })?.plan else {
            throw refuse("There is no plan \(id). A plan works once, and ends when Stow quits. Run stowctl plan again.")
        }
        guard let engine = places.engine(plan.place) else { throw refuse("Stow no longer tidies this folder.") }
        // A wrong name here would move a file that you wanted to leave.
        if let odd = except.first(where: { name in !plan.moves.contains { $0.file.name == name } }) {
            throw refuse("\(odd) is not one of the files that this plan moves. Nothing has moved.")
        }
        let reply = try carryOut(plan.moves.filter { !except.contains($0.file.name) }, in: engine)
        plans.removeAll { $0.id == id.lowercased() }
        return reply
    }

    private func move(_ path: String, _ folder: String) throws -> Reply {
        let url = URL(fileURLWithPath: path)
        guard let engine = places.list.first(where: { same($0.place.url, url.deletingLastPathComponent()) }) else {
            throw refuse("\(url.lastPathComponent) is not directly inside a folder that Stow tidies. Use the full path of the file.")
        }
        guard let file = readFile(at: engine.paths.source.appendingPathComponent(url.lastPathComponent)), file.sortable,
              !partialDownloads.contains(url.pathExtension.lowercased()) else {
            throw refuse("\(url.lastPathComponent) is not a loose file that Stow can move.")
        }
        return try carryOut([(file, folder)], in: engine)
    }

    // Checks everything it can before the first move.
    private func carryOut(_ moves: [(file: LooseFile, folder: String)], in engine: Engine) throws -> Reply {
        guard engine.prepare() != nil else { throw refuse("\(engine.problem ?? "Stow can't read this folder").") }
        if moves.contains(where: { engine.held.contains($0.file.id) }) {
            throw refuse("The Stow window has an open dry run \(engine.place.here). Finish or cancel it first. Nothing has moved.")
        }
        let names: [String]
        do { names = try engine.destinations() } catch { throw refuse("folders.json has a mistake in it.") }
        let chosen = try moves.map { file, wanted in
            // A plan can name a folder for a kind of file that is not there yet.
            let known = names + kindFolders.filter { engine.standing(of: $0) == .free }
            guard let name = known.first(where: { $0.lowercased() == wanted.lowercased() }) else {
                if engine.standing(of: wanted) == .taken, try folders().destinations.contains(where: { $0.lowercased() == wanted.lowercased() }) {
                    throw refuse("There is already a \(wanted) \(engine.place.here) that Stow doesn't use. The user can let Stow use it in the Stow window. Nothing has moved.")
                }
                throw refuse("You have no folder named \(wanted). Your folders are \(names.joined(separator: ", ")). Nothing has moved.")
            }
            return (file: file, folder: name)
        }
        if chosen.isEmpty { return Reply(moved: []) }
        let result: Engine.Result
        do { result = try engine.sort(chosen, by: .stowctl, onlyUnchanged: true) } catch { throw refuse("Stow can't save what it does, so it moved nothing.") }
        return Reply(note: result.moves.isEmpty ? nil : "To put this back: stowctl undo",
                     moved: result.moves.map { .init(name: $0.name, folder: $0.folder, path: $0.target.path) },
                     failed: result.failures.isEmpty ? nil : result.failures.map { .init(name: $0.file.name, folder: $0.folder, why: $0.why.localizedDescription) })
    }

    // The last sort or move from the command, not one from the window.
    private func undo() throws -> Reply {
        guard let sort = places.history.sorts.last(where: { $0.by == .stowctl && !$0.moves.isEmpty && places.engine($0.place) != nil }),
              let engine = places.engine(sort.place) else { throw refuse("There is no stowctl sort or move to put back.") }
        guard engine.prepare() != nil else { throw refuse("\(engine.problem ?? "Stow can't read this folder").") }
        guard sort.moves.contains(where: { engine.canPutBack($0, in: sort) }) else {
            throw refuse("The files from that sort are no longer where Stow put them, so there is nothing to put back.")
        }
        let result = engine.putBack(sort)
        return Reply(putBack: result.back.map { .init(name: $0.target.lastPathComponent, path: $0.target.path) },
                     failed: result.failures.isEmpty ? nil : result.failures.map { .init(name: $0.move.name, folder: $0.move.folder, why: $0.why.localizedDescription) })
    }
}
