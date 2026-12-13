import SwiftUI

@main
struct GamepadTesterApp: App {
    @State private var monitor = ControllerMonitor()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(
                state: monitor.state,
                rumbleFailure: monitor.rumble.failure,
                onRumble: { monitor.rumble.pulse($0) }
            )
            .onAppear { monitor.start() }
        }
        .onChange(of: scenePhase) { _, phase in
            monitor.setActive(phase == .active)
        }
    }
}
