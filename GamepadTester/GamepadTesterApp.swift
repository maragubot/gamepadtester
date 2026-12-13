import SwiftUI

@main
struct GamepadTesterApp: App {
    @State private var monitor = ControllerMonitor()

    var body: some Scene {
        WindowGroup {
            ContentView(state: monitor.state, rumble: monitor.rumble)
                .onAppear { monitor.start() }
        }
    }
}
