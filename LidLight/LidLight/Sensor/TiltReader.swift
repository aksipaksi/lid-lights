import Foundation

final class TiltReader: ObservableObject {
    @Published var rollDegrees: Double = 0
    @Published var isAvailable: Bool = true
    @Published var sensorName: String = "Time of Day"
    @Published var temperature: Double = 0

    func start() {
        isAvailable = true
        sensorName = "Time of Day"
        print("[ColorTemp] Using time-of-day for color temperature")
        if let roll = readRoll() {
            print("[ColorTemp] Initial value: \(String(format: "%.0f", roll))° (hour: \(Calendar.current.component(.hour, from: Date())))")
        }
    }

    func stop() {
        // Nothing to clean up
    }

    func readRoll() -> Double? {
        // Map time of day to 0–90 "roll" for the existing mapping pipeline
        // 0° = cool light (midday), 90° = warm light (late night)
        //
        // Schedule:
        //   6:00  → transitioning cool (30°)
        //   9:00  → coolest (0°)
        //   12:00 → cool (0°)
        //   17:00 → starting to warm (20°)
        //   20:00 → warm (60°)
        //   22:00 → warmest (90°)
        //   2:00  → warm (80°)

        let cal = Calendar.current
        let now = Date()
        let hour = cal.component(.hour, from: now)
        let minute = cal.component(.minute, from: now)
        let timeDecimal = Double(hour) + Double(minute) / 60.0

        let roll: Double
        switch timeDecimal {
        case 0..<5:
            // Night: warm
            roll = 85
        case 5..<7:
            // Early morning: warming down from night to cool
            let t = (timeDecimal - 5) / 2 // 0→1
            roll = 85 - t * 70 // 85→15
        case 7..<9:
            // Morning: getting cool
            let t = (timeDecimal - 7) / 2
            roll = 15 - t * 15 // 15→0
        case 9..<16:
            // Daytime: coolest
            roll = 0
        case 16..<18:
            // Late afternoon: starting to warm
            let t = (timeDecimal - 16) / 2
            roll = t * 30 // 0→30
        case 18..<20:
            // Evening: warming up
            let t = (timeDecimal - 18) / 2
            roll = 30 + t * 30 // 30→60
        case 20..<22:
            // Late evening: warm
            let t = (timeDecimal - 20) / 2
            roll = 60 + t * 25 // 60→85
        default:
            // 22–24: warmest
            roll = 85 + min((timeDecimal - 22) / 2, 1) * 5 // 85→90
        }

        DispatchQueue.main.async {
            self.rollDegrees = roll
        }

        return roll
    }
}
