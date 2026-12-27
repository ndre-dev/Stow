# Stow guide

How each part of Stow works. For what Stow is and how to install it, see the [README](../README.md).

- [Sort the Desktop](#sort-the-desktop)
- [Put files back later](#put-files-back-later)
- [Shortcuts](#shortcuts)
- [Tidy other folders](#tidy-other-folders)
- [Auto-sort](#auto-sort)
- [Use it from Terminal, Claude or Codex](#use-it-from-terminal-claude-or-codex)
- [Use folders you already have](#use-folders-you-already-have)
- [Broad, balanced or specific](#broad-balanced-or-specific)
- [Change the folders](#change-the-folders)
- [Suggestions for new files](#suggestions-for-new-files)
- [How it chooses](#how-it-chooses)

## Sort the Desktop

The window opens when you open Stow. To open it later, choose **Open Stow** in the menu bar.

- **Dry Run** shows the place as it is now, beside the place as it would be after a sort. Nothing moves. Click a folder to see its files. Untick a file to leave it. To pick another folder, use the arrow next to the file or drag it onto a folder. Then choose **Sort**.
- **Sort Now** reads the files and moves them straight away.
- **Quick** and **Full** set how both of them check your files.
  - **Quick** goes by the file's name. It takes about a third of the time. It leaves files with names like `scan0003.pdf`.
  - **Full** reads the text or looks at the image. It goes by the name only for files Stow can't read, such as spreadsheets.
- **Check Contents** shows after a quick dry run. It does the full check on the files that have no folder.
- **Undo** puts the files from the last sort back. After **Done**, use **Undo Sort** in the Edit menu.

Both cover every loose file on the Desktop, old and new. They never move a folder. Files go into folders on the Desktop, such as `Desktop/Money`. Stow makes a folder when a file first goes into it. If a name is taken, the file gets a number. Stow never overwrites or deletes a file.

Stow remembers the files you untick, put back or drag back. A dry run shows them unticked, and **Sort Now** leaves them alone.

Search at the top right finds files by name. In the file list, Space shows a file with Quick Look, a double-click opens it, and Shift or Command selects more than one.

## Put files back later

**Recent Sorts** is in the menu bar menu and in the File menu. It lists the last 10 sorts: yours, auto-sort's and the command's. Choose a sort to put back one file or all of them.

**Undo Sort** asks first when the sort is more than an hour old.

### Put everything back

**Put Everything Back…** in the File menu undoes every sort in the place that the window shows. You can also Control-click a place in the sidebar. A sheet first lists the files that can go back, and the ones that can't.

- Stow keeps its record until you put the files back, or until you stop tidying the place.
- It finds a file that you renamed, or moved to another folder in the same place. Your new name stays.
- It never overwrites a file. If the old name is taken, the file gets a number.
- The folders that Stow made go away when they are empty. Your own folders stay.

Some files can't go back:

- A file that you deleted, or that is in the Trash. Stow is not a backup.
- A file that you moved out of the place, or into a code project or an app.
- A file that iCloud has taken off this Mac. Download it first.
- A file that has a new name and that an app has then saved as a new file.

If you delete a sorted file and put a newer one with the same name in its folder, Stow takes it for the same file. An undo then moves the newer one back.

Stow writes down each move before it makes it. If Stow stops in the middle of a sort, the files can still go back. A power cut can lose the last few lines of the record. Those files are safe in their folders.

## Shortcuts

| Keys | Action |
|------|--------|
| Command-R | Dry Run |
| Command-Return | Sort, after a dry run |
| Shift-Command-R | Sort Now |
| Command-Z | Undo Sort |
| Command-T | Tick or untick the selected files |
| Command-Y or Space | Quick Look |
| Command-F | Search |
| Command-N | New folder |
| Command-1 to Command-9 | Show one of the folders that Stow tidies |
| Control-Command-S | Hide or show the sidebar |
| Command-0 | Open the Stow window |
| Command-? | Stow Help |

## Tidy other folders

The sidebar lists the folders that Stow tidies. Click one to show it. Choose **Tidy Another Folder…** at the bottom to add a folder, such as Downloads. To remove one, Control-click it and choose **Stop Tidying**. Stow forgets the folder and leaves its files alone.

Stow makes the sorted folders inside each one, such as `Downloads/Money`. They all use the same folder list. Stow never touches the folders that were already there, unless you choose them.

Stow refuses folders where moving files could break something: your home folder, a whole disk, Library, Applications, and code projects.

## Auto-sort

Auto-sort is off until you turn it on. Each folder that Stow tidies has its own setting. Use the clock button at the top of the window. The sidebar shows a small clock beside each folder that has it on.

- **When a file arrives** moves a new file after nothing has changed it for 10 minutes.
- **On a schedule** moves new files every day, or on one day of the week, at a time you choose. If your Mac is asleep or Stow is closed, Stow sorts when it can.

Auto-sort moves only files that arrive after you turn it on. For a schedule, **Include older files** adds the ones that were there before. It never moves a file you left or put back, and it never adds a folder.

Files that Stow is unsure about wait in the menu bar. **Recent Sorts** in the same menu lists what auto-sort did. Stow can also send a notification with a **Put Back** button.

Stow must be open for this. You can close its window. Turn on **Open Stow at login** in Settings to keep it going after a restart. Only one copy of Stow runs at a time.

## Use it from Terminal, Claude or Codex

Stow has a command named `stowctl`. It asks the Stow app to do the work, and opens the app if it is closed.

To install it, open **Settings** and turn on **Install the stowctl command**. You can add the short name `stow` there too. It does not replace another program with that name, such as GNU Stow. Both go into `~/.local/bin`.

```
stowctl status
stowctl plan downloads
stowctl sort <plan>
stowctl undo
```

- `plan` shows where each file would go, and moves nothing. It goes by the file names. `--full` reads the files.
- `sort` moves the files in one plan. A file that changed after the plan stays. `--except <file>` leaves a file.
- `undo` puts back the last `sort` or `move` from the command.
- `move <file> <folder>` moves one file. `folders add <name> <description>` adds a folder.
- `--json` prints JSON. `stowctl help` lists everything.

The command works only in folders that you added to Stow. It can't delete or overwrite a file, add a place, or change auto-sort.

Stow itself keeps your files on your Mac. An agent such as Claude or Codex sends what the command prints to its own service. [Privacy](../PRIVACY.md) says more. That is the names of your files and folders. With `--full --details`, it is also a sentence about each file.

[agents/stow/SKILL.md](../agents/stow/SKILL.md) tells an agent how to use the command, and to ask you before it moves anything. `stowctl guide` prints the same text. To give it to an agent, copy the `agents/stow` folder into its skills folder, for example `~/.claude/skills`.

## Use folders you already have

Stow can also put files into folders that were there before it, such as your own `Downloads/Invoices`.

The window shows which folders are there:

| Tile | Meaning |
|------|---------|
| Blue | The folder is there, and Stow puts files in it |
| Grey, `Not used` | Your own folder. Stow leaves it alone |
| Dashed, `New` | Only in a dry run. Stow makes this folder when you sort |

To let Stow use one of your folders, click its grey tile and then **Use This Folder**. To choose several:

1. Show the place in the window.
2. Click **Choose…** above your folders.
3. Tick the folders. Stow suggests what goes in each one from its name and the names of the files in it.
4. Click **Save**.

Stow only adds files to these folders. It never moves, renames or deletes what is already in them. If you move or rename one in Finder, Stow does not make it again. Its files stay where they are, and the window tells you.

- Each place has its own list.
- Stow never makes a second folder with a name that you already use. If you have your own `Money`, files for Money stay where they are until you let Stow use it.
- To say better what goes in a folder, Control-click it and choose **Edit Folder…**. **Stop Using Folder…** is in the same sheet.
- A quick check puts a file in one of these folders when they have a word in common, such as `Birch logo.png` and `Client Birch`. A full check reads the file.
- Stow does not offer code projects, apps, links, or folders that it tidies.

## Broad, balanced or specific

The slider over the new folders sets how many Stow makes. The window shows the result at once, and **Sort** does what the window shows.

| Step | Folders |
|------|---------|
| Broad | One for each kind of file: Documents, Pictures, Videos and audio, Code, Installers and archives |
| Balanced | One for each subject in your folder list, such as Money. Files that fit none can get up to four new ones, such as Recipes |
| Specific | The same, but files whose names share a word get their own folder, such as Payslips and Bills |

- Folders that are already there keep their files at every step.
- Untick a file to leave it. To leave a whole new folder out, Control-click it and choose **Don't Make This Folder**.
- A new folder belongs to the place where Stow made it. It does not go into your folder list.
- Balanced can take a few seconds the first time, because the model looks for new folders. The other steps show at once.
- Broad also works when Apple Intelligence is off, for auto-sort too. The other two steps then sort only videos, audio, installers, archives and code.
- Auto-sort uses Broad too, when you set it. The other two steps are the same for auto-sort.

## Change the folders

**Folder List…** in the File menu has the subjects that Stow sorts into, in every place. A folder in this list is made only when a file goes into it. Choose **Edit…** to change or remove one, and **New Folder…** to add one. The model uses the description, so name the kinds of file that belong there. Turn on **Only pictures** for a folder that should never get text files.

To edit a folder that is already there, Control-click it and choose **Edit Folder…**. Removing a folder does not touch the files already in it.

## Suggestions for new files

With auto-sort off, Stow still watches for new files. A new file gets a suggestion in the menu bar after nothing has changed it for 10 minutes. Files that were there when Stow first looked get no menu bar suggestions.

- **Move to …** accepts the suggestion.
- **Leave on Desktop** leaves it there.
- **Show in Finder** shows you the file first.

**Show Log in Finder** in Settings shows the list of every suggestion and move.

## How it chooses

1. Videos, audio, installers, archives and code files are sorted by file type. The code rule needs a folder named Code.
2. In a quick check, the model picks a folder from the file's name. A name that says too little is left as unsure.
3. In a full check, Stow reads the first part of the text or looks at the image. It adds the site the file was downloaded from, the camera that took it, or that it is a screenshot. The model says what the file is in one sentence, then picks a folder from that sentence.
4. In both, Stow asks twice, with the folder list in reverse order the second time, and uses the folder only when both answers agree.
5. If the model picks two different folders, or there is nothing to read, the file is marked unsure. If an answer is that no folder covers it, the file can get a new folder.

Auto-sort and the menu bar suggestions always use the full check, and never go by the name alone.

Stow skips folders, hidden files, unfinished downloads, iCloud files that are not downloaded, and files with a hard link (one file with two names).
