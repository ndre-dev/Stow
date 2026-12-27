// The sheet where you choose which folders in a place Stow can put files into.

import SwiftUI

struct YourFolders: View {
    let places: Places
    let board: Board
    @Environment(\.dismiss) private var dismiss
    @State private var here: [Places.FolderHere] = []
    @State private var chosen: [String: Folder] = [:]
    @State private var known: [String: Folder] = [:]         // so a second tick is instant
    @State private var looking: Set<String> = []

    private var place: Place { board.place }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(place.isDesktop ? "Folders on Your Desktop" : "Folders in \(place.name)").font(.headline).accessibilityAddTraits(.isHeader)
            Text("Stow can put files into the folders you tick. It never moves, renames or deletes what is already in them.")
                .foregroundStyle(Token.muted).fixedSize(horizontal: false, vertical: true)
                .padding(.top, Token.space1).padding(.bottom, Token.space4)
            if here.isEmpty {
                Text("There are no folders \(place.here).").foregroundStyle(Token.muted).frame(maxWidth: .infinity, minHeight: 120)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) { ForEach(here) { row($0) } }.padding(.vertical, Token.space1)
                }
                .frame(height: min(CGFloat(here.count) * 46 + 2 * Token.space1, 322))
                .background(Token.surface, in: .rect(cornerRadius: Token.radiusLg))
                .overlay { RoundedRectangle(cornerRadius: Token.radiusLg).strokeBorder(.separator) }
            }
            HStack {
                if board.phase == .dryRun { Text("Saving clears the dry run.").font(.subheadline).foregroundStyle(Token.muted) }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") {
                    board.use(here.compactMap { chosen[$0.name] })
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!looking.isEmpty)
            }
            .padding(.top, Token.space4)
        }
        .padding(Token.space5)
        .frame(width: 460)
        .onAppear {
            here = places.foldersHere(place.id)
            let usable = Set(here.filter { $0.refusal == nil }.map(\.name))
            chosen = Dictionary(uniqueKeysWithValues: place.yours.filter { usable.contains($0.name) }.map { ($0.name, $0) })
            known = chosen
        }
    }

    private func row(_ folder: Places.FolderHere) -> some View {
        Toggle(isOn: Binding(get: { chosen[folder.name] != nil }, set: { tick(folder.name, $0) })) {
            VStack(alignment: .leading, spacing: 1) {
                Text(folder.name).lineLimit(1).truncationMode(.middle)
                Text(note(folder)).font(.subheadline).foregroundStyle(Token.muted).lineLimit(1).truncationMode(.tail)
            }
            .padding(.leading, Token.space1)
        }
        .toggleStyle(.checkbox)
        .disabled(folder.refusal != nil)
        .help(note(folder))
        .padding(.horizontal, Token.space3)
        .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
    }

    private func note(_ folder: Places.FolderHere) -> String {
        if let refusal = folder.refusal { return refusal }
        if looking.contains(folder.name) { return "Looking at the names in it" }
        if let about = chosen[folder.name]?.description { return "Takes \(about)" }
        return folder.inside == 0 ? "Empty" : "\(folder.inside) inside"
    }

    private func tick(_ name: String, _ on: Bool) {
        guard on else { chosen[name] = nil; return }
        if let folder = known[name] { chosen[name] = folder; return }
        // Until Stow knows more, the name says what goes in it.
        chosen[name] = Folder(name: name, description: name.lowercased(), isYours: true)
        guard looking.insert(name).inserted else { return }
        Task {
            let folder = await board.proposal(for: name)
            looking.remove(name)
            keep(folder)
        }
    }

    private func keep(_ folder: Folder) {
        known[folder.name] = folder
        if chosen[folder.name] != nil { chosen[folder.name] = folder }
    }
}
