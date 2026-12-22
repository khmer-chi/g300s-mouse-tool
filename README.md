# g300s: configure the Logitech G300 / G300s on macOS

**English** | [繁體中文](README.zh-TW.md)

A native macOS app (SwiftUI) and a command-line tool that read and write the **onboard memory** of the Logitech G300 and G300s gaming mouse. Remap all 9 buttons, including keyboard shortcuts such as ⌘C / ⌘V, without any Logitech software.

Logitech Gaming Software (LGS) was the only official way to configure this mouse. It never got a native Apple Silicon build, its replacement G HUB doesn't list the G300/G300s as supported, and Logitech has pulled the LGS downloads (as of October 31, 2026). This tool talks to the mouse directly over IOKit instead.

Settings are stored on the mouse itself, so they keep working after you unplug it or move it to another computer (Mac, Windows or Linux). Nothing runs in the background.

![The G300s Config app](docs/screenshot.png)

- Free and open source (MIT). No network access, no telemetry, no background daemon.
- Signed with a Developer ID and notarized by Apple.
- macOS 13 Ventura or later, universal binary (Apple Silicon and Intel).
- Supports Logitech G300 and G300s (USB `046d:c246`; both use the same protocol).
- Uses only IOKit (`IOHIDManager`): no kext, no hidapi, no `sudo`. The mouse keeps working normally while the app is open.

> **Note:** the app's interface is currently in Traditional Chinese only. The steps below give the Chinese label next to each English description. The CLI help text is also Chinese, but the commands and action names are plain English (`g300s set --button G4 --action key:cmd+c`).

## Download

1. Download `G300s-Config-<version>.zip` from [Releases](https://github.com/khmer-chi/g300s-mouse-tool/releases/latest).
2. Unzip it and drag **G300s Config** into Applications.
3. Open it. Because it is notarized, macOS only asks "Are you sure you want to open it?" the first time. Click Open.

## Grant Input Monitoring permission

The G300s exposes its configuration channel on the same USB interface as its built-in "keyboard" (that's how the side buttons send shortcuts), so macOS requires **Input Monitoring** permission to talk to it. The app does not record or log your input.

1. On first launch the app shows a prompt. Click **Open System Settings** (打開系統設定). It opens **Privacy & Security → Input Monitoring**.
2. Turn on **G300s Config** (if it isn't listed, click **+** and add the app).
3. Back in the app, click **Refresh** (重新整理). If the mouse still isn't detected, quit the app (⌘Q) and open it again.

## Using the app

- Tabs at the top switch between the mouse's 3 profiles (設定檔 1/2/3). The one marked 使用中 is the profile the mouse is using now. LED color, report rate and DPI levels are shown read-only.
- Each button has a menu. Available actions: left / right / middle click, back / forward, mouse buttons 6–9, DPI up / down / cycle / shift / default, profile cycle, disabled, or a **keyboard shortcut** (鍵盤快捷鍵…). For shortcuts, toggle ⌃ ⌥ ⇧ ⌘ and pick a key, or click **Record** (錄製) and press the combination.
- Click a button label on the mouse picture to select that row. Changed buttons are highlighted in orange with the original value shown.
- **Apply to mouse** (套用到滑鼠): backs up the current settings to `~/.g300s-backups/`, writes, reads back and verifies. The app refuses to write a profile that has no left-click button, so you can't lock yourself out.
- **Revert** (還原變更), **Export backup…** (匯出備份…), **Restore from backup…** (從備份還原…), **Switch to this profile** (切換到此設定檔).

Which physical button is which:

| Name | Location |
|---|---|
| `G4` / `G5` | outer edge of the left button, rear / front |
| `G6` / `G7` | outer edge of the right button, rear / front |
| `G8` / `G9` | behind the scroll wheel, rear / front |

The scroll wheel itself can't be remapped. LED, report rate and DPI values are read and preserved but not editable yet.

## Command-line tool

Requires Xcode or the Command Line Tools (Swift 5.9+).

```sh
git clone https://github.com/khmer-chi/g300s-mouse-tool.git
cd g300s-mouse-tool
swift build -c release --product g300s
cp .build/release/g300s /usr/local/bin/   # optional

g300s read                       # show all 3 profiles (add --json for JSON)
g300s backup ~/g300s-backup.json
g300s set --profile 1 --button G4 --action key:cmd+c --button G5 --action key:cmd+v --dry-run
g300s set --profile 1 --button G4 --action key:cmd+c --button G5 --action key:cmd+v
g300s restore ~/g300s-backup.json
g300s switch-profile 2
g300s actions                    # list all actions and key names
```

Your terminal app (Terminal, iTerm2, Ghostty, VS Code…) needs Input Monitoring permission too; quit and reopen it after enabling. Error `0xE00002E2` means the permission is missing; `0xE00002C5` usually means Karabiner-Elements has "Modify events" enabled for this mouse.

To build the app yourself: `scripts/build-app.sh` (outputs `build/G300s Config.app`).

Full documentation, including every action and key name, is in the [Chinese README](README.zh-TW.md). Protocol notes are in [`research.md`](research.md), based on libratbag's `driver-logitech-g300.c` (MIT).

## Disclaimer and license

- Not affiliated with or endorsed by Logitech. "Logitech", "G300" and "G300s" are trademarks of their respective owners.
- Writing to the mouse's memory carries some risk. Export a backup first (the app and CLI also back up automatically before every write). Use at your own risk.
- MIT License, see [`LICENSE`](LICENSE).
