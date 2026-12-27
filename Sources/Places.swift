// The folders Stow tidies. Each one has its own engine, memory and window state.
// They share your folder list and the log.

import Foundation
import Observation

enum PlaceError: LocalizedError {
    case refused(String)
    var errorDescription: String? { if case .refused(let why) = self { why } else { nil } }
}

@MainActor
@Observable
final class Places {
    private(set) var all: [Place] = []
    private(set) var current = Place.desktopID       // the one in the window
    // Stow looks at no folder until a new person has read what it does.
    private(set) var isWelcomed: Bool

    var isAdding = false          // the panel for another folder is open
    var showsSidebar: Bool { didSet { defaults.set(!showsSidebar, forKey: "hidesSidebar") } }
    let base: Paths
    let history: History
    @ObservationIgnored var onAutoSort: (Sorted) -> Void = { _ in }
    @ObservationIgnored var onAutoSortOn: () -> Void = {}
    @ObservationIgnored var onChange: () -> Void = {}
    @ObservationIgnored private var engines: [String: Engine] = [:]
    @ObservationIgnored private var boards: [String: Board] = [:]
    @ObservationIgnored private var checking = false
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let choose: Engine.Chooser

    init(base: Paths, defaults: UserDefaults = .standard, choose: @escaping Engine.Chooser) {
        self.base = base
        history = History(file: base.history)
        self.defaults = defaults
        self.choose = choose
        showsSidebar = !defaults.bool(forKey: "hidesSidebar")
        // Anyone who has a folder list has used Stow before.
        isWelcomed = defaults.bool(forKey: "welcomed") || FileManager.default.fileExists(atPath: base.folders.path)
        for place in load() { open(place) }
    }

    func welcome() {
        defaults.set(true, forKey: "welcomed")
        isWelcomed = true
        board.refresh()
        Task { await check() }
    }

    var list: [Engine] { all.compactMap { engines[$0.id] } }
    func engine(_ id: String) -> Engine? { engines[id] }
    var board: Board { board(current) }

    func board(_ id: String) -> Board {
        if let board = boards[id] { return board }
        let board = Board(engine: engines[id]!, defaults: defaults)
        board.onFoldersChange = { [weak self] isBreaking in self?.foldersChanged(by: id, isBreaking) }
        board.here = { [weak self] in self?.foldersHere(id) ?? [] }
        boards[id] = board
        return board
    }

    func select(_ id: String) {
        guard engines[id] != nil else { return }
        current = id
        board.refresh()
    }

    func change(_ id: String, _ edit: (inout Place) -> Void) {
        guard let engine = engines[id] else { return }
        let wasOff = engine.place.autoSort == .off
        edit(&engine.place)
        if wasOff, engine.place.autoSort != .off { onAutoSortOn() }
        boards[id]?.refresh()
        Task { await check() }
    }

    // One place at a time, so the model gets one question at a time.
    func check(now: Date? = nil) async {
        guard isWelcomed, !checking else { return }
        checking = true
        defer { checking = false }
        for engine in list { await engine.check(now: now ?? Date()) }
    }

    func refresh() { if isWelcomed { board.refresh() } }

    // Auto-sort skips the files of an open dry run. It must not do so for days
    // because you closed the window.
    func windowClosed() {
        for board in boards.values where board.place.autoSort != .off && board.phase == .dryRun { board.reset() }
    }

    // MARK: Putting back

    // The newest first, without the files that are no longer there.
    func recentSorts(most: Int) -> [(engine: Engine, sort: Sorted, moves: [Move])] {
        var found: [(Engine, Sorted, [Move])] = []
        for sort in history.sorts.reversed() where found.count < most {
            guard let engine = engines[sort.place] else { continue }
            let moves = sort.moves.filter { engine.canPutBack($0, in: sort) }
            if !moves.isEmpty { found.append((engine, sort, moves)) }
        }
        return found
    }

    func putBack(_ id: String, only file: UInt64? = nil) -> [Error] {
        guard let sort = history.sorts.last(where: { $0.id == id }), let engine = engines[sort.place] else { return [] }
        let failures = engine.putBack(sort, only: file).failures.map(\.why)
        // The screen after a sort would still count these files as moved.
        if let board = boards[sort.place], board.phase == .sorted { board.reset() }
        return failures
    }

    // MARK: Adding and removing

    func add(_ url: URL) throws {
        let url = url.resolvingSymlinksInPath().standardizedFileURL
        if let why = refusal(url) { throw PlaceError.refused(why) }
        let place = Place(id: UUID().uuidString, path: url.path)
        open(place)
        save()
        select(place.id)
        Task { await check() }
    }

    // An open dry run stays as it is, and can use the new folder.
    func addFolder(_ folder: Folder) throws {
        guard let list = try? loadFolders(from: base.folders) else { throw PlaceError.refused("folders.json has a mistake in it.") }
        guard folder.isUsable else { throw PlaceError.refused("Use a name without / or : that doesn't start with a dot.") }
        if (list.map(\.name) + ruleFolderNames).contains(where: { $0.lowercased() == folder.name.lowercased() }) {
            throw PlaceError.refused("You already have a folder with this name.")
        }
        try saveFolders(list + [folder], to: base.folders)
        boards.values.forEach { $0.refresh() }
    }

    // For a folder that was moved or renamed. Its settings and memory stay.
    func relocate(_ id: String, to url: URL) throws {
        guard id != Place.desktopID, let engine = engines[id], let index = all.firstIndex(where: { $0.id == id }) else { return }
        let url = url.resolvingSymlinksInPath().standardizedFileURL
        if let why = refusal(url, except: id) { throw PlaceError.refused(why) }
        boards[id]?.cancel()
        engine.stop()
        boards[id] = nil
        var place = engine.place
        place.path = url.path
        all[index] = place
        engines[id] = makeEngine(place)
        save()
        select(id)
        Task { await check() }
    }

    // Your files stay where they are. Stow only forgets the place.
    func remove(_ id: String) {
        guard id != Place.desktopID, let engine = engines[id] else { return }
        boards[id]?.cancel()
        engine.retire()
        history.forget(place: id)
        engines[id] = nil
        boards[id] = nil
        all.removeAll { $0.id == id }
        save()
        select(Place.desktopID)
        onChange()
    }

    // The folders inside a place, for you to choose from. The ones that Stow made
    // and still uses are not among them.
    struct FolderHere: Identifiable, Equatable {
        let name: String
        let inside: Int
        let refusal: String?       // why Stow can't use it
        var id: String { name }
    }

    func foldersHere(_ id: String) -> [FolderHere] {
        guard let engine = engines[id] else { return [] }
        let source = engine.paths.source, disk = FileManager.default
        let names = ((try? disk.contentsOfDirectory(atPath: source.path)) ?? []).filter { !$0.hasPrefix(".") }
        let stows = Set(((try? engine.destinations()) ?? []).filter { engine.standing(of: $0) == .made }.map { $0.lowercased() })
        return names.sorted { $0.localizedStandardCompare($1) == .orderedAscending }.compactMap { name in
            let url = source.appendingPathComponent(name)
            let values = try? url.resourceValues(forKeys: [.isPackageKey, .isHiddenKey])
            guard isFolder(url), !stows.contains(name.lowercased()), values?.isPackage != true, values?.isHidden != true else { return nil }
            let path = url.resolvingSymlinksInPath().path
            let refusal: String? = if all.contains(where: { $0.url.resolvingSymlinksInPath().path == path }) { "Stow tidies this folder" }
                else if disk.fileExists(atPath: url.appendingPathComponent(".git").path) { "A code project" }
                else if !Folder(name: name, description: "").isUsable { "Stow can't use this name" }
                else if !disk.isWritableFile(atPath: url.path) { "You can't change this folder" }
                else { nil }
            return FolderHere(name: name, inside: visibleNames(in: url).count, refusal: refusal)
        }
    }

    // Folders where moving loose files would break something.
    private func refusal(_ url: URL, except id: String? = nil) -> String? {
        let all = all.filter { $0.id != id }
        let home = FileManager.default.homeDirectoryForCurrentUser.resolvingSymlinksInPath().path
        func isIn(_ parent: String) -> Bool { url.path == parent || url.path.hasPrefix(parent + "/") }
        if all.contains(where: { $0.url.resolvingSymlinksInPath().path == url.path }) { return "Stow already tidies this folder." }
        if engines.values.contains(where: { engine in
            engine.place.id != id && ((try? engine.destinations()) ?? []).contains { [.yours, .made].contains(engine.standing(of: $0)) && isIn(engine.directory(for: $0).resolvingSymlinksInPath().path) }
        }) {
            return "Stow puts files in this folder."
        }
        // iCloud Drive is inside Library, and is fine.
        let system = ["/Applications", "/Library", "/System", "/private", "/usr", "/bin", "/sbin", "/opt", home + "/Applications"]
        let library = isIn(home + "/Library") && !isIn(home + "/Library/Mobile Documents/com~apple~CloudDocs")
        if system.contains(where: isIn) || library { return "macOS or your apps need the files in this folder." }
        let values = try? url.resourceValues(forKeys: [.isPackageKey, .isVolumeKey, .volumeSupportsExclusiveRenamingKey, .volumeSupportsPersistentIDsKey])
        if url.path == home || values?.isVolume == true { return "Choose a folder inside this one." }
        if values?.isPackage == true { return "This is an app or a document, not a folder." }
        // Any folder inside a project counts too.
        var folder = url
        while folder.path.count > 1, folder.path != home {
            if FileManager.default.fileExists(atPath: folder.appendingPathComponent(".git").path) { return "This is a code project. Moving its files would break it." }
            folder.deleteLastPathComponent()
        }
        guard values?.volumeSupportsExclusiveRenaming == true, values?.volumeSupportsPersistentIDs == true else { return "Stow can't move files safely on this disk." }
        return nil
    }

    // MARK: Keeping

    private func open(_ place: Place) {
        engines[place.id] = makeEngine(place)
        all.append(place)
    }

    private func makeEngine(_ place: Place) -> Engine {
        let engine = Engine(paths: base.with(place), place: place, history: history, choose: choose)
        engine.onAutoSort = { [weak self] in self?.onAutoSort($0) }
        engine.onChange = { [weak self] in self?.onChange() }
        engine.breadth = { [defaults] in Breadth.saved(defaults) }
        engine.onPlaceChange = { [weak self] new in
            guard let self, let index = all.firstIndex(where: { $0.id == new.id }) else { return }
            all[index] = new
            save()
        }
        return engine
    }

    // With a missing or damaged file, Stow tidies the Desktop only and asks
    // before it moves anything.
    private func load() -> [Place] {
        let desktop = Place(id: Place.desktopID, path: base.source.path)
        guard let data = try? Data(contentsOf: base.places) else { return [desktop] }
        guard let saved = try? JSONDecoder().decode([Place].self, from: data) else {
            let aside = base.support.appendingPathComponent("places-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: base.places, to: aside)
            return [desktop]
        }
        var seen: Set<String> = []
        let good = saved.filter { ($0.isDesktop ? $0.path == desktop.path : true) && seen.insert($0.id).inserted }
        return good.contains(where: \.isDesktop) ? good : [desktop] + good
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try? FileManager.default.createDirectory(at: base.support, withIntermediateDirectories: true)
        try? encoder.encode(all).write(to: base.places, options: .atomic)
    }

    // A dry run in another place can point at a folder that is gone now.
    private func foldersChanged(by id: String, _ isBreaking: Bool) {
        for (other, board) in boards where other != id {
            if isBreaking, board.isReading || board.phase == .dryRun { board.cancel() } else { board.refresh() }
        }
    }
}
