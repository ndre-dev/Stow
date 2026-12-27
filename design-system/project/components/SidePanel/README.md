The side panel shows the contents of the selected tile. It is the only place where files are listed.

After a dry run nothing is selected, and the panel lists every file. You can check the whole run with one scroll.

## You provide

- The selected tile, and the phase the window is in.

## Contents

| Selected | Title | Detail | Below it |
|----------|-------|--------|----------|
| Desktop, start | `On your Desktop` | Nothing | Files with their kind |
| Nothing, dry run | `All files` | Nothing | Every file under the name of its folder |
| Desktop, reading | `On your Desktop` | Nothing | Files with their kind, or the reason they stay once they are read |
| Desktop, dry run | `Stay on the Desktop`, or `Stay in Downloads` | `Choose a folder for any you want to move.` | Files with the reason they stay |
| Desktop, no loose files | `On your Desktop` | `No loose files.` | Nothing |
| Desktop, sorted | `Left on the Desktop` | Nothing | Files with the reason they stay |
| Folder, start | Its name | What it takes: `Takes bills, invoices, receipts.` | Nothing |
| Folder, reading | Its name | Nothing, or `No files so far.` | Files with their note |
| Folder, dry run | Its name | Nothing | Files with checkboxes |
| Folder, sorted | Its name | Nothing | Files with their note |
| Folder, no files | Its name | `No files for this folder.` | Nothing |
| New folder, dry run | Its name | `Stow makes this folder when you sort.` | Files with checkboxes |

The detail never repeats a count. The headline has the count for the run, and the caption of the tile has the count for the folder.

## What is selected

1. At the start and while Stow reads, the Desktop.
2. After a dry run, nothing. The panel lists all files.
3. After a sort, the Desktop if any file is left. If none is left, the first folder that got files.
4. A click on a tile selects it. In a dry run, `Show All` or a second click on the tile goes back to all files.
5. If the slider takes the selected folder away, the panel goes back to all files.

## The list of all files

1. The files that would move, under each folder, in the order of the tiles.
2. The files with no folder, under `Stay on the Desktop`.

The heading of a group has a checkbox for all its files, the name of the folder and the number of files. The checkbox shows a dash when only some are ticked. The heading stays at the top while you scroll through it. A folder with no files has no heading.

Every row in this list keeps the space of the checkbox, so the previews are in one line from top to bottom.

## Rules

- The panel is always open. It is `panel-w` wide at first, and you can drag its edge, up to 560 points. It sits on `surface`, with a `line` on its left edge.
- Another tile or phase starts the list at its top.
- While you search, the title is `Files with “invoice”` and the list has every file with that text in its name.
- The title and the buttons stay in place. Only the file list scrolls, with the scroll bar that macOS draws.
- A `line` sits above the file list, so the title stands apart from the folder names in it.
- The title row is `hit` high in every panel, with or without a button, so the title never shifts.
- The options button (`ellipsis`) shows for a folder that exists, except while Stow reads. It has `Show in Finder` and `Edit Folder…`. A folder that Stow sorts by file type has only `Show in Finder`. A new folder has `Don't Make This Folder`, which leaves its files where they are.
- `Show All` is a standard button beside the title. It shows in a dry run, when a tile is selected.
- The primary button is in the action bar, never here.
- In a dry run, keep the order in which Stow read the files. A file you move to another folder goes to the end of its list.

## Accessibility

The panel is a group named after its title. A change of selection does not move keyboard focus.
