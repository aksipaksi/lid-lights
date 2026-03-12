# PRD: LidLight
**Control Home Assistant lights with your MacBook lid angle**

---

## Overview

LidLight is a native macOS app that reads the MacBook's Lid Angle Sensor and maps the lid's physical opening angle to a Home Assistant light brightness in real time. Open the lid wide — lights go bright. Close it down — lights dim. It's stupid and it's great.

---

## Goals

- Read lid angle continuously from macOS using the private `LidAngleSensor` API
- Map angle to a 0–255 brightness range and send to Home Assistant via REST API
- Provide a simple, good-looking full-window UI that shows live state and lets the user configure everything
- Run stably in the background without hammering the HA API unnecessarily

---

## Non-goals

- No menu bar mode (full window app only)
- No support for multiple lights or light groups (single entity only, for now)
- No HomeKit, no other smart home platforms
- No auto-launch at login (out of scope for v1)

---

## Tech Stack

| Layer | Choice |
|---|---|
| Language | Swift 5.9+ |
| UI Framework | SwiftUI |
| Lid Angle | Private IOKit / `LidAngleSensor` API (see reference below) |
| HA Integration | Home Assistant REST API over local network |
| Minimum macOS | macOS 13 Ventura |
| Build tool | Xcode project (no SPM-only, so Claude Code can `xcodebuild`) |

---

## Lid Angle Reading

Use the same approach as [samhenrigold/LidAngleSensor](https://github.com/samhenrigold/LidAngleSensor).

The sensor is accessible via IOKit:

```swift
import IOKit

func getLidAngle() -> Double? {
    // Open IOService for "AppleSMC" or use IOReport for lid angle
    // The key is "MSLD" in SMC — returns angle in degrees (0 = closed, ~180 = fully open)
}
```

Claude Code should research the exact SMC key or IOKit service name from the referenced GitHub repo and implement accordingly. The angle should be polled on a `Timer` every **250ms** (4Hz) — fast enough to feel responsive, slow enough to not waste CPU.

---

## Home Assistant Integration

**Authentication:** Long-Lived Access Token (user pastes into settings)

**Endpoint used:**
```
POST http://<HA_URL>/api/services/light/turn_on
Authorization: Bearer <token>
Content-Type: application/json

{
  "entity_id": "light.example",
  "brightness": 128
}
```

**Throttling:** Only send a new API call if brightness value has changed by more than **3 units** since the last call, AND at least **300ms** has elapsed. This prevents flooding HA when the lid is stationary.

**Error handling:** If the request fails, show a small inline error state in the UI. Retry on next poll cycle — don't crash or show an alert.

---

## UI — Single Window

The app has one window, no sidebar, no tabs. Layout from top to bottom:

### 1. Header
- App name "LidLight" in large bold type
- Subtitle: current status (`Active`, `Paused`, `Error: <reason>`)

### 2. Live Visualizer
- A large arc or semicircle representing the lid angle (0°–180°)
- An animated indicator dot that moves along the arc as the lid moves
- Current angle shown as a number (e.g. `73°`)
- Current brightness shown below (e.g. `Brightness: 142 / 255`)

### 3. Configuration Panel
| Setting | Input | Default |
|---|---|---|
| HA URL | Text field | `http://homeassistant.local:8123` |
| Access Token | Secure text field (masked) | — |
| Entity ID | Text field | `light.living_room` |
| Min angle (= lights off) | Slider 0°–90° | `10°` |
| Max angle (= lights full) | Slider 30°–180° | `100°` |

- Settings are persisted to `UserDefaults`
- "Test Connection" button — hits `/api/` and shows success/fail inline

### 4. Controls
- Large toggle: **Active / Paused** — when paused, stops polling and stops sending to HA
- "Set lights to current brightness" button — fires one immediate HA call

---

## Angle → Brightness Mapping

Linear interpolation between min and max angle:

```
brightness = clamp((angle - minAngle) / (maxAngle - minAngle), 0, 1) * 255
```

- Below `minAngle` → brightness = 0 (lights off, send `turn_off` service instead of `turn_on`)
- Above `maxAngle` → brightness = 255 (full brightness)
- In between → linear ramp

---

## Project Structure

```
LidLight/
├── LidLight.xcodeproj
├── LidLight/
│   ├── App/
│   │   ├── LidLightApp.swift         # @main entry point
│   │   └── AppState.swift            # ObservableObject, central state
│   ├── Sensor/
│   │   └── LidAngleReader.swift      # IOKit polling, publishes angle
│   ├── HomeAssistant/
│   │   └── HAClient.swift            # REST calls, throttling logic
│   ├── Views/
│   │   ├── ContentView.swift         # Root layout
│   │   ├── LiveVisualizerView.swift  # Arc + angle display
│   │   ├── ConfigPanelView.swift     # Settings fields
│   │   └── ControlsView.swift        # Toggle + button
│   └── Utilities/
│       └── AngleMapper.swift         # Angle → brightness math
```

---

## Implementation Notes for Claude Code

1. **Start with `LidAngleReader.swift`** — get a real angle value printing to console before building any UI. Everything else depends on this working.

2. **Reference the GitHub repo** at `https://github.com/samhenrigold/LidAngleSensor` for the exact IOKit implementation. The SMC key is likely `MSLD` but Claude Code should verify.

3. **`AppState.swift`** should be the single source of truth — an `ObservableObject` holding `currentAngle`, `currentBrightness`, `isActive`, `config`, and `lastError`. All views observe this.

4. **`HAClient.swift`** should be `async/await` based, using `URLSession`. Throttle logic lives here, not in the polling loop.

5. **The arc visualizer** in `LiveVisualizerView.swift` should use SwiftUI `Path` or `Canvas` — draw a 180° arc, place a dot at the angle position using trigonometry.

6. **No third-party dependencies** — pure Swift, pure SwiftUI, pure Foundation. Keep it dependency-free so there's no package resolution needed.

7. **Xcode project** should target macOS 13+, signed with "Sign to Run Locally" (no provisioning profile needed for local dev).

8. **Entitlements:** The app needs `com.apple.security.network.client` entitlement to make outbound HTTP calls to HA. Add this to the `.entitlements` file.

---

## Success Criteria

- [ ] Lid angle reads correctly and updates smoothly at ~4Hz
- [ ] Moving the lid visibly moves the arc indicator in the UI
- [ ] Entering valid HA credentials and toggling Active sends brightness commands to HA
- [ ] Lights visibly dim/brighten as the lid moves
- [ ] No HA API flooding — throttle works correctly
- [ ] App doesn't crash when HA is unreachable

---

## Out of Scope / Future Ideas

- Multiple lights / scenes
- Custom brightness curves (logarithmic, exponential)
- Menu bar mode
- Launch at login
- Shortcuts / Automation integration
- Angle → color temperature mapping
