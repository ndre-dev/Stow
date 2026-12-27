// What each screen says: the headline, the tiles and the side panel.
// Nothing here draws or changes anything, so the tests can check every word.
// The words are in design-system/project/guide/01-content.md.

import Foundation

func counted(_ count: Int) -> String { count == 1 ? "1 file" : "\(count) files" }

struct PreviewFile: Identifiable, Hashable {
    let id: UInt64
    let url: URL
    let modified: Date
}

struct Tile: Identifiable, Equatable {
    // planned: Stow makes this folder when you sort. off: Stow does not use it.
    enum Look { case place, open, closed, quiet, planned, off }
    let id: Selection
    let name: String
    let caption: String
    let look: Look
    var previews: [PreviewFile] = []
}

// The place as it is, or as it would be after a sort.
struct TileGroup: Identifiable, Equatable {
    enum Kind { case here, after }
    let id: Kind
    let title: String
    let tiles: [Tile]
}

enum Step { case left, right, up, down }

// Up and down go to the same column in the next row, also in another group.
func nextTile(in groups: [[Selection]], from now: Selection, _ step: Step, columns: Int) -> Selection? {
    let all = groups.flatMap(\.self)
    guard let index = all.firstIndex(of: now) else { return all.first }
    switch step {
    case .left: return index > 0 ? all[index - 1] : nil
    case .right: return index + 1 < all.count ? all[index + 1] : nil
    case .up, .down:
        let rows = groups.flatMap { group in stride(from: 0, to: group.count, by: columns).map { Array(group[$0..<min($0 + columns, group.count)]) } }
        guard let row = rows.firstIndex(where: { $0.contains(now) }), let column = rows[row].firstIndex(of: now) else { return nil }
        let next = row + (step == .down ? 1 : -1)
        return rows.indices.contains(next) ? rows[next][min(column, rows[next].count - 1)] : nil
    }
}

struct Row: Identifiable, Equatable {
    enum Box { case ticked, unticked, space, none }    // space keeps previews in line
    let preview: PreviewFile
    let name: String
    let note: String
    var box = Box.none
    var hasMenu = false
    var folder: String?
    var id: UInt64 { preview.id }
    // What VoiceOver reads for the row.
    var spoken: String { [name, folder.map { "to \($0)" } ?? "", note].filter { !$0.isEmpty }.joined(separator: ", ") }
}

struct RowGroup: Identifiable, Equatable {
    var name: String?
    var isYours = false
    var isNew = false             // Stow would make this folder
    let rows: [Row]
    var id: String { name ?? "" }
}

struct Panel: Equatable {
    let title: String
    var detail: String?
    var groups: [RowGroup] = []
    var showsAll = false          // the Show All button
    var options: String?          // the folder that the options menu is for
    var unused: String?           // the folder that a button lets Stow use
    var rows: [Row] { groups.flatMap(\.rows) }
}

@MainActor private var kinds: [String: String] = [:]

extension Board {
    var isTidy: Bool { phase == .start && looseCount == 0 }

    var headline: String {
        if let trouble { return trouble == .denied ? "Stow can't read \(place.called)" : "Stow can't find \(place.called)" }
        return switch phase {
        case .start: looseCount == 0 ? "\(place.isDesktop ? "Your Desktop" : place.name) is tidy" : "\(counted(looseCount)) \(place.here)"
        case .reading where isThinking: "Looking for folders"
        case .reading: ranQuick && !isSecondLook ? "Reading file names" : "Reading your files"
        case .dryRun: ticked.isEmpty ? (keptBefore > 0 ? "You kept \(counted(keptBefore)) here before" : "No files to move") : "\(counted(ticked.count)) would move"
        case .sorted: moves.isEmpty ? "No files moved" : "Moved \(counted(moves.count))"
        }
    }

    var detail: String {
        if let trouble {
            return trouble == .denied ? "Turn on \(place.isDesktop ? "Desktop Folder" : "this folder") for Stow in Privacy & Security. Stow looks again when you come back."
                : "It has moved, has a new name, or is on a disk that is not connected."
        }
        return switch phase {
        case .start:
            switch place.autoSort {
            case .off where !yours.isEmpty: "Stow adds files to \(yours.count == 1 ? "one" : "\(yours.count)") of your folders and leaves the others alone."
            case .off: "Stow leaves your own folders alone."
            case .onArrival: "New files are sorted when they arrive."
            case .scheduled: "\(place.includesOlder ? "Files" : "New files") are sorted \(place.schedule.title())."
            }
        case .reading(let done, let total, let thenSort):
            "\(done) of \(total)" + (thenSort ? ". Stow moves them when it has read them all." : "")
        case .dryRun where ticked.isEmpty && keptBefore > 0: "Tick any that you want to move now."
        case .dryRun: ranQuick ? "Checked by name. Nothing has moved yet." : "Nothing has moved yet."
        case .sorted:
            moves.isEmpty ? "" : "They are in their folders \(place.here)."
        }
    }

    var yours: [Folder] { folders.filter { $0.isYours == true } }
    func isYours(_ name: String) -> Bool { yours.contains { $0.name == name } }

    private var keptBefore: Int { files.filter { $0.reason == .leftBefore }.count }

    // The first one takes the place of the detail.
    var notices: [String] {
        let most = 3
        let shown = failures.prefix(most)
        let more = failures.count - shown.count
        return shown + (more > 0 ? ["\(counted(more).replacing("file", with: "more file")) did not move."] : [])
            + (problem.map { [$0] } ?? [])
    }

    // MARK: Tiles

    var tiles: [Tile] { tileGroups.flatMap(\.tiles) }

    // Downloads can hold a hundred folders. The sheet has them all. In a run they
    // get no files, so they would only stand in the way.
    static let mostOthers = 12

    // In a run, only what would be there afterwards. A folder that gets nothing would
    // look like one that Stow is about to make.
    var tileGroups: [TileGroup] {
        // Yours, then the ones that Stow made, then the new ones.
        let there = folderNames.filter(isYours) + folderNames.filter { !isYours($0) && made.contains($0) }
        let title = place.isDesktop ? "On your Desktop" : "In \(place.name)"
        switch phase {
        case .start:
            let unused = others.prefix(Self.mostOthers).map { Tile(id: .other($0.name), name: $0.name, caption: "Not used", look: .off) }
            return [TileGroup(id: .here, title: title, tiles: [placeTile] + there.map(tile) + unused)]
        case .reading, .dryRun:
            let after = (there + folderNames.filter { !there.contains($0) }).filter(isInAfter)
            return [TileGroup(id: .after, title: "After", tiles: [placeTile] + after.map(tile))]
        case .sorted:
            return [TileGroup(id: .here, title: title, tiles: [placeTile] + there.filter { !moved(to: $0).isEmpty }.map(tile))]
        }
    }

    // One that you emptied or unticked stays while it is selected, so you can change your mind.
    private func isInAfter(_ name: String) -> Bool {
        files(in: name).contains { isReading || $0.ticked } || pinned.contains(name) || selection == .folder(name)
    }

    // The place before the sort, beside what it would be. Nil when nothing is planned.
    var before: Tile? {
        guard isReading || phase == .dryRun else { return nil }
        return Tile(id: .place, name: place.name, caption: "\(counted(files.count).replacing("file", with: "loose file"))", look: .place, previews: previews(files, most: BeforeView.most))
    }

    var foldersNow: Int { others.count + made.union(yours.map(\.name)).count }

    // How many folders get files, for the line under the slider.
    var goingTo: Int { Set(ticked.compactMap(\.folder)).count }

    // Stow would make it for this sort.
    func isPlanned(_ name: String) -> Bool { !made.contains(name) && !isYours(name) }

    private var placeTile: Tile {
        // An unticked file stays too, whatever folder it has.
        let list = phase == .dryRun ? files.filter { !$0.ticked } : staying
        let count = list.count
        let caption = switch phase {
        case _ where count == 0: "No files"
        case .start, .reading: counted(count)
        case .dryRun: "\(count) stay\(count == 1 ? "s" : "")"
        case .sorted: "\(count) left"
        }
        return Tile(id: .place, name: place.name, caption: caption, look: .place, previews: previews(list, most: 6))
    }

    private func tile(_ name: String) -> Tile {
        let own = files(in: name)
        if isPlanned(name) {
            return Tile(id: .folder(name), name: name, caption: own.isEmpty ? "New, no files" : "New, \(isReading ? counted(own.count) : tickedCount(own))",
                        look: .planned, previews: previews(own, most: 3))
        }
        let (caption, look): (String, Tile.Look) = switch phase {
        case .start:
            (insideCount[name, default: 0] > 0 ? "\(insideCount[name, default: 0]) inside" : "Empty", .closed)
        case .reading:
            own.isEmpty ? ("Nothing yet", .quiet) : (counted(own.count), .open)
        case .dryRun:
            own.isEmpty ? ("Nothing new", .quiet) : (tickedCount(own), own.contains(where: \.ticked) ? .open : .quiet)
        case .sorted:
            moved(to: name).isEmpty ? ("Nothing new", .quiet) : ("\(moved(to: name).count) moved", .closed)
        }
        // After a sort the previews are inside the folder, behind its front.
        let shown = phase == .sorted ? previews(moved(to: name).map(\.file), most: 3) : previews(own, most: 3)
        return Tile(id: .folder(name), name: name, caption: caption, look: look, previews: shown)
    }

    private func tickedCount(_ list: [BoardFile]) -> String {
        let count = list.filter(\.ticked).count
        return count == list.count ? counted(count) : "\(count) of \(counted(list.count))"
    }

    private func previews(_ list: [BoardFile], most: Int) -> [PreviewFile] { list.prefix(most).map(preview) }

    private func preview(_ entry: BoardFile) -> PreviewFile {
        PreviewFile(id: entry.id, url: engine.paths.source.appendingPathComponent(entry.name), modified: entry.file.modified)
    }

    // MARK: Side panel

    // The search field looks at every file, whatever tile is selected.
    var panel: Panel {
        guard !search.isEmpty else { return whole }
        let all = phase == .dryRun ? allFiles : Panel(title: "", groups: list(files))
        let found = all.groups.map { group in
            RowGroup(name: group.name, isYours: group.isYours, isNew: group.isNew, rows: group.rows.filter { $0.name.localizedStandardContains(search) })
        }.filter { !$0.rows.isEmpty }
        return Panel(title: "Files with “\(search)”", detail: found.isEmpty ? "No files." : nil, groups: found)
    }

    private var whole: Panel {
        switch selection {
        case nil: return allFiles
        case .place:
            switch phase {
            case .start:
                return Panel(title: place.isDesktop ? "On your Desktop" : "In \(place.name)", detail: isTidy ? "No loose files." : nil, groups: list(staying))
            case .reading:
                return Panel(title: place.isDesktop ? "On your Desktop" : "In \(place.name)", groups: list(staying))
            case .dryRun:
                let list = files.filter { !$0.ticked }
                return Panel(title: stay, detail: list.isEmpty ? "Every file has a folder." : "Choose a folder for any you want to move.",
                             groups: self.list(list), showsAll: true)
            case .sorted:
                return Panel(title: place.isDesktop ? "Left on the Desktop" : "Left in \(place.name)", detail: staying.isEmpty ? "No loose files." : nil, groups: list(staying))
            }
        case .folder(let name):
            var panel = Panel(title: name)
            switch phase {
            case .start:
                panel.detail = folders.first { $0.name == name }.map {
                    ($0.isYours == true ? "Your own folder \(place.here). " : "") + takes($0.description)
                }
            case .reading:
                panel.groups = list(files(in: name))
                if panel.groups.isEmpty { panel.detail = "No files so far." }
            case .dryRun:
                panel.groups = list(files(in: name))
                panel.showsAll = true
                if isPlanned(name), !panel.groups.isEmpty { panel.detail = "Stow makes this folder when you sort." }
            case .sorted:
                panel.groups = [RowGroup(rows: moved(to: name).map { done in
                    Row(preview: PreviewFile(id: done.file.id, url: done.move.target, modified: done.file.file.modified),
                        name: done.move.target.lastPathComponent, note: note(done.file, at: done.move.target))
                })].filter { !$0.rows.isEmpty }
            }
            if panel.groups.isEmpty, panel.detail == nil { panel.detail = "No files for this folder." }
            if !isReading { panel.options = name }
            return panel
        case .other(let name):
            let folder = others.first { $0.name == name }
            let sameName = shared.named(name) != nil || ruleFolderNames.contains { $0.lowercased() == name.lowercased() }
            let inside = folder.map { $0.inside == 0 ? "It is empty" : "It has \($0.inside) inside" } ?? ""
            if let refusal = folder?.refusal { return Panel(title: name, detail: "Stow can't use this folder. \(refusal).") }
            return Panel(title: name, detail: "Your own folder \(place.here). \(inside), and Stow doesn't put files in it." + (sameName ? " Stow won't make a second \(name), so files for it stay where they are." : ""), unused: name)
        }
    }

    private var allFiles: Panel {
        // In the order of the tiles.
        let shown = tiles.compactMap { if case .folder(let name) = $0.id { name } else { nil } }
        let names = shown + folderNames.filter { !shown.contains($0) }      // with no file ticked
        var groups = names.compactMap { name -> RowGroup? in
            let own = files(in: name)
            return own.isEmpty ? nil : RowGroup(name: name, isYours: isYours(name), isNew: isPlanned(name), rows: own.map(row))
        }
        // The rest have no checkbox, so they leave its space empty.
        func spaced(_ list: [Row]) -> [Row] { list.map { var r = $0; r.box = .space; return r } }
        if !staying.isEmpty { groups.append(RowGroup(name: stay, rows: spaced(staying.map(row)))) }
        return Panel(title: "All files", groups: groups)
    }

    private var stay: String { place.isDesktop ? "Stay on the Desktop" : "Stay in \(place.name)" }

    private func list(_ files: [BoardFile]) -> [RowGroup] {
        files.isEmpty ? [] : [RowGroup(rows: files.map(row))]
    }

    private func row(_ entry: BoardFile) -> Row {
        let shown = preview(entry)
        return Row(preview: shown, name: entry.name, note: note(entry, at: shown.url),
                   box: phase == .dryRun && entry.folder != nil ? (entry.ticked ? .ticked : .unticked) : .none,
                   hasMenu: phase == .dryRun, folder: entry.folder)
    }

    // With nothing from Stow to say, a file shows its kind, as in Finder.
    private func note(_ entry: BoardFile, at url: URL) -> String {
        guard entry.note.isEmpty else { return entry.note }
        // Downloads can hold thousands of files, so ask macOS once for each type.
        let type = url.pathExtension.lowercased()
        if let known = kinds[type] { return known }
        let kind = (try? url.resourceValues(forKeys: [.localizedTypeDescriptionKey]))?.localizedTypeDescription ?? ""
        if !type.isEmpty, !kind.isEmpty { kinds[type] = kind }
        return kind
    }

    private func takes(_ description: String) -> String {
        "Takes \(description)" + (description.hasSuffix(".") ? "" : ".")
    }
}
