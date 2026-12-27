# Motion

Movement shows where a file went, or that a folder is new. Nothing else moves.

| What | Time | Easing |
|------|------|--------|
| A folder opens and a preview rises, when a file gets a folder | `dur-move` | `ease-out` |
| Previews go down and the folder closes, on a sort | `dur-move` | `ease-out` |
| A new folder arrives, when the slider changes step | `dur-move`, `dur-step` apart | `ease-out` |
| Its files drop in | `dur-move`, `dur-fast` later | `ease-out` |
| Pointer over a tile, a selection | `dur-fast`, a fade | `ease-out` |
| The side panel changes to another tile | No animation | |

## Rules

- `Undo` has no animation. It goes back to the start screen.
- On a sort, all the folders close together. Do not make a person wait for a sequence.
- The app never waits for an animation. A button works as soon as it shows.
- Show one sign of work at a time. While Stow reads, it is the progress bar. While the slider waits for the model, it is the small spinner beside `Looking for more`. Never add a spinner over the folders, grey bars in place of files or a pulsing dot.
- Numbers change at once. They do not count up.
- A file that fails to move does not animate.
- Do not fly a file across the window. The two tiles can be far apart, and one of them can be out of view.

## Reduce Motion

When Reduce Motion is on in System Settings, every change happens at once, with no movement and no fade.
