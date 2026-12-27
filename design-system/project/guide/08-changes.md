# Changes

These changed how Stow works, not only how it looks. `Now` is version 0.1.0 before this system. All of them are built.

| # | Now | With this system | Why |
|---|-----|------------------|-----|
| 1 | Every folder lists its files in its card | The side panel lists every file under its folder. A click on a folder shows only its files | Room for real folders, and one scroll still checks the whole run |
| 2 | Files that stay are in a card at the bottom | They are on a Desktop tile, which comes first, and in the list under `No folder` | They need a decision, so they should not be last |
| 3 | A file shows its name only | It also shows a preview and what the model saw in it | You can see why a file goes somewhere. Stow writes this sentence already and throws it away. It stays in memory only |
| 4 | The slider has names at its two ends. A change clears the suggestions, then shows new ones | It has three marked steps. The suggested folders change in the window, and each step is kept, so going back is instant | You see the folders being made, and nothing disappears while the model thinks |
| 5 | The start screen shows a count | It also lists the loose files | You can see what Stow will read |
| 6 | `Dry Run` and `Run Again` are at the top right | They are in the action bar with the other actions. `Run Again` is now `Dry Run Again` | One place for actions |
| 7 | The slider is at the top at all times | It is in the side panel, in a dry run | It only affects suggestions |
| 8 | The window opens at 860 by 640, and goes down to 540 by 420 | 960 by 700, and down to 720 by 480 | Room for the side panel |
| 9 | With no access to the Desktop, the headline can say that it is tidy | It says `Stow can't read your Desktop` | The first one is wrong |
| 10 | Escape cancels a dry run | Escape only cancels while Stow reads | One key should not throw away your changes |
| 11 | You select nothing. Each card has its own menu button | Arrow keys move between tiles and files, and Control-click on a tile opens its menu | A selection needs a keyboard way |
| 12 | `Leave on Desktop` does nothing for a file in a suggested folder | It sends the file to the Desktop tile | The menu should do what it says |
| 13 | A sort that moves nothing says `Moved 0 files` | It says `No files moved` | It reads like a success |
| 14 | Every failed move has its own line | Three lines, then `4 more files did not move.` | A long list would push the folders away |
| 15 | VoiceOver reads the window only when you move to it | It announces the headline when a phase ends | You know when a run is over |
| 16 | Saving a folder clears a dry run without a word | The sheet says so first | No surprise |
| 17 | Only the small checkbox ticks a file | A click anywhere on its row does | A bigger target |
| 18 | The slider says `New folder ideas`, and a suggestion has `No Thanks` | `Suggested folders` and `Don't Add` | One name for one thing, and a button says what it does |
| 19 | A notice pushes the folders down | It takes the line under the headline | Nothing jumps |
| 20 | The menu bar says `payslip.pdf → Money` and `3 rejected` | `payslip.pdf to Money` and `3 left` | Plain words |

## Added on December 25, 2026

| Before | Now |
|--------|-----|
| Stow tidied the Desktop only | You can add other folders |
| Stow moved a file only when you said so | Auto-sort can move new files when they arrive or on a schedule. It is off until you turn it on |
| Stow read every file | A quick check goes by names. `Check Contents` reads the files it left |
| Stow had no app icon | It has the Pocket icon |
| Stow had no command | `stowctl` lets Terminal, Claude and Codex ask Stow to sort. It is off until you install it |
| The title bar said `Stow` | It has the menu of places |

## The second pass on December 25, 2026

| Before | Now |
|--------|-----|
| Stow read the Desktop as soon as it opened | A welcome screen comes first. Stow reads nothing before `Continue` |
| `Sort Now` was the primary button | `Dry Run` is. `Sort Now` stays beside it |
| A click on a row ticked the file | A click selects it, as in Finder. The checkbox or Command-T ticks it. This replaces change 17 |
| A file could be changed one at a time | Select several, then drag them to a folder, tick them or use the menu |
| Space ticked a file | Space is Quick Look |
| The panel had one width | You can drag its edge |
| There was no search | The title bar has a search field |
| `Undo` ended with `Done` | `Undo Sort` and `Recent Sorts` work later too, for you, auto-sort and `stowctl` |
| Saving a new folder ended a dry run | The new folder joins it |
| `Remove Folder` acted at once | It asks first |
| Settings were in the menu bar menu and in alerts | Stow has a Settings window |
| Stow had no menus for its window | It has the menus and shortcuts of a Mac app, and a Help window |
| Auto-sort worked in silence | It can send a notification with `Put Back` |

## The sidebar, added on December 25, 2026

| Before | Now |
|--------|-----|
| A menu in the title bar chose the place | A sidebar lists the places. `Sidebar` replaces `PlaceMenu` |
| `Auto-Sort` stood in the middle of the title bar, as a word and a clock | It is a clock beside `New Folder`. The sidebar shows where it is on |
| The search field had its own width | It stands over the list that it filters, and is as wide |
| The window opened at 960 by 700, and went down to 720 by 480 | 1120 by 700, and down to 900 by 480 |

## Your own folders, added on December 25, 2026

| Before | Now |
|--------|-----|
| Files went into folders inside `Sorted` | Stow makes its folders straight in the place. There is no `Sorted` folder |
| Stow used only folders that it made | It can also use folders that were already there. You choose which in `YourFolders` |
| `New Folder` in the title bar was a button | `Add Folder` is a menu with `New Folder…` and `Use Your Folders…` |
| Every folder looked the same, and one that did not exist said `Empty` | The tiles are in groups. A dashed folder is not made yet, and a grey one is yours but not used |

## Put everything back, added on December 25, 2026

| Before | Now |
|--------|-----|
| The record of a sort went away after 30 days | It stays until you put the files back or stop tidying the place |
| Undo went sort by sort | `PutBackAll` undoes everything in a place |
| A file that you renamed or moved could not go back | Stow finds it anywhere in the place |

## Now beside After, added on December 25, 2026

| Before | Now |
|--------|-----|
| A dry run showed every folder in your list. The ones that got nothing said `Not made yet` | It shows only the folders that would be there after the sort |
| The Desktop tile was the only sign of the place as it is | The whole pile stands under `Now`, beside `After` |
| A new folder was a suggestion. You had to choose `Add Folder` for each one | It is in the plan and its files are ticked. Untick them, or choose `Don't Make This Folder` |
| A folder that you added stayed in the list for every place | It belongs to the place where Stow made it |
| The slider was in the side panel and changed only the files that fit no folder | It stands over the folders and changes all of the new ones |
| Broad, Balanced and Specific changed the subject that the model looked for | Kind of file, subject, or a word in the file names |
| You edited the folders in your list by their tiles | `FolderList` has them all |

## Not in this system yet

- A way for Stow to learn from the folders you choose.
