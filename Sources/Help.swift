// The help window: how to sort, and how to put files back. Kept short on purpose.

import SwiftUI

struct HelpView: View {
    private let topics = [
        ("Sort your files", "Choose Dry Run to see the folder as it is now, beside the folder as it would be. Nothing moves. Untick a file to leave it, or drag it to another folder. Then choose Sort."),
        ("Quick and Full", "Quick goes by the file's name. Full reads what is in the file, and takes longer. Check Contents reads only the files that a quick dry run could not place."),
        ("Put files back", "Undo puts back the last sort. Recent Sorts, in the File menu, has the last 10 sorts. You can put back one file or all of them. Put Everything Back, in the same menu, undoes all that Stow did in a folder. It also finds files that you renamed or moved to another folder there."),
        ("Sort by itself", "Auto-Sort, the clock at the top of the window, moves new files when they arrive or on a schedule. It is off until you turn it on. It never moves a file that you left or put back."),
        ("Folders you already have", "They are grey until you let Stow use them. Click one, then Use This Folder. Stow never changes what is already in it."),
        ("New folders", "A dashed folder is one that Stow makes when you sort. The slider sets how many there are. Broad has one for each kind of file. Balanced has one for each subject. Specific also splits subjects by the words in file names. Folder List, in the File menu, has the subjects that Stow looks for."),
        ("Better choices", "Stow reads the text under What goes in it when it chooses a folder. Name the kinds of file that belong there."),
        ("Your privacy", "Everything happens on this Mac. Stow sends nothing, and has no account and no tracking. It keeps file names and a list of moves, so that it can put files back. It never saves what is in a file. Show Log in Finder, in Settings, opens the folder with all of it."),
        ("What Stow never does", "Stow never deletes or overwrites a file, and never moves a folder."),
    ]

    var body: some View {
        Form {
            ForEach(topics, id: \.0) { title, text in
                Section {
                    VStack(alignment: .leading, spacing: Token.space1) {
                        Text(title).font(.headline).accessibilityAddTraits(.isHeader)
                        Text(text).foregroundStyle(Token.muted).fixedSize(horizontal: false, vertical: true)
                    }
                    .textSelection(.enabled)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 620)      // it scrolls, so it also fits a small screen
    }
}

@MainActor
func makeHelpWindow() -> NSWindow { makePanel("Stow Help", HelpView()) }

// A window of one size, for Settings and Help.
@MainActor
func makePanel(_ title: String, _ view: some View) -> NSWindow {
    let window = NSWindow(contentViewController: NSHostingController(rootView: view))
    window.title = title
    window.styleMask = [.titled, .closable]
    window.isReleasedWhenClosed = false
    window.center()
    return window
}
