The action bar holds every action for a run. It has one primary button.

The title bar has the name of the place and the controls that are not part of a run: the sidebar button, `Auto-Sort`, `Add Folder` and the search field. `Add Folder` is a menu with `New Folder…`, `Use Your Folders…` and `Folder List…`.

## Contents

| Phase | Left | Right |
|-------|------|-------|
| Start | Nothing | `Quick` or `Full`, `Sort Now`, `Dry Run` |
| Reading | Progress | `Cancel` |
| Dry run | `Dry Run Again`, `Check Contents` | `Cancel`, `Sort 16 Files` |
| Sorted | `Show in Finder` | `Undo`, `Done` |

## Rules

- The bar is `bar-h` high and always in the same place. It never scrolls.
- The last button on the right is the primary one. In the reading phase there is none.
- At the start the primary button is `Dry Run`, because it moves nothing. `Sort Now` is a plain button beside it.
- `Sort 16 Files` has the count, so you know what the click does. Give it room for the largest count of the run, so `Cancel` does not move when you untick a file.
- Turn off `Dry Run` and `Sort Now` when there are no loose files. Turn off `Sort` when no file is ticked.
- After a sort that moved nothing, turn off `Show in Finder` and `Undo`.
- `Undo` goes back to the start screen. Every file is on the Desktop again. A file that cannot go back has a notice there. After `Done`, `Undo Sort of 14 Files` in the Edit menu does the same. It asks first when the sort is more than an hour old.
- Actions for one folder or one file are in the side panel, never here.

## Quick and Full

- The switch sets how Stow checks files, for `Dry Run` and for `Sort Now`. It starts on `Quick`, and Stow remembers it for every place.
- `Quick` goes by the name of the file. `Full` reads the text or looks at the picture. It also uses where the file came from.
- `Full` goes by the name when Stow cannot read a file, such as a spreadsheet.
- Auto-sort always uses the full check, and it never goes by the name alone.
- `Check Contents` is there after a quick check, while files are left without a folder. It reads only those. Your changes stay, and nothing moves.
- `Cancel` while Stow reads them goes back to the dry run.

## Keys

| Key | Action |
|-----|--------|
| Return | `Dry Run` at the start, and `Done` after a sort. It never sorts, because a key held down would go on and move files |
| Command-Return | `Sort 16 Files`, in a dry run |
| Escape | `Cancel` while Stow reads. Not in a dry run, where it would throw away the run and your changes |
| Command-R | `Dry Run` or `Dry Run Again` |
| Shift-Command-R | `Sort Now` |
| Command-Z | `Undo`, after a sort. In a text field, it undoes typing |
