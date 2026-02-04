# Fris' Command Station - Design Document

## Overview

A voice-command controller for macOS using Hammerspoon. Provides a popup text input triggered by F3, allowing users to speak commands via existing dictation software (Spokenly/F2) which are then matched against a JSON configuration and executed.

## User Workflow

1. Press **F3** → popup appears with auto-focused text field
2. Press **F2** → starts dictation (Spokenly)
3. Speak command (e.g., "switch to desktop 2")
4. Press **F2** → stops dictation, text appears in field
5. Press **Enter** → lookup + execute + popup closes
6. Press **Escape** or click outside → dismiss without action

## Architecture

**Approach:** Single Hammerspoon module with external JSON configuration.

### File Structure

```
~/.hammerspoon/
├── init.lua                    # Existing config (add one require line)
├── command-station/
│   ├── init.lua                # Main module
│   └── commands.json           # Command definitions
```

### Integration

Add to `~/.hammerspoon/init.lua`:
```lua
require("command-station")
```

## Popup UI

- **Component:** `hs.chooser`
- **Width:** 400px
- **Rows:** 0 (input only, no suggestion list)
- **Placeholder:** `"Fris' Command Station: try 'desktop 2' or 'lock screen'"`
- **Position:** Centered near top of screen (Spotlight-style, fixed by hs.chooser)
- **Theme:** Follow system (dark/light)

### Interaction

| Input | Result |
|-------|--------|
| F3 | Popup appears, text field focused |
| Type/dictate | Text appears in field |
| Enter | Trim + lowercase + lookup + execute + close |
| Escape | Close popup, no action |
| Click outside | Close popup, no action |

## Command Matching

1. Trim leading/trailing whitespace
2. Convert to lowercase
3. Exact match against phrases in `commands.json`
4. If match found → execute action
5. If no match → show "Command not recognized" for 1.5 seconds, then auto-dismiss

## Configuration Format

**File:** `~/.hammerspoon/command-station/commands.json`

```json
{
  "commands": [
    {
      "phrases": ["desktop 1", "switch to desktop 1", "go to desktop 1"],
      "action": { "type": "space", "value": 1 }
    },
    {
      "phrases": ["terminal", "open terminal", "launch terminal"],
      "action": { "type": "app", "value": "iTerm" }
    },
    {
      "phrases": ["lock", "lock screen"],
      "action": { "type": "lock" }
    }
  ]
}
```

### Action Types

| Type | Description | Example Value |
|------|-------------|---------------|
| `space` | Switch to desktop N | `1`, `2`, ... `8` |
| `app` | Launch or focus application | `"iTerm"`, `"Finder"` |
| `lock` | Lock screen | (none) |
| `mute_toggle` | Toggle system mute | (none) |
| `volume` | Adjust volume | `"up"`, `"down"` |
| `media` | Media control | `"play_pause"` |
| `sleep_display` | Sleep the display | (none) |

## MVP Command Set

### Desktop Switching (1-8)

```json
{ "phrases": ["desktop 1", "switch to desktop 1", "go to desktop 1"], "action": { "type": "space", "value": 1 } }
{ "phrases": ["desktop 2", "switch to desktop 2", "go to desktop 2"], "action": { "type": "space", "value": 2 } }
{ "phrases": ["desktop 3", "switch to desktop 3", "go to desktop 3"], "action": { "type": "space", "value": 3 } }
{ "phrases": ["desktop 4", "switch to desktop 4", "go to desktop 4"], "action": { "type": "space", "value": 4 } }
{ "phrases": ["desktop 5", "switch to desktop 5", "go to desktop 5"], "action": { "type": "space", "value": 5 } }
{ "phrases": ["desktop 6", "switch to desktop 6", "go to desktop 6"], "action": { "type": "space", "value": 6 } }
{ "phrases": ["desktop 7", "switch to desktop 7", "go to desktop 7"], "action": { "type": "space", "value": 7 } }
{ "phrases": ["desktop 8", "switch to desktop 8", "go to desktop 8"], "action": { "type": "space", "value": 8 } }
```

### App Launching

```json
{ "phrases": ["terminal", "open terminal", "launch terminal"], "action": { "type": "app", "value": "iTerm" } }
{ "phrases": ["finder", "open finder"], "action": { "type": "app", "value": "Finder" } }
{ "phrases": ["code", "vs code", "open code", "open vs code"], "action": { "type": "app", "value": "Visual Studio Code" } }
{ "phrases": ["notes", "open notes"], "action": { "type": "app", "value": "Notes" } }
{ "phrases": ["music", "open music", "apple music"], "action": { "type": "app", "value": "Music" } }
```

### Utilities

```json
{ "phrases": ["lock", "lock screen"], "action": { "type": "lock" } }
{ "phrases": ["mute", "unmute", "toggle mute"], "action": { "type": "mute_toggle" } }
{ "phrases": ["volume up", "louder"], "action": { "type": "volume", "value": "up" } }
{ "phrases": ["volume down", "quieter"], "action": { "type": "volume", "value": "down" } }
{ "phrases": ["play", "pause", "play pause"], "action": { "type": "media", "value": "play_pause" } }
{ "phrases": ["sleep", "sleep display", "display sleep"], "action": { "type": "sleep_display" } }
```

## Core Implementation

### Main Module Structure

```lua
-- command-station/init.lua

-- 1. Load JSON config
local configPath = hs.configdir .. "/command-station/commands.json"
local config = hs.json.decode(io.open(configPath):read("*a"))

-- 2. Build lookup table
local lookup = {}
for _, cmd in ipairs(config.commands) do
  for _, phrase in ipairs(cmd.phrases) do
    lookup[phrase:lower()] = cmd.action
  end
end

-- 3. Action executor
local function executeAction(action)
  if action.type == "space" then
    hs.spaces.gotoSpace(action.value)
  elseif action.type == "app" then
    hs.application.launchOrFocus(action.value)
  elseif action.type == "lock" then
    hs.caffeinate.lockScreen()
  elseif action.type == "mute_toggle" then
    local device = hs.audiodevice.defaultOutputDevice()
    device:setMuted(not device:muted())
  elseif action.type == "volume" then
    local device = hs.audiodevice.defaultOutputDevice()
    local current = device:volume()
    local delta = action.value == "up" and 10 or -10
    device:setVolume(math.max(0, math.min(100, current + delta)))
  elseif action.type == "media" then
    hs.eventtap.event.newSystemKeyEvent("PLAY", true):post()
    hs.eventtap.event.newSystemKeyEvent("PLAY", false):post()
  elseif action.type == "sleep_display" then
    hs.task.new("/usr/bin/pmset", nil, {"displaysleepnow"}):start()
  end
end

-- 4. Create chooser
local chooser = hs.chooser.new(function(selection)
  local query = chooser:query()
  local input = query:lower():gsub("^%s*(.-)%s*$", "%1")
  local action = lookup[input]

  if action then
    executeAction(action)
  else
    chooser:placeholderText("Command not recognized")
    chooser:show()
    hs.timer.doAfter(1.5, function()
      chooser:hide()
      chooser:placeholderText("Fris' Command Station: try 'desktop 2' or 'lock screen'")
    end)
  end
end)

chooser:width(400)
chooser:rows(0)
chooser:placeholderText("Fris' Command Station: try 'desktop 2' or 'lock screen'")

-- 5. Bind hotkey
hs.hotkey.bind({}, "F3", function()
  chooser:query("")
  chooser:show()
end)
```

## Installation Steps

1. Create directory: `mkdir -p ~/.hammerspoon/command-station`
2. Create `~/.hammerspoon/command-station/init.lua` with module code
3. Create `~/.hammerspoon/command-station/commands.json` with command definitions
4. Add `require("command-station")` to `~/.hammerspoon/init.lua`
5. Reload Hammerspoon config (menu bar → Reload Config)
6. In System Settings → Keyboard → Shortcuts, unbind F3 from Spotlight

## Dependencies

- Hammerspoon (https://www.hammerspoon.org/)
- `hs.spaces` module (may require enabling in Hammerspoon preferences)

## Performance Targets

- Popup appears within 100ms of F3 press
- Command execution begins within 100ms of Enter
- Minimal memory footprint when idle

## Future Considerations (Out of Scope for MVP)

- Hot-reload of commands.json without Hammerspoon restart
- Command history
- Fuzzy matching option
- Custom desktop names ("switch to code" → desktop 3)
- Command chaining

---

*Document Version: 1.0*
*Created: 2025-01-30*
