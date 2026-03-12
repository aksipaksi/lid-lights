import Foundation

actor HAClient {
    private var lastBrightness: Int = -1
    private var lastColorTemp: Int = -1
    private var lastSendTime: Date = .distantPast

    var baseURL: String = ""
    var token: String = ""
    var entityIDs: [String] = []

    func configure(baseURL: String, token: String, entityIDs: [String]) {
        self.baseURL = baseURL
        self.token = token
        self.entityIDs = entityIDs
    }

    func sendLightState(brightness: Int, colorTemp: Int?) async -> String? {
        let now = Date()
        let elapsed = now.timeIntervalSince(lastSendTime)
        let brightnessDelta = abs(brightness - lastBrightness)
        let colorTempDelta = colorTemp != nil ? abs((colorTemp ?? lastColorTemp) - lastColorTemp) : 0

        // Skip if nothing changed
        if brightnessDelta == 0 && colorTempDelta == 0 {
            return nil
        }

        // Rate limit: min 200ms between sends to avoid flooding
        if elapsed < 0.2 {
            return nil
        }

        // For small changes, wait longer (1s) to batch them
        if elapsed < 1.0 && brightnessDelta <= 3 && colorTempDelta <= 10 {
            return nil
        }

        lastBrightness = brightness
        if let ct = colorTemp { lastColorTemp = ct }
        lastSendTime = now

        guard !baseURL.isEmpty, !token.isEmpty, !entityIDs.isEmpty else {
            return "Home Assistant not configured"
        }

        let service: String
        var body: [String: Any] = ["entity_id": entityIDs]

        if brightness == 0 {
            service = "light/turn_off"
        } else {
            service = "light/turn_on"
            body["brightness"] = brightness
            if let ct = colorTemp {
                body["color_temp"] = ct
            }
        }

        guard let url = URL(string: "\(baseURL)/api/services/\(service)") else {
            return "Invalid URL"
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 5

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (_, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                return "HA responded with status \(http.statusCode)"
            }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func testConnection() async -> String? {
        guard !baseURL.isEmpty, !token.isEmpty else {
            return "URL and token are required"
        }

        guard let url = URL(string: "\(baseURL)/api/") else {
            return "Invalid URL"
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 5

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                if http.statusCode == 200 {
                    return nil
                }
                return "Status \(http.statusCode)"
            }
            return "Unexpected response"
        } catch {
            return error.localizedDescription
        }
    }
}
