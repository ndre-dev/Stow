// The Stow window: a headline, the tiles, the side panel and the action bar.
// It is built on design-system/. Change the design there first.

import AppKit
import SwiftUI

enum Area { case tiles, list }

// Each place has its own state in the window, so a dry run in one is still there
// when you come back from another.
struct RootView: View {
    let places: Places
    @FocusState private var isInSidebar: Bool

    var body: some View {
        if places.isWelcomed {
            NavigationSplitView(columnVisibility: Binding(get: { places.showsSidebar ? .all : .detailOnly }, set: { places.showsSidebar = $0 != .detailOnly })) {
                Sidebar(places: places).focused($isInSidebar)
                    .navigationSplitViewColumnWidth(min: Token.sidebarW, ideal: Token.sidebarW, max: 280)
            } detail: {
                // The arrow keys stay in the sidebar while you look through the places.
                BoardView(places: places, board: places.board, takesFocus: !isInSidebar).id(places.current)
            }
        } else { WelcomeView { places.welcome() }.navigationTitle("Stow") }
    }
}

struct BoardView: View {
    let places: Places
    let board: Board
    let takesFocus: Bool
    @State private var panelWidth = Token.panelW
    @State private var gridWidth = Token.panelW
    @State private var showsAutoSort = false
    @State private var isFinding = false
    @State private var findProblem: String?
    @State private var previews = Previews()
    @State private var target: Selection?      // the tile under dragged files
    @State private var showsRing = false       // only after a key, never after a click
    @FocusState private var focus: Area?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if board.trouble != nil { noAccess } else {
                VStack(spacing: 0) {
                    HSplitView {
                        tiles.frame(minWidth: 380, maxWidth: .infinity, maxHeight: .infinity).layoutPriority(1)
                        SidePanel(board: board, focus: $focus) { board.edited = EditedFolder(folder: $0) }
                            .frame(minWidth: Token.panelW, idealWidth: Token.panelW, maxWidth: 560, maxHeight: .infinity)
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { panelWidth = $0 }
                    }
                    Divider()
                    ActionBar(board: board)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Token.ground)
        .environment(previews)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(places.showsSidebar ? "Hide Sidebar" : "Show Sidebar", systemImage: "sidebar.left") { withAnimation { places.showsSidebar.toggle() } }
                    .help(places.showsSidebar ? "Hide the sidebar" : "Show the sidebar")
            }
            if board.trouble == nil {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("Auto-Sort", systemImage: board.place.autoSort == .off ? "clock" : "clock.fill") { showsAutoSort = true }
                        .help("Auto-sort: \(board.place.autoSortState). Choose when Stow sorts \(board.place.name) by itself")
                        .accessibilityValue(board.place.autoSortState)
                        .popover(isPresented: $showsAutoSort, arrowEdge: .bottom) { AutoSortView(places: places, id: board.place.id) }
                    Menu("Add Folder", systemImage: "folder.badge.plus") {
                        Button("New Folder…") { board.edited = EditedFolder(folder: nil) }
                        Button("Use Your Folders…") { board.isChoosing = true }
                        Divider()
                        Button("Folder List…") { board.isListing = true }
                    }
                        .menuIndicator(.hidden)
                        .disabled(!board.canAddFolder)
                        .help("Make a new folder, use one that is already \(board.place.here), or change your folder list")
                }
                // Keeps the buttons on their own side of the line.
                ToolbarItem(placement: .primaryAction) { Color.clear.frame(width: Token.space1, height: 1).accessibilityHidden(true) }
                    .sharedBackgroundVisibility(.hidden)
                // It stands above the list that it filters, and is as wide.
                ToolbarItem(placement: .primaryAction) { SearchField(board: board).frame(width: panelWidth - 2 * Token.space4).padding(.horizontal, Token.space1) }
            }
        }
        .navigationTitle(board.place.name)
        .sheet(item: Binding(get: { board.edited }, set: { board.edited = $0 })) { FolderEditor(board: board, original: $0.folder) }
        .sheet(isPresented: Binding(get: { board.isChoosing }, set: { board.isChoosing = $0 })) { YourFolders(places: places, board: board) }
        .sheet(isPresented: Binding(get: { board.isListing }, set: { board.isListing = $0 })) { FolderList(board: board) }
        .sheet(isPresented: Binding(get: { board.isPuttingBack }, set: { board.isPuttingBack = $0 })) { PutBackAll(board: board).environment(previews) }
        // Not .defaultFocus: it sends every later change of focus back to the tiles.
        .onAppear { if takesFocus { focus = .tiles } }
        .onChange(of: focus) { showsRing = NSApp.currentEvent?.type == .keyDown }
        .onChange(of: board.phase) { old, new in phaseChanged(from: old, to: new) }
        .onChange(of: board.isThinking) { _, thinking in
            if !thinking, board.phase == .dryRun { announce(goingTo) }
        }
    }

    private func phaseChanged(from old: Board.Phase, to new: Board.Phase) {
        switch new {
        case .reading: return
        case .dryRun: focusList()
        case .start, .sorted: focus = .tiles
        }
        announce(([board.headline] + board.notices.prefix(1)).joined(separator: ". "))
    }

    // So the arrow keys and Space look through the run. The list is made again for
    // it, and SwiftUI drops a request for a view that is not there yet. So ask until
    // it is, for half a second at most.
    private func focusList() {
        Task {
            for _ in 0..<25 where board.phase == .dryRun && focus != .list {
                focus = .list
                try? await Task.sleep(for: .milliseconds(20))
            }
            if board.phase == .dryRun, focus != .list { focus = .tiles }      // no list
        }
    }

    private func announce(_ text: String) { AccessibilityNotification.Announcement(text).post() }

    // MARK: Headline and tiles

    private var header: some View {
        let notices = board.notices
        return VStack(alignment: .leading, spacing: 2) {
            Text(board.headline).font(.title.bold())
            // This line keeps its height, so the tiles never move.
            if let first = notices.first { notice(first) } else { Text(board.detail.isEmpty ? " " : board.detail).foregroundStyle(Token.muted) }
            ForEach(notices.dropFirst(), id: \.self, content: notice)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func notice(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Token.space2) {
            Image(systemName: "exclamationmark.triangle").foregroundStyle(Token.warnInk).accessibilityLabel("Warning")
            Text(text).lineLimit(1).truncationMode(.tail)
        }
        .help(text)
    }

    private var tiles: some View {
        GeometryReader { area in
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: Token.space3) {
                        header
                        if let before = board.before { beforeAndAfter(before, isWide: area.size.width >= Token.sideBySide) } else { grid }
                    }
                    .padding(Token.space5)
                    .frame(maxWidth: .infinity, minHeight: area.size.height, alignment: .topLeading)
                    // A click beside the tiles selects none of them, as in Finder.
                    .background { Color.clear.contentShape(.rect).onTapGesture { board.select(board.phase == .dryRun ? nil : .place) } }
                }
                .focusable(interactions: .edit)
                .focused($focus, equals: .tiles)
                .focusEffectDisabled()
                .onMoveCommand { direction in
                    move(direction, columns: max(1, Int((gridWidth + Token.space1) / (Token.tileMin + Token.space1))))
                    if let selection = board.selection { reader.scrollTo(selection) }
                }
            }
        }
    }

    // What is there, then what would be. Side by side when there is room for three
    // folders in a row.
    private func beforeAndAfter(_ before: Tile, isWide: Bool) -> some View {
        let layout = isWide ? AnyLayout(HStackLayout(alignment: .top, spacing: Token.space5)) : AnyLayout(VStackLayout(alignment: .leading, spacing: Token.space4))
        return layout {
            VStack(alignment: .leading, spacing: isWide ? Token.space5 : Token.space2) {
                Text("Now").font(.headline).accessibilityAddTraits(.isHeader).frame(height: Token.hit)
                BeforeView(tile: before, folders: board.foldersNow, isWide: isWide)
                    .contentShape(.rect)
                    .onTapGesture { if board.phase == .dryRun { board.select(nil) } }
                    .accessibilityAction { if board.phase == .dryRun { board.select(nil) } }
                    .help("Every loose file \(board.place.here)")
            }
            Divider()
            grid
        }
    }

    private var goingTo: String { board.goingTo == 1 ? "1 folder" : "\(board.goingTo) folders" }

    // The slider stands over the folders that it changes.
    private var afterHeading: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Token.space5) { afterTitle; Spacer(minLength: 0); slider.frame(width: Token.sliderW) }
            VStack(alignment: .leading, spacing: Token.space2) { afterTitle; slider }
        }
        .padding(.horizontal, Token.space1)
    }

    private var afterTitle: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("After").font(.headline).accessibilityAddTraits(.isHeader).frame(height: Token.hit)
            // Both lines keep their space, so the tiles never move.
            Group {
                Text(board.phase == .dryRun ? goingTo : " ").monospacedDigit().fixedSize()
                HStack(spacing: Token.space1) {
                    Text(board.phase != .dryRun ? " " : board.isThinking ? "Looking for more" : board.breadth.about).fixedSize()
                    if board.isThinking, board.phase == .dryRun { ProgressView().controlSize(.mini) }
                }
                .frame(height: 16)
            }
            .font(.subheadline).foregroundStyle(Token.muted)
        }
    }

    private var slider: some View {
        BreadthSlider(board: board).opacity(board.phase == .dryRun ? 1 : 0).disabled(board.phase != .dryRun).accessibilityHidden(board.phase != .dryRun)
    }

    private var grid: some View {
        let new = board.extras
        // A grid for each group. In one grid with sections, a tile that goes to
        // another group keeps its old picture.
        return VStack(alignment: .leading, spacing: Token.space1) {
            ForEach(board.tileGroups) { group in
                if group.id == .after { afterHeading } else { heading(group) }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: Token.tileMin), spacing: Token.space1, alignment: .top)],
                          alignment: .leading, spacing: Token.space1) {
                    ForEach(group.tiles) { tile in
                        TileView(tile: tile, isSelected: board.selection == tile.id, hasRing: hasRing(tile),
                                 isTarget: target == tile.id && canDrop(on: tile))
                            // Undo goes back to the start screen at once.
                            .animation(reduceMotion || board.phase == .start ? nil : Token.easeOut(Token.durMove), value: tile)
                            .onTapGesture {
                                focus = .tiles
                                showsRing = false
                                board.select(tile.id)
                            }
                            .simultaneousGesture(TapGesture(count: 2).onEnded { board.openFolder(tile.id) })
                            .accessibilityAction { board.select(tile.id) }
                            .accessibilityAction(named: "Open in Finder") { board.openFolder(tile.id) }
                            .dropDestination(for: FileDrag.self) { drags, _ in drop(drags, on: tile) } isTargeted: { isOver in
                                if isOver { target = tile.id } else if target == tile.id { target = nil }
                            }
                            .contextMenu {
                                if tile.id == .place {
                                    Button("Show in Finder") { board.openFolder(.place) }
                                } else if case .other(let name) = tile.id {
                                    Button("Show in Finder") { board.openFolder(tile.id) }
                                    Button("Use This Folder") { board.select(tile.id); Task { await board.adopt(name) } }.disabled(!board.canAdopt(name))
                                } else {
                                    FolderActions(board: board, name: tile.name) { board.edited = EditedFolder(folder: $0) }
                                }
                            }
                            .transition(arrival(tile, new))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { gridWidth = $0 }
        .animation(reduceMotion || board.phase == .start ? nil : Token.easeOut(Token.durMove), value: board.tiles.map(\.id))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Folders")
    }

    private func heading(_ group: TileGroup) -> some View {
        HStack(spacing: Token.space2) {
            Text(group.title).font(.headline).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if board.phase == .start, !board.others.isEmpty {
                Button(board.others.count > Board.mostOthers ? "Choose from All \(board.others.count + board.yours.count)…" : "Choose…") { board.isChoosing = true }
                    .disabled(!board.canAddFolder)
                    .help("Choose which of your folders Stow can put files into")
            }
        }
        .frame(height: Token.hit)
        .padding(.horizontal, Token.space1)
    }

    // You choose folders in a dry run only.
    private func canDrop(on tile: Tile) -> Bool { board.phase == .dryRun && tile.look != .off }

    private func drop(_ drags: [FileDrag], on tile: Tile) -> Bool {
        guard canDrop(on: tile) else { return false }
        let folder: String? = if case .folder(let name) = tile.id { name } else { nil }
        board.setFolder(Set(drags.flatMap(\.ids)), folder)
        return true
    }

    // A new folder grows into place, one after another. An old one fades.
    private func arrival(_ tile: Tile, _ new: [String]) -> AnyTransition {
        if reduceMotion { return .identity }
        let turn = Double(min(new.firstIndex(of: tile.name) ?? 0, 8))
        return .asymmetric(
            insertion: .opacity.combined(with: .scale(scale: 0.92)).animation(Token.easeOut(Token.durMove).delay(turn * Token.durStep)),
            removal: .opacity.animation(Token.easeOut(Token.durFast)))
    }

    private func hasRing(_ tile: Tile) -> Bool {
        showsRing && focus == .tiles && tile.id == (board.selection ?? .place)
    }

    private func move(_ direction: MoveCommandDirection, columns: Int) {
        showsRing = true
        let groups = board.tileGroups.map { $0.tiles.map(\.id) }
        guard let now = board.selection else { return board.select(.place) }
        let step: Step
        switch direction {
        case .left: step = .left
        case .right: step = .right
        case .up: step = .up
        case .down: step = .down
        @unknown default: return
        }
        if let next = nextTile(in: groups, from: now, step, columns: columns) { board.select(next) }
    }

    // MARK: No access

    private var noAccess: some View {
        VStack(spacing: Token.space4) {
            DesktopArt(files: []).accessibilityHidden(true)
            VStack(spacing: 2) {
                Text(board.headline).font(.title.bold())
                Text(board.detail).foregroundStyle(Token.muted)
            }
            .accessibilityElement(children: .combine)
            Group {
                if board.trouble == .denied {
                    Button("Open Privacy Settings") { openPrivacySettings() }.buttonStyle(.borderedProminent)
                } else if !board.place.isDesktop {
                    HStack {
                        Button("Stop Tidying \(board.place.name)") { stopTidying(board.place, in: places) }
                        Button("Find Folder…") { isFinding = true }.buttonStyle(.borderedProminent)
                    }
                    .fileImporter(isPresented: $isFinding, allowedContentTypes: [.folder]) { result in
                        guard case .success(let url) = result else { return }
                        do { try places.relocate(board.place.id, to: url) } catch { findProblem = error.localizedDescription }
                    }
                    .alert("Stow can't use this folder", isPresented: Binding(get: { findProblem != nil }, set: { if !$0 { findProblem = nil } })) {
                    } message: { Text(findProblem ?? "") }
                }
            }
            .controlSize(.large)
        }
    }
}

struct ActionBar: View {
    let board: Board

    var body: some View {
        HStack(spacing: Token.space2) {
            switch board.phase {
            case .start:
                Spacer()
                Picker("Check", selection: Binding(get: { board.check }, set: board.setCheck)) {
                    ForEach(Check.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .help("Quick goes by the file's name. Full reads what is in it, and takes longer.")
                Button("Sort Now") { board.start(thenSort: true) }
                    .disabled(board.looseCount == 0)
                    .help("Move files to their folders now, without a dry run. You can put them back.")
                dryRun("Dry Run").buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            case .reading(let done, let total, _):
                ProgressView(value: Double(done), total: Double(max(total, 1)))
                    .accessibilityLabel("Reading your files")
                Button("Cancel") { board.cancel() }.keyboardShortcut(.cancelAction)
            case .dryRun:
                dryRun("Dry Run Again")
                if !board.toLook.isEmpty {
                    Button("Check Contents") { board.lookInside() }
                        .help("Read what is in the files that have no folder. Nothing moves.")
                }
                Spacer()
                Button("Cancel") { board.reset() }
                Button { board.sort() } label: {
                    // Room for the largest count, so Cancel stays in its place.
                    ZStack {
                        Text("Sort \(counted(board.files.count).capitalized)").hidden()
                        Text(board.ticked.isEmpty ? "Sort Files" : "Sort \(counted(board.ticked.count).capitalized)")
                    }
                    .monospacedDigit()
                }
                .buttonStyle(.borderedProminent)
                // Not Return: a key held down at the start would go on and move files.
                .keyboardShortcut(.return, modifiers: .command)
                .help("Move these files to their folders (Command-Return)")
                .disabled(board.ticked.isEmpty)
            case .sorted:
                Button("Show in Finder") { board.openFolder(.place) }
                    .disabled(board.moves.isEmpty)
                Spacer()
                Button("Undo") { board.undo() }
                    .help("Put these files back. You can also do it later, from Recent Sorts in the File menu.")
                    .disabled(board.moves.isEmpty)
                Button("Done") { board.reset() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .controlSize(.large)
        .padding(.horizontal, Token.space5)
        .frame(height: Token.barH)
    }

    private func dryRun(_ title: String) -> some View {
        Button(title) { board.start(thenSort: false) }
            .disabled(board.looseCount == 0)
            .help("See where each file would go. Nothing moves.")
    }
}

struct EditedFolder: Identifiable {
    let folder: Folder?
    var id: String { folder?.name ?? "" }
}

struct FolderEditor: View {
    let board: Board
    let original: Folder?
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var about: String
    @State private var imagesOnly: Bool
    @State private var failure: String?
    @State private var isRemoving = false
    private var isYours: Bool { original?.isYours == true }
    private var isLast: Bool { !isYours && board.shared.count < 2 }

    private var hint: String {
        original != nil && board.phase == .dryRun ? "Saving clears the dry run." : "Stow reads this to choose files. A few plain words work best."
    }

    init(board: Board, original: Folder?) {
        self.board = board
        self.original = original
        _name = State(initialValue: original?.name ?? "")
        _about = State(initialValue: original?.description ?? "")
        _imagesOnly = State(initialValue: original?.imagesOnly ?? false)
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanAbout: String { about.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var message: String? { failure ?? board.nameProblem(cleanName, replacing: original?.name) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(original == nil ? "New Folder" : "Edit Folder").font(.headline).accessibilityAddTraits(.isHeader)
                .padding(.bottom, Token.space4)
            Form {
                TextField("Name:", text: $name, prompt: Text("Receipts")).disabled(isYours)
                    .help(isYours ? "Rename this folder in Finder, then choose it again." : "")
                TextField("What goes in it:", text: $about, prompt: Text("shop receipts, order emails, warranties"), axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
                Toggle("Only pictures", isOn: $imagesOnly)
                    .help("Stow puts only photos, screenshots and other pictures in this folder.")
                // The space stays, so the sheet does not change its height.
                Text(message ?? hint).font(.subheadline).foregroundStyle(message == nil ? Token.muted : Token.dangerInk)
                    .lineLimit(2, reservesSpace: true)
            }
            .formStyle(.columns)
            HStack {
                if let original {
                    Button(isYours ? "Stop Using Folder…" : "Remove Folder…", role: .destructive) { isRemoving = true }
                        .disabled(isLast)
                        .help(isLast ? "Stow needs one folder or more." : "Stow stops using this folder. Files already in it stay there.")
                        .confirmationDialog(isYours ? "Stop using \(original.name)?" : "Remove \(original.name) from Stow?", isPresented: $isRemoving) {
                            Button(isYours ? "Stop Using" : "Remove", role: .destructive) { attempt { try board.remove(original.name) } }
                        } message: { Text("Stow stops sorting files into it. The folder and the files in it stay where they are.") }
                }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(original == nil ? "Create" : "Save") {
                    let folder = Folder(name: cleanName, description: cleanAbout, imagesOnly: imagesOnly ? true : nil)
                    attempt { try board.save(folder, replacing: original?.name) }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(cleanName.isEmpty || cleanAbout.isEmpty || message != nil)
            }
            .padding(.top, Token.space4)
        }
        .padding(Token.space5)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func attempt(_ change: () throws -> Void) {
        do { try change(); dismiss() } catch { failure = error.localizedDescription }
    }
}

// Not .searchable: that field keeps one width, and this one follows the side panel.
private struct SearchField: NSViewRepresentable {
    let board: Board

    func makeCoordinator() -> Coordinator { Coordinator(board) }

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.placeholderString = "Search Files"
        field.controlSize = .large
        field.focusRingType = .none         // the toolbar draws the shape, and the ring does not follow it
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        if field.stringValue != board.search { field.stringValue = board.search }
        guard board.isSearching else { return }
        Task {
            field.window?.makeFirstResponder(field)
            board.isSearching = false
        }
    }

    final class Coordinator: NSObject, NSSearchFieldDelegate {
        let board: Board
        init(_ board: Board) { self.board = board }
        func controlTextDidChange(_ note: Notification) { (note.object as? NSSearchField).map { board.search = $0.stringValue } }
    }
}

@MainActor
func openPrivacySettings() {
    let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders"
    URL(string: pane).map { _ = NSWorkspace.shared.open($0) }
}

@MainActor
func makeWindow(_ places: Places) -> NSWindow {
    // The split view resets the smallest size of a window, so the view has to say it.
    // The title bar comes on top: 480 in all.
    let host = NSHostingController(rootView: RootView(places: places).frame(minWidth: 900, minHeight: 428))
    host.sizingOptions = .minSize
    let window = NSWindow(contentViewController: host)
    window.title = places.isWelcomed ? places.board.place.name : "Stow"      // SwiftUI sets it only when it changes
    window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
    window.toolbarStyle = .unified
    window.titlebarAppearsTransparent = true      // one background for the whole window
    window.titlebarSeparatorStyle = .none
    window.backgroundColor = NSColor(Token.ground)
    window.isReleasedWhenClosed = false
    window.setContentSize(NSSize(width: 1120, height: 700))
    window.center()
    window.setFrameAutosaveName("Stow sidebar")    // a new name, so an old small size is not restored
    return window
}
