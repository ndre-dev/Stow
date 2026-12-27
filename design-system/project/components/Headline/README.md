The headline says in one sentence what has happened, or what would happen.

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
