The sidebar lists the folders that Stow tidies. The window shows the selected one.

## Contents

1. `Tidy`, the heading.
2. Each place: its symbol and its name. The Desktop comes first and is always there.
3. A small clock at the end of a row, when auto-sort is on there. The tooltip and VoiceOver say what is set.
4. `Tidy Another Folder…`, at the bottom. It opens the macOS folder panel.

Control-click a place for `Show in Finder`, `Put Everything Back…` and `Stop Tidying Downloads`. The Desktop has no `Stop Tidying`. The files stay where they are. It asks first only when Stow still has moves on record there.

## Look

- It is the sidebar that macOS draws, with its own selection and background. Do not colour it.
- It is `sidebar-w` wide at first and runs the full height of the window. Its edge can be dragged.
- The button beside the title and Control-Command-S hide it. Stow remembers that.
- Do not put counts in the rows. Only the place in the window is up to date.

## Keys

The up and down arrows change the place while the sidebar has the focus. Command-1 to Command-9 do it from anywhere.

## Rules

- A place has its own loose files, its own folders, its own run and its own auto-sort. All places share one list of folders. A place can also use folders that were already in it, see `YourFolders`.
- A dry run stays in its place while you look at another one. It ends if you rename or remove a folder.
- When a place is missing, the window says `Stow can't find Downloads`, with `Find Folder…` and `Stop Tidying Downloads`.
- Stow refuses a folder when moving its files could break something: the home folder, a whole disk, `Library`, `Applications`, a code project, and anything inside a folder that Stow sorts into. An alert says why in one sentence.
- The place tile uses the Desktop picture for every place.
- On the Desktop, write `on your Desktop`. Elsewhere, write `in Downloads`.
