// The sheet that undoes everything Stow did in a place. It shows what goes back,
// and what can't, before anything moves.

import SwiftUI

struct ReturnList {
    struct Row: Identifiable {
        let id: Int
        let name: String           // the name that it has once it is back
        let note: String           // where it is now, or why it stays
        let file: PreviewFile?
    }
    var back: [Row] = []
    var stuck: [Row] = []
}

extension Board {
    var canPutAllBack: Bool { !isReading && trouble == nil && engine.canPutAllBack }

    func everything() -> ReturnList {
        var list = ReturnList()
        for (index, (sort, move)) in engine.moved.enumerated() {
            switch engine.find(move, in: sort) {
            case .back: continue
            case .lost(let why): list.stuck.append(.init(id: index, name: move.name, note: why, file: nil))
            case .at(let url, let file):
                let folder = url.deletingLastPathComponent().lastPathComponent
                let isRenamed = url.lastPathComponent != move.target.lastPathComponent
                let place = folder == move.folder ? "In \(folder)" : "In \(folder), where you moved it"
                list.back.append(.init(id: index, name: isRenamed ? url.lastPathComponent : move.name,
                                       note: isRenamed ? "\(place). It was \(move.name)" : place,
                                       file: PreviewFile(id: file.id, url: url, modified: file.modified)))
            }
        }
        return list
    }

    // The sheet has already shown the files that can't go back.
    func putAllBack() {
        let problems = engine.putAllBack().failures.map(\.why).filter { if case MoveError.lost = $0 { false } else { true } }
        reset()
        failures = problems.map(\.localizedDescription)
    }
}

struct PutBackAll: View {
    let board: Board
    @Environment(\.dismiss) private var dismiss
    @State private var list = ReturnList()

    private var place: Place { board.place }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Put everything back \(place.here)?").font(.headline).accessibilityAddTraits(.isHeader)
            Text("This undoes every sort here since you started. Files leave the folders, and the folders that Stow made go away when they are empty. Your edits and new names stay.")
                .foregroundStyle(Token.muted).fixedSize(horizontal: false, vertical: true)
                .padding(.top, Token.space1).padding(.bottom, Token.space4)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if !list.stuck.isEmpty {
                        header("\(counted(list.stuck.count)) can't go back")
                        ForEach(list.stuck) { row($0) }
                        header("\(counted(list.back.count)) can go back")
                    }
                    ForEach(list.back) { row($0) }
                }
                .padding(.vertical, Token.space1)
            }
            .frame(height: min(CGFloat(list.back.count + list.stuck.count) * 46 + (list.stuck.isEmpty ? 0 : 2 * 32) + 2 * Token.space1, 322))
            .background(Token.surface, in: .rect(cornerRadius: Token.radiusLg))
            .overlay { RoundedRectangle(cornerRadius: Token.radiusLg).strokeBorder(.separator) }
            HStack {
                if let note { Text(note).font(.subheadline).foregroundStyle(Token.muted) }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Put \(counted(list.back.count).capitalized) Back") {
                    board.putAllBack()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(list.back.isEmpty)
            }
            .padding(.top, Token.space4)
        }
        .padding(Token.space5)
        .frame(width: 460)
        .onAppear { list = board.everything() }
    }

    private var note: String? {
        if board.phase == .dryRun { return "This clears the dry run." }
        return place.autoSort == .off ? nil : "Auto-sort stays on for new files."
    }

    private func header(_ title: String) -> some View {
        Text(title).font(.subheadline.bold()).foregroundStyle(Token.muted).accessibilityAddTraits(.isHeader)
            .padding(.horizontal, Token.space3)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .bottomLeading)
    }

    private func row(_ row: ReturnList.Row) -> some View {
        HStack(spacing: Token.space2) {
            if let file = row.file {
                FilePicture(file: file, side: Token.thumb)
            } else {
                Image(systemName: "questionmark.square.dashed").imageScale(.large).foregroundStyle(Token.muted).frame(width: Token.thumb, height: Token.thumb).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(row.name).lineLimit(1).truncationMode(.middle)
                Text(row.note).font(.subheadline).foregroundStyle(Token.muted).lineLimit(1).truncationMode(.tail)
            }
        }
        .accessibilityElement(children: .combine)
        .help("\(row.name)\n\(row.note)")
        .padding(.horizontal, Token.space3)
        .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
    }
}
