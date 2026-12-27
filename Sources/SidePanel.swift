// The side panel: the files in the selected tile, or every file after a dry run.

import QuickLook
import SwiftUI
import UniformTypeIdentifiers

struct SidePanel: View {
    let board: Board
    let focus: FocusState<Area?>.Binding
    let edit: (Folder) -> Void

    private var panel: Panel { board.panel }
    private struct Top: Hashable { let selection: Selection?; let isDryRun: Bool }
    private var top: Top { Top(selection: board.selection, isDryRun: board.phase == .dryRun) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            head
            Divider()
            if panel.rows.isEmpty { Spacer(minLength: 0) } else { list }
        }
        .background(Token.surface, ignoresSafeAreaEdges: [])
        .accessibilityElement(children: .contain)
        .accessibilityLabel(panel.title)
    }

    // MARK: Head

    private var head: some View {
        VStack(alignment: .leading, spacing: Token.space1) {
            HStack(spacing: Token.space2) {
                Text(panel.title).font(.headline).lineLimit(1).help(panel.title).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if panel.showsAll { Button("Show All") { board.select(nil) } }
                if let name = panel.options { FolderOptions(board: board, name: name, edit: edit) }
            }
            .frame(height: Token.hit)
            if let detail = panel.detail {
                Text(detail).font(.subheadline).foregroundStyle(Token.muted).fixedSize(horizontal: false, vertical: true)
            }
            if let name = panel.unused {
                HStack(spacing: Token.space2) {
                    Button("Use This Folder") { Task { await board.adopt(name) } }.disabled(!board.canAdopt(name))
                        .help("Stow can then put files into \(name). It never changes what is already in it.")
                    if board.adopting == name { Text("Looking at the names in it").font(.subheadline).foregroundStyle(Token.muted) }
                }
                .padding(.top, Token.space2)
            }
        }
        .padding(.horizontal, Token.space4)
        .padding(.vertical, Token.space3)
    }

    // MARK: List

    // The standard list: Shift and Command select more, Space is Quick Look, a
    // double-click opens, and files can be dragged to a folder.
    private var list: some View {
        Group {
            List(selection: Binding(get: { board.picked }, set: { board.picked = $0 })) {
                ForEach(panel.groups) { group in
                    if let name = group.name {
                        Section { rows(group) } header: { GroupHeader(board: board, group: group, name: name) }
                    } else { rows(group) }
                }
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, Token.rowH)
            .focused(focus, equals: .list)
            .contextMenu(forSelectionType: UInt64.self) { FileActions(board: board, ids: $0) } primaryAction: { ids in
                // Return opens too. A key held down since the start screen does not.
                if let event = NSApp.currentEvent, event.type == .keyDown, event.isARepeat { return }
                board.open(ids)
            }
            .onKeyPress(.space) {
                guard !board.picked.isEmpty else { return .ignored }
                board.toggleQuickLook()
                return .handled
            }
            .quickLookPreview(Binding(get: { board.quickLook }, set: { board.quickLook = $0 }), in: board.pickedURLs)
            .id(top)      // another tile or phase starts at the top
            // Outside the id, so that it lives on when the list is made again.
            .onChange(of: focus.wrappedValue) { _, area in
                // Not at once: the list is still taking in its rows.
                if area == .list { Task { if board.picked.isEmpty, let first = panel.rows.first { board.picked = [first.id] } } }
            }
        }
    }

    private func rows(_ group: RowGroup) -> some View {
        ForEach(group.rows) { row in
            FileRow(board: board, row: row)
                .listRowSeparator(.hidden)
                .draggable(FileDrag(ids: board.picked.contains(row.id) ? Array(board.picked) : [row.id]))
        }
    }
}

// The name of a folder above its files. Its checkbox is for all of them.
struct GroupHeader: View {
    let board: Board
    let group: RowGroup
    let name: String

    private var boxes: [Binding<Bool>] {
        group.rows.filter { $0.box == .ticked || $0.box == .unticked }.map { row in
            Binding(get: { row.box == .ticked }, set: { board.setTicked(row.id, $0) })
        }
    }

    var body: some View {
        HStack(spacing: Token.space2) {
            if boxes.isEmpty { Color.clear.frame(width: 14, height: 1) } else {
                Toggle(sources: boxes, isOn: \.self) { Text("Move all files to \(name)") }
                    .toggleStyle(.checkbox).labelsHidden().frame(width: 14)
            }
            Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text("\(group.rows.count)").font(.subheadline).monospacedDigit()
                .accessibilityLabel(counted(group.rows.count))
            Spacer(minLength: 0)
            if group.isYours { Text("Your folder").font(.subheadline) } else if group.isNew { Text("New folder").font(.subheadline) }
        }
        .foregroundStyle(Token.muted)
        .frame(maxWidth: .infinity, minHeight: Token.hit)
        .background(Token.surface)       // rows pass under it
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isHeader)
    }
}

// What is dragged from the list to a folder in the window. It is not the file
// itself, so a drop in Finder by mistake moves nothing.
struct FileDrag: Codable, Transferable {
    let ids: [UInt64]
    static let type = UTType(exportedAs: "dev.ndre.stow.files")
    static var transferRepresentation: some TransferRepresentation { CodableRepresentation(contentType: type) }
}

// The menu for the selected files, or for one that you Control-click.
struct FileActions: View {
    let board: Board
    let ids: Set<UInt64>

    var body: some View {
        if !ids.isEmpty {
            if board.phase == .dryRun {
                Menu("Move To") { FolderChoices(board: board, ids: ids) }
                Button(board.place.leave) { board.setFolder(ids, nil) }
                Divider()
            }
            Button("Open") { board.open(ids) }
            Button("Quick Look") { board.picked = ids; board.toggleQuickLook() }
            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting(board.urls(ids)) }
        }
    }
}

struct FolderChoices: View {
    let board: Board
    let ids: Set<UInt64>

    var body: some View {
        ForEach(board.choices, id: \.self) { name in
            Button(name) { board.setFolder(ids, name) }
        }
    }
}

// The menu for one folder. A Control-click on its tile opens the same one.
struct FolderActions: View {
    let board: Board
    let name: String
    let edit: (Folder) -> Void

    var body: some View {
        let place = board.engine.directory(for: name)
        Button("Show in Finder") { NSWorkspace.shared.open(place) }
            .disabled(!FileManager.default.fileExists(atPath: place.path))
        if let folder = board.folders.first(where: { $0.name == name }) {
            Button("Edit Folder…") { edit(folder) }.disabled(board.isReading)
        }
        if board.phase == .dryRun, board.isPlanned(name) {
            Divider()
            Button("Don't Make This Folder") { board.leaveOut(name) }.help("Its files stay where they are.")
        }
    }
}

struct FolderOptions: View {
    let board: Board
    let name: String
    let edit: (Folder) -> Void

    var body: some View {
        Menu { FolderActions(board: board, name: name, edit: edit) } label: {
            Label("Options for \(name)", systemImage: "ellipsis").labelStyle(.iconOnly).frame(width: Token.hit, height: Token.hit).contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .foregroundStyle(Token.muted)
        .fixedSize()
    }
}

struct FileRow: View {
    let board: Board
    let row: Row

    private var ticks: Bool { row.box == .ticked || row.box == .unticked }

    var body: some View {
        HStack(spacing: Token.space2) {
            if ticks {
                Toggle(isOn: Binding(get: { row.box == .ticked }, set: { board.setTicked(row.id, $0) })) { Text("Move \(row.name)") }
                    .toggleStyle(.checkbox).labelsHidden().frame(width: 14)
                    .accessibilityHint(row.folder.map { "To \($0)" } ?? "")
            } else if row.box == .space {
                Color.clear.frame(width: 14, height: 1)
            }
            FilePicture(file: row.preview, side: Token.thumb).opacity(row.box == .unticked ? 0.55 : 1)
            VStack(alignment: .leading, spacing: 1) {
                Text(row.name).lineLimit(1).truncationMode(.middle)
                    .foregroundStyle(row.box == .unticked ? .secondary : .primary)
                Text(row.note).font(.subheadline).foregroundStyle(.secondary).lineLimit(1).truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // A listener hears where the file goes, not only its name.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.spoken)
            .accessibilityAddTraits(.isStaticText)
            if row.hasMenu {
                Menu {
                    Section("Move To") { FolderChoices(board: board, ids: [row.id]) }
                    Button(board.place.leave) { board.setFolder([row.id], nil) }.disabled(row.folder == nil)
                } label: {
                    Label("Choose a folder for \(row.name)", systemImage: "chevron.down").labelStyle(.iconOnly)
                        .frame(width: Token.hit, height: Token.hit).contentShape(.rect)
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
                .foregroundStyle(.secondary)
                .fixedSize()
                .help("Choose a folder")
            }
        }
        .frame(height: Token.rowH)
        .help(row.note.isEmpty ? row.name : "\(row.name)\n\(row.note)")
    }
}

// Three steps. The model can't tell finer ones apart.
struct BreadthSlider: View {
    let board: Board

    var body: some View {
        VStack(alignment: .leading, spacing: Token.space1) {
            Slider(value: Binding(
                get: { Double(board.breadth.rawValue) },
                set: { board.setBreadth(Breadth(rawValue: Int($0.rounded())) ?? .balanced) }
            ), in: 0...2, step: 1) {
                Text("New folders")
            } tick: { value in
                SliderTick(value)
            }
            .labelsHidden()
            .accessibilityValue("\(board.breadth.title). \(board.breadth.about)")
            HStack(spacing: 0) {
                ForEach(Breadth.allCases, id: \.self) { step in
                    Text(step.title)
                        .frame(maxWidth: .infinity, alignment: step == .broad ? .leading : step == .specific ? .trailing : .center)
                        .contentShape(.rect)
                        .foregroundStyle(step == board.breadth ? AnyShapeStyle(.primary) : AnyShapeStyle(Token.muted))
                        .onTapGesture { board.setBreadth(step) }
                }
            }
            .font(.subheadline)
            .accessibilityHidden(true)
        }
        .help("How wide the new folders are. Folders that are already here stay as they are.")
    }
}
