Buttons are the standard macOS buttons. These cards are stand-ins.

| Kind | SwiftUI | Use |
|------|---------|-----|
| Primary | `.buttonStyle(.borderedProminent)` | The last button in the action bar, and in the sheet |
| Standard | default | Every other action |
| Destructive | `role: .destructive` | `Remove Folder` only |
| Symbol | `.menuStyle(.borderlessButton)` | The folder menu and the options menu |

## Rules

- One primary button in the window at a time.
- Use `controlSize(.large)` in the action bar and the regular size in the side panel.
- A label names what the click does, in title case: `Sort Now`, `New Folder…`, `Don't Make This Folder`. Never `OK`, `Yes`, `Submit` or `No Thanks`.
- `Cancel` looks the same everywhere.
- Do not set a height, a radius or a colour on a button. macOS does that, and it follows the accent colour of the person. The one exception is the label of `Remove Folder`, in `danger-ink`.
