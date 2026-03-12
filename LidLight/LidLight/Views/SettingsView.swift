import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var testResult: String?
    @State private var isTesting = false
    @State private var newEntityID: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
                    .font(.headline)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Home Assistant section
                    GroupBox("Home Assistant") {
                        VStack(alignment: .leading, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("URL").font(.caption).foregroundColor(.secondary)
                                TextField("http://homeassistant.local:8123", text: $appState.haURL)
                                    .textFieldStyle(.roundedBorder)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Long-Lived Access Token").font(.caption).foregroundColor(.secondary)
                                SecureField("Token", text: $appState.haToken)
                                    .textFieldStyle(.roundedBorder)
                            }

                            HStack {
                                Button(action: {
                                    isTesting = true
                                    testResult = nil
                                    Task {
                                        let result = await appState.testConnection()
                                        testResult = result ?? "Connected!"
                                        isTesting = false
                                    }
                                }) {
                                    if isTesting {
                                        ProgressView()
                                            .controlSize(.small)
                                    } else {
                                        Text("Test Connection")
                                    }
                                }
                                .disabled(isTesting)

                                if let result = testResult {
                                    Text(result)
                                        .font(.caption)
                                        .foregroundColor(result == "Connected!" ? .green : .red)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    // Lights
                    GroupBox("Lights") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(appState.entityIDs, id: \.self) { entityID in
                                HStack {
                                    Image(systemName: "lightbulb.fill")
                                        .foregroundColor(.yellow)
                                        .font(.system(size: 12))
                                    Text(entityID)
                                        .font(.system(size: 13, design: .monospaced))
                                    Spacer()
                                    Button(action: { appState.removeEntity(entityID) }) {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundColor(.red.opacity(0.7))
                                            .font(.system(size: 14))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            if appState.entityIDs.isEmpty {
                                Text("No lights added")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Divider()

                            HStack {
                                TextField("light.entity_id", text: $newEntityID)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 13))
                                    .onSubmit { addEntity() }

                                Button(action: addEntity) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.green)
                                        .font(.system(size: 16))
                                }
                                .buttonStyle(.plain)
                                .disabled(newEntityID.trimmingCharacters(in: .whitespaces).isEmpty)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    // Angle calibration
                    GroupBox("Lid Angle Calibration") {
                        VStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Min Angle (light off): \(Int(appState.minAngle))°")
                                    .font(.caption).foregroundColor(.secondary)
                                Slider(value: $appState.minAngle, in: 0...90, step: 5)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Max Angle (full brightness): \(Int(appState.maxAngle))°")
                                    .font(.caption).foregroundColor(.secondary)
                                Slider(value: $appState.maxAngle, in: 90...180, step: 5)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    // Active toggle
                    GroupBox("Control") {
                        Toggle("Active", isOn: Binding(
                            get: { appState.isActive },
                            set: { appState.setActive($0) }
                        ))
                        .padding(.vertical, 4)
                    }

                    // Sensor status
                    GroupBox("Sensors") {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Circle()
                                    .fill(appState.lidAngleReader.isAvailable ? Color.green : Color.red)
                                    .frame(width: 8, height: 8)
                                Text("Lid Angle Sensor")
                                    .font(.caption)
                            }
                            HStack {
                                Circle()
                                    .fill(appState.tiltReader.isAvailable ? Color.green : Color.red)
                                    .frame(width: 8, height: 8)
                                Text(appState.tiltReader.sensorName)
                                    .font(.caption)
                                if !appState.tiltReader.isAvailable {
                                    Text("(unavailable on this Mac)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding()
            }
        }
        .frame(width: 420, height: 580)
    }

    private func addEntity() {
        appState.addEntity(newEntityID)
        newEntityID = ""
    }
}
