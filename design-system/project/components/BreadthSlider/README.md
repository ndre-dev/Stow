The slider sets how many folders Stow makes, from Broad to Specific. The folders under `After` change as you move it.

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
