<img src="docs/icon.png" width="96" alt="">

# Stow

A Mac app that sorts the loose files on your Desktop into folders. You see the result before anything moves, and you can put every file back.

Apple's on-device model reads the files, so they never leave your Mac. No account, no tracking, no network code.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/dry-run-dark.png">
  <img src="docs/dry-run.png" alt="A dry run in Stow. Now shows a Desktop with 20 loose files. After shows the same Desktop with two files, and seven folders such as Money, Home and Travel with the other 18.">
</picture>

## What it does

- **Reads the file, not only its name.** `scan0003.pdf` goes to Money because it is a water bill. A quick check by name is there too, for when you are in a hurry.
- **Shows you first.** A dry run puts your Desktop as it is now beside your Desktop as it would be. Untick a file to leave it, or drag it to another folder.
- **Puts everything back.** Undo the last sort, one file, or all that Stow ever did in a folder. It finds files that you renamed since.
- **Leaves what it is unsure about.** Stow asks the model twice. If the two answers differ, the file stays where it is.
- **Works with your folders.** Stow sorts into folders you already have, once you say it may. It never moves or renames them.
- **Tidies more than the Desktop.** Add Downloads or another folder. Each one can sort new files by itself, when they arrive or on a schedule. This is off until you turn it on.

Stow never deletes a file and never overwrites one.

### As many folders as you like

One slider sets how fine the sorting is. The window shows the new folders as you move it.

![The slider moves from Broad to Balanced to Specific, and the folders change from kinds of file, to subjects, to subjects split by file name](docs/slider.gif)

## Privacy

Stow reads your files, so this part matters.

- **Your files stay on your Mac.** Stow uses only Apple's on-device model. macOS also offers apps a cloud model, and Stow does not use it.
- **Stow has no network code.** It makes no requests, not even to look for updates. The test suite fails if someone adds some.
- **No account, no analytics, no crash reports.**
- **It does not save what is in your files.** It keeps file names, folder names and a list of moves, so that it can put files back. They stay in one folder on your Mac.
- **It reads only the folders you choose,** and none before you click **Continue** on the first screen.

One thing to know: if you let an agent such as Claude or Codex use Stow's command, that agent sends the file names it sees to its own service. The command is off until you install it.

[PRIVACY.md](PRIVACY.md) lists all that Stow reads and keeps, how to check these claims yourself, and how to delete everything.

## Install

You need a Mac with Apple silicon and macOS 27. Turn on Apple Intelligence in System Settings. Without it, Stow can still sort by kind of file.

### Homebrew

```
brew install --cask ndre-dev/tap/stow
```

Homebrew puts `Stow.app` in your Applications folder and clears the quarantine flag, so it opens without a Gatekeeper prompt. Run `brew upgrade` to update it.

### Download

1. Get `Stow.zip` from the [latest release](https://github.com/ndre-dev/Stow/releases/latest) and unzip it.
2. Move `Stow.app` to your Applications folder.
3. Open it. Stow is not notarised by Apple, so macOS blocks it the first time. Go to **System Settings, Privacy & Security**, scroll down and click **Open Anyway**.

### Build from source

You need Xcode 27 or its Command Line Tools.

```
git clone https://github.com/ndre-dev/Stow.git
cd Stow
./build.sh
cp -R build/Stow.app /Applications/
open /Applications/Stow.app
```

macOS can ask for access to your folders again after an update. This is because the app is not notarised yet.

## Your first sort

1. Open Stow and click **Continue**. Allow access to the Desktop when macOS asks.
2. Click **Dry Run**. Nothing moves.
3. Look at **After**. Move the slider, untick files, or drag them to another folder.
4. Click **Sort**. If you don't like the result, click **Undo**.

To add Downloads, click **Tidy Another Folder…** at the bottom of the sidebar.

The [guide](docs/guide.md) covers auto-sort, shortcuts, your own folders, and how Stow chooses.

## Use it from Terminal

Turn on **Install the stowctl command** in Settings.

```
stowctl plan downloads
stowctl sort <plan>
stowctl undo
```

Claude, Codex and other agents can use it too. [agents/stow/SKILL.md](agents/stow/SKILL.md) tells them how, and to ask you before anything moves.

This Stow is not [GNU Stow](https://www.gnu.org/software/stow/), the symlink manager. The two work side by side.

## What it can't do

- Stow is not a backup. It can't bring back a file that you deleted.
- The model makes mistakes, which is why there is a dry run. Files with little text and names like `IMG_2041` often stay.
- The app is in English only.

## Contributing

Issues and pull requests are welcome. Please take private file names out of screenshots and logs first.

- `./build.sh` makes the app, and `./test.sh` runs the tests in a temporary folder. The tests do not touch your files.
- It is plain Swift with no dependencies. `Sources/Engine.swift` moves the files, `Sources/Sorter.swift` asks the model, and `Sources/History.swift` keeps the undo record.
- The look comes from `design-system/`. Change it there first, then run `python3 design-system/build.py`.
- After you change the icon in `Icon/AppIcon.icon`, run `Icon/compile.sh`. It needs the full Xcode.

To release, push a tag such as `v1.0.0`. The Build workflow tests and builds the app, publishes `Stow.zip`, and updates the cask in [ndre-dev/homebrew-tap](https://github.com/ndre-dev/homebrew-tap). It uses the same secrets as [Trickle](https://github.com/ndre-dev/Trickle#releasing).

## License

[MIT](LICENSE)
