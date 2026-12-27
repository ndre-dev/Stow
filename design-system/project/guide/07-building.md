# Building

Stow is a SwiftUI window in an AppKit app, built with `swiftc`. It has no web view. The previews show the look, and Swift draws it.

## Tokens in Swift

`src/tokens.py` is the source. `build.py` writes `project/tokens.json` and `Sources/Tokens.swift` from it. Do not edit either by hand. `test.sh` fails when they are out of date.

| Token | In Swift |
|-------|----------|
| `ground`, `surface` | From the tokens. In macOS 27 `windowBackgroundColor` and `controlBackgroundColor` are the same colour, so the side panel would not stand out |
| `line` | `Color(nsColor: .separatorColor)` |
| `ink` | `.primary` |
| `muted` | From the tokens. The system secondary colour has too little contrast at 11 points |
| `action`, `on-action` | `Color.accentColor` on buttons, which macOS draws. The filled name of a selected tile uses `selectedContentBackgroundColor` and `alternateSelectedControlTextColor`, as Finder does |
| `focus` | `keyboardFocusIndicatorColor` |
| `select` | `Color.accentColor` at 15%, or 25% in dark |
| `folder-*`, `quiet-*`, `desk*`, `hover`, `warn-ink`, `danger-ink` | From the tokens, light and dark in one `NSColor` with a dynamic provider |
| Spacing, sizes, radii | `CGFloat` constants |

## Parts in Swift

| Part | How |
|------|-----|
| `FolderTile`, `DesktopTile` | A `ZStack` of two `Shape`s, previews and a symbol. The numbers are in their guides |
| Tiles | `LazyVGrid` with `GridItem(.adaptive(minimum: 124), spacing: 4, alignment: .top)`. Not `Columns`: it stacks each column by itself, so a two-line name pushes the tile below it out of its row |
| Focus on tiles | `.focusable(interactions: .edit)`, `@FocusState` and `.onMoveCommand`. Set the first focus in `.onAppear`. `.defaultFocus` sends every later change of focus back to the tiles |
| File list | A `ScrollView` with a `LazyVStack`, a `Section` for each folder and pinned headers. Not `List`: it selects a row on each click, and a click here ticks the file. The view keeps the row for the arrow keys itself |
| File row | With a checkbox: a `Toggle`, and a tap on the preview and the text that does the same. The folder menu stands apart. Without a checkbox: a `Menu` whose label is the whole row |
| `SidePanel` | An `HStack` with the tiles, a `Divider` and a column 280 points wide. Not `.inspector`: it has its own material and can be resized and closed |
| Previews | `QLThumbnailGenerator`, at the scale of the screen. Show `NSWorkspace.shared.icon(forFile:)` first |
| `ActionBar` | The last row of the window's `VStack`, 52 points high |
| Slider | `Slider` with `step: 1` and a `tick:` closure that returns a `SliderTick` with the name of the step |
| `FolderSheet`, menus | `FolderEditor` and `FolderActions` |
| `FolderList` | `FolderList`, a sheet with a list |
| `YourFolders` | `YourFolders`, a sheet with a `Toggle` for each folder |
| `PutBackAll` | `PutBackAll`, a sheet with a list |

- Keep previews in memory while the window is open. Do not write them to disk.
- Ask for a preview at one size, `peek`. The rows and the Desktop tile scale it down.
- `Screen.swift` decides every word on the screen, with no views in it. The tests cover it.
- The board keeps the answer of the model for the run. Each step is a plan made from it, so a change of step does not read a file again.
- A new folder is saved only when you sort, with the place that it is in.
- `SharedWords.swift` groups files by a word in their names, with no model.
- No tile moves in front of one that is there.
- Never write the model's sentence about a file to the disk.
- Symbols come from `symbol(for:)`.

## Check before you ship a screen

1. The window shows one headline and one primary button at most.
2. Files are listed in the side panel only.
3. It is right at 1120 by 700 and at 900 by 480, with the sidebar and without it, with no files and with 40.
4. It is right in light and dark, and with an accent colour that is not blue.
5. The keyboard reaches everything, and VoiceOver reads the headline when a phase ends.
6. No colour in the two tiles is typed by hand. Their shapes use the numbers in the Geometry tables, and nothing else.
7. Each count and each fact shows once. Take away any line the screen works without.
8. Go through the phases: the tiles and the buttons do not jump when a line, a notice or a count changes.
9. A click anywhere on a file row works, up to the folder menu.
10. It is right with `Show scroll bars` set to `Always` in System Settings.

## Add to the system first

If a screen needs something that is not here:

1. Look at how Finder, Photos and Reminders do it.
2. Use a part that is here, if one fits.
3. If none fits, add it here with a preview and a guide. Then build it.
