// Finds new files in a folder, remembers which ones are dealt with, and
// moves a file without ever overwriting another.

import Foundation

struct LooseFile: Equatable, Sendable {
    let id: UInt64        // inode: stays the same when a file is renamed or moved
    let name: String
    let size: Int64
    let modified: Date
    let added: Date       // when the file arrived in this folder
    let sortable: Bool    // a normal, visible file that is stored on this Mac, with one name
    let born: Int64       // when the file was made, in nanoseconds
}

func readFile(at url: URL) -> LooseFile? {
    var info = stat()
    guard lstat(url.path, &info) == 0 else { return nil }
    let regular = (info.st_mode & S_IFMT) == S_IFREG
    let hidden = url.lastPathComponent.hasPrefix(".") || info.st_flags & UInt32(UF_HIDDEN) != 0
    // iCloud marks files that are not downloaded as dataless. Reading one would
    // download it, so Stow leaves it alone.
    let cloudOnly = info.st_flags & UInt32(SF_DATALESS) != 0
    // Two names for the same file (hard links) have one inode. Stow could not tell
    // which of them it moved.
    let oneName = info.st_nlink == 1
    let modified = Date(timeIntervalSince1970: TimeInterval(info.st_mtimespec.tv_sec))
    let added = (try? url.resourceValues(forKeys: [.addedToDirectoryDateKey]))?.addedToDirectoryDate
    return LooseFile(id: info.st_ino, name: url.lastPathComponent, size: info.st_size,
                       modified: modified, added: added ?? modified,
                       sortable: regular && !hidden && !cloudOnly && oneName,
                       born: Int64(info.st_birthtimespec.tv_sec) * 1_000_000_000 + Int64(info.st_birthtimespec.tv_nsec))
}

// Where the file or folder with this inode is now, on the disk that `folder` is on.
func currentPath(of id: UInt64, onDiskOf folder: URL) -> String? {
    var disk = statfs()
    guard statfs(folder.path, &disk) == 0 else { return nil }
    var path = [CChar](repeating: 0, count: Int(PATH_MAX))
    guard fsgetpath(&path, path.count, &disk.f_fsid, id) > 0 else { return nil }
    return path.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
}

// A real folder, and not a link to one.
func isFolder(_ url: URL) -> Bool {
    var info = stat()
    return lstat(url.path, &info) == 0 && (info.st_mode & S_IFMT) == S_IFDIR
}

func fileNumber(of url: URL) -> UInt64? {
    var info = stat()
    return lstat(url.path, &info) == 0 ? info.st_ino : nil
}

func visibleNames(in folder: URL) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { !$0.hasPrefix(".") }
}

func listFiles(_ folder: URL) throws -> [LooseFile] {
    // Build each URL again so that no file details are cached between scans.
    try FileManager.default.contentsOfDirectory(atPath: folder.path)
        .map { folder.appendingPathComponent($0) }
        .compactMap(readFile)
}

let partialDownloads: Set<String> = ["crdownload", "download", "part", "partial", "opdownload", "aria2", "tmp"]

struct Suggestion: Codable, Equatable, Sendable {
    var id: UInt64
    var name: String
    let folder: String?      // nil means Stow is unsure, so you choose
}

struct Memory: Codable, Equatable {
    // Files that are dealt with. Stow never looks at these again, even when
    // they leave the folder and come back.
    var known: Set<UInt64> = []
    // Files you chose to leave where they are, or that Stow has moved once. The
    // window shows them unticked. Optional, so older memory files still load.
    var kept: Set<UInt64>?
    var names: [String: UInt64] = [:]
    var suggestions: [Suggestion] = []

    // Everything already there when Stow first looks is left alone.
    init(baseline: [LooseFile]) {
        known = Set(baseline.map(\.id))
        names = Self.names(of: baseline)
    }

    private static func names(of files: [LooseFile]) -> [String: UInt64] {
        Dictionary(files.map { ($0.name, $0.id) }, uniquingKeysWith: { first, _ in first })
    }

    mutating func keep(_ id: UInt64) {
        known.insert(id)
        kept = (kept ?? []).union([id])
        suggestions.removeAll { $0.id == id }
    }

    // Updates the memory from a fresh listing. Returns the suggestions whose
    // file has left the folder.
    mutating func update(from files: [LooseFile]) -> [Suggestion] {
        let present = Set(files.map(\.id))
        for file in files where !known.contains(file.id) {
            // Many apps save by writing a new file over the old one. The name
            // stays and the id changes, but it is still the same document.
            guard let old = names[file.name], known.contains(old), !present.contains(old) else { continue }
            known.insert(file.id)
            if kept?.contains(old) == true { kept?.insert(file.id) }
            if let index = suggestions.firstIndex(where: { $0.id == old }) {
                suggestions[index].id = file.id
            }
        }
        names = Self.names(of: files)

        let nameOf = Dictionary(files.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let gone = suggestions.filter { nameOf[$0.id] == nil }
        suggestions = suggestions.compactMap { suggestion in
            guard let name = nameOf[suggestion.id] else { return nil }
            var current = suggestion
            current.name = name
            return current
        }
        return gone
    }

    // New files that nothing has touched for the settle time.
    func ready(in files: [LooseFile], now: Date, settle: TimeInterval) -> [LooseFile] {
        files.filter { !known.contains($0.id) && isFinished($0, now: now, settle: settle) }
    }
}

// True for a complete, normal file that nothing has touched for the settle time.
func isFinished(_ file: LooseFile, now: Date, settle: TimeInterval) -> Bool {
    guard file.sortable, file.size > 0,
          !partialDownloads.contains((file.name as NSString).pathExtension.lowercased())
    else { return false }
    // A modified date in the future says nothing useful, so ignore it.
    let touched = file.modified > now ? file.added : max(file.added, file.modified)
    return now.timeIntervalSince(touched) >= settle
}

enum MoveError: LocalizedError {
    case changed(String)
    case failed(String, String)
    case lost(String, String)

    var errorDescription: String? {
        switch self {
        case .changed(let name): return "\(name) is no longer there, or another file has taken its place."
        case .lost(let name, let reason): return "\(name) can't go back. \(reason)"
        case .failed(let name, let reason): return "\(name) stayed where it was. \(reason)"
        }
    }
}

func numbered(_ name: String, _ number: Int) -> String {
    guard number > 1 else { return name }
    let ext = (name as NSString).pathExtension
    let base = (name as NSString).deletingPathExtension
    return ext.isEmpty ? "\(name) \(number)" : "\(base) \(number).\(ext)"
}

// `willTry` gets each new path just before the move to it.
func moveFile(_ source: URL, id: UInt64, into folder: URL, as name: String, willTry: (URL) throws -> Void = { _ in }) throws -> URL {
    guard let file = readFile(at: source), file.id == id, file.sortable else {
        throw MoveError.changed(source.lastPathComponent)
    }
    for number in 1...999 {
        let target = folder.appendingPathComponent(numbered(name, number))
        var taken = stat()
        if lstat(target.path, &taken) == 0 { continue }
        try willTry(target)
        // RENAME_EXCL makes macOS refuse the move when the name is taken.
        if renamex_np(source.path, target.path, UInt32(RENAME_EXCL)) == 0 { return target }
        guard errno == EEXIST else {
            throw MoveError.failed(name, String(cString: strerror(errno)))
        }
    }
    throw MoveError.failed(name, "Too many files there have the same name.")
}
