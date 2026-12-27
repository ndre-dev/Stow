# Type

The system font, in four styles and three sizes: 22, 13 and 11 points. The app uses the SwiftUI text styles, so the sizes are the ones macOS uses.

| Style | SwiftUI | Where |
|-------|---------|-------|
| `t-headline` | `.title.bold()` | The headline. Once in the window |
| `t-name` | `.headline` | The title of the side panel or a sheet, and the folder names above files in the list |
| `t-body` | `.body` | The names under tiles, file names, details, buttons, menus |
| `t-note` | `.subheadline` | Captions and notes, in `muted` |

## Rules

- Do not use a size that is not in the table. Nothing is smaller than 11 points.
- The names under tiles have regular weight, as in Finder. The picture sets a folder apart from a file.
- Use `.monospacedDigit()` for a count that changes, so the text does not shift.
- Text is on the left. Only the name and caption of a tile are centred, and the screen with no access.
- Do not use capitals or letter spacing for emphasis.
