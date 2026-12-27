// Every sort that can still be put back. The window, the menu bar, auto-sort and
// `stowctl` all write here, so there is one undo for all of them.
//
// The file has one line for each thing that happened. Stow adds the line for a
// move just before it moves the file. After a crash the line can be there without
// the move, but not the move without the line. A line with no move is harmless:
// nothing is at its path, so Stow does not offer to put it back. A power cut can
// lose the last lines. Those files are safe in their folders, but have no undo.

import Foundation
import Observation

struct Sorted: Identifiable, Equatable, Sendable {
    enum By: String, Codable, Sendable { case you, autoSort = "auto-sort", stowctl }

    let id: String
    let date: Date
    let place: String              // the id of the place
    let by: By
    var moves: [Move] = []
}

@MainActor
@Observable
final class History {
    private(set) var sorts: [Sorted] = []       // newest last
    @ObservationIgnored private let file: URL
    @ObservationIgnored private var handle: FileHandle?
    // The newest sort of each file, and the newest move to each path.
    @ObservationIgnored private var sortOfFile: [String: String] = [:]
    @ObservationIgnored private var moveTo: [String: String] = [:]

    private struct Line: Codable {
        let sort: String
        var date: Date?
        var place: String?
        var by: Sorted.By?
        var move: Move?
        var back: UInt64?
    }

    init(file: URL) {
        self.file = file
        guard let data = try? Data(contentsOf: file) else { return }
        // A crash can cut the last line short. Skip a line that can't be read.
        for line in data.split(separator: UInt8(ascii: "\n")).compactMap({ try? JSONDecoder().decode(Line.self, from: $0) }) { take(line) }
        let all = sorts.count
        sorts.removeAll { $0.moves.isEmpty }
        if sorts.count != all { rewrite() }
    }

    // MARK: Writing

    // Throws when Stow can't write. Nothing may move then, because it could not
    // be put back.
    func begin(place: String, by: Sorted.By, now: Date = Date()) throws -> String {
        let id = UUID().uuidString
        try write(Line(sort: id, date: now, place: place, by: by))
        return id
    }
    func willMove(_ move: Move, in sort: String) throws { try write(Line(sort: sort, move: move)) }
    func didPutBack(_ move: UInt64, in sort: String) { try? write(Line(sort: sort, back: move)) }

    // Stow no longer tidies this place.
    func forget(place: String) {
        guard sorts.contains(where: { $0.place == place }) else { return }
        sorts.removeAll { $0.place == place }
        rewrite()
    }

    // False when Stow has put another file at the same path since.
    func isNewest(_ move: Move, in sort: Sorted) -> Bool { moveTo[move.target.path] == "\(sort.id)/\(move.id)" }

    private func write(_ line: Line) throws {
        if handle == nil {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: file.path) {
                try Data().write(to: file)
            }
            handle = try FileHandle(forWritingTo: file)
            // Start on a new line, in case the last one was cut short.
            if try handle?.seekToEnd() ?? 0 > 0 { try handle?.write(contentsOf: Data("\n".utf8)) }
        }
        try handle?.write(contentsOf: JSONEncoder().encode(line) + Data("\n".utf8))
        take(line)
    }

    private func take(_ line: Line) {
        if let date = line.date, let place = line.place, let by = line.by {
            sorts.append(Sorted(id: line.sort, date: date, place: place, by: by))
            return
        }
        guard let index = sorts.lastIndex(where: { $0.id == line.sort }) else { return }
        if let move = line.move {
            // Stow only moves loose files. So a file that it moves again was back in
            // the place, and only its newest move counts. The same goes for a second
            // try, under a numbered name.
            let file = "\(sorts[index].place)/\(move.id)"
            if let old = sortOfFile[file], let other = sorts.lastIndex(where: { $0.id == old }) { take(move.id, from: other) }
            sortOfFile[file] = line.sort
            moveTo[move.target.path] = "\(line.sort)/\(move.id)"
            sorts[index].moves.append(move)
        }
        if let back = line.back { take(back, from: index) }
    }

    // An undo goes from the last move to the first, so look from the end.
    private func take(_ move: UInt64, from sort: Int) {
        if let index = sorts[sort].moves.lastIndex(where: { $0.id == move }) { sorts[sort].moves.remove(at: index) }
    }

    private func rewrite() {
        let encoder = JSONEncoder()
        var data = Data()
        func add(_ line: Line) { if let text = try? encoder.encode(line) { data += text + Data("\n".utf8) } }
        for sort in sorts {
            add(Line(sort: sort.id, date: sort.date, place: sort.place, by: sort.by))
            sort.moves.forEach { add(Line(sort: sort.id, move: $0)) }
        }
        try? handle?.close()
        handle = nil
        try? data.write(to: file, options: .atomic)
    }

}
