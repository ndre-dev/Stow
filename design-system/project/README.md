Stow is a small Mac app that sorts loose files on your Desktop into folders. Apple's on-device model reads each file, so nothing leaves the Mac.

The window answers one question: where would each file go? A dry run shows the place as it is now, beside the place as it would be, with your files in real folders.

## Principles

### 1. The pile gets smaller

The Desktop tile and the folders are one picture. Files leave the first and go into the others. When a run is over, you can see the difference without reading.

### 2. Show the file, not its name

People know a file by how it looks. Show its real preview in the folder and in the list.

### 3. Nothing moves by surprise

A dry run says `16 files would move`. A sort says `Moved 16 files`. The two never look the same: folders are open in a dry run and closed after a sort. Every sort has `Undo`. A folder that Stow would not make is not on the screen.

### 4. Say why

Each file has a line that says what Stow saw in it, or why it stays. If Stow is not sure, it says `Unsure`.

### 5. A folder means a folder

The folder picture is a place that files go to. It is never decoration, a button for something else or a logo in the window.

### 6. The Mac does the rest

Buttons, menus, sheets, sliders and checkboxes are the standard ones. Stow draws only two things itself: the folder tile and the Desktop tile.

## The rules in short

1. Put the tiles on `ground` and the side panel on `surface`.
2. Show the Desktop tile first, then your own folders, then the ones that Stow made, then the new ones. In a dry run, put `Now` beside `After`, and show only folders that get files.
3. Draw a folder open when files go in, closed when none do, grey when Stow does not use it, and dashed when Stow would make it.
4. List files in the side panel only.
5. Use one headline and one primary button.
6. Use blue for folders and for the accent. Use `warn-ink` for a problem and `danger-ink` for an error or a removal. Use no other colour.
7. Take every colour and space of the two tiles from a token, and their shapes from the Geometry tables. Leave standard controls as macOS draws them.
8. Use the words in the Content guide. One word for one thing.
9. Add no gradients, no shadows of your own, no emoji, no badges and no live dots.
10. Say a thing once. If the headline or a tile has a count, the side panel does not repeat it.
11. Mark only the exception. A file that did not move has a note. The ones that moved do not.
12. Keep every line in its place when its text goes away, so nothing jumps.

## Signature components

| Component | Job |
|-----------|-----|
| `FolderTile` | One folder, with the files that go into it |
| `DesktopTile` | The files that are still on the Desktop |
| `SidePanel` | The contents of the selected tile |
| `FileRow` | One file: its preview, its name and why |

## Logo

The app icon is Pocket: a blue pocket with two files standing in it. It is the picture that the window shows, a file going into its place.

- The icon is for the Dock, Finder, alerts and pages about Stow. Do not put it in the window.
- Do not use the folder tile as a logo. The pocket has no tab and no folder outline.
- The orange of the second file is for the icon only. In the window it would look like a warning.
- The menu bar keeps the Apple symbols `tray`, `tray.full` and `exclamationmark.triangle`.
- Set the name in the system font, bold. There is no drawn wordmark.
- The source is `Icon/AppIcon.icon` in the app's repository. macOS makes the dark, clear and tinted versions from its layers.

## How to read the previews

The previews are web pages, and Stow is a Mac app. Controls and symbols in them are stand-ins. File names and pictures are made up. The guides and the tokens are what counts.

## Sections

| Section | Contents |
|---------|----------|
| Content | Voice, fixed words, numbers |
| Colour | What each colour is for, and the dark theme |
| Type | Four styles, three sizes, and where they go |
| Layout | The window, the tiles, sizes |
| Motion | What moves, and for how long |
| Accessibility | Keyboard, VoiceOver, contrast |
| Building | How the app takes this in |
| Changes to approve | What changes in behaviour, not only in looks |
