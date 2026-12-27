// Quick Look pictures of files. They stay in memory while the window is open.

import QuickLookThumbnailing
import SwiftUI

@MainActor
@Observable
final class Previews {
    private var images: [PreviewFile.Key: NSImage] = [:]
    @ObservationIgnored private var asked: Set<PreviewFile.Key> = []

    func image(for file: PreviewFile) -> NSImage? { images[file.key] }

    // One size for every place. The rows and the Desktop tile show it smaller.
    func load(_ file: PreviewFile, scale: CGFloat) async {
        guard asked.insert(file.key).inserted else { return }
        let request = QLThumbnailGenerator.Request(fileAt: file.url, size: CGSize(width: Token.peek, height: Token.peek),
                                                   scale: scale, representationTypes: .thumbnail)
        images[file.key] = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
    }
}

extension PreviewFile {
    // A file keeps its picture when it moves, and gets a new one when it changes.
    struct Key: Hashable { let id: UInt64; let modified: Date }
    var key: Key { Key(id: id, modified: modified) }
}

// The Finder icon shows until there is a picture, and when there is none.
struct FilePicture: View {
    let file: PreviewFile
    let side: CGFloat
    @Environment(Previews.self) private var previews
    @Environment(\.displayScale) private var scale

    var body: some View {
        Group {
            if let image = previews.image(for: file) {
                Image(nsImage: image).resizable().scaledToFit()
                    .overlay { Rectangle().strokeBorder(Color(nsColor: .separatorColor)) }
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: file.url.path)).resizable().scaledToFit()
            }
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
        .task(id: file.key) { await previews.load(file, scale: scale) }
    }
}
