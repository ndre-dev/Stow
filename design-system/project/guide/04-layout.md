# Layout

One window with five parts that never move.

| Part | Size | Scrolls |
|------|------|---------|
| Sidebar | `sidebar-w` wide at first, the full height. Its edge can be dragged. It can be hidden | Its list |
| Title bar | 52 points, set by macOS | No |
| Tiles, with the headline above them | The rest | Up and down |
| Side panel | `panel-w` wide at first. Its edge can be dragged | Its file list only |
| Action bar | `bar-h` high, under the tiles and the side panel | No |

## The window

- It opens at 1120 by 700 points. The smallest size is 900 by 480.
- 1120 is wide enough for four columns of tiles, or for `Now` and three columns, between the sidebar and the side panel.
- Both sizes include the title bar, which macOS draws. A control stands over the part that it works on. Over the tiles: the sidebar button, the name of the place, `Auto-Sort` and `Add Folder`. Over the side panel: the search field, as wide as the panel. It stays that wide when you drag the edge.
- There is no line under the title bar. The two vertical lines run to the top.
- Stow remembers the size and the place. Use a new name for the saved frame, or an old small window will be restored.

## The tiles

- In a run, `Now` stands beside `After` with a `line` between them. The column of `Now` is `pile-w` wide. `space-5` is on each side of the line. If the middle of the window is narrower than `side-by-side`, `Now` goes above `After`.
- The heading of `After` has two lines under it and the slider beside it. They keep their space while Stow reads.
- Columns are equal. There are as many as fit at `tile-min`, 124 points.
- Tiles in a row line up at the top. `space-1` is between them.
- A tile keeps its place while files arrive. New tiles go at the end.
- The line under the headline is always there, with a detail, a notice or nothing. The tiles start at the same height in every phase.

## Spacing

- `space-5` is the edge of the window. `space-4` is the edge of the side panel.
- The headline, the tile grid and the left button share one left edge.
- Inside a tile or a row, use `space-1` and `space-2`.

## Shape

- Tiles and sheets have corners of `radius-lg`. The selected name has `radius-sm`.
- There are no cards. A tile has a background only under the pointer or when it is selected.
- Depth comes from `ground` and `surface`. Stow adds no shadows.

## Scroll bars

The tiles and the file list use the scroll bars that macOS draws. Do not hide them, colour them or draw your own. If a person has set them to show at all times, they take 15 points or so, and the tiles can lose a column. That is right. A scroll bar must never cover the folder menu.

## Sizes to click

This is a pointer app, so it uses the sizes of macOS and not the 44 points of a touch screen. The smallest thing to click is `hit`, 24 points square. The whole tile is one target. In the file list, a row selects and its checkbox ticks.
