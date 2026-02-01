# GazeCursor

**Control your Mac cursor with Vision Pro eye tracking**

GazeCursor lets you move your Mac's cursor by looking at where you want it to go. It works by placing a transparent overlay on top of Mac Virtual Display and capturing your gaze position when you pinch (or hold a game controller button).

## How It Works

```
┌─────────────────────────────────────────────────────────────┐
│                     Vision Pro                               │
│  ┌─────────────────────────────────────────────────────┐    │
│  │           GazeCursor Overlay (transparent)           │    │
│  │  ┌───────────────────────────────────────────────┐  │    │
│  │  │                                               │  │    │
│  │  │            Mac Virtual Display                │  │    │
│  │  │                                               │  │    │
│  │  │        👁️ ← You look here                     │  │    │
│  │  │                                               │  │    │
│  │  └───────────────────────────────────────────────┘  │    │
│  │                                                     │    │
│  │  Overlay captures gaze position on pinch/tap        │    │
│  └─────────────────────────────────────────────────────┘    │
│                           │                                  │
│                           │ Wi-Fi/Bonjour                    │
│                           ▼                                  │
│  ┌─────────────────────────────────────────────────────┐    │
│  │               Mac (GazeCursorMac)                    │    │
│  │                                                     │    │
│  │   Receives coordinates → Moves system cursor        │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

## Components

### visionOS App (GazeCursor)
- Transparent overlay window that goes on top of Mac Virtual Display
- Captures gaze position using `onContinuousHover` (visionOS provides this!)
- Calibration UI to map overlay bounds to Mac screen
- Sends normalized coordinates to Mac over local network

### macOS App (GazeCursorMac)
- Menu bar app that runs in background
- Advertises via Bonjour for easy discovery
- Receives gaze coordinates from Vision Pro
- Moves cursor using `CGWarpMouseCursorPosition`
- Optional: Click on pinch gesture

## Setup

### 1. Build the macOS App

```bash
cd macOS
# Open in Xcode and build, or:
swift build
```

Grant Accessibility permission when prompted (required for cursor control).

### 2. Build the visionOS App

```bash
cd visionOS  
# Open in Xcode, select Vision Pro simulator or device, build & run
```

### 3. Connect

1. Start Mac Virtual Display on your Vision Pro
2. Launch GazeCursorMac on your Mac (appears in menu bar)
3. Launch GazeCursor on Vision Pro
4. Tap "Connect" - it will find your Mac automatically
5. Complete calibration (look at each corner of MVD and pinch)
6. Open the transparent overlay
7. Look and pinch to move cursor!

## Calibration

The overlay needs to know where Mac Virtual Display is in your space:

1. **Top-Left**: Look at top-left corner of MVD → Pinch
2. **Top-Right**: Look at top-right corner → Pinch  
3. **Bottom-Left**: Look at bottom-left corner → Pinch
4. **Bottom-Right**: Look at bottom-right corner → Pinch

After calibration, your gaze position within those bounds maps to Mac screen coordinates.

## Usage Modes

### Mode 1: Pinch to Click
- Look at target → Pinch → Cursor moves AND clicks
- Good for: Menu selection, button clicking

### Mode 2: Continuous Tracking (with controller)
- Hold controller button → Cursor follows your gaze continuously
- Release → Cursor stops
- Click with another button
- Good for: Precise positioning, drag operations

## Settings (macOS)

- **Click on Pinch**: Whether pinch gesture also clicks (default: on)
- **Cursor Smoothing**: Reduces jitter, adds slight lag (0-90%)

## Technical Details

### Network Protocol
- Discovery: Bonjour (`_gazecursor._tcp`)
- Transport: TCP on port 9847
- Messages: JSON-encoded, length-prefixed
- Latency: ~10-20ms local network

### Gaze Capture
- visionOS provides gaze position via `onContinuousHover`
- Position is relative to the overlay view
- Normalized to 0.0-1.0 based on calibration bounds

### Cursor Control
- Uses Core Graphics `CGWarpMouseCursorPosition`
- Click events via `CGEvent`
- Requires Accessibility permission

## Limitations

- **No auto-tracking of MVD position**: If you move Mac Virtual Display, you need to recalibrate
- **Sampling rate**: Limited by visionOS hover event rate (~60Hz typically)
- **Precision**: Eye tracking has inherent uncertainty (~1-2° visual angle)

## Future Ideas

- [ ] Head tracking for coarse movement, eye for fine
- [ ] Dwell-to-click mode
- [ ] Custom gesture recognition
- [ ] Multiple monitor support
- [ ] Recording/playback of gaze patterns

## Requirements

- Apple Vision Pro with visionOS 2.0+
- Mac with macOS 14.0+ (for Mac Virtual Display)
- Both devices on same Apple Account
- Local network connection between devices

## License

MIT License - Use freely, attribution appreciated.

---

*Built to make Vision Pro + Mac more accessible for hands-free computing.*
