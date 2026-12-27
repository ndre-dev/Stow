// The sidebar lists the folders that Stow tidies. The window shows the selected one.

import SwiftUI

struct Sidebar: View {
    let places: Places
    @State private var problem: String?

    var body: some View {
        List(selection: Binding(get: { places.current }, set: { if let id = $0 { places.select(id) } })) {
            Section("Tidy") {
                ForEach(places.all) { place in
                    row(place).tag(place.id).contextMenu { PlaceActions(places: places, place: place) }
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button { places.isAdding = true } label: {
                Label("Tidy Another Folder…", systemImage: "plus").frame(maxWidth: .infinity, minHeight: Token.hit, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .padding(.horizontal, Token.space4)
            .padding(.vertical, Token.space3)
        }
        .fileImporter(isPresented: Binding(get: { places.isAdding }, set: { places.isAdding = $0 }), allowedContentTypes: [.folder]) { result in
            guard case .success(let url) = result else { return }
            do { try places.add(url) } catch { problem = error.localizedDescription }
        }
        .fileDialogConfirmationLabel("Tidy This Folder")
        .fileDialogMessage("Stow sorts the loose files in the folder you choose. Folders inside it stay as they are.")
        .alert("Stow can't tidy this folder", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
        } message: { Text(problem ?? "") }
    }

    // The clock says that Stow sorts this folder by itself.
    private func row(_ place: Place) -> some View {
        HStack(spacing: Token.space1) {
            Label(place.name, systemImage: place.symbol).lineLimit(1)
            Spacer(minLength: 0)
            if place.autoSort != .off { Image(systemName: "clock").foregroundStyle(.secondary).imageScale(.small) }
        }
        .help(place.autoSort == .off ? place.path : "\(place.path)\nAuto-sort: \(place.autoSortState)")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(place.name)
        .accessibilityValue(place.autoSort == .off ? "" : "Auto-sort: \(place.autoSortState)")
    }
}

struct PlaceActions: View {
    let places: Places
    let place: Place

    var body: some View {
        Button("Show in Finder") { NSWorkspace.shared.open(place.url) }
        Button("Put Everything Back…") {
            places.select(place.id)
            places.board.isPuttingBack = true
        }
        .disabled(!places.board(place.id).canPutAllBack)
        if !place.isDesktop {
            Divider()
            Button("Stop Tidying \(place.name)") { stopTidying(place, in: places) }
        }
    }
}

// Without its record, Stow can't put the files back. So it asks first.
@MainActor
func stopTidying(_ place: Place, in places: Places) {
    let count = places.engine(place.id)?.moved.count ?? 0
    if count > 0 {
        let alert = NSAlert()
        alert.messageText = "Stop tidying \(place.name)?"
        alert.informativeText = "Your files stay where they are now. Stow forgets where it got \(counted(count)), so it can't put \(count == 1 ? "it" : "them") back later."
        alert.addButton(withTitle: "Stop Tidying")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
    }
    places.remove(place.id)
}

private extension Place {
    // The symbols that Finder uses for these folders.
    var symbol: String {
        if isDesktop { return "menubar.dock.rectangle" }
        let files = FileManager.default
        func isUser(_ folder: FileManager.SearchPathDirectory) -> Bool { files.urls(for: folder, in: .userDomainMask).first?.standardizedFileURL.path == path }
        return isUser(.downloadsDirectory) ? "arrow.down.circle" : isUser(.documentDirectory) ? "doc" : "folder"
    }
}
