import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var showSettings = false

    var body: some View {
        ZStack {
            // Background
            Color(white: 0.95)
                .ignoresSafeArea()

            VStack(spacing: 30) {
                // Status bar
                HStack {
                    // Status indicator (clickable toggle)
                    Button(action: { appState.setActive(!appState.isActive) }) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(appState.isActive ? Color.green : Color.gray.opacity(0.4))
                                .frame(width: 8, height: 8)
                            Text(appState.isActive ? "Active" : "Paused")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color(white: 0.35))
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    // Error indicator
                    if let error = appState.lastError {
                        Text(error)
                            .font(.system(size: 10))
                            .foregroundColor(.red.opacity(0.8))
                            .lineLimit(1)
                            .frame(maxWidth: 200)
                    }

                    Spacer()

                    // Settings gear
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16))
                            .foregroundColor(Color(white: 0.35))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)

                Spacer()

                // Knob
                KnobView(
                    value: appState.brightnessNormalized,
                    label: "Brightness",
                    minLabel: "OFF",
                    maxLabel: "MAX",
                    displayValue: appState.lidAngleReader.isAvailable
                        ? "\(Int(appState.brightnessNormalized * 100))%"
                        : "N/A"
                )

                Spacer()

                // Sensor debug info
                HStack(spacing: 20) {
                    Text("Lid: \(String(format: "%.0f", appState.lidAngle))°")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(Color(white: 0.4))
                    Text("Color: \(String(format: "%.0f", appState.rollDegrees))°")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(Color(white: 0.4))
                }
                .padding(.bottom, 12)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(appState)
        }
    }
}
