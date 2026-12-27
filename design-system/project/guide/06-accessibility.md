# Accessibility

## Keyboard

| Key | Action |
|-----|--------|
| Tab | Tiles, side panel, action bar, in that order |
| Arrow keys, in the tiles | Move the selection. The side panel follows |
| Arrow keys, in the file list | Move between files |
| Shift and Command, in the file list | Select more than one file |
| Space, or Command-Y | Quick Look for the selected files |
| Command-T | Tick or untick the selected files |
| Command-F | Search |
| Command-N | New folder |
| Command-1 to Command-9 | Show a place |
| Return, in the file list | Open the selected files |
| Command-R, Command-Return, Command-Z, Return, Escape | See the action bar |

Focus starts on the Desktop tile. When a dry run ends, it goes to the first file in the list, so you can check the run with the arrow keys, Space and Command-T.

A selected tile and a tile in focus look different. The selected one keeps its look while you are in the file list. The ring shows only where the keyboard is.

Keyboard focus shows as a 3-point ring in `focus`, just inside the edge of the tile or the row. Standard controls keep the ring that macOS draws.

## VoiceOver

- A tile is read as its name and caption: "Work, 3 files". Pictures are hidden.
- A preview is hidden. A row is read as its name, the folder it goes to, and its note.
- When a phase ends, VoiceOver announces the headline, then a notice if there is one. While Stow reads, it does not announce every file.
- Every symbol button has a label with the name of the thing it acts on.

## Colour and contrast

- Text has a contrast of 4.5 to 1 or more on every layer it uses, in both themes. Symbols and control edges have 3 to 1 or more. `build.py` checks the token pairs and stops if one fails. It cannot check colours that macOS supplies: standard controls, `ink` in the app, and an accent colour that is not blue. Look at those in the app.
- Colour is never the only sign. A grey folder says `Not used`. A folder that Stow would make has a dashed edge and says `New`. A selected tile has a filled name.

With Increase Contrast on, text, folder edges and symbols get stronger colours. They are in `MORE_CONTRAST` in `src/tokens.py`, and the previews here do not show them.

## Text size

macOS has no system-wide text size for apps. Stow uses the text styles, so it follows if that changes. Every text can wrap or has its full text in a tooltip.
