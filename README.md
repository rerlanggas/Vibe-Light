<p align="center">
  <img src="TrafficLight/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png" width="128" height="128" alt="TrafficLight icon">
</p>

# Vibe Light

> Internal project/target name remains `TrafficLight`; only the user-facing display name is "Vibe Light".

A lightweight macOS menu-bar app that shows your [Claude Code](https://claude.ai/code) session status as a traffic light — red, orange, or green — so you can glance at your screen and know what the agent is up to without switching windows.

## How it works

Claude Code fires shell hooks at key lifecycle events (tool calls, stop, errors). `Scripts/traffic-light-hook.sh` receives those events and writes a small JSON file to `~/.claude/traffic-light/status.json`. TrafficLight watches that file with a `kqueue`-backed `DispatchSource` and updates its UI instantly.

| State | Color | Meaning |
|-------|-------|---------|
| `red` | 🔴 | Claude is actively working |
| `orange` | 🟠 | Needs your attention |
| `green` | 🟢 | Ready / idle |

If no update arrives for **2 minutes**, the app automatically resets to green so the indicator never gets stuck.

## Features

- Menu-bar dot (`●`) colored to match current state
- Optional floating widget — a classic traffic-light panel that stays on top across all Spaces
- Three widget sizes: Small, Medium, Large (persisted across launches)
- Two widget orientations: Vertical or Horizontal (persisted across launches)
- Zero background activity when idle — file-system event driven, not polled

## Requirements

- macOS 14 Sonoma or later
- Claude Code CLI

## Installation

### Option A: DMG (recommended, no Xcode needed)

1. Download `TrafficLight.dmg` from this repo
2. Open the DMG and drag `TrafficLight.app` to your **Applications** folder
3. On first launch, **right-click → Open** to bypass Gatekeeper (required because the app is not notarized)
4. TrafficLight will appear as a colored dot `●` in your menu bar

### Option B: Build from source

Requires Xcode 15 or later.

```bash
git clone https://github.com/your-org/TrafficLight.git
cd TrafficLight

xcodebuild -project TrafficLight.xcodeproj \
           -scheme TrafficLight \
           -configuration Release \
           -derivedDataPath build \
           clean build

APP="build/Build/Products/Release/TrafficLight.app"
cp TrafficLight/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
/usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$APP/Contents/Info.plist" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "$APP/Contents/Info.plist"
cp -R "$APP" /Applications/TrafficLight.app
```

To keep it running after logout, add it to **System Settings → General → Login Items**.

## Claude Code hook setup

Wire the hook script into your Claude Code settings so it fires on every relevant event.

1. Copy the hook script to a stable location:

```bash
cp Scripts/traffic-light-hook.sh ~/.claude/traffic-light-hook.sh
chmod +x ~/.claude/traffic-light-hook.sh
```

> If installing from DMG (no source code), create `~/.claude/traffic-light-hook.sh` manually with the content below:
>
> ```bash
> #!/bin/bash
> {
>   STATE="$1"
>   STATUS_DIR="$HOME/.claude/traffic-light"
>   mkdir -p "$STATUS_DIR"
>   PAYLOAD="$(cat -)"
>   SESSION_ID=$(printf '%s' "$PAYLOAD" | grep -o '"session_id"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')
>   EVENT=$(printf '%s' "$PAYLOAD" | grep -o '"hook_event_name"[^,}]*' | head -1 | sed -E 's/.*:[[:space:]]*"([^"]*)".*/\1/')
>   [ -z "$SESSION_ID" ] && SESSION_ID="unknown"
>   [ -z "$EVENT" ] && EVENT="unknown"
>   TS=$(date +%s)
>   cat > "$STATUS_DIR/status.json.tmp" <<EOF
> {"state":"$STATE","event":"$EVENT","session_id":"$SESSION_ID","ts":$TS}
> EOF
>   mv -f "$STATUS_DIR/status.json.tmp" "$STATUS_DIR/status.json"
> } 2>/dev/null
> exit 0
> ```
>
> Then: `chmod +x ~/.claude/traffic-light-hook.sh`

2. Open (or create) `~/.claude/settings.json` and add the `hooks` block:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/traffic-light-hook.sh red"
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/traffic-light-hook.sh green"
          }
        ]
      }
    ],
    "Notification": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/traffic-light-hook.sh orange"
          }
        ]
      }
    ],
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/traffic-light-hook.sh green"
          }
        ]
      }
    ]
  }
}
```

3. Launch TrafficLight. The menu-bar dot will update on the next Claude Code action.

> **Tip:** If you already have a `hooks` key, merge the arrays rather than replacing them.

## Project structure

```
TrafficLight/
├── Models/
│   ├── TrafficState.swift       # red / orange / green enum + colors
│   ├── WidgetOrientation.swift  # vertical / horizontal widget layout
│   └── WidgetSize.swift         # small / medium / large layout values
├── Services/
│   └── StatusWatcher.swift      # kqueue file watcher, stale-state timer
├── Views/
│   └── TrafficLightView.swift   # SwiftUI lamp widget
├── Windows/
│   └── FloatingWidgetController.swift  # borderless floating NSWindow
├── AppDelegate.swift            # menu-bar item, toggle widget, size & orientation pickers
├── AppIcon.icns                 # app icon (injected into bundle at build time)
└── TrafficLightApp.swift        # @main entry point

Scripts/
├── traffic-light-hook.sh        # writes status.json; called by Claude Code hooks
├── generate_icon.swift          # Swift script to regenerate icon PNG assets
└── AppIcon.iconset/             # source iconset used to produce AppIcon.icns

TrafficLight.dmg                 # pre-built distributable (macOS 14+)
```

## Contributing

Pull requests are welcome. For larger changes, open an issue first to discuss the approach.

- Keep the app dependency-free (no SwiftPM packages)
- The hook script must remain POSIX-compatible (`#!/bin/bash` is fine; no `zsh`-isms)
- Test on the minimum deployment target (macOS 14)
- To regenerate the app icon: `swift Scripts/generate_icon.swift TrafficLight/Assets.xcassets/AppIcon.appiconset`

## License

MIT
