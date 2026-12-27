// The sheet with your folder list: the subjects that Stow sorts into, in every place.

import SwiftUI

struct FolderList: View {
    let board: Board
    @Environment(\.dismiss) private var dismiss
    @State private var edited: EditedFolder?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Folder List").font(.headline).accessibilityAddTraits(.isHeader)
            Text("Stow looks for files on these subjects, in every place. It makes a folder only when a file goes into it.")
                .foregroundStyle(Token.muted).fixedSize(horizontal: false, vertical: true)
                .padding(.top, Token.space1).padding(.bottom, Token.space4)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { ForEach(board.shared, id: \.name) { row($0) } }.padding(.vertical, Token.space1)
            }
            .frame(height: min(CGFloat(board.shared.count) * 46 + 2 * Token.space1, 330))
            .background(Token.surface, in: .rect(cornerRadius: Token.radiusLg))
            .overlay { RoundedRectangle(cornerRadius: Token.radiusLg).strokeBorder(.separator) }
            HStack {
                Button("New Folder…") { edited = EditedFolder(folder: nil) }
                if board.phase == .dryRun { Text("A change clears the dry run.").font(.subheadline).foregroundStyle(Token.muted) }
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(.top, Token.space4)
        }
        .padding(Token.space5)
        .frame(width: 460)
        .sheet(item: $edited) { FolderEditor(board: board, original: $0.folder) }
    }

    private func row(_ folder: Folder) -> some View {
        HStack(spacing: Token.space2) {
            VStack(alignment: .leading, spacing: 1) {
                Text(folder.name).lineLimit(1).truncationMode(.middle)
                Text(folder.description).font(.subheadline).foregroundStyle(Token.muted).lineLimit(1).truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .help(folder.description)
            Button("Edit…") { edited = EditedFolder(folder: folder) }.controlSize(.small).accessibilityLabel("Edit \(folder.name)")
        }
        .padding(.horizontal, Token.space3)
        .frame(minHeight: 46)
    }
}
