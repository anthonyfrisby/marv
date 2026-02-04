# MARV (Mac Apps Resource Vergüten)

> This thing is intentionally simple and hackable. If you build something cool on top of it, open a PR — the more commands the merrier.

## The Problem

So here's the thing — the default Spotlight on Mac tries to index your *entire* file system. Every. Single. File. And if you plug in an external drive? Yeah, it indexes that too. Hours of your CPU and disk getting hammered while it catalogues files you never asked it to look at.

And the kicker? You can't tell it *what* to index. You can only tell it what to *ignore*. So you're stuck playing whack-a-mole with exclusion lists instead of just pointing it at what you actually care about.

Honestly, the best move is to just turn Spotlight off completely:

```bash
sudo mdutil -a -i off
```

Because let's be real — who's actually searching for files with Spotlight anyway? Most people just use it as an app launcher. And speaking of launching apps, remember the old App Drawer? Yeah, Apple removed that in Tahoe. Classic.

So here's a nice retro replacement for you. A proper command palette that does the one thing you actually wanted Spotlight for — finding and launching your apps — without eating your system alive in the background.

![Command Station](screenshot.png)

---

A command palette for macOS, built on Hammerspoon. Press F3 to open a searchable popup that discovers and launches any app on your system, displayed with its icon.

## Prerequisites

- macOS
- [Hammerspoon](https://www.hammerspoon.org/) installed and running

## Installation

1. Clone or download this repository.

2. Create a symlink from your Hammerspoon directory to the `command-station` folder:

```bash
ln -s /path/to/desktop-controller/command-station ~/.hammerspoon/command-station
```

3. Add the following line to your `~/.hammerspoon/init.lua`:

```lua
require("command-station")
```

4. Reload Hammerspoon (click the Hammerspoon menu bar icon and select "Reload Config", or press your reload hotkey).

You should see an alert confirming how many apps were discovered.

## Usage

- **F3** - Toggle the command palette open/closed
- Start typing to filter apps
- **Arrow keys** - Navigate the list
- **Enter** - Launch the selected app
- **Escape** - Close the palette

## App Discovery

Command Station automatically scans these directories for `.app` bundles:

- `/Applications`
- `/System/Applications`
- `/Applications/Utilities`
- `/System/Applications/Utilities`
- `~/Applications`

Each discovered app gets three trigger phrases: its name, "open [name]", and "launch [name]". App icons are extracted and displayed in the list.

## Permissions

macOS may prompt you to grant Hammerspoon the following permissions in System Settings > Privacy & Security:

- **Accessibility** - Required for app launching and window management

## Troubleshooting

- **Popup doesn't appear**: Make sure Hammerspoon is running and the config has been reloaded. Check the Hammerspoon console for errors.
- **F3 conflicts with another app**: The hotkey is bound in `command-station/init.lua` on the line `hs.hotkey.bind({}, "F3", ...)`. Change `"F3"` to your preferred key.

## Extensibility

Beyond launching apps, Command Station ships with a `commands.json` file where you can enable a bunch of built-in system commands — things like switching desktops, locking your screen, toggling mute, adjusting volume, media controls, and sleeping the display. They're all in there, just set `"enabled": true` on the ones you want.

Here's what's available out of the box:

| Action Type | What it does |
|---|---|
| `space` | Switch to a specific desktop/space |
| `app` | Launch or focus an app |
| `lock` | Lock your screen |
| `mute_toggle` | Toggle audio mute |
| `volume` | Bump volume up or down |
| `media` | Play/pause, next track, previous track |
| `sleep_display` | Put the display to sleep |

Each command gets a list of trigger phrases so you can type whatever feels natural — e.g. `"lock"`, `"lock screen"`, whatever you want.

But the real fun starts when you crack open `init.lua`. Since this whole thing runs on Hammerspoon, you've got access to its entire API — window management, application control, keyboard simulation, WiFi, battery, Bluetooth, you name it. Want to add a command that tiles your windows, sends a keystroke, or runs a shell script? Just add a new action type in the `executeAction` function and wire it up. Hammerspoon can also run any system command via `hs.task`, so there's really no limit to what you can make this thing do.

Check out the full list of what Hammerspoon can do: [Hammerspoon API Docs](https://www.hammerspoon.org/docs/)
