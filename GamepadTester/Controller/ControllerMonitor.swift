import GameController
import Observation
import QuartzCore

/// Watches for controllers, picks the first DualShock 4, and publishes its state once per display frame.
@Observable
final class ControllerMonitor {
    private(set) var state: ConnectionState = .noController
    let rumble = RumblePlayer()

    @ObservationIgnored private var controller: GCController?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var displayLink: CADisplayLink?

    func start() {
        guard observers.isEmpty, displayLink == nil else { return }

        #if DEBUG
        if let demo = DemoState.fromLaunchArguments() {
            state = demo
            return
        }
        #endif

        for name in [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect] {
            let observer = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.selectController()
                }
            }
            observers.append(observer)
        }
        selectController()

        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    /// Re-evaluates which controller to show. Called at launch and on every connect or disconnect.
    private func selectController() {
        let controllers = GCController.controllers()
        let dualShock = controllers.first { $0.extendedGamepad is GCDualShockGamepad }

        if dualShock !== controller {
            if let controller {
                Self.deactivate(controller)
            }
            controller = dualShock
            if let dualShock {
                Self.activate(dualShock)
            }
            rumble.attach(dualShock)
        }

        if let dualShock, let snapshot = SnapshotReader.read(dualShock) {
            publish(.dualShock(snapshot))
        } else if let other = controllers.first {
            publish(.unsupported(name: other.vendorName ?? "Unknown controller"))
        } else {
            publish(.noController)
        }
    }

    @objc private func tick(_ link: CADisplayLink) {
        guard let controller else { return }
        // The system may switch the DualShock 4's sensors off (for example after the app was in the
        // background), so keep asking for them while the controller is shown.
        if let motion = controller.motion, motion.sensorsRequireManualActivation, !motion.sensorsActive {
            motion.sensorsActive = true
        }
        if let snapshot = SnapshotReader.read(controller) {
            publish(.dualShock(snapshot))
        }
    }

    private func publish(_ newState: ConnectionState) {
        if newState != state {
            state = newState
        }
    }

    private static func activate(_ controller: GCController) {
        // iOS binds PS (home) and Share to system gestures by default, which swallows or delays those
        // presses. Ask the system to hand them to the app instead.
        if let gamepad = controller.extendedGamepad {
            gamepad.buttonHome?.preferredSystemGestureState = .disabled
            gamepad.buttonOptions?.preferredSystemGestureState = .disabled
        }
        for element in controller.physicalInputProfile.allElements where element.isBoundToSystemGesture {
            element.preferredSystemGestureState = .disabled
        }

        if let motion = controller.motion, motion.sensorsRequireManualActivation {
            motion.sensorsActive = true
        }
    }

    private static func deactivate(_ controller: GCController) {
        if let motion = controller.motion, motion.sensorsRequireManualActivation {
            motion.sensorsActive = false
        }
    }
}
