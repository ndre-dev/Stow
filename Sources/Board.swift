// The state behind the window for one place: its loose files, where each one
// would go, and what happened after a sort. Screen.swift turns it into words.

import AppKit
import Observation

// Why a file stays, or how it was sorted.
enum Reason: String {
    case byType = "Sorted by file type"
    case unsure = "Unsure"
    case vagueName = "Unsure from the name"
    case noFit = "No folder fits"
    case taken = "You already have a folder with this name"
    case notReady = "Model not ready"
    case empty = "Empty file"
    case changing = "Still changing"
    case leftBefore = "You kept this here"
    case yourChoice = "Your choice"
    case failed = "Couldn't move"
}

struct BoardFile: Identifiable, Equatable {
    let file: LooseFile
    var isRead = false
    var needsLook = false        // a quick check left it, so a full one can still help
    var folder: String?          // nil means it stays where it is
    var ticked = false
    var reason: Reason?
    var found: (folder: String?, reason: Reason?) = (nil, nil)     // before the slider
    var isChosen = false         // you chose where it goes, so the slider leaves it
    var isUnticked = false       // at every step
    var wasLeft = false          // you kept it here before
    var clash = ""               // why Stow can't use its folder
    var about = ""               // the model's sentence. Never write it to a file
    var id: UInt64 { file.id }
    var name: String { file.name }

    static func == (a: Self, b: Self) -> Bool {
        a.file == b.file && a.isRead == b.isRead && a.needsLook == b.needsLook && a.folder == b.folder && a.ticked == b.ticked
            && a.reason == b.reason && a.about == b.about && a.clash == b.clash && a.found == b.found && a.isChosen == b.isChosen && a.isUnticked == b.isUnticked && a.wasLeft == b.wasLeft
    }

    // Empty when there is nothing to say yet. The window then shows the kind.
    var note: String {
        guard let reason else { return about }
        if reason == .taken { return clash }
        let explains = [.unsure, .noFit, .leftBefore].contains(reason) && !about.isEmpty
        return explains ? "\(reason.rawValue). \(about)" : reason.rawValue
    }
}

enum Selection: Hashable {
    case place
    case folder(String)          // one of yours, one by file type, or a suggested one
    case other(String)           // a folder in the place that Stow does not use
}

@MainActor
@Observable
final class Board {
    enum Phase: Equatable {
        case start
        case reading(done: Int, total: Int, thenSort: Bool)
        case dryRun
        case sorted
    }

    private(set) var phase = Phase.start {
        // Auto-sort must not move a file that you are looking at.
        didSet { engine.held = isReading || phase == .dryRun ? Set(files.map(\.id)) : [] }
    }
    private(set) var place: Place
    private(set) var folders: [Folder] = []           // for this place: yours, then the shared ones
    private(set) var shared: [Folder] = []            // the ones in folders.json
    private(set) var destinations: [String] = []      // every folder a file can go to, also by file type
    private(set) var files: [BoardFile] = []
    private(set) var looseCount = 0
    private(set) var insideCount: [String: Int] = [:]
    private(set) var made: Set<String> = []             // the destinations that are on the disk now
    private(set) var others: [Places.FolderHere] = []   // in the place, but not used by Stow
    private(set) var adopting: String?                  // the one that you want Stow to use
    private(set) var moves: [Move] = []
    private(set) var isThinking = false
    private(set) var breadth: Breadth
    private(set) var check: Check
    private(set) var ranQuick = false          // the dry run in view went by names
    private(set) var problem: String?
    private(set) var trouble: Trouble?
    private(set) var selection: Selection? = .place
    // Folders that came after the ones in your list in this run: by file type, or
    // new. They stay in the order they came, so no tile jumps.
    private(set) var extras: [String] = []
    private(set) var pinned: Set<String> = []   // the ones you made in this run show without files too
    var failures: [String] = []
    var picked: Set<UInt64> = []               // the files selected in the list
    var quickLook: URL?
    var search = ""
    var isSearching = false
    var edited: EditedFolder?                  // the folder in the sheet
    var isChoosing = false                     // the sheet with your own folders
    var isListing = false                      // the sheet with the folder list
    var isPuttingBack = false                  // the sheet that undoes everything
    var hasSheet: Bool { edited != nil || isChoosing || isListing || isPuttingBack }     // the menu commands wait for it
    var canAddFolder: Bool { !isReading && !shared.isEmpty && trouble == nil }

    @ObservationIgnored let engine: Engine
    // True when a dry run elsewhere can't go on: a folder has a new name or is gone.
    @ObservationIgnored var onFoldersChange: (Bool) -> Void = { _ in }
    @ObservationIgnored var here: () -> [Places.FolderHere] = { [] }
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private(set) var isSecondLook = false
    @ObservationIgnored private var lastSort: String?         // the sort on the screen
    @ObservationIgnored private var movedFiles: [UInt64: BoardFile] = [:]
    // Sort Now skips the 10-minute wait, but not a file that is still changing.
    @ObservationIgnored var settle: TimeInterval = 5
    @ObservationIgnored var modelIssue: () -> String? = modelProblem

    // New folders for the files that fit none.
    @ObservationIgnored var suggest: @Sendable ([Unplaced], [String]) async -> [FolderIdea]? = {
        await suggestFolders(for: $0, existing: $1)
    }
    @ObservationIgnored private var subjects: Plan?                    // the model's answer, so the slider asks once
    @ObservationIgnored private var drafts: [String: Folder] = [:]     // what goes in the new folders
    @ObservationIgnored private var thought = 0     // tells the newest request from older ones
    @ObservationIgnored private var thinking: Task<Void, Never>?
    @ObservationIgnored private let defaults: UserDefaults

    init(engine: Engine, defaults: UserDefaults = .standard) {
        self.engine = engine
        place = engine.place
        self.defaults = defaults
        breadth = Breadth.saved(defaults)
        check = Self.savedCheck(defaults)
    }

    private static func savedCheck(_ defaults: UserDefaults) -> Check {
        defaults.string(forKey: "check").flatMap(Check.init) ?? .quick
    }

    // One setting for every place, so each board reads it again in refresh().
    func setCheck(_ new: Check) {
        check = new
        defaults.set(new.rawValue, forKey: "check")
    }

    // MARK: What is where

    // Also the ones by file type, once they are there.
    var ownFolders: [String] {
        (folders.map(\.name) + ruleFolderNames.filter { folders.named($0) == nil && made.contains($0) }).filter { !extras.contains($0) }
    }
    var folderNames: [String] { ownFolders + extras }
    func files(in folder: String) -> [BoardFile] { files.filter { $0.folder == folder } }
    var staying: [BoardFile] { files.filter { $0.folder == nil } }
    var ticked: [BoardFile] { files.filter { $0.folder != nil && $0.ticked } }
    var toLook: [BoardFile] { staying.filter(\.needsLook) }
    var isReading: Bool { if case .reading = phase { true } else { false } }
    func moved(to folder: String) -> [(move: Move, file: BoardFile)] {
        moves.filter { $0.folder == folder }.compactMap { done in movedFiles[done.id].map { (done, $0) } }
    }

    // MARK: Selection

    func select(_ target: Selection?) { selection = target }

    // MARK: Files in the list

    func urls(_ ids: Set<UInt64>) -> [URL] { panel.rows.filter { ids.contains($0.id) }.map(\.preview.url) }
    var pickedURLs: [URL] { urls(picked) }
    func open(_ ids: Set<UInt64>) { urls(ids).forEach { NSWorkspace.shared.open($0) } }
    func toggleQuickLook() { quickLook = quickLook == nil ? pickedURLs.first : nil }

    // Opens the folder that a tile stands for, if it is there yet.
    func openFolder(_ target: Selection) {
        let url = switch target {
        case .place: engine.paths.source
        case .folder(let name): engine.directory(for: name)
        case .other(let name): engine.paths.source.appendingPathComponent(name)
        }
        if FileManager.default.fileExists(atPath: url.path) { NSWorkspace.shared.open(url) }
    }

    // MARK: Running

    // Reads the folder list and counts. It leaves a dry run or a result alone.
    func refresh() {
        place = engine.place
        check = Self.savedCheck(defaults)
        problem = nil
        do {
            shared = try loadFolders(from: engine.paths.folders)
            folders = try engine.folders()
            destinations = try engine.destinations()
        } catch {
            shared = []
            destinations = []
            folders = []
            problem = "folders.json has a mistake in it. Fix it, then open this window again."
        }
        do {
            let loose = try looseFiles()
            looseCount = loose.count
            trouble = nil
            if phase == .start { files = loose.map { BoardFile(file: $0) } }
        } catch {
            trouble = FileManager.default.fileExists(atPath: engine.paths.source.path) ? .denied : .missing
            if phase == .start { files = [] }
        }
        if trouble == nil, problem == nil, let gone = engine.missing.first {
            problem = "Stow can't find your folder \(gone). It has moved or has a new name. Choose your folders again."
        }
        if let issue = modelIssue() {
            problem = problem ?? "\(issue). Stow can still sort by type."
        }
        insideCount = [:]
        made = []
        for name in destinations where isFolder(engine.directory(for: name)) {
            made.insert(name)
            insideCount[name] = visibleNames(in: engine.directory(for: name)).count
        }
        others = trouble == nil ? here().filter { place.yours.named($0.name) == nil } : []
        if case .other(let name) = selection, !others.contains(where: { $0.name == name }) { selection = phase == .dryRun ? nil : .place }
        if case .folder(let name) = selection, !folderNames.contains(name) { selection = phase == .dryRun ? nil : .place }
    }

    private func looseFiles() throws -> [LooseFile] {
        try listFiles(engine.paths.source).filter(\.sortable)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func start(thenSort: Bool) {
        guard !isReading, trouble == nil else { return }
        task = Task { await read(thenSort: thenSort) }
    }

    // Reads what is in the files that a quick check left. The rest of the dry
    // run stays as it is.
    func lookInside() {
        guard phase == .dryRun, !toLook.isEmpty else { return }
        thought += 1          // an answer that is on its way is out of date
        task?.cancel()
        task = Task { await readRest() }
    }

    func readRest() async {
        let chosen = Set(toLook.map(\.id))
        guard phase == .dryRun, !chosen.isEmpty else { return }
        forgetPlans()         // the files without a folder are about to change
        isSecondLook = true
        selection = .place
        await readFiles(chosen, .full, thenSort: false)
        if Task.isCancelled { return }
        ranQuick = false
        await endSecondLook()
    }

    private func endSecondLook() async {
        isSecondLook = false
        phase = .dryRun
        selection = nil
        subjects = nil
        await think()
    }

    // Cancel on a second look goes back to the dry run, with what Stow found.
    func cancel() {
        task?.cancel()
        guard isSecondLook else { return reset() }
        task = Task { await endSecondLook() }
    }

    func reset() {
        phase = .start
        isSecondLook = false
        ranQuick = false
        forgetPlans()
        drafts = [:]
        pinned = []
        extras = []
        files = []
        moves = []
        movedFiles = [:]
        lastSort = nil
        picked = []
        quickLook = nil
        search = ""
        failures = []
        selection = .place
        refresh()
    }

    func read(thenSort: Bool) async {
        reset()
        // The check that runs each minute may not have been here yet, such as just
        // after you let Stow use the folder.
        if engine.memory == nil { _ = engine.prepare() }
        guard engine.memory != nil, let loose = try? looseFiles() else { return }
        files = loose.map { BoardFile(file: $0) }
        for index in files.indices where !isFinished(files[index].file, now: Date(), settle: settle) {
            files[index].reason = files[index].file.size == 0 ? .empty : .changing
            files[index].found.reason = files[index].reason
            files[index].isRead = true
        }
        ranQuick = check == .quick
        await readFiles(Set(files.filter { !$0.isRead }.map(\.id)), check, thenSort: thenSort)
        // Cancel has already cleared the window.
        if Task.isCancelled { return }
        // Sort Now does what a dry run would show, so it waits for the new folders.
        if thenSort {
            await think()
            if Task.isCancelled { return }
        }
        phase = .dryRun
        selection = nil
        if thenSort { sort() } else { await think() }
    }

    private func readFiles(_ chosen: Set<UInt64>, _ check: Check, thenSort: Bool) async {
        let total = isSecondLook ? chosen.count : files.count
        var done = total - chosen.count
        // Every change draws the window again. With thousands of files that takes
        // longer than the answers, so show them ten times a second.
        var files = files, new: [String] = [], shown = Date.distantPast
        let at = Dictionary(files.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        func present() {
            self.files = files
            new.forEach(show)
            new = []
            shown = Date()
            phase = .reading(done: done, total: total, thenSort: thenSort)
        }
        phase = .reading(done: done, total: total, thenSort: thenSort)
        let engine = engine, folders = folders
        await threeAtOnce(files.filter { chosen.contains($0.id) }.map(\.file), { file in
            await engine.look(file, folders, check)
        }, then: { file, result in
            guard let index = at[file.id] else { return }
            let (answer, byRule) = result
            let left = engine.memory?.kept?.contains(file.id) == true
            files[index].isRead = true
            files[index].needsLook = false
            files[index].wasLeft = left
            files[index].isUnticked = left
            switch answer {
            case .folder(let name, let about):
                files[index].folder = name
                files[index].ticked = !left
                files[index].about = about
                files[index].reason = left ? .leftBefore : byRule ? .byType : nil
                new.append(name)
            case .unsure(let about):
                // With a reason of its own, a look inside would not help.
                let isVague = check == .quick && about.isEmpty
                files[index].reason = isVague ? .vagueName : .unsure
                files[index].about = about
                files[index].needsLook = isVague
            case .noFit(let about):
                files[index].reason = .noFit
                files[index].about = about
                files[index].needsLook = check == .quick
            case .taken(let why):
                files[index].reason = .taken
                files[index].clash = why
            case .tryLater: files[index].reason = .notReady
            }
            files[index].found = (files[index].folder, files[index].reason)
            done += 1
            if Date().timeIntervalSince(shown) >= 0.1 { present() }
        })
        // Cancel has already cleared the window, or keeps what is found.
        if Task.isCancelled, !isSecondLook { return }
        present()
    }

    private func show(_ folder: String) {
        if !folderNames.contains(folder) { extras.append(folder) }
    }

    // MARK: The slider

    // Where files go at one step, when that is not where Stow first put them.
    struct Plan: Equatable { var folder: [UInt64: String] = [:]; var new: [Folder] = [] }

    // Works out the new folders for this step. The dry run stays usable, and the old
    // folders stay in view until the new ones are ready.
    private func think() async {
        let mine = thought
        guard phase == .dryRun || isReading else { return }
        if let known = plan(for: breadth) { return show(known) }
        isThinking = true
        let found = await suggest(unplaced, folders.map(\.name))
        // A newer request, a cancel or a sort makes this answer out of date.
        guard mine == thought, phase == .dryRun || isReading else { return }
        var plan = Plan()
        // Never two folders with one name.
        var names = Set((folders.map(\.name) + others.map(\.name) + destinations).map { $0.lowercased() })
        let waiting = Set(unplaced.map(\.id))
        for idea in found ?? [] {
            let ids = idea.files.filter(waiting.contains)
            guard !ids.isEmpty, names.insert(idea.folder.name.lowercased()).inserted else { continue }
            plan.new.append(idea.folder)
            ids.forEach { plan.folder[$0] = idea.folder.name }
        }
        if found != nil { subjects = plan }
        show(breadth == .specific ? narrow(plan) : plan)
    }

    // Nil when Stow has to ask the model first. Only Balanced and Specific do, and
    // only for the files that fit no folder.
    private func plan(for step: Breadth) -> Plan? {
        if step == .broad { return broad() }
        guard let subjects = subjects ?? (unplaced.isEmpty ? Plan() : nil) else { return nil }
        return step == .specific ? narrow(subjects) : subjects
    }

    // Files in one new folder whose names share a word get a folder of their own.
    // The same goes for the files with no folder. A folder that is here stays whole.
    private func narrow(_ subjects: Plan) -> Plan {
        var plan = subjects
        let open = files.filter { !$0.isChosen && !$0.wasLeft && $0.isRead && $0.reason != .empty && $0.reason != .changing }
        let taken = Set(others.map { $0.name.lowercased() })
        var groups: [String] = []
        for (parent, own) in Dictionary(grouping: open, by: { subjects.folder[$0.id] ?? $0.found.folder ?? "" }).sorted(by: { $0.key < $1.key }) {
            guard !made.contains(parent), !isYours(parent), !ruleFolderNames.contains(parent) else { continue }
            for group in groupsByWord(own.map { ($0.id, $0.name) }, not: parent) where !taken.contains(group.name.lowercased()) {
                let known = (destinations + plan.new.map(\.name)).first { $0.lowercased() == group.name.lowercased() }
                if known == nil { plan.new.append(Folder(name: group.name, description: group.name.lowercased())) }
                group.files.forEach { plan.folder[$0] = known ?? group.name }
                groups.append(known ?? group.name)
            }
        }
        // A file that Stow was unsure about can still have the word of one group.
        for file in open where plan.folder[file.id] == nil && file.found.folder == nil {
            let fits = groups.filter { has(file.name, wordsOf: $0) }
            if fits.count == 1 { plan.folder[file.id] = fits[0] }
        }
        return plan
    }

    private func broad() -> Plan {
        var plan = Plan()
        for entry in files where !entry.isChosen && entry.reason != .empty && entry.reason != .changing {
            let found: Answer = entry.found.folder.map { .folder($0) } ?? .unsure()
            if case .folder(let name, _) = engine.widen(entry.file, found) { plan.folder[entry.id] = name }
        }
        return plan
    }

    // The files that fit no folder. The ones you kept here before stay.
    private var unplaced: [Unplaced] {
        files.filter { $0.found.reason == .noFit && !$0.isChosen && !$0.wasLeft }.map { Unplaced(id: $0.id, name: $0.name, about: $0.about) }
    }

    // Puts each file where this step has it. Your own choices stay.
    private func show(_ plan: Plan, isThinking: Bool = false) {
        for index in files.indices where !files[index].isChosen && files[index].isRead {
            let old = files[index].folder, new = plan.folder[files[index].id] ?? files[index].found.folder
            guard new != old || new == nil else { continue }
            files[index].folder = new
            files[index].ticked = new != nil && !files[index].isUnticked
            files[index].reason = new == files[index].found.folder ? files[index].found.reason : files[index].wasLeft ? .leftBefore : nil
        }
        for folder in plan.new { drafts[folder.name] = folder }
        // A folder that is in both steps keeps its place. New ones go at the end, the
        // fullest first.
        let count = Dictionary(grouping: files.compactMap(\.folder)) { $0 }.mapValues(\.count)
        extras = extras.filter { count[$0] != nil || pinned.contains($0) }
        let known = Set(folderNames)
        extras += count.keys.filter { !known.contains($0) }.sorted { (count[$1]!, $0) < (count[$0]!, $1) }
        self.isThinking = isThinking
        if case .folder(let name) = selection, !folderNames.contains(name) || (phase == .dryRun && files(in: name).isEmpty && !pinned.contains(name)) { selection = nil }
    }

    private func forgetPlans() {
        thought += 1
        thinking?.cancel()
        subjects = nil
        isThinking = false
    }

    func setBreadth(_ new: Breadth) {
        guard new != breadth else { return }
        breadth = new
        defaults.set(new.rawValue, forKey: "breadth")
        guard phase == .dryRun else { return }
        thought += 1
        thinking?.cancel()
        if let known = plan(for: new) { return show(known) }
        // What Stow knows shows at once. The folders that need the model come after.
        show(new == .specific ? narrow(Plan()) : Plan(), isThinking: true)
        thinking = Task {
            // A drag past a step should not ask for it.
            try? await Task.sleep(for: .milliseconds(250))
            if !Task.isCancelled { await think() }
        }
    }

    private func addShared(_ folder: Folder) {
        shared.append(folder)
        folders.append(folder)
        destinations.append(folder.name)
    }

    // The folders you can choose for a file: also the new ones in this run.
    var choices: [String] { destinations + extras.filter { !destinations.contains($0) } }

    // MARK: Your changes

    func setTicked(_ id: UInt64, _ ticked: Bool) {
        guard phase == .dryRun, let index = files.firstIndex(where: { $0.id == id }), files[index].folder != nil else { return }
        files[index].ticked = ticked
        files[index].isUnticked = !ticked
    }

    func setFolder(_ ids: Set<UInt64>, _ folder: String?) {
        files.map(\.id).filter(ids.contains).forEach { setFolder($0, folder) }
    }

    // The checkboxes of the files selected in the list.
    var pickedBoxes: [Bool] { phase == .dryRun ? files.filter { picked.contains($0.id) && $0.folder != nil }.map(\.ticked) : [] }
    func tickPicked() {
        let all = !pickedBoxes.contains(false)
        picked.forEach { setTicked($0, !all) }
    }

    // The file goes to the end of its new list, and stays there at every step.
    func setFolder(_ id: UInt64, _ folder: String?) {
        guard phase == .dryRun, let index = files.firstIndex(where: { $0.id == id }) else { return }
        var entry = files.remove(at: index)
        entry.folder = folder
        entry.ticked = folder != nil
        entry.isUnticked = false
        entry.isChosen = true
        entry.reason = folder == nil ? .yourChoice : nil
        entry.needsLook = false
        files.append(entry)
        if let folder { show(folder) }
    }

    // For a new folder that you don't want. Its files stay.
    func leaveOut(_ folder: String) {
        setFolder(Set(files(in: folder).map(\.id)), nil)
        pinned.remove(folder)
        selection = nil
    }

    // MARK: Sorting

    func sort() {
        guard phase == .dryRun else { return }
        forgetPlans()
        let chosen = ticked
        engine.add(Set(chosen.compactMap(\.folder)).sorted().compactMap { name in folders.named(name) == nil ? drafts[name] : nil })
        engine.keep(files.filter { ($0.folder != nil && !$0.ticked) || $0.reason == .yourChoice }.map(\.id))
        if !chosen.isEmpty {
            do {
                let result = try engine.sort(chosen.compactMap { entry in entry.folder.map { (entry.file, $0) } }, by: .you)
                lastSort = result.sort
                moves = result.moves
                failures = result.failures.map(\.why.localizedDescription)
            } catch {
                failures = ["Stow can't save what it does, so it moved nothing."]
            }
        }
        let done = Set(moves.map(\.id))
        for entry in chosen where done.contains(entry.id) { movedFiles[entry.id] = entry }
        picked = []
        search = ""
        files.removeAll { movedFiles[$0.id] != nil }
        for index in files.indices where files[index].folder != nil {
            files[index].reason = files[index].ticked ? .failed : .yourChoice
            files[index].folder = nil
        }
        phase = .sorted
        selection = files.isEmpty ? folderNames.first { !moved(to: $0).isEmpty }.map(Selection.folder) ?? .place : .place
        refresh()
    }

    // After a sort, that one. On the start screen, the last one you did here.
    private var undoable: Sorted? {
        switch phase {
        case .start: engine.history.sorts.last { sort in sort.place == place.id && sort.by == .you && sort.moves.contains { engine.canPutBack($0, in: sort) } }
        case .sorted: engine.history.sorts.last { $0.id == lastSort }
        case .reading, .dryRun: nil
        }
    }
    var canUndo: Bool { undoable != nil }

    // How many files an undo would put back, and when they were sorted.
    var undoSize: (files: Int, date: Date)? {
        undoable.map { sort in (sort.moves.count { engine.canPutBack($0, in: sort) }, sort.date) }
    }

    func undo() {
        guard let sort = undoable else { return }
        let problems = engine.putBack(sort).failures.map(\.why.localizedDescription)
        reset()
        failures = problems
    }

    // MARK: Editing folders

    // The folders that were here before Stow. They belong to this place only.
    func use(_ yours: [Folder]) {
        guard yours != place.yours else { return }
        engine.use(yours)
        reset()
    }

    // What Stow would put in a folder of yours. You can change it later.
    func proposal(for name: String) async -> Folder {
        // You have already said what goes in a folder with this name.
        if let same = shared.named(name) { return Folder(name: name, description: same.description, imagesOnly: same.imagesOnly, isYours: true) }
        let about = await describeFolder(name, holding: visibleNames(in: engine.paths.source.appendingPathComponent(name)))
        return Folder(name: name, description: about, isYours: true)
    }

    func canAdopt(_ name: String) -> Bool {
        adopting == nil && phase == .start && others.contains { $0.name == name && $0.refusal == nil }
    }

    // Lets Stow use one more folder that is already there.
    func adopt(_ name: String) async {
        guard canAdopt(name) else { return }
        adopting = name
        let folder = await proposal(for: name)
        adopting = nil
        // You can start a run or stop using the place while Stow looks.
        guard canAdopt(name) else { return }
        use(place.yours + [folder])
        selection = .folder(name)
    }

    func save(_ folder: Folder, replacing old: String?) throws {
        if let old, let index = place.yours.firstIndex(where: { $0.name == old }) {
            var yours = place.yours
            yours[index] = Folder(name: old, description: folder.description, imagesOnly: folder.imagesOnly, isYours: true)
            use(yours)
            selection = .folder(old)
            return
        }
        if let old, shared.named(old) == nil {
            engine.add([Folder(name: old, description: folder.description, imagesOnly: folder.imagesOnly)])
            reset()
            selection = .folder(old)
            return
        }
        var list = shared
        if let old, let index = list.firstIndex(where: { $0.name == old }) {
            list[index] = folder
        } else {
            list.append(folder)
        }
        try saveFolders(list, to: engine.paths.folders)
        // A new folder changes nothing in a dry run, so it stays as it is.
        if old == nil, phase != .start { addShared(folder); pinned.insert(folder.name) } else { reset() }
        selection = .folder(folder.name)
        onFoldersChange(old != nil)
    }

    func remove(_ name: String) throws {
        if place.yours.contains(where: { $0.name == name }) { return use(place.yours.filter { $0.name != name }) }
        if shared.named(name) == nil {
            engine.place.added.removeAll { $0.name == name }
            return reset()
        }
        try saveFolders(shared.filter { $0.name != name }, to: engine.paths.folders)
        reset()
        onFoldersChange(true)
    }

    func nameProblem(_ name: String, replacing old: String?) -> String? {
        if name.isEmpty { return nil }
        if !Folder(name: name, description: "").isUsable { return "Use a name without / or : that doesn't start with a dot." }
        let taken = folders.contains { $0.name != old && $0.name.lowercased() == name.lowercased() }
        if !taken, others.contains(where: { $0.name.lowercased() == name.lowercased() }) { return "There is already a \(name) \(place.here). Let Stow use that one." }
        return taken ? "You already have a folder with this name." : nil
    }
}
