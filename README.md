# Claude Traffic Light

A macOS floating desktop widget that visualizes [Claude Code](https://claude.ai/code) activity as a traffic light — so you can glance at the corner of your screen and know exactly what Claude is doing without watching the terminal.

[中文文档](README_CN.md)

## States

| Light | Color | Meaning |
|-------|-------|---------|
| 🔴 Red | top | **Pending** — Claude needs your attention (notification) |
| 🟡 Yellow | middle | **Thinking** — Claude is actively using a tool |
| 🟢 Green | bottom | **Idle** — Claude is waiting for your next prompt |
| ⚫ Gray | all dim | **Offline** — status file not found or unreadable |

Each active light pulses with an animation tuned to the urgency of the state (slow breathe for idle, fast flash for pending).

## How it works

Claude Code fires [hook scripts](https://docs.anthropic.com/en/docs/claude-code/hooks) at lifecycle events. This project installs a tiny shell script (`update_status.sh`) that writes a JSON status file. The macOS app polls that file with `DispatchSourceFileSystemObject` and updates the UI instantly.

```
Claude Code hook → update_status.sh → ~/.claude_widget/status.json → SwiftUI widget
```

## Requirements

- macOS 14+
- Xcode 15+ (to build from source)
- Claude Code CLI

## Installation

### Option A: Download the DMG (recommended)

Download [ClaudeTrafficLight.dmg](ClaudeTrafficLight.dmg), open it, and drag `ClaudeTrafficLight.app` to `/Applications`.

### Option B: Build from source

Open `ClaudeTrafficLight/ClaudeTrafficLight.xcodeproj` in Xcode and build (`⌘B`). Copy the resulting `ClaudeTrafficLight.app` to `/Applications`.

### 2. Install the hook script

```bash
cd ClaudeTrafficLight/ClaudeTrafficLight/Scripts
bash install.sh
```

This copies `update_status.sh` to `~/.claude_widget/` and makes it executable.

### 3. Wire up Claude Code hooks

Merge the contents of `ClaudeTrafficLight/ClaudeTrafficLight/Scripts/settings_template.json` into your `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse":    [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh thinking" }] }],
    "PostToolUse":   [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh thinking" }] }],
    "Stop":          [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh idle"     }] }],
    "SubagentStop":  [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh idle"     }] }],
    "Notification":  [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh pending"  }] }]
  }
}
```

### 4. Launch the app

Open `ClaudeTrafficLight.app`. A small traffic light widget will appear on screen — drag it anywhere. It floats above all windows by default.

## Settings

Click the menu bar icon and select **Settings…** to open the preferences panel:

| Setting | Default | Description |
|---------|---------|-------------|
| Widget size | 60 pt | Overall widget height |
| Opacity | 100% | Widget transparency |
| Light shape | Circle | Circle or square bulbs |
| Animations | On | Pulse/breathe effects |
| Always on top | On | Float above all windows |
| Click-through | Off | Ignore mouse clicks |
| Auto-launch | Off | Start at login |
| Status file path | `~/.claude_widget/status.json` | Where to read state from |
| Poll interval | 0.5 s | How often to check the file |

## Project structure

```
ClaudeTrafficLight/
├── App/
│   ├── ClaudeTrafficLightApp.swift   # Entry point
│   └── AppDelegate.swift             # Menu bar + window setup
├── Models/
│   ├── WidgetStatus.swift            # WidgetState enum + StatusPayload
│   └── AppSettings.swift             # Persisted user preferences
├── Views/
│   ├── TrafficLightView.swift        # Three-bulb layout
│   ├── LightBulbView.swift           # Individual animated bulb
│   └── SettingsView.swift            # Preferences panel
├── Window/
│   ├── FloatingWindowController.swift
│   ├── ClickThroughPanel.swift
│   └── WindowPositionManager.swift
├── Services/
│   ├── StatusFilePoller.swift        # DispatchSource file watcher
│   └── AutoLaunchService.swift
└── Scripts/
    ├── install.sh                    # One-shot hook installer
    ├── update_status.sh              # Called by Claude Code hooks
    └── settings_template.json       # Hook config to merge into ~/.claude/settings.json
```

## License

MIT
