#if DEBUG
import Foundation

/// Fixed states for checking the layout without hardware. Launch with `-demoState` to see a busy
/// DualShock 4, `-demoDualSense` to see a busy DualSense, `-demoNotDualShock` to see the screen for
/// another kind of controller, or `-demoNoController` to see the empty state. The last one is needed
/// in the simulator, which always reports a generic "Gamepad" controller of its own.
enum DemoState {
    static func fromLaunchArguments(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> ConnectionState? {
        if arguments.contains("-demoState") {
            return .connected(.demoDualShock4)
        }
        if arguments.contains("-demoDualSense") {
            return .connected(.demoDualSense)
        }
        if arguments.contains("-demoNotDualShock") {
            return .unsupported(name: "Xbox Wireless Controller")
        }
        if arguments.contains("-demoNoController") {
            return .noController
        }
        return nil
    }

    /// The presets that match the DualSense demo's reported trigger modes.
    static let triggerSelection = TriggerSelection(l2: .resistance, r2: .weapon)
}

extension ControllerSnapshot {
    static let demoDualShock4 = ControllerSnapshot(
        kind: .dualShock4,
        name: "DUALSHOCK 4 Wireless Controller",
        pressed: [.cross, .triangle, .l1, .l3, .options, .dpadUp, .dpadLeft, .touchpad],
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
        rumble: RumbleSupport(left: true, right: true, both: true)
    )

    static let demoDualSense = ControllerSnapshot(
        kind: .dualSense,
        name: "DualSense Wireless Controller",
        pressed: [.circle, .square, .r1, .r3, .share, .ps, .dpadDown, .dpadRight],
        leftStick: StickValue(x: 0.01, y: 0.0),
        rightStick: StickValue(x: 0.48, y: -0.7),
        l2: TriggerValue(value: 0.42, isPressed: false),
        r2: TriggerValue(value: 0.95, isPressed: true),
        touchpadPrimary: TouchpadFinger(rawX: 0.15, rawY: 0.55),
        touchpadSecondary: nil,
        psButtonAvailable: true,
        motion: MotionSnapshot(
            sensorsActive: true,
            rotationRate: Vector3(x: -0.204, y: 0.031, z: -0.776),
            acceleration: Vector3(x: 0.006, y: -1.002, z: -0.083),
            gravity: nil,
            userAcceleration: nil
        ),
        battery: BatterySnapshot(level: 0.45, state: .discharging),
        rumble: RumbleSupport(left: true, right: true, both: true),
        adaptiveTriggers: AdaptiveTriggerReports(
            l2: AdaptiveTriggerReport(mode: .feedback, status: .feedbackLoadApplied),
            r2: AdaptiveTriggerReport(mode: .weapon, status: .weaponFired)
        )
    )
}
#endif
