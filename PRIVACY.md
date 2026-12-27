# Privacy

Stow works on your Mac and nowhere else. It has no account, no analytics, no crash reports and no network code.

This page says what Stow reads, what it keeps, and how to check. It is true for version 1.0.

## What Stow reads

Stow looks at the Desktop after you click **Continue** on the first screen, and at other folders after you add them. It reads loose files only. It does not open files inside your folders, but it reads the names of some of them to suggest what a folder is for.

| When | What it reads |
|------|---------------|
| Quick check | The file's name |
| Full check | The name, and the start of the text or a small copy of the image. For a PDF, that is the first three pages |
| Full check | The site that the file was downloaded from, the camera model, and whether it is a screenshot. Stow uses the name of the site only, not the full address. It does not read where a photo was taken |

With auto-sort on, or while Stow waits to suggest a folder for a new file, the full check runs by itself. So Stow opens new downloads in the folders that it tidies. It uses the readers that are part of macOS.

The window also shows small pictures of your files. macOS makes them, and Stow keeps them in memory while it is open.

## Who reads it

Apple's on-device model does, through the [Foundation Models](https://developer.apple.com/documentation/foundationmodels) framework that is part of macOS. The model runs on your Mac.

The same framework has a second model that runs on Apple's servers, named Private Cloud Compute. Stow does not use it. If the on-device model is off, Stow sorts by kind of file or leaves the file. It never falls back to a server.

## What Stow keeps

Everything is in `~/Library/Application Support/Stow`, in plain text that you can open.

| File | What is in it |
|------|---------------|
| `folders.json` | Your folder list, and the description of each folder |
| `places.json` | The folders that Stow tidies, their settings, and a short description of your own folders and the new ones. The model writes these from the names of the folder and its files |
| `memory.json`, `memory-….json` | The names and file numbers of files that Stow has seen, so it does not suggest them again |
| `history.jsonl` | Each move, so that Stow can put files back |
| `log.jsonl` | A list of what Stow suggested and did, with file names and folders |

Stow never writes down what is in a file. The model's sentence about a file is on the screen while the window shows it, and then it is gone. A new folder can have a name that the model chose after it read your files, such as Recipes. You see that name before Stow makes the folder.

A few settings, such as the slider's position, are in `~/Library/Preferences/dev.ndre.stow.plist`.

## What goes through other software

- **Claude, Codex and other agents.** The `stowctl` command is off until you install it. An agent that runs it sees the names of your files and folders, and sends them to its own service. With `--full --details` it also gets a sentence about what is in each file. Stow answers only programs that run under your own user account.
- **iCloud Drive.** If iCloud syncs your Desktop, macOS syncs the sorted folders like any other change.
- **Notifications.** When auto-sort moves one file, its name is in the notification. You can turn these off in Stow's Settings.
- **Quick Look.** When you press Space on a file, macOS draws the preview, the same as in Finder.
- **Homebrew and GitHub.** They see your download, as with any other. The app itself never contacts them. **Stow on GitHub** in the Help menu opens a page in your browser.

## Check it yourself

See the connections that Stow has open. This prints nothing:

```
lsof -nP -a -i -p "$(pgrep -x Stow)"
```

Look for network code or the cloud model in the source. This prints nothing too, and `./test.sh` fails if that changes:

```
grep -rnE "URLSession|NWConnection|import Network|CFNetwork|PrivateCloudCompute" Sources Command
```

Stow does use one Unix socket, so that `stowctl` can talk to the app. It is a file on your Mac that only your account can open, and it is there only while the command is installed.

Stow is not in Apple's App Sandbox, because it works in folders that you choose and can add a command to Terminal. macOS still asks you before Stow can use the Desktop, Documents or Downloads.

## Delete everything

1. If you want your files where they were, choose **Put Everything Back…** in the File menu first. The record goes away in the next steps.
2. In Settings, turn off **Open Stow at login** and **Install the stowctl command**.
3. Quit Stow, and move `Stow.app` to the Trash.
4. Delete `~/Library/Application Support/Stow` and `~/Library/Preferences/dev.ndre.stow.plist`.

With Homebrew, `brew uninstall --zap --cask stow-app` does steps 3 and 4.

To forget one folder only, Control-click it in the sidebar and choose **Stop Tidying**. This deletes its memory and its record of moves. The log keeps the old lines until you delete `log.jsonl`.

## Report a problem

If you find something on this page that is not true, please [open an issue](https://github.com/ndre-dev/Stow/issues). For a security problem, use **Report a vulnerability** in the repository's Security tab, so that it stays private until it is fixed.
