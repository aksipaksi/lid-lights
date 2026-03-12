# Lid Light

A native macOS app that turns your MacBook into a physical light controller. The lid angle drives light brightness — close the lid to dim, open it to brighten.

Built with SwiftUI and IOKit. Controls Home Assistant lights via REST API.

## How it works

- **Lid angle → Brightness**: The app reads the MacBook's built-in lid angle sensor via IOKit HID. Closing the lid dims the light, opening it brightens. Fully closed = off.
- **Time of day → Color temperature**: Automatically shifts from cool (daylight) during the day to warm (candlelight) at night, similar to f.lux.
- **Home Assistant**: Sends brightness and color temp commands to one or more HA lights via the REST API, with smart throttling to avoid flooding.

## Setup

1. Open `LidLight/LidLight.xcodeproj` in Xcode
2. Build and run (⌘R)
3. Click the gear icon to configure:
   - **HA URL**: Your Home Assistant instance (e.g. `http://homeassistant.local:8123`)
   - **Token**: A long-lived access token from HA (Profile → Long-Lived Access Tokens)
   - **Lights**: Add one or more `light.*` entity IDs
4. Click "Active" to start controlling your lights

## Requirements

- macOS 13+
- A MacBook with a lid angle sensor (most models)
- Home Assistant instance with a light entity that supports brightness and color temperature

## Architecture

```
LidLight/
├── App/
│   ├── LidLightApp.swift       # @main entry point
│   └── AppState.swift          # Central state coordinator, 10Hz sensor polling
├── Sensor/
│   ├── LidAngleReader.swift    # IOKit HID lid angle sensor
│   └── TiltReader.swift        # Time-of-day color temperature
├── HomeAssistant/
│   └── HAClient.swift          # HA REST API client with throttling
├── Views/
│   ├── ContentView.swift       # Main UI with neumorphic knob
│   ├── KnobView.swift          # Reusable neumorphic knob component
│   └── SettingsView.swift      # Configuration sheet
└── Utilities/
    └── AngleMapper.swift       # Sensor value → light parameter mapping
```

## Acknowledgments

Lid angle sensor reading based on [LidAngleSensor](https://github.com/samhenrigold/LidAngleSensor) by Sam Henri Gold (Apache 2.0).
