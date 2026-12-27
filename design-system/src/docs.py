"""One guide per component: writes nothing itself, build.py reads GUIDES."""
GUIDES = {
"SmallWindows": """The welcome, Settings and Help say what Stow is and how to change it. They use standard Mac forms.

## Welcome

- It fills the main window the first time, and never again. Stow reads no folder before `Continue`.
- It has the app icon, three promises and one button. The line under the button says that macOS will ask for access.
- Someone who already has folders in Stow does not see it.

## Settings

- It opens with Command-comma, from the menu bar or from the auto-sort settings.
- It has only what is for the whole app: login, notifications, the command and the log. What belongs to one place stays in the auto-sort settings.
- A change works at once. When one fails, the line under its group says why.

## Help

- It opens with Command-?. It has eight short topics.
- Write what a person wants to do, not how Stow works inside.

## Accessibility

Every title is a heading. Return is `Continue` on the welcome.
""",
"FolderTile": """The folder tile is one folder, drawn as a real folder, with the files that go into it showing at the top.

## You provide

- The folder's name.
- Its state, and the count for its caption.
- Up to three file previews.

## States

| State | Picture | Caption |
|-------|---------|---------|
| Start, tidy | Closed, blue | `12 inside`, or `Empty` |
| Reading or dry run, not on the disk yet | Open, dashed in blue, previews show | `New, 3 files` |
| The same, after you took all its files out | Closed, dashed, until you select another tile | `New, no files` |
| Start, a folder of yours that Stow does not use | Closed, grey | `Not used` |
| Reading or dry run, files go in | Open, blue, previews show | `3 files` |
| Selected, and you took all its files out | Closed, grey | `Nothing new` |
| Sorted | Closed, blue | `3 moved` |

A tile can also be under the pointer (`hover`), selected (`select`, and the name on `action`) or in keyboard focus (`focus` ring).

An unticked file stays in its folder, so you can tick it again. The caption then says how many are ticked: `2 of 3 files`. When none is ticked, it says `0 of 3 files`. The tile goes away when you select another one, because the folder gets nothing.

## Geometry

The picture is `art-w` by `art-h`, 96 by 72 points. The origin is at the top left.

- **Back:** the full width, from y 15 to 72. The tab runs from x 0 to 27 at y 9, then slopes to y 15 at x 35. Corners are 5.
- **Front:** a rectangle of the full width with corners of 5. Its top is at y 32 when the folder is open, and at y 22 when it is closed. It always ends at y 72.
- **New:** the same shapes with a dashed edge of 1.5 in `muted`. The front has the colour of whatever is behind the tile, so it still hides the lower part of the previews.
- **Previews:** `peek` square, 38 points. They sit between the back and the front, so the front hides their lower part.
- **Symbol:** 20 points, in the centre of the front.

| Previews | x, y and turn of each |
|----------|-----------------------|
| 1 | 29, 0, -3° |
| 2 | 13, 0, -6° and 45, 2, 5° |
| 3 | 5, 2, -7° and 29, 0, 1° and 53, 3, 7° |

Show the first three files in the order of the side panel. Never add a "+11" badge. The caption has the count.

## Rules

- Every folder is the same blue. Its symbol and its name tell folders apart.
- Grey means that no file goes in. It does not mean that the folder is empty.
- The dashed outline means one thing: Stow makes this folder when you sort. A filled one is always on the disk.
- Never show a folder that is not on the disk and gets no files. A person cannot tell if Stow will make it.
- Never say `Empty` for a folder that does not exist.

## Groups

The tiles are one group with a heading.

| Screen | Heading | Tiles |
|--------|---------|-------|
| Start | `On your Desktop`, or `In Downloads` | The place, then your folders that Stow uses, the ones that Stow made, and your folders that it does not use |
| Reading and dry run | `After` | The place with the files that stay, then only the folders that get files |
| Sorted | `On your Desktop`, or `In Downloads` | The place, then the folders that got files |

- Stow makes its folders straight in the place. It never makes one with a name that you already use. Your own folder then says that files for it stay where they are.
- The folders that Stow does not use show only on the start screen, 12 at most. `Choose…` beside the heading opens `YourFolders` with all of them.
- A grey folder says why in the side panel, and has the button `Use This Folder` there.
- The up and down arrows keep to the column.
- A name takes two lines at most, then ends in an ellipsis. The tooltip has the full name.
- A folder with no symbol of its own has a blank front. Its name says what it is.
- Control-click opens the same menu as the options button in the side panel.
- Do not use the picture anywhere else, and do not make it larger.

## Accessibility

The label is the name and the caption: "Work, 3 files". The picture is hidden from VoiceOver. The tiles are one list: arrow keys move the selection, and Tab goes to the side panel.

## Motion

A folder opens and closes over `dur-move` with `ease-out`. See Motion.
""",
"DesktopTile": """The Desktop tile shows the files that are still on the Desktop. Its pile gets smaller as files go into folders.

It is always the first tile. In a run, a larger picture of the place stands beside it under `Now`, with the whole pile. The tile under `After` has only the files that stay.

## You provide

- The number of loose files, or the number that stay.
- Previews of up to six of them. The picture under `Now` has up to 12.

## States

| State | Picture | Caption |
|-------|---------|---------|
| Start | Up to six files | `25 files` |
| Reading | The files with no folder so far | `16 files` |
| Dry run | The files that stay | `9 stay`, `1 stays` |
| Sorted | The files left | `12 left` |
| Tidy | An empty Desktop | `No files` |
| Under `Now`, in a run | Up to 12 files, larger | `25 loose files`, and the number of folders below it |

In a dry run, the tile counts every file that stays where it is: one with no folder, one that you unticked, and one that you sent back with `Leave on Desktop`. The number under `Now` is always this count and the files that would move together.

## Geometry

The picture is 96 by 72 points. The Desktop is a rectangle from y 8 to 72 with corners of 5, an edge of 1 point in `desk-line`, and a bar 6 points high along its top. Each file is 18 points square.

| File | x, y and turn |
|------|---------------|
| 1, 2, 3 | 8, 20, -5° and 36, 16, 3° and 64, 21, 6° |
| 4, 5, 6 | 20, 43, 4° and 49, 42, -4° and 74, 45, 2° |

The picture under `Now` is `pile-w` by `pile-h`, 124 by 96 points, with corners of 6 and a bar 7 points high. Each file is 22 points square, in three rows of four.

| Row | x, y and turn |
|-----|---------------|
| 1 | 8, 14, -6° and 36, 11, 4° and 65, 15, -3° and 91, 12, 7° |
| 2 | 12, 38, 5° and 41, 36, -5° and 68, 39, 3° and 92, 37, -6° |
| 3 | 6, 62, -3° and 35, 61, 6° and 63, 64, -7° and 90, 62, 4° |

Place files in this order. Never place them at random, because the picture must not change when nothing has changed.

## Rules

- One Desktop tile in the window, always first.
- `Now` does not change during a run. It has no selection and no menu. A click on it shows all files in the side panel.
- It never shows folders from the Desktop. Stow does not touch them.
- An empty Desktop is the reward. Add no tick, no confetti and no message to it.

## Accessibility

The label is "Desktop, 9 stay". Zero is "Desktop, No files". The picture under `Now` is "Now: Desktop, 25 loose files".
""",
"SidePanel": """The side panel shows the contents of the selected tile. It is the only place where files are listed.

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
- While you search, the title is `Files with \u201cinvoice\u201d` and the list has every file with that text in its name.
- The title and the buttons stay in place. Only the file list scrolls, with the scroll bar that macOS draws.
- A `line` sits above the file list, so the title stands apart from the folder names in it.
- The title row is `hit` high in every panel, with or without a button, so the title never shifts.
- The options button (`ellipsis`) shows for a folder that exists, except while Stow reads. It has `Show in Finder` and `Edit Folder…`. A folder that Stow sorts by file type has only `Show in Finder`. A new folder has `Don't Make This Folder`, which leaves its files where they are.
- `Show All` is a standard button beside the title. It shows in a dry run, when a tile is selected.
- The primary button is in the action bar, never here.
- In a dry run, keep the order in which Stow read the files. A file you move to another folder goes to the end of its list.

## Accessibility

The panel is a group named after its title. A change of selection does not move keyboard focus.
""",
"FileRow": """A file row shows one file: a preview, its name, and one line that says what it is or why it stays.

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
""",
"Headline": """The headline says in one sentence what has happened, or what would happen.

## You provide

- The phase and the count.

## Text

| Phase | Headline | Detail |
|-------|----------|--------|
| Start | `25 files on your Desktop` | `Stow leaves your own folders alone.` |
| Start, with folders of yours | `25 files on your Desktop` | `Stow adds files to 2 of your folders and leaves the others alone.` |
| Tidy | `Your Desktop is tidy` | `Stow leaves your own folders alone.` |
| Reading, quick check | `Reading file names` | `14 of 25` |
| Reading, full check | `Reading your files` | `14 of 25` |
| Reading, Sort Now | `Reading your files` | `14 of 25. Stow moves them when it has read them all.` |
| Dry run, quick check | `16 files would move` | `Checked by name. Nothing has moved yet.` |
| Dry run, full check | `16 files would move` | `Nothing has moved yet.` |
| Dry run, none ticked | `No files to move` | `Nothing has moved yet.` |
| Sorted | `Moved 16 files` | `They are in their folders on your Desktop.` |
| Sorted, but nothing moved | `No files moved` | The first notice |
| No access | `Stow can't read your Desktop` | `Allow it in System Settings, then open this window again.` |

## Rules

- One headline in the window, in `t-headline`. The detail is one line of `t-body` in `muted`.
- The detail always has its line, even when it is empty. A notice takes the same line. So the tiles stay where they are from one phase to the next.
- The detail adds one fact. It never says the headline again, and never explains a checkbox or a button.
- The count is the number of ticked files. It changes at once when you tick a file.
- `would move` is only for a dry run. `Moved` is only for files that have moved.
- No buttons beside the headline. They are in the action bar.

## Accessibility

The headline and detail are read as one heading. When the phase changes, VoiceOver announces the headline.
""",
"ActionBar": """The action bar holds every action for a run. It has one primary button.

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
""",
"BreadthSlider": """The slider sets how many folders Stow makes, from Broad to Specific. The folders under `After` change as you move it.

## You provide

- The step: `Broad`, `Balanced` or `Specific`. Stow remembers it.
- How many folders get files.
- Whether the model is looking for more folders now.

## The steps

| Step | Line under the count | Folders |
|------|----------------------|---------|
| `Broad` | `One for each kind of file` | Documents, Pictures, Videos and audio, Code, Installers and archives. Five at most |
| `Balanced` | `One for each subject` | The folders in your list, such as Money. For files that fit none, up to four new ones, such as Recipes. The default |
| `Specific` | `Subjects split by file name` | The same, but files whose names share a word get their own folder: Payslips and Bills in place of Money |

The steps must look different on any place with more than a few files. For the same 42 made-up files, Broad makes 5 folders, Balanced 14 and Specific 22.

The slider snaps to a step. Each step has a mark and its name below it, and the name of the current step is in `ink`. A click on a name goes to that step.

## What happens when the step changes

1. The mark, the line, the folders, the Desktop tile, the headline and the file list all change at once.
2. A folder that is in both steps keeps its place.
3. Each new folder fades in and grows from 92% to full size over `dur-move`. Its files drop in from above, `dur-fast` later. The next folder starts `dur-step` after the one before.
4. Only Balanced needs the model, and only for files that fit no folder. While it looks, the line says `Looking for more` with a small spinner. The folders that Stow knows about already show.

`ScreenSlider` shows it.

## Rules

- A folder that is on the disk keeps its files at every step. The slider only changes the folders that Stow would make.
- A file that you moved or unticked keeps your choice at every step.
- What the window shows is what `Sort` does. A new folder needs no other step.
- Keep the answer of the model until the run ends, so that going back to a step is instant.
- Wait 250 ms before you ask the model, so a drag past `Balanced` does not ask for it. If the slider moves again, drop the old request.
- The slider stands in the heading of `After`, over the folders that it changes. It is `slider-w` wide. When there is no room beside the heading, it goes under it, at full width.
- It shows in a dry run only. While Stow reads, its space stays empty.
- It also works when the model is not ready. `Broad` then sorts every file by its kind.
- Auto-sort uses `Broad` when it is set. The other two steps are the same for auto-sort, because one new file has nothing to share a word with.

## Accessibility

The label is "New folders". The value is the step and its line: "Broad. One for each kind of file". Arrow keys move one step. When the model has finished, VoiceOver announces the count: "14 folders". With Reduce Motion, folders appear and go with no movement and no fade.
""",
"Notice": """A notice says what went wrong, and what still works or what to do.

## You provide

- One or two short sentences.

## Rules

- The first notice takes the place of the detail under the headline, so the tiles stay where they are. Any others go below it.
- A notice takes one line. A long one ends in an ellipsis, and the tooltip has all of it.
- A notice comes only when a phase starts or ends, together with the new headline. It never pushes the tiles away while you look at them. Each has the warning symbol in `warn-ink` and its text in `ink`.
- The start screen with Apple Intelligence off has one: see `ScreenNotice`.
- Use one for a problem with the model, a file that did not move, or a mistake in `folders.json`.
- Show one notice for each file that did not move. With more than three, show three and then `4 more files did not move.`
- No box and no fill. The symbol is enough.
- When Stow cannot read the Desktop, there is nothing else to show, so it has its own screen.
- Never use a notice for good news or a tip.

## Accessibility

VoiceOver announces a new notice. The symbol's label is "Warning".
""",
"FolderSheet": """The folder sheet adds a folder, or edits one that you have.

## Contents

`Name:`, `What goes in it:`, `Only pictures`, then one line of help or one error.

## Rules

- It is a standard sheet, 440 points wide, with a standard form. The preview is a stand-in.
- The primary button is `Create` for a new folder and `Save` for one that you have. It is off until both fields have text and the name is allowed.
- The empty fields show an example in grey: `Receipts`, and `shop receipts, order emails, warranties`.
- The error takes the place of the help line, so the sheet does not change height.
- `Remove Folder…` is on the left, in `danger-ink`, and only when you edit. It asks first, and says that the files in the folder stay where they are. It is off when only one folder is left.
- `Edit Folder…` is off while Stow reads.
- A new folder joins an open dry run. A change to a folder ends it, and the help line says so.
- For a folder of yours, `Name:` is off, because Stow never renames it. The button on the left is `Stop Using Folder…`.

## Errors

| Cause | Text |
|-------|------|
| Name in use | `You already have a folder with this name.` |
| Name not allowed | `Use a name without / or : that doesn't start with a dot.` |

## Accessibility

Focus starts in `Name`. The error is read when it appears. Return is the primary button. Escape cancels.
""",
"PutBackAll": """The sheet that undoes everything that Stow did in a place. It shows what goes back before anything moves.

## You provide

- The files that can go back, with where each one is now.
- The files that can't, with the reason.

## Contents

1. The title: `Put everything back on your Desktop?`, or `Put everything back in Downloads?`
2. What goes away and what stays.
3. The files that can't go back, first, under `2 files can't go back`. Without any, there are no headings.
4. The files that can go back.
5. `Cancel`, and a button that says how many: `Put 14 Files Back`.

## The line under a name

| File | Text |
|------|------|
| Where Stow put it | `In Money` |
| Moved since | `In Taxes, where you moved it` |
| Renamed since | `In Money. It was scan.pdf` |
| Can't go back | `It is in the Trash.`, `It is now in Documents.`, `It is now in Site, a code project.` or `Stow can't find it. You may have deleted it.` |

## Rules

- It opens from the File menu, and from the menu of a place in the sidebar. It is off when there is nothing to put back.
- The button is not red. Nothing is lost: the files move, and you can sort them again.
- A note beside the buttons says when a dry run goes away, or that auto-sort stays on.
- `Stop Tidying` asks first when Stow still has moves on record, because it then forgets them.

## Accessibility

Each row reads its name and its line as one. The headings are headings. Escape cancels, and Return puts the files back.
""",
"FolderList": """The sheet with your folder list: the subjects that Stow sorts into, in every place.

It has its own sheet because a folder in the list may never be needed. In the window it would look like a folder that Stow is about to make.

## You provide

- The folders in the list, with what goes in each one.

## Where it opens

- `Folder List…` in the menu of the `Add Folder` button, and in the File menu.

## Rules

- `Edit…` opens `FolderSheet` over it, for the name, the text and `Remove Folder…`.
- `New Folder…` opens the same sheet, empty.
- A folder that a dry run makes does not go into this list. It belongs to the place where it is.
- Folders by file type are not in the list, because you cannot edit them.
- In a dry run, a line says `A change clears the dry run.`
- The list is 330 points high at most, then it scrolls. A row is 46 points high.
- `Done` is the primary button. Changes are saved in the other sheet, so there is no `Cancel`.

## Accessibility

A row is read as its name and what goes in it. The label of the button is "Edit Money". Return is `Done`.
""",
"YourFolders": """The sheet where you choose which folders in a place Stow can put files into. They were there before Stow.

## You provide

- The folders directly inside the place, with the number of things in each one.
- The ones that Stow uses now.

## Contents

1. The title: `Folders on Your Desktop`, or `Folders in Downloads`.
2. One sentence that says what Stow can do, and what it never does.
3. A list with a checkbox, the name and one line for each folder.
4. `Cancel` and `Save`.

## The line under a name

| State | Text |
|-------|------|
| Not ticked | `12 inside` or `Empty` |
| Ticked, while Stow looks | `Looking at the names in it` |
| Ticked | `Takes invoices, hosting bills` |
| Can't be used | `A code project`, `Stow tidies this folder`, `Stow can't use this name` or `You can't change this folder` |

## Rules

- No folder is ticked at first. Stow uses only the ones that you choose.
- Nothing changes before `Save`. `Save` is off while Stow looks at a folder.
- A folder that can't be used stays in the list with its reason. Links, apps, hidden folders and the folders that Stow made are not in it.
- The choice is for this place only. Files go straight into the folder.
- Stow never makes, renames or removes one of these folders.
- A folder of yours has the same tile as the others and stands beside the place. In the list of files, its heading says `Your folder`. A folder that Stow would make has `New folder`.
- The list shows up to seven folders, and then it scrolls.
- Saving ends a dry run, and the sheet says so.

## Accessibility

Each row is one checkbox. Its label has the name and the line under it. Return is `Save`. Escape is `Cancel`.
""",
"Sidebar": """The sidebar lists the folders that Stow tidies. The window shows the selected one.

## Contents

1. `Tidy`, the heading.
2. Each place: its symbol and its name. The Desktop comes first and is always there.
3. A small clock at the end of a row, when auto-sort is on there. The tooltip and VoiceOver say what is set.
4. `Tidy Another Folder…`, at the bottom. It opens the macOS folder panel.

Control-click a place for `Show in Finder`, `Put Everything Back…` and `Stop Tidying Downloads`. The Desktop has no `Stop Tidying`. The files stay where they are. It asks first only when Stow still has moves on record there.

## Look

- It is the sidebar that macOS draws, with its own selection and background. Do not colour it.
- It is `sidebar-w` wide at first and runs the full height of the window. Its edge can be dragged.
- The button beside the title and Control-Command-S hide it. Stow remembers that.
- Do not put counts in the rows. Only the place in the window is up to date.

## Keys

The up and down arrows change the place while the sidebar has the focus. Command-1 to Command-9 do it from anywhere.

## Rules

- A place has its own loose files, its own folders, its own run and its own auto-sort. All places share one list of folders. A place can also use folders that were already in it, see `YourFolders`.
- A dry run stays in its place while you look at another one. It ends if you rename or remove a folder.
- When a place is missing, the window says `Stow can't find Downloads`, with `Find Folder…` and `Stop Tidying Downloads`.
- Stow refuses a folder when moving its files could break something: the home folder, a whole disk, `Library`, `Applications`, a code project, and anything inside a folder that Stow sorts into. An alert says why in one sentence.
- The place tile uses the Desktop picture for every place.
- On the Desktop, write `on your Desktop`. Elsewhere, write `in Downloads`.
""",
"AutoSort": """The auto-sort settings say when Stow moves files in this place without asking. They open from the title bar, in a popover.

## The button

It is a clock in the title bar, outlined when auto-sort is off and filled when it is on. The tooltip and VoiceOver say `Auto-sort` and what is set.

## Contents

| Setting | Shows | Values |
|---------|-------|--------|
| `Auto-sort Desktop` | Always | `Off`, `When a file arrives`, `On a schedule` |
| `Repeat` | With a schedule | `Every day` or one day of the week |
| `Time` | With a schedule | A time |
| `Include older files` | With a schedule | On or off. Off at first |
| `Open Settings…` | With auto-sort on, while Stow does not open at login | It opens the Settings window |

One line under the first group says what the choice does. A change works at once, so there is no `Save`.

## What Stow may do without asking

- It is off until you turn it on, for each place.
- It moves only files that came after you turned it on, unless you include older files.
- It never moves a file that you left or put back, a file in an open dry run, or a file that changed in the last 10 minutes.
- It moves a file only when both answers of the model agree, or the file type decides.
- It never adds a folder. Files it is unsure about wait in the menu bar.
- Every move stays on record until you put it back. `Recent Sorts` has the last 10 sorts, and `PutBackAll` undoes them all.
- A run that was missed happens once, when Stow can.
""",
"MenuBar": """The menu bar item shows how many new files wait for a decision.

## States

| State | Symbol | Text |
|-------|--------|------|
| Files waiting | `tray.full` | The number |
| Nothing waiting | `tray` | Nothing |
| A problem | `exclamationmark.triangle` | The number, if there is one |

## The menu

1. `Open Stow`.
2. Each problem, with `Open Privacy Settings…` when macOS does not let Stow read a place.
3. The files that wait, each with its folder: `December payslip.pdf to Money`. Its submenu has `Move to Money`, `Leave on Desktop` and `Show in Finder`. With auto-sort on, files that Stow is unsure about are here too, as `Poem.txt, unsure`. Their submenu has `Move to` for each of your folders. With more than one place, the name of the place is above its files.
4. `Recent Sorts`. Its submenu has the last 10 sorts, such as `3 files from Desktop, today at 16:18`. Each one has `Put All Back`, then its files with `Put Back` and `Show in Finder`. A sort by auto-sort or `stowctl` says so.
5. `Settings…` and `Quit Stow`. With auto-sort on, `Quit Stow` asks first, and offers to stay in the menu bar.

## The menus of the app

While a window is open, Stow has the menus of a Mac app: Stow, File, Edit, View, Window and Help. Every button in the window has a command there, with its shortcut. A command that can do nothing is off. The View menu lists the places, with Command-1 to Command-9. `Stow Help` opens a small window with six short topics.

## Notifications

When auto-sort moves files, Stow can say so in a notification with a `Put Back` button. A switch in Settings turns it off.

## Rules

- It is a standard menu with standard rows. Add no pictures, no colour and no custom views.
- The symbol takes the colour of the menu bar. It never turns red and never moves.
""",
"Buttons": """Buttons are the standard macOS buttons. These cards are stand-ins.

| Kind | SwiftUI | Use |
|------|---------|-----|
| Primary | `.buttonStyle(.borderedProminent)` | The last button in the action bar, and in the sheet |
| Standard | default | Every other action |
| Destructive | `role: .destructive` | `Remove Folder` only |
| Symbol | `.menuStyle(.borderlessButton)` | The folder menu and the options menu |

## Rules

- One primary button in the window at a time.
- Use `controlSize(.large)` in the action bar and the regular size in the side panel.
- A label names what the click does, in title case: `Sort Now`, `New Folder…`, `Don't Make This Folder`. Never `OK`, `Yes`, `Submit` or `No Thanks`.
- `Cancel` looks the same everywhere.
- Do not set a height, a radius or a colour on a button. macOS does that, and it follows the accent colour of the person. The one exception is the label of `Remove Folder`, in `danger-ink`.
""",
"Motion": """The main movement in Stow: files go down into a folder, and the folder closes. Click the button to see it. `ScreenSlider` shows the other one.

| Moment | What moves |
|--------|------------|
| A file gets a folder, while Stow reads | The folder opens: its front goes from y 22 to 32, and the preview rises 28 points |
| Sort | The previews go down 28 points and the front rises from y 32 to 22 |
| Undo | Nothing. The start screen shows at once |
| The slider moves to a new step | New folders arrive, one after another: see `BreadthSlider` |

Each takes `dur-move` with `ease-out`. The Motion guide has the rest.
""",
"Symbols": """Stow uses SF Symbols, by name. The drawings on this card are stand-ins, so use the names.

- On a folder, a symbol is 20 points in `folder-ink`, or in `quiet-ink` on a grey folder.
- In a row or a menu, it is 14 points in `muted`.
- Use the regular weight and the monochrome style.
- Do not add a symbol to a button that has words.
- Do not use emoji.
""",
"ScreenStart": """The window when you open it. It shows the pile, and the folders that are there.

Top to bottom: headline, the Desktop tile, the folders on the disk, the action bar. The Desktop is selected, so the side panel lists the loose files.

- Hero: the full Desktop tile beside the closed folders.
- Primary: `Dry Run`. `Sort Now` and the switch for `Quick` and `Full` are beside it.
- The files are not read yet, so each row shows only its kind. A click on a row does nothing.

Does not belong here: a folder that is not on the disk. Nobody knows yet if Stow will make it. A welcome message. Totals from past sorts.
""",
"ScreenReading": """The window while Stow reads. `Now` keeps the whole pile. Under `After`, files leave the Desktop tile and show in their folders, one at a time.

- Hero: the folders as they open.
- Primary: none. `Cancel` is the only action.
- A folder shows when it gets its first file. Tiles keep their places, and a new one goes at the end of its kind.
- The space of the slider stays empty.
- You can select a tile. Checkboxes and menus are off until the end.

Does not belong here: a spinner over the window, grey bars in place of files, a time estimate, the name of the file being read.
""",
"ScreenDryRun": """The window after a dry run. Nothing has moved. `Now` is the place as it is. `After` is the place if you choose `Sort 16 Files`.

- Hero: the pile under `Now`, beside the open folders under `After`.
- Under `After`, show only what would be there: the Desktop tile with the files that stay, then the folders that get files. A folder that gets nothing does not show.
- No tile is selected, so the side panel lists every file under its folder. One scroll checks the whole run.
- Primary: `Sort 16 Files`. It does exactly what `After` shows, new folders too.
- Order of tiles: the Desktop, your own folders, the ones that Stow made, then the new ones.

Does not belong here: a folder that Stow would not make, a question for each new folder, a percentage, how sure the model is.
""",
"ScreenFolder": """The same dry run with a folder selected. The side panel shows its files, with a checkbox on each.

- Click a file to untick it, and it stays on the Desktop. The headline and the button count change at once.
- `Show All` goes back to every file.
- Choose another folder in the file's menu. The file leaves this list and goes to that folder.

Does not belong here: a second list of files under the tiles.
""",
"ScreenSlider": """A dry run with a slider that works. Drag it, or click a step. The place has 24 files and no folders yet.

- `Broad` gives five folders. `Balanced` gives eight. `Specific` gives 13.
- The headline and the primary button change too, because a wide folder can take a file that fits no narrow one.
- `Now` never changes. It is what you compare with.

The files are made up, and each step is a fixed answer. In the app, only `Balanced` waits for the model.

Does not belong here: a folder that gets no files.
""",
"ScreenSorted": """The window after a sort. The folders are closed, and the Desktop tile shows what is left. There is no `Now` and `After`, because they are the same again.

- Hero: the closed folders and the small pile.
- Primary: `Done`. `Undo` is beside it.
- Only the folders that got files show.
- A file that did not move has a notice under the headline.
- The files that moved have no ticks. The headline says that they moved.

`Undo` goes back to the start screen.

Does not belong here: a celebration, or a question about how it went.
""",
"ScreenTidy": """The window when the Desktop has no loose files.

- Hero: the empty Desktop tile.
- `Dry Run` and `Sort Now` are off. There is no slider, because there is nothing to sort.

Does not belong here: a large empty message or an illustration. The empty Desktop says it.
""",
"ScreenNotice": """The start window when Apple Intelligence is off. Stow still works, so nothing is hidden.

- The notice is on the line under the headline, in place of the detail. The tiles do not move.
- `Dry Run` and `Sort Now` stay on. Files that need the model stay, with `Model not ready`.
- After a dry run the slider works. `Broad` sorts every file by its kind, with no model.

Does not belong here: a button to turn on Apple Intelligence. macOS has no link to it that an app can rely on.
""",
"ScreenNoAccess": """The window when Stow cannot read the place it shows.

- It has the empty Desktop picture, the headline, one line and one button, in the centre.
- No tiles, no side panel and no action bar, because none of them can work. The sidebar stays, and so does its button.
- When macOS does not allow it, `Open Privacy Settings` is the primary button.
- When the folder is gone, the headline is `Stow can't find Downloads`. The button is `Stop Tidying Downloads`. The Desktop has no button here.

Does not belong here: `Your Desktop is tidy`. Stow does not know that.
""",
"ScreenSmall": """The smallest window, 900 by 480 points with its title bar.

- The sidebar and the side panel keep their widths. The middle is narrower than `side-by-side`, so `Now` stands above `After`, with a line between them.
- `Now` lies flat, with its words beside the picture. The slider goes under the heading of `After`.
- The middle and the file list scroll on their own. The title bar and the action bar do not move.
- Hide the sidebar, and the two stand side by side again.
""",
}
