The Desktop tile shows the files that are still on the Desktop. Its pile gets smaller as files go into folders.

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
