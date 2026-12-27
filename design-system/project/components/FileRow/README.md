A file row shows one file: a preview, its name, and one line that says what it is or why it stays.

## You provide

- The file, for its name and preview.
- The note.
- Whether it is ticked, in a dry run.

## The note

| Case | Note |
|------|------|
| Not read yet | The kind from Finder: `PDF document` |
| Sorted by the model, with no sentence | The kind from Finder |
| Sorted by the model | The model's sentence: `A payslip for December with pay and deductions.` |
| Sorted by its file type | `Sorted by file type` |
| The model is not sure | `Unsure.` and the model's sentence |
| The name does not say enough, after a quick check | `Unsure from the name` |
| No folder fits | `No folder fits.` and the model's sentence |
| The model is busy | `Model not ready` |
| Size is zero | `Empty file` |
| Changed in the last few seconds | `Still changing` |
| Unticked, in a dry run | The same note as before |
| Starts unticked, because you left it on the Desktop in an earlier run | `You kept this here.` and the model's sentence |
| You chose `Leave on Desktop`, or it was unticked when you sorted | `Your choice` |
| The move failed | `Couldn't move` |

When a file stays and there is no sentence, show the reason on its own.

## States

| State | Left edge | Right edge |
|-------|-----------|------------|
| Ticked | Checkbox, on | Folder menu |
| Unticked | Checkbox, off. Name in `muted`, preview at 55% | Folder menu |
| Stays | Nothing. In the list of all files, the space of a checkbox | Folder menu |
| Start, reading, sorted | Nothing | Nothing |

A file that has moved gets no tick. All of them moved, and the headline says so. Only a file that did not move has a note about it.

The folder menu has `Move To` with your folders, the folders by file type and the new ones in this run. Then `Leave on Desktop`.

## What you can do with a row

| Action | Result |
|--------|--------|
| Click | Selects it. Shift and Command select more |
| Space | Quick Look for the selected files |
| Double-click, or Return in the list | Opens the file |
| Control-click | `Move To`, `Leave on Desktop`, `Open`, `Quick Look`, `Show in Finder`. Before and after a dry run, only the last three |
| Drag to a folder tile, in a dry run | Sends the selected files to that folder |

## Rules

- A click selects, as in every Mac list. Only the checkbox, or Command-T, ticks a file.
- A row is `row-h` high. macOS draws its selection.
- Ask Quick Look for one preview, at the size of `peek`. The row and the Desktop tile show the same one smaller.
- The preview is the real Quick Look preview, fitted inside `thumb` (34 points) with its own shape. Until it loads, and when there is none, show the Finder icon in the same space, so the row does not move.
- A preview has a thin edge, so white pages show on white and dark pictures show on dark.
- The name takes one line and shortens in the middle, so the file extension stays. The previews here shorten at the end, because a browser cannot do the middle.
- The note takes one line and shortens at the end. Put the full name and the full note in the tooltip.
- The model writes the sentence. Show it as it is. Never use it as a title or a button.
- Never write the sentence to `memory.json`, to `history.jsonl` or to the log. It can hold private details.

## Accessibility

The checkbox is "Move December payslip.pdf". The menu is "Choose a folder for December payslip.pdf". The row is read as the name, the folder it goes to, and the note.
