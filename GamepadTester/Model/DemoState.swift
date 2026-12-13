#if DEBUG
import Foundation
import GameController

/// Fixed states for checking the layout without hardware. Launch with `-demoState` to see a busy
/// DualShock 4, `-demoNotDualShock` to see the screen for another kind of controller, or
/// `-demoNoController` to see the empty state. The last one is needed in the simulator, which always
/// reports a generic "Gamepad" controller of its own.
enum DemoState {
    static func fromLaunchArguments(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> ConnectionState? {
        if arguments.contains("-demoState") {
            return .dualShock(.demo)
        }
        if arguments.contains("-demoNotDualShock") {
            return .unsupported(name: "Xbox Wireless Controller")
        }
        if arguments.contains("-demoNoController") {
            return .noController
        }
        return nil
    }
}

extension ControllerSnapshot {
    static let demo = ControllerSnapshot(
        name: "DUALSHOCK 4 Wireless Controller",
        pressed: [.cross, .triangle, .l1, .r2, .l3, .options, .dpadUp, .dpadLeft, .touchpad],
        leftStick: StickValue(x: -0.62, y: 0.41),
        rightStick: StickValue(x: 0.03, y: -0.02),
        l2: TriggerValue(value: 0.35, isPressed: false),
        r2: TriggerValue(value: 0.88, isPressed: true),
        touchpadPrimary: TouchpadFinger(rawX: -0.55, rawY: 0.3),
        touchpadSecondary: TouchpadFinger(rawX: 0.6, rawY: -0.45),
        psButtonAvailable: true,
        motion: MotionSnapshot(
            sensorsActive: true,
            rotationRate: Vector3(x: 0.012, y: -0.348, z: 1.205),
            acceleration: Vector3(x: 0.021, y: -0.987, z: 0.114),
            gravity: nil,
            userAcceleration: nil
        ),
        battery: BatterySnapshot(level: 0.7, state: .charging),
        rumble: RumbleSupport(localities: [.default, .handles, .leftHandle, .rightHandle])
    )
}
#endif
