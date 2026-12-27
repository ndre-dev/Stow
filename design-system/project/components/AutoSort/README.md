The auto-sort settings say when Stow moves files in this place without asking. They open from the title bar, in a popover.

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
