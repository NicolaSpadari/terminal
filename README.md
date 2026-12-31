<div align="center">

<img src="docs/icon.png" width="112" alt="Terminal icon">

# Terminal

**A simple, light terminal for macOS.**<br>
Tabs, splits and themes, and nothing in the way.

[![Latest release](https://img.shields.io/github/v/release/NicolaSpadari/terminal?style=flat-square&color=22262d)](https://github.com/NicolaSpadari/terminal/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B%20Apple%20Silicon-22262d?style=flat-square&logo=apple&logoColor=white)
[![Blood](https://img.shields.io/badge/written%20in-Blood-b3202c?style=flat-square)](https://blood-lang.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-22262d?style=flat-square)](LICENSE)
[![BloodPkg](https://bloodpkg.org/badge/nicolaspadari/terminal.svg)](https://bloodpkg.org/pkg/nicolaspadari/terminal/)

[Install](#install) · [Features](#features) · [Size and speed](#size-and-speed) · [Shortcuts](#shortcuts) · [Settings](#settings) · [Limits](#limits) · [Development](#development)

<br>

<img src="docs/screenshots/terminal.png" width="820" alt="Three tabs, the first one split in three panes">

</div>

## Why

A terminal is open all day: it should start at once, stay small and keep out of sight. This one is a native app of
4.4 MB drawn on the GPU, with no Electron, no AI, no telemetry and no account.

It is written in [Blood](https://blood-lang.org), as [Bolt](https://github.com/NicolaSpadari/bolt) is.

## Features

- **Tabs without decorations**: flat and gray, as wide as the window. One tab alone is only a title, and the "+" is always at
  the right. They can be renamed, pinned and dragged.
- **Splits** in both directions, resized with the mouse or the keyboard, and zoomed to fill the window.
- **Programs at work**: a thin line moves over the pane while a program such as Claude Code is busy, or fills up when it says
  how far it is.
- **Command palette** with every command and its shortcut.
- **Themes**: 825 of them, previewed as you move through the list, one for light and one for dark if you like. Import
  others from JSON.
- **A cursor that fades** instead of blinking, if you choose Line Fade. The system animates it, so it costs nothing.
- **Layouts and tasks**: save tabs and splits under a name, and give your commands a name and a key.
- **Search** in what was written, **links** to open or copy, files dropped as paths, pictures in the terminal.
- **Careful**: it asks before closing something that is running, and before a program reads the clipboard.

<div align="center">
<img src="docs/screenshots/palette.png" width="405" alt="The command palette">
<img src="docs/screenshots/themes.png" width="405" alt="The list of the themes, with a preview">
<img src="docs/screenshots/settings.png" width="405" alt="The settings">
<br><sub>A made-up project.</sub>
</div>

## Size and speed

| | |
| --- | --- |
| Size of the app | 4.4 MB |
| Memory with one tab | about 83 MB, 48 of them of macOS's graphics driver: an empty Metal app takes 71 |
| Memory after 400,000 lines and 20 tabs opened and closed | 96 MB |
| CPU at rest, with the cursor blinking | under 1% |

Measured on one Apple Silicon Mac, one run each.

## Install

1. Download `Terminal.app.zip` from the [latest release](https://github.com/NicolaSpadari/terminal/releases/latest), open it
   and drag Terminal to Applications.
2. The app is signed but not notarized, so macOS blocks the first launch. Allow it with:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Terminal.app
   ```

macOS has an app with the same name, in `/Applications/Utilities`: the two can stay side by side.

## Shortcuts

| | | | |
| --- | --- | --- | --- |
| `⌘T` | New tab | `⌘N` | New window |
| `⌘D` | Split right | `⇧⌘D` | Split down |
| `⌘W` | Close pane or tab | `⌘↩` | Zoom the pane |
| `⌘1` … `⌘9` | Go to a tab | `⌃⇥` | Next tab |
| `⌥⌘` arrows | Go to a pane | `⌥⇧⌘` arrows | Resize the pane |
| `⌘P` | Commands | `⌘F` | Find |
| `⌘K` | Clear | `⌘,` | Settings |

All of them can be changed in the settings.

## Settings

`⌘,` opens the settings. They are kept in `~/.config/terminal/config.txt`, which can be edited by hand and is read again within
a second:

```ini
theme_mode = system
theme_light = terminal-light
theme_dark = aizen-dark
font_family = JetBrainsMono Nerd Font Mono
cursor_style = fade
keybind = cmd-j=split_pane_vertical
task.server.command = npx vite
```

## Limits

macOS on Apple Silicon only, and still young. There is no SSH manager, no tmux integration and no plugins, and the app doesn't
update itself.

## Development

It needs an Apple silicon Mac with macOS 15, Blood 0.0.27 and the Xcode Command Line Tools.

```sh
blood test
./script/bundle          # dist/Terminal.app and its .zip, signed for this Mac or with the identity in TERM_SIGN
./script/bundle debug    # dist/Terminal Debug.app, which can stay open beside the other
```

`TERM_CONFIG` and `TERM_STATE` choose other folders for the settings and for what is remembered.

## License

[MIT](LICENSE). Interface icons: Lucide, ISC. The licenses of icons and themes are next to them in `assets/`.
