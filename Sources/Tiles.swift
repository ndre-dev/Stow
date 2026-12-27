// The two things Stow draws itself: a folder with files in it, and the Desktop.
// The numbers are in design-system/project/components/FolderTile and DesktopTile.

import SwiftUI

struct TileView: View {
    let tile: Tile
    let isSelected: Bool
    let hasRing: Bool
    var isWaiting = false
    var isTarget = false          // files are being dragged over it
    @State private var isHovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: Token.space2) {
            art.accessibilityHidden(true)
            VStack(spacing: 1) {
                Text(tile.name)
                    .font(.body)
                    .foregroundStyle(isSelected ? Color(nsColor: .alternateSelectedControlTextColor) : .primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .padding(.horizontal, Token.space2)
                    .padding(.vertical, 1)
                    .background(isSelected ? Color(nsColor: .selectedContentBackgroundColor) : .clear, in: .rect(cornerRadius: Token.radiusSm))
                Text(tile.caption)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Token.muted)
            }
        }
        .padding(.vertical, Token.space3)
        .padding(.horizontal, Token.space1)
        .frame(maxWidth: .infinity)
        .background(backdrop, in: .rect(cornerRadius: Token.radiusLg))
        .overlay {
            if hasRing || isTarget {
                RoundedRectangle(cornerRadius: Token.radiusLg)
                    .strokeBorder(isTarget ? Color.accentColor : Color(nsColor: .keyboardFocusIndicatorColor), lineWidth: 3)
            }
        }
        .contentShape(.rect(cornerRadius: Token.radiusLg))
        .onHover { isHovering = $0 }
        .animation(reduceMotion ? nil : Token.easeOut(Token.durFast), value: backdrop)
        .opacity(isWaiting ? 0.55 : 1)
        .help(tile.name)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(tile.name), \(tile.caption)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var backdrop: Color {
        isSelected ? .accentColor.opacity(scheme == .dark ? 0.25 : 0.15) : isHovering ? Token.hover : .clear
    }

    @ViewBuilder private var art: some View {
        if tile.look == .place {
            DesktopArt(files: tile.previews)
        } else {
            FolderArt(look: tile.look, symbol: symbol(for: tile.name), files: tile.previews, backdrop: backdrop)
        }
    }
}

struct FolderArt: View {
    let look: Tile.Look
    let symbol: String?
    let files: [PreviewFile]
    let backdrop: Color
    @Environment(\.colorScheme) private var scheme

    private static let places: [[(x: CGFloat, y: CGFloat, turn: Double)]] = [
        [], [(29, 0, -3)], [(13, 0, -6), (45, 2, 5)], [(5, 2, -7), (29, 0, 1), (53, 3, 7)],
    ]
    // A dashed edge means that the folder is not on the disk.
    private var isDashed: Bool { look == .planned }
    private var isQuiet: Bool { look == .quiet || look == .off }
    // With files, it has the blue of the folder that it will be.
    private var edge: Color { look == .planned && !files.isEmpty ? (scheme == .dark ? Token.folderFront : Token.folderBack) : Token.muted }
    private var top: CGFloat { look == .open || (isDashed && !files.isEmpty) ? 32 : 22 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if isDashed { FolderBack().stroke(edge, style: dash).mask(alignment: .top) { Rectangle().padding(-2).frame(height: top) } } else { FolderBack().fill(isQuiet ? Token.quietBack : Token.folderBack) }
            ForEach(Array(files.enumerated()), id: \.element.id) { index, file in
                let place = Self.places[min(files.count, 3)][index]
                FilePicture(file: file, side: Token.peek)
                    .rotationEffect(.degrees(place.turn))
                    .offset(x: place.x, y: place.y + (look == .closed || isQuiet ? 28 : 0))
                    .transition(.offset(y: 28))
            }
            front.offset(y: top)
        }
        .frame(width: Token.artW, height: Token.artH, alignment: .topLeading)
    }

    private var front: some View {
        let shape = RoundedRectangle(cornerRadius: 5)
        return ZStack {
            if isDashed {
                // It hides the lower part of the files, so it has the colour behind the tile.
                shape.fill(Token.ground)
                shape.fill(backdrop)
                shape.stroke(edge, style: dash)
            } else {
                shape.fill(isQuiet ? Token.quietFront : Token.folderFront)
            }
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 16))
                    .foregroundStyle(isDashed ? edge : isQuiet ? Token.quietInk : Token.folderInk)
            }
        }
        .frame(width: Token.artW, height: Token.artH - top)
    }

    private var dash: StrokeStyle { StrokeStyle(lineWidth: 1.5, dash: [4, 3]) }
}

struct FolderBack: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 14))
            path.addArc(tangent1End: CGPoint(x: 0, y: 9), tangent2End: CGPoint(x: 5, y: 9), radius: 5)
            path.addLine(to: CGPoint(x: 27, y: 9))
            path.addQuadCurve(to: CGPoint(x: 30.5, y: 10.5), control: CGPoint(x: 29, y: 9))
            path.addLine(to: CGPoint(x: 35, y: 15))
            path.addArc(tangent1End: CGPoint(x: 96, y: 15), tangent2End: CGPoint(x: 96, y: 72), radius: 5)
            path.addArc(tangent1End: CGPoint(x: 96, y: 72), tangent2End: CGPoint(x: 0, y: 72), radius: 5)
            path.addArc(tangent1End: CGPoint(x: 0, y: 72), tangent2End: CGPoint(x: 0, y: 14), radius: 5)
            path.closeSubpath()
        }
    }
}

struct DesktopArt: View {
    let files: [PreviewFile]

    private static let places: [(x: CGFloat, y: CGFloat, turn: Double)] = [
        (8, 20, -5), (36, 16, 3), (64, 21, 6), (20, 43, 4), (49, 42, -4), (74, 45, 2),
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 5)
                .fill(Token.desk)
                .overlay(alignment: .top) { Token.deskBar.frame(height: 6) }
                .clipShape(.rect(cornerRadius: 5))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(Token.deskLine) }
                .frame(height: 64)
                .offset(y: 8)
            ForEach(Array(zip(files, Self.places)), id: \.0.id) { file, place in
                FilePicture(file: file, side: 18).rotationEffect(.degrees(place.turn)).offset(x: place.x, y: place.y)
            }
        }
        .frame(width: Token.artW, height: Token.artH, alignment: .topLeading)
    }
}

// The place before a sort. It is larger, and holds more of the files, so you can see
// the pile that goes away.
struct BeforeView: View {
    let tile: Tile
    let folders: Int
    let isWide: Bool

    private static let places: [(x: CGFloat, y: CGFloat, turn: Double)] = [
        (8, 14, -6), (36, 11, 4), (65, 15, -3), (91, 12, 7), (12, 38, 5), (41, 36, -5), (68, 39, 3), (92, 37, -6),
        (6, 62, -3), (35, 61, 6), (63, 64, -7), (90, 62, 4),
    ]
    static let most = places.count

    var body: some View {
        let layout = isWide ? AnyLayout(VStackLayout(spacing: Token.space2)) : AnyLayout(HStackLayout(spacing: Token.space4))
        layout {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Token.desk)
                    .overlay(alignment: .top) { Token.deskBar.frame(height: 7) }
                    .clipShape(.rect(cornerRadius: 6))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Token.deskLine) }
                ForEach(Array(zip(tile.previews, Self.places)), id: \.0.id) { file, place in
                    FilePicture(file: file, side: 22).rotationEffect(.degrees(place.turn)).offset(x: place.x, y: place.y)
                }
            }
            .frame(width: Token.pileW, height: Token.pileH, alignment: .topLeading)
            VStack(alignment: isWide ? .center : .leading, spacing: 1) {
                Text(tile.name).lineLimit(2).multilineTextAlignment(isWide ? .center : .leading)
                Text(tile.caption).font(.subheadline).foregroundStyle(Token.muted)
                Text(folders == 0 ? " " : folders == 1 ? "1 folder" : "\(folders) folders").font(.subheadline).foregroundStyle(Token.muted)
            }
            .monospacedDigit()
        }
        .frame(width: isWide ? Token.pileW : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Now: \(tile.name), \(tile.caption)")
        .accessibilityAddTraits(.isButton)
    }
}

func symbol(for folder: String) -> String? {
    let symbols = [
        "Money": "banknote", "Home": "house", "Work": "briefcase", "Legal": "building.columns",
        "Code": "chevron.left.forwardslash.chevron.right", "Design": "paintbrush", "Photos": "photo",
        "Videos": "film", "Audio": "waveform", "Installers and archives": "shippingbox",
        "Documents": "doc.text", "Pictures": "photo", "Videos and audio": "film",
    ]
    return symbols[folder]      // none for the folders you make. The name says it
}
