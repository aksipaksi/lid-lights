import Foundation
import SwiftUI
import Combine

@MainActor
final class AppState: ObservableObject {
    // MARK: - Published state
    @Published var brightness: Int = 0
    @Published var colorTemp: Int = 153
    @Published var brightnessNormalized: Double = 0
    @Published var colorTempNormalized: Double = 0
    @Published var isActive: Bool = false
    @Published var lastError: String?
    @Published var lidAngle: Double = 0
    @Published var rollDegrees: Double = 0

    // MARK: - Settings
    @AppStorage("haURL") var haURL: String = ""
    @AppStorage("haToken") var haToken: String = ""
    @AppStorage("entityIDs") var entityIDsString: String = "light.desk_lamp"
    @AppStorage("minAngle") var minAngle: Double = 20
    @AppStorage("maxAngle") var maxAngle: Double = 140

    var entityIDs: [String] {
        get {
            entityIDsString
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }
        set {
            entityIDsString = newValue.joined(separator: ",")
        }
    }

    // MARK: - Sensors & client
    let lidAngleReader = LidAngleReader()
    let tiltReader = TiltReader()
    let haClient = HAClient()

    private var pollTimer: Timer?

    func startSensors() {
        lidAngleReader.start()
        tiltReader.start()
    }

    func stopSensors() {
        lidAngleReader.stop()
        tiltReader.stop()
    }

    func startPolling() {
        guard isActive else { return }

        startSensors()

        Task {
            await haClient.configure(baseURL: haURL, token: haToken, entityIDs: entityIDs)
        }

        // 10Hz sensor read for smooth animation
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.poll()
            }
        }
    }

    func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
        stopSensors()
    }

    func setActive(_ active: Bool) {
        isActive = active
        if active {
            startPolling()
        } else {
            stopPolling()
        }
    }

    func addEntity(_ id: String) {
        var ids = entityIDs
        let trimmed = id.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !ids.contains(trimmed) else { return }
        ids.append(trimmed)
        entityIDs = ids
    }

    func removeEntity(_ id: String) {
        var ids = entityIDs
        ids.removeAll { $0 == id }
        entityIDs = ids
    }

    private func poll() {
        // Read sensors
        if lidAngleReader.isAvailable {
            _ = lidAngleReader.readAngle()
            lidAngle = lidAngleReader.angle
        }

        if tiltReader.isAvailable {
            _ = tiltReader.readRoll()
            rollDegrees = tiltReader.rollDegrees
        }

        // Map values
        brightness = AngleMapper.brightness(fromLidAngle: lidAngle, minAngle: minAngle, maxAngle: maxAngle)
        brightnessNormalized = AngleMapper.normalizedBrightness(fromBrightness: brightness)

        let ct: Int?
        if tiltReader.isAvailable {
            colorTemp = AngleMapper.colorTemp(fromRollDegrees: rollDegrees)
            colorTempNormalized = AngleMapper.normalizedColorTemp(fromMireds: colorTemp)
            ct = colorTemp
        } else {
            ct = nil
        }

        // Send to HA
        Task {
            await haClient.configure(baseURL: haURL, token: haToken, entityIDs: entityIDs)
            let error = await haClient.sendLightState(brightness: brightness, colorTemp: ct)
            if let error = error {
                self.lastError = error
            } else {
                self.lastError = nil
            }
        }
    }

    func testConnection() async -> String? {
        await haClient.configure(baseURL: haURL, token: haToken, entityIDs: entityIDs)
        return await haClient.testConnection()
    }
}
