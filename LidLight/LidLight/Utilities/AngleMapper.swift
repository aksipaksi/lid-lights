import Foundation

enum AngleMapper {
    /// Map lid angle to brightness 0–255
    static func brightness(fromLidAngle angle: Double, minAngle: Double, maxAngle: Double) -> Int {
        let clamped = min(max(angle, minAngle), maxAngle)
        let normalized = (clamped - minAngle) / (maxAngle - minAngle)
        return Int(normalized * 255)
    }

    /// Map roll degrees to color temperature in mireds (153 cool → 370 warm)
    static func colorTemp(fromRollDegrees roll: Double) -> Int {
        // 0° (flat) = cool (153 mireds), 90° (fully tilted) = warm (370 mireds)
        let clamped = min(max(roll, 0), 90)
        let normalized = clamped / 90.0
        return Int(153 + normalized * (370 - 153))
    }

    /// Normalized 0–1 value to knob rotation in degrees (0–270° sweep)
    static func knobRotation(fromNormalized value: Double) -> Double {
        let clamped = min(max(value, 0), 1)
        return clamped * 270.0
    }

    /// Normalize brightness 0–255 to 0.0–1.0
    static func normalizedBrightness(fromBrightness brightness: Int) -> Double {
        return Double(min(max(brightness, 0), 255)) / 255.0
    }

    /// Normalize color temp mireds 153–370 to 0.0–1.0
    static func normalizedColorTemp(fromMireds mireds: Int) -> Double {
        let clamped = Double(min(max(mireds, 153), 370))
        return (clamped - 153) / (370 - 153)
    }
}
