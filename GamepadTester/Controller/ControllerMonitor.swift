import GameController
import Observation
import QuartzCore

/// Watches for controllers, sticks with the first DualShock 4 or DualSense it sees, and publishes that
/// controller's state once per display frame.
@Observable
final class ControllerMonitor {
    private(set) var state: ConnectionState = .noController
    let rumble = RumblePlayer()
    let triggers = AdaptiveTriggers()

    @ObservationIgnored private var controller: GCController?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var isActive = true

    func start() {
        guard observers.isEmpty, displayLink == nil else { return }

        #if DEBUG
        if let demo = DemoState.fromLaunchArguments() {
            state = demo
            if case .connected(let snapshot) = demo, snapshot.kind.hasAdaptiveTriggers {
                triggers.showDemo(DemoState.triggerSelection)
            }
            return
        }
        #endif

        let connect = NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.selectController(departing: nil)
            }
        }
        let disconnect = NotificationCenter.default.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] notification in
            // Pass an identifier rather than the controller, which isn't Sendable.
            let departing = (notification.object as? GCController).map(ObjectIdentifier.init)
            MainActor.assumeIsolated {
                self?.selectController(departing: departing)
            }
        }
        observers = [connect, disconnect]

        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.add(to: .main, forMode: .common)
        displayLink = link

        selectController(departing: nil)
    }

    /// Pauses polling and switches the motion sensors off while the app isn't active, and resumes both
    /// when it is. Adaptive trigger effects are turned off when the app goes inactive and stay off.
    func setActive(_ active: Bool) {
        isActive = active
        if let controller {
            if active {
                Self.activateSensors(controller)
            } else {
                Self.deactivateSensors(controller)
            }
        }
        if !active {
            triggers.reset()
        }
        updateDisplayLink()
    }

    /// Picks the controller to show: the current DualShock 4 or DualSense while it stays connected,
    /// otherwise the first one connected. `departing` is a controller that is disconnecting and must
    /// not be chosen, even if it is still listed.
    private func selectController(departing: ObjectIdentifier?) {
        let controllers = GCController.controllers().filter { ObjectIdentifier($0) != departing }
        let chosen = ControllerSelection.choose(
            from: controllers,
            current: controller,
            isSupported: { ControllerKind(profile: $0.extendedGamepad) != nil },
            isSame: { $0 === $1 }
        )

        if chosen !== controller {
            if let controller {
                Self.deactivateSensors(controller)
            }
            // Turns off any trigger effect on the outgoing controller.
            triggers.attach(chosen)
            controller = chosen
            if let chosen {
                Self.disableSystemGestures(chosen)
                if isActive {
                    Self.activateSensors(chosen)
                }
            }
            rumble.attach(chosen)
        }
        updateDisplayLink()

        if let chosen, let snapshot = SnapshotReader.read(chosen) {
            publish(.connected(snapshot))
        } else if let other = controllers.first {
            publish(.unsupported(name: other.vendorName ?? "Unknown controller"))
        } else {
            publish(.noController)
        }
    }

    private func updateDisplayLink() {
        displayLink?.isPaused = controller == nil || !isActive
    }

    @objc private func tick(_ link: CADisplayLink) {
        guard let controller else { return }
        if let snapshot = SnapshotReader.read(controller) {
            publish(.connected(snapshot))
        }
    }

    private func publish(_ newState: ConnectionState) {
        if newState != state {
            state = newState
        }
    }

    /// iOS binds PS (home) and Share or Create to system gestures by default, which swallows or delays
    /// those presses. Ask the system to hand them, and any other gesture-bound element, to the app instead.
    private static func disableSystemGestures(_ controller: GCController) {
        if let gamepad = controller.extendedGamepad {
            gamepad.buttonHome?.preferredSystemGestureState = .disabled
            gamepad.buttonOptions?.preferredSystemGestureState = .disabled
        }
        for element in controller.physicalInputProfile.allElements where element.isBoundToSystemGesture {
            element.preferredSystemGestureState = .disabled
        }
    }

    private static func activateSensors(_ controller: GCController) {
        if let motion = controller.motion, motion.sensorsRequireManualActivation {
            motion.sensorsActive = true
        }
    }

    private static func deactivateSensors(_ controller: GCController) {
        if let motion = controller.motion, motion.sensorsRequireManualActivation {
            motion.sensorsActive = false
        }
    }
}
