// The menu bar item, its menu, and opening the window.

import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate, NSMenuItemValidation {
    private let places: Places
    private var window: NSWindow?
    let menu = NSMenu()
    private var item: NSStatusItem!
    private var timer: Timer?
    private let shownAtOnce = 15
    private var settingsWindow: NSWindow?
    private var helpWindow: NSWindow?
    private let settings: Settings
    private let notifier: Notifier?
    private let recentMenu = NSMenu(title: "Recent Sorts")
    private let viewMenu = NSMenu(title: "View")
    private var server: CommandServer?
    private lazy var commands = Commands(places: places)

    // Tests have no notifier: macOS gives notifications to a bundled app only.
    init(places: Places, notifier: Notifier? = nil) {
        self.places = places
        self.notifier = notifier
        settings = Settings(tool: .fromArguments(), log: places.base.log)
        super.init()
        settings.onCommand = { [weak self] in $0 ? self?.startServer() : self?.stopServer() }
        settings.onNotify = { notifier?.ask() }
        places.onAutoSort = { [weak self] sort in
            guard let self, settings.notifies, let engine = self.places.engine(sort.place) else { return }
            notifier?.tell(sort, from: engine.place)
        }
        places.onAutoSortOn = { [weak self] in if self?.settings.notifies == true { notifier?.ask() } }
        notifier?.onPutBack = { [weak self] in self?.putBack(sort: $0) }
        notifier?.onOpen = { [weak self] in self?.openWindow() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.imagePosition = .imageLeading
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        places.onChange = { [weak self] in self?.changed() }
        NSApp.mainMenu = makeMainMenu()
        updateButton()

        // Files wait 10 minutes, so one look a minute is enough. The timer also
        // catches up after sleep.
        let timer = Timer(timeInterval: min(60, max(1, places.base.settle)), target: self,
                          selector: #selector(check), userInfo: nil, repeats: true)
        timer.tolerance = timer.timeInterval / 4
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        check()
        if settings.hasCommand { startServer() }
        // `stowctl` opens Stow without its window.
        if !LoginItem.openedStow, !CommandLine.arguments.contains("--from-command") { openWindow() }
    }

    func applicationWillTerminate(_ notification: Notification) { server?.stop() }

    private func startServer() {
        guard server == nil else { return }
        try? FileManager.default.createDirectory(at: places.base.support, withIntermediateDirectories: true)
        let commands = commands
        let (result, new) = CommandServer.start(at: places.base.support.appendingPathComponent(Socket.name)) { await commands.answer($0, progress: $1) }
        server = new
        if result != .on { settings.commandFailed() }
    }

    private func stopServer() {
        server?.stop()
        server = nil
    }

    // Opening Stow again from Finder or Spotlight brings the window back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openWindow()
        return false
    }

    // Stow has a Dock icon only while its window is open.
    @objc func openWindow() {
        if window == nil {
            window = makeWindow(places)
        }
        show(window)
    }

    @objc func openSettings() {
        settingsWindow = settingsWindow ?? makeSettingsWindow(settings)
        show(settingsWindow)
    }

    @objc private func openHelp() {
        helpWindow = helpWindow ?? makeHelpWindow()
        show(helpWindow)
    }

    // The browser opens it. Stow itself never goes online.
    @objc private func openGitHub() { NSWorkspace.shared.open(URL(string: "https://github.com/ndre-dev/Stow")!) }

    private func show(_ window: NSWindow?) {
        window?.delegate = self
        NSApp.setActivationPolicy(.regular)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        if notification.object as? NSWindow === window { places.refresh() }
    }

    func windowWillClose(_ notification: Notification) {
        if notification.object as? NSWindow === window {
            window = nil      // lets go of the previews
            places.windowClosed()
        } else if notification.object as? NSWindow === settingsWindow {
            settingsWindow = nil
        } else { helpWindow = nil }
        if window == nil, settingsWindow == nil, helpWindow == nil { NSApp.setActivationPolicy(.accessory) }
    }

    private func changed() {
        updateButton()
        if window?.isVisible == true { places.refresh() }
    }

    // MARK: The menu bar of the app

    // Every button in the window has a command here, with its shortcut.
    private func makeMainMenu() -> NSMenu {
        let bar = NSMenu()
        func section(_ sub: NSMenu, _ items: [NSMenuItem]) {
            items.forEach(sub.addItem)
            let holder = NSMenuItem()
            holder.submenu = sub
            bar.addItem(holder)
        }
        func item(_ name: String, _ action: Selector, _ key: String = "", _ keys: NSEvent.ModifierFlags = .command, own: Bool = true) -> NSMenuItem {
            let item = NSMenuItem(title: name, action: action, keyEquivalent: key)
            item.keyEquivalentModifierMask = keys
            if own { item.target = self }
            return item
        }
        func system(_ name: String, _ action: Selector, _ key: String = "", _ keys: NSEvent.ModifierFlags = .command) -> NSMenuItem { item(name, action, key, keys, own: false) }

        section(NSMenu(title: "Stow"), [
            system("About Stow", #selector(NSApplication.orderFrontStandardAboutPanel(_:))), .separator(),
            item("Settings…", #selector(openSettings), ","), .separator(),
            system("Hide Stow", #selector(NSApplication.hide(_:)), "h"),
            system("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            system("Show All", #selector(NSApplication.unhideAllApplications(_:))), .separator(),
            item("Quit Stow", #selector(quit), "q"),
        ])
        let recent = NSMenuItem(title: "Recent Sorts", action: nil, keyEquivalent: "")
        recentMenu.delegate = self
        recentMenu.autoenablesItems = false
        recent.submenu = recentMenu
        section(NSMenu(title: "File"), [
            item("New Folder…", #selector(newFolder), "n"),
            item("Use Your Folders…", #selector(chooseFolders)),
            item("Folder List…", #selector(listFolders)),
            item("Tidy Another Folder…", #selector(addPlace), "n", [.command, .shift]), .separator(),
            item("Dry Run", #selector(dryRun), "r"),
            item("Check Contents", #selector(checkContents)),
            item("Sort Now", #selector(sortNow), "r", [.command, .shift]),
            recent,
            item("Put Everything Back…", #selector(putAllBack)), .separator(),
            item("Open", #selector(openFiles), "o"),
            item("Quick Look", #selector(quickLook), "y"),
            item("Show in Finder", #selector(showPicked), "r", [.command, .option]),
            item("Include in Sort", #selector(tickPicked), "t"), .separator(),
            system("Close", #selector(NSWindow.performClose(_:)), "w"),
        ])
        section(NSMenu(title: "Edit"), [
            item("Undo", #selector(undoLast), "z"),
            system("Redo", Selector(("redo:")), "z", [.command, .shift]), .separator(),
            system("Cut", #selector(NSText.cut(_:)), "x"), system("Copy", #selector(NSText.copy(_:)), "c"),
            system("Paste", #selector(NSText.paste(_:)), "v"), system("Select All", #selector(NSText.selectAll(_:)), "a"), .separator(),
            item("Find", #selector(find), "f"),
        ])
        viewMenu.delegate = self
        section(viewMenu, [])
        let windows = NSMenu(title: "Window")
        section(windows, [
            // macOS spells this one both ways.
            system(Locale.preferredLanguages.first == "en-US" ? "Minimize" : "Minimise", #selector(NSWindow.performMiniaturize(_:)), "m"),
            system("Zoom", #selector(NSWindow.performZoom(_:))), .separator(),
            item("Stow", #selector(openWindow), "0"), .separator(),
            system("Bring All to Front", #selector(NSApplication.arrangeInFront(_:))),
        ])
        NSApp.windowsMenu = windows
        let help = NSMenu(title: "Help")
        section(help, [item("Stow Help", #selector(openHelp), "?"), .separator(), item("Stow on GitHub", #selector(openGitHub))])
        NSApp.helpMenu = help
        return bar
    }

    // The places have Command-1 to Command-9.
    private func fillViewMenu() {
        viewMenu.removeAllItems()
        for (index, place) in places.all.enumerated() {
            let item = NSMenuItem(title: place.name, action: #selector(showPlace), keyEquivalent: index < 9 ? "\(index + 1)" : "")
            item.target = self
            item.representedObject = place.id
            item.state = place.id == places.current ? .on : .off
            viewMenu.addItem(item)
        }
        viewMenu.addItem(.separator())
        let all = NSMenuItem(title: "Show All Files", action: #selector(showAllFiles), keyEquivalent: "")
        all.target = self
        viewMenu.addItem(all)
        let sidebar = NSMenuItem(title: places.showsSidebar ? "Hide Sidebar" : "Show Sidebar", action: #selector(toggleSidebar), keyEquivalent: "s")
        sidebar.keyEquivalentModifierMask = [.command, .control]
        sidebar.target = self
        viewMenu.addItem(sidebar)
        viewMenu.addItem(.separator())
        let full = NSMenuItem(title: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        full.keyEquivalentModifierMask = [.command, .control]
        viewMenu.addItem(full)
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        let board = places.board
        let isOpen = places.isWelcomed && window?.isKeyWindow == true && !board.hasSheet
        switch item.action {
        case #selector(newFolder), #selector(chooseFolders), #selector(listFolders): return isOpen && board.canAddFolder
        case #selector(putAllBack): return isOpen && board.canPutAllBack
        case #selector(addPlace), #selector(showPlace): return places.isWelcomed && !board.hasSheet
        case #selector(dryRun): return isOpen && !board.isReading && board.looseCount > 0
        case #selector(sortNow): return isOpen && board.phase == .start && board.looseCount > 0
        case #selector(checkContents): return isOpen && board.phase == .dryRun && !board.toLook.isEmpty
        case #selector(openFiles), #selector(quickLook), #selector(showPicked): return isOpen && !board.pickedURLs.isEmpty
        case #selector(tickPicked):
            let boxes = board.pickedBoxes
            item.state = boxes.isEmpty || !boxes.contains(true) ? .off : boxes.contains(false) ? .mixed : .on
            return isOpen && !boxes.isEmpty
        case #selector(showAllFiles): return isOpen && board.phase == .dryRun && board.selection != nil
        case #selector(find): return isOpen && board.trouble == nil
        case #selector(undoLast):
            if let text = editor {
                item.title = "Undo"
                return text.undoManager?.canUndo == true
            }
            let size = isOpen ? board.undoSize : nil
            item.title = size.map { "Undo Sort of \(counted($0.files).capitalized)" } ?? "Undo Sort"
            return size != nil
        default: return true
        }
    }

    // The text field that you type in, if there is one.
    private var editor: NSTextView? { NSApp.keyWindow?.firstResponder as? NSTextView }

    @objc private func chooseFolders() { places.board.isChoosing = true }
    @objc private func listFolders() { places.board.isListing = true }
    @objc private func putAllBack() { places.board.isPuttingBack = true }
    @objc private func newFolder() { places.board.edited = EditedFolder(folder: nil) }
    @objc private func addPlace() { openWindow(); places.isAdding = true }
    @objc private func dryRun() { places.board.start(thenSort: false) }
    @objc private func sortNow() { places.board.start(thenSort: true) }
    @objc private func checkContents() { places.board.lookInside() }
    @objc private func openFiles() { places.board.open(places.board.picked) }
    @objc private func quickLook() { places.board.toggleQuickLook() }
    @objc private func showPicked() { NSWorkspace.shared.activateFileViewerSelecting(places.board.pickedURLs) }
    @objc private func tickPicked() { places.board.tickPicked() }
    @objc private func showAllFiles() { places.board.select(nil) }
    @objc private func toggleSidebar() { openWindow(); places.showsSidebar.toggle() }
    @objc private func find() { places.board.isSearching = true }
    // An old sort is easy to forget, so Stow asks before it puts those files back.
    @objc private func undoLast() {
        if let editor { return editor.undoManager?.undo() ?? () }
        guard let size = places.board.undoSize else { return }
        if Date().timeIntervalSince(size.date) > 60 * 60 {
            let alert = NSAlert()
            alert.messageText = "Put \(counted(size.files)) back \(places.board.place.isDesktop ? "on your Desktop" : "in \(places.board.place.name)")?"
            alert.informativeText = "You sorted \(size.files == 1 ? "it" : "them") \(when(size.date))."
            alert.addButton(withTitle: "Put Back")
            alert.addButton(withTitle: "Cancel")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
        }
        places.board.undo()
    }
    @objc private func showPlace(_ sender: NSMenuItem) {
        openWindow()
        if let id = sender.representedObject as? String { places.select(id) }
    }

    // Auto-sort ends with Stow, and closing the window is often what you want.
    @objc private func quit() {
        let key = "quits without asking"
        guard places.all.contains(where: { $0.autoSort != .off }), !UserDefaults.standard.bool(forKey: key) else { return NSApp.terminate(nil) }
        let alert = NSAlert()
        alert.messageText = "Quit Stow and stop auto-sort?"
        alert.informativeText = "Auto-sort works only while Stow is open. You can close the window and keep Stow in the menu bar."
        alert.addButton(withTitle: "Keep in Menu Bar")
        alert.addButton(withTitle: "Quit")
        alert.showsSuppressionButton = true
        NSApp.activate()
        let answer = alert.runModal()
        if answer == .alertFirstButtonReturn { return [window, settingsWindow, helpWindow].forEach { $0?.close() } }
        if alert.suppressionButton?.state == .on { UserDefaults.standard.set(true, forKey: key) }
        NSApp.terminate(nil)
    }

    @objc private func check() {
        settings.checkCommand()
        Task { await places.check() }
    }

    private func updateButton() {
        let count = places.list.reduce(0) { $0 + ($1.memory?.suggestions.count ?? 0) }
        let symbol = places.list.contains { $0.problem != nil } ? "exclamationmark.triangle" : count > 0 ? "tray.full" : "tray"
        item.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Stow")
        item.button?.title = count > 0 ? " \(count)" : ""
    }

    func menuDidClose(_ menu: NSMenu) {
        if menu === self.menu { places.list.forEach { $0.sawDamage() } }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === viewMenu { return fillViewMenu() }
        menu.removeAllItems()
        if menu === recentMenu { return addRecent(to: menu) }
        add("Open Stow", #selector(openWindow))
        menu.addItem(.separator())
        let engines = places.isWelcomed ? places.list : []
        var problems: [String] = []
        for problem in engines.compactMap(\.problem) where !problems.contains(problem) { problems.append(problem) }
        problems.forEach(addNote)
        if engines.contains(where: { $0.trouble == .denied }) { add("Open Privacy Settings…", #selector(showPrivacySettings)) }
        if !problems.isEmpty { menu.addItem(.separator()) }

        addSuggestions(engines)
        menu.addItem(.separator())
        let recent = NSMenuItem(title: "Recent Sorts", action: nil, keyEquivalent: "")
        let list = NSMenu()
        list.autoenablesItems = false
        addRecent(to: list)
        recent.submenu = list
        menu.addItem(recent)
        menu.addItem(.separator())
        add("Settings…", #selector(openSettings))
        add("Quit Stow", #selector(quit))
    }

    // One list for each place. With one place there is no heading.
    private func addSuggestions(_ engines: [Engine]) {
        let waiting = engines.filter { $0.memory?.suggestions.isEmpty == false }
        if waiting.isEmpty { return addNote("Nothing to sort") }
        for engine in waiting {
            if engines.count > 1 { addNote(engine.place.name) }
            let suggestions = engine.memory?.suggestions ?? []
            for suggestion in suggestions.prefix(shownAtOnce) {
                let row = NSMenuItem(title: "\(short(suggestion.name))\(suggestion.folder.map { " to \($0)" } ?? ", unsure")", action: nil, keyEquivalent: "")
                let choices = NSMenu()
                choices.autoenablesItems = false
                func choice(_ folder: String? = nil) -> Choice { Choice(engine, suggestion.id, folder: folder, url: engine.paths.source.appendingPathComponent(suggestion.name)) }
                if let folder = suggestion.folder {
                    add("Move to \(folder)", #selector(accept), to: choices, choice(folder))
                } else {
                    // Stow could not choose, so you do.
                    let folders = (try? engine.destinations()) ?? []
                    for folder in folders { add("Move to \(folder)", #selector(accept), to: choices, choice(folder)) }
                }
                add(engine.place.leave, #selector(reject), to: choices, choice())
                choices.addItem(.separator())
                add("Show in Finder", #selector(showInFinder), to: choices, choice())
                row.submenu = choices
                menu.addItem(row)
            }
            if suggestions.count > shownAtOnce { addNote("\(suggestions.count - shownAtOnce) more") }
        }
    }

    // The last sorts, whoever asked for them. Each one can be put back whole or
    // file by file.
    private func addRecent(to menu: NSMenu) {
        let recent = places.recentSorts(most: 10)
        if recent.isEmpty { return addNote("No sorts to put back", to: menu) }
        for (engine, sort, moves) in recent {
            let entry = NSMenuItem(title: "\(counted(moves.count)) from \(engine.place.name), \(when(sort.date))", action: nil, keyEquivalent: "")
            let files = NSMenu()
            files.autoenablesItems = false
            if sort.by != .you { addNote(sort.by == .autoSort ? "Moved by auto-sort" : "Moved by stowctl", to: files) }
            add(moves.count == 1 ? "Put Back" : "Put All Back", #selector(putBack), to: files, Choice(engine, 0, sort: sort.id, url: engine.url(of: moves[0], in: sort)))
            files.addItem(.separator())
            for move in moves.prefix(shownAtOnce) {
                let row = NSMenuItem(title: "\(short(move.name)) to \(move.folder)", action: nil, keyEquivalent: "")
                let choices = NSMenu()
                choices.autoenablesItems = false
                let choice = Choice(engine, move.id, sort: sort.id, url: engine.url(of: move, in: sort))
                add("Put Back", #selector(putBack), to: choices, choice)
                add("Show in Finder", #selector(showInFinder), to: choices, choice)
                row.submenu = choices
                files.addItem(row)
            }
            if moves.count > shownAtOnce { addNote("\(moves.count - shownAtOnce) more", to: files) }
            entry.submenu = files
            menu.addItem(entry)
        }
    }

    private func when(_ date: Date) -> String {
        let words = DateFormatter()
        words.dateStyle = .medium
        words.timeStyle = .short
        words.doesRelativeDateFormatting = true
        let text = words.string(from: date)
        return text.prefix(1).lowercased() + text.dropFirst()
    }

    // What a menu item acts on. A file's id is only unique within one place.
    @MainActor
    private final class Choice {
        let engine: Engine
        let id: UInt64
        let folder: String?
        let url: URL
        let sort: String?
        init(_ engine: Engine, _ id: UInt64, folder: String? = nil, sort: String? = nil, url: URL) {
            (self.engine, self.id, self.folder, self.sort, self.url) = (engine, id, folder, sort, url)
        }
    }

    private func addNote(_ title: String) { addNote(title, to: menu) }
    private func addNote(_ title: String, to menu: NSMenu) {
        let note = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        note.isEnabled = false
        menu.addItem(note)
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to target: NSMenu? = nil, _ choice: Choice? = nil) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        entry.representedObject = choice
        (target ?? menu).addItem(entry)
        return entry
    }

    private func short(_ name: String) -> String {
        name.count <= 44 ? name : "\(name.prefix(26))…\(name.suffix(16))"
    }

    @objc private func accept(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? Choice, let folder = choice.folder else { return }
        do { try choice.engine.accept(choice.id, in: folder) } catch { report("Couldn't move the file", [error]) }
    }

    @objc private func reject(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? Choice else { return }
        choice.engine.reject(choice.id)
    }

    // The files stay where they were put back. Auto-sort does not take them again.
    @objc private func putBack(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? Choice, let sort = choice.sort else { return }
        putBack(sort: sort, only: choice.id == 0 ? nil : choice.id)
    }

    private func putBack(sort id: String, only file: UInt64? = nil) {
        let errors = places.putBack(id, only: file)
        if !errors.isEmpty { report(errors.count == 1 ? "Couldn't put the file back" : "Couldn't put \(errors.count) files back", errors) }
    }

    @objc private func showInFinder(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? Choice else { return }
        NSWorkspace.shared.activateFileViewerSelecting([choice.url])
    }

    private func report(_ title: String, _ errors: [Error]) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = errors.prefix(3).map(\.localizedDescription).joined(separator: "\n")
        NSApp.activate()
        alert.runModal()
    }

    @objc private func showPrivacySettings() { openPrivacySettings() }
}
