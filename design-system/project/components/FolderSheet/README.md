The folder sheet adds a folder, or edits one that you have.

## Contents

`Name:`, `What goes in it:`, `Only pictures`, then one line of help or one error.

## Rules

- It is a standard sheet, 440 points wide, with a standard form. The preview is a stand-in.
- The primary button is `Create` for a new folder and `Save` for one that you have. It is off until both fields have text and the name is allowed.
- The empty fields show an example in grey: `Receipts`, and `shop receipts, order emails, warranties`.
- The error takes the place of the help line, so the sheet does not change height.
- `Remove Folder…` is on the left, in `danger-ink`, and only when you edit. It asks first, and says that the files in the folder stay where they are. It is off when only one folder is left.
- `Edit Folder…` is off while Stow reads.
- A new folder joins an open dry run. A change to a folder ends it, and the help line says so.
- For a folder of yours, `Name:` is off, because Stow never renames it. The button on the left is `Stop Using Folder…`.

## Errors

| Cause | Text |
|-------|------|
| Name in use | `You already have a folder with this name.` |
| Name not allowed | `Use a name without / or : that doesn't start with a dot.` |

## Accessibility

Focus starts in `Name`. The error is read when it appears. Return is the primary button. Escape cancels.
