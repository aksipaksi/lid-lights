import SwiftUI

@main
struct LidLightApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
        .defaultSize(width: 500, height: 400)
        .windowStyle(.hiddenTitleBar)
    }
}
