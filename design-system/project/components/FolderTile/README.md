The folder tile is one folder, drawn as a real folder, with the files that go into it showing at the top.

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
