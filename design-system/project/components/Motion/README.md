The main movement in Stow: files go down into a folder, and the folder closes. Click the button to see it. `ScreenSlider` shows the other one.

| Moment | What moves |
|--------|------------|
| A file gets a folder, while Stow reads | The folder opens: its front goes from y 22 to 32, and the preview rises 28 points |
| Sort | The previews go down 28 points and the front rises from y 32 to 22 |
| Undo | Nothing. The start screen shows at once |
| The slider moves to a new step | New folders arrive, one after another: see `BreadthSlider` |

Each takes `dur-move` with `ease-out`. The Motion guide has the rest.
