I'll create a product requirements document for you.

**Product Requirements Document: Voice Command Controller for macOS**

---

## 1. Overview

### 1.1 Product Name
Voice Command Controller (working title)

### 1.2 Purpose
A lightweight macOS utility that provides a popup text input window, allowing users to enter voice-dictated commands (via existing dictation software) which are then mapped to system actions including Hammerspoon commands, bash scripts, and other macOS operations.

### 1.3 Problem Statement
The user has an existing voice dictation setup (Spokenly with NVIDIA Parakeet, triggered by F2) for text input. They need a separate, complementary system to control macOS via voice—specifically switching desktops/Spaces, with extensibility for future commands.

### 1.4 Target User
Power users on macOS who want voice-controlled system automation without relying on always-listening voice assistants.

---

## 2. Goals and Non-Goals

### 2.1 Goals
- Provide a minimal popup interface triggered by a global hotkey
- Accept text input (from any source, including external dictation software)
- Parse text input and match against a configurable command library
- Execute matched commands (Hammerspoon, bash, URL schemes, native macOS actions)
- Be lightweight with minimal resource footprint
- Be extensible for adding new commands without code changes

### 2.2 Non-Goals
- This application will NOT perform speech recognition (user has existing dictation)
- This application will NOT be an always-listening assistant
- This application will NOT replace Hammerspoon—it may integrate with it or use similar APIs

---

## 3. User Experience

### 3.1 Core User Flow
1. User presses global hotkey (e.g., F3)
2. Small popup window appears, centered on screen, with text input field auto-focused
3. User activates their dictation software (F2 for Spokenly) and speaks command
4. Dictated text appears in input field
5. User presses Enter (or optionally: auto-submit after silence/delay)
6. Application parses text, matches to command, executes action
7. Popup window closes
8. System action occurs (e.g., desktop switches)

### 3.2 UI Requirements
- Minimal popup window (approximately 400-500px wide)
- Single text input field
- Optional: subtle visual feedback on command recognition (e.g., brief checkmark or highlight)
- Optional: command suggestions/autocomplete dropdown
- Window should dismiss on: successful command execution, Escape key, or click outside
- Dark/light mode support following system preference

### 3.3 Global Hotkey
- Default: F3 (configurable)
- Should work when any application is focused
- Should not conflict with common application shortcuts

---

## 4. Functional Requirements

### 4.1 Command Parsing
- Case-insensitive matching
- Fuzzy matching tolerance for minor dictation errors (optional, configurable)
- Support for command aliases (e.g., "desktop 2", "desktop two", "go to desktop 2" all map to same action)
- Support for parameterized commands (e.g., "switch to desktop {number}")

### 4.2 Command Types
The system must support executing the following action types:

| Action Type | Description | Example |
|-------------|-------------|---------|
| Hammerspoon URL | Open hammerspoon:// URL scheme | `hammerspoon://desktop2` |
| Bash/Shell | Execute shell command | `/usr/local/bin/some-script.sh` |
| AppleScript | Execute AppleScript | `tell application "Finder" to activate` |
| Keyboard Shortcut | Simulate key press | `Control+2` (for Space switching) |
| Application Launch | Open application | `open -a "Safari"` |
| URL | Open URL in browser | `https://example.com` |
| Native macOS (if using Hammerspoon/Swift) | Direct API calls | Switch Space, move window, etc. |

### 4.3 Command Configuration
- Commands defined in external configuration file (JSON or YAML)
- Configuration file location: `~/.config/voice-commander/commands.yaml` (or similar)
- Hot-reload of configuration without app restart (nice-to-have)

Example configuration structure:
```yaml
commands:
  - phrases:
      - "desktop one"
      - "desktop 1"
      - "switch to desktop one"
      - "go to desktop 1"
    action:
      type: keyboard_shortcut
      value: "control+1"
      
  - phrases:
      - "desktop two"
      - "desktop 2"
      - "switch to desktop two"
    action:
      type: keyboard_shortcut
      value: "control+2"
      
  - phrases:
      - "open terminal"
      - "launch terminal"
    action:
      type: application
      value: "Terminal"
      
  - phrases:
      - "run backup"
    action:
      type: bash
      value: "/Users/me/scripts/backup.sh"
```

### 4.4 Feedback and Error Handling
- Visual confirmation on successful command match and execution
- Graceful handling of unrecognized commands (e.g., brief "Command not recognized" message)
- Logging of executed commands for debugging (optional, to file)

---

## 5. Technical Requirements

### 5.1 Platform
- macOS 12 (Monterey) or later
- Apple Silicon and Intel support

### 5.2 Architecture Options (To Be Decided)

**Option A: Hammerspoon-Only**
- Uses Hammerspoon's built-in `hs.chooser` for popup UI
- All logic in Lua configuration
- Direct access to macOS Spaces, windows, keyboard simulation
- Requires Hammerspoon to be installed and running
- Pros: Zero additional apps, native popup, extensive macOS integration
- Cons: Tied to Hammerspoon, Lua syntax

**Option B: Tauri Application**
- Frontend: Minimal HTML/CSS/JS (single text input)
- Backend: Rust for command parsing and system execution
- Global hotkey via `tauri-plugin-global-shortcut`
- Bash execution via `std::process::Command`
- URL schemes via `open` crate
- Pros: Clean architecture, extensible, performant
- Cons: Two languages, slightly heavier than pure native

**Option C: Pure Swift/SwiftUI**
- Native macOS application
- SwiftUI for popup window
- Swift backend for all execution
- Pros: Most native, smallest footprint, best macOS integration
- Cons: Swift knowledge required, more verbose

**Option D: Python + Rumps**
- Menu bar app using Rumps library
- Simple popup for text input
- Python subprocess for execution
- Pros: Fastest to prototype, easy to extend
- Cons: Requires Python runtime or bundling

### 5.3 Recommended Architecture
**Hammerspoon-Only (Option A)** for initial implementation due to:
- No additional application required
- Native Spotlight-like popup already exists
- Direct Space switching without URL scheme indirection
- Single configuration file
- Proven ecosystem with extensive documentation

Fallback to **Tauri (Option B)** if UI customization needs exceed Hammerspoon's capabilities.

### 5.4 Dependencies
For Hammerspoon approach:
- Hammerspoon (https://www.hammerspoon.org/)
- Optional: hs.spaces module for direct Space control

### 5.5 Performance Requirements
- Popup should appear within 100ms of hotkey press
- Command execution should begin within 100ms of Enter key
- Application should use minimal memory when idle (< 50MB)
- No noticeable CPU usage when popup is not active

---

## 6. Configuration and Settings

### 6.1 User-Configurable Settings
- Global hotkey binding
- Command configuration file path
- Fuzzy matching sensitivity (off/low/medium/high)
- Auto-submit delay (disabled, or milliseconds after last input)
- Visual theme (system/light/dark)
- Popup position (center/top/custom)
- Sound feedback on command execution (on/off)

### 6.2 Settings Storage
- Settings file: `~/.config/voice-commander/settings.yaml`
- Or within Hammerspoon's standard config if using that approach

---

## 7. Future Extensibility

### 7.1 Potential Future Features (Out of Scope for V1)
- Command chaining (execute multiple actions from one phrase)
- Conditional commands (e.g., "if Safari is open, switch to it, otherwise launch it")
- Variables and state (e.g., "go back" returns to previous desktop)
- Integration with AI for more flexible command parsing
- Custom UI themes
- Command history and quick-repeat
- Menu bar icon with recent commands
- Voice feedback via text-to-speech

---

## 8. Success Criteria

### 8.1 Minimum Viable Product (MVP)
- [ ] Global hotkey triggers popup window
- [ ] Text input field accepts dictated text
- [ ] Enter key submits and closes popup
- [ ] At least 4 desktop/Space switching commands work
- [ ] Commands configurable via external file
- [ ] Application launches at login (optional)

### 8.2 Success Metrics
- Time from hotkey to popup visible: < 100ms
- Time from Enter to action execution: < 100ms
- Command recognition accuracy: 100% for exact phrase matches
- Memory usage: < 50MB idle

---

## 9. Open Questions

1. Should the popup remain open after command execution for chaining, or always close?
2. Should unrecognized text be passed through as generic input somewhere?
3. Is fuzzy matching worth the complexity for V1, or should we rely on multiple phrase aliases?
4. Should there be a "command palette" mode showing all available commands?

---

## 10. References

- Hammerspoon documentation: https://www.hammerspoon.org/docs/
- Hammerspoon hs.chooser: https://www.hammerspoon.org/docs/hs.chooser.html
- Hammerspoon hs.spaces: https://www.hammerspoon.org/docs/hs.spaces.html
- Tauri documentation: https://tauri.app/
- User's existing setup: Spokenly with NVIDIA Parakeet for dictation (F2 trigger)

---

*Document Version: 1.0*
*Last Updated: January 2025*