import GameController

/// Maps live GameController state into a `ControllerSnapshot`.
///
/// GameController's DualShock 4 mapping (WWDC19 session 616, "Supporting New Game Controllers"):
/// Options is `buttonMenu`, Share is `buttonOptions`. The PS button is `buttonHome` (added in iOS 14).
enum SnapshotReader {
    static func read(_ controller: GCController) -> ControllerSnapshot? {
        guard let pad = controller.extendedGamepad as? GCDualShockGamepad else {
            return nil
        }

        var snapshot = ControllerSnapshot(name: controller.vendorName ?? "DualShock 4")

        let buttons: [(GCControllerButtonInput?, DS4Button)] = [
            (pad.buttonA, .cross),
            (pad.buttonB, .circle),
            (pad.buttonX, .square),
            (pad.buttonY, .triangle),
            (pad.leftShoulder, .l1),
            (pad.rightShoulder, .r1),
            (pad.leftThumbstickButton, .l3),
            (pad.rightThumbstickButton, .r3),
            (pad.buttonMenu, .options),
            (pad.buttonOptions, .share),
            (pad.buttonHome, .ps),
            (pad.touchpadButton, .touchpad),
            (pad.dpad.up, .dpadUp),
            (pad.dpad.down, .dpadDown),
            (pad.dpad.left, .dpadLeft),
            (pad.dpad.right, .dpadRight),
        ]
        for (input, button) in buttons where input?.isPressed == true {
            snapshot.pressed.insert(button)
        }
        snapshot.psButtonAvailable = pad.buttonHome != nil
        snapshot.buttonsRemapped = controller.physicalInputProfile.hasRemappedElements

        snapshot.leftStick = stick(pad.leftThumbstick)
        snapshot.rightStick = stick(pad.rightThumbstick)
        snapshot.l2 = TriggerValue(value: Double(pad.leftTrigger.value), isPressed: pad.leftTrigger.isPressed)
        snapshot.r2 = TriggerValue(value: Double(pad.rightTrigger.value), isPressed: pad.rightTrigger.isPressed)

        snapshot.touchpadPrimary = finger(pad.touchpadPrimary)
        snapshot.touchpadSecondary = finger(pad.touchpadSecondary)

        if let motion = controller.motion {
            snapshot.motion = MotionSnapshot(
                sensorsActive: motion.sensorsActive,
                rotationRate: motion.hasRotationRate ? vector(motion.rotationRate) : nil,
                acceleration: vector(motion.acceleration),
                gravity: motion.hasGravityAndUserAcceleration ? vector(motion.gravity) : nil,
                userAcceleration: motion.hasGravityAndUserAcceleration ? vector(motion.userAcceleration) : nil
            )
        }

        if let battery = controller.battery {
            snapshot.battery = BatterySnapshot(level: Double(battery.batteryLevel), state: batteryState(battery.batteryState))
        }

        snapshot.rumble = RumbleSupport(localities: controller.haptics?.supportedLocalities ?? [])

        return snapshot
    }

    private static func stick(_ pad: GCControllerDirectionPad) -> StickValue {
        StickValue(x: Double(pad.xAxis.value), y: Double(pad.yAxis.value))
    }

    private static func finger(_ pad: GCControllerDirectionPad) -> TouchpadFinger? {
        TouchpadFinger(rawX: Double(pad.xAxis.value), rawY: Double(pad.yAxis.value))
    }

    private static func vector(_ value: GCAcceleration) -> Vector3 {
        Vector3(x: value.x, y: value.y, z: value.z)
    }

    private static func vector(_ value: GCRotationRate) -> Vector3 {
        Vector3(x: value.x, y: value.y, z: value.z)
    }

    private static func batteryState(_ state: GCDeviceBattery.State) -> BatterySnapshot.State {
        switch state {
        case .discharging: .discharging
        case .charging: .charging
        case .full: .full
        case .unknown: .unknown
        @unknown default: .unknown
        }
    }
}

extension RumbleSupport {
    /// Rumble support from the haptic localities a controller reports.
    nonisolated init(localities: Set<GCHapticsLocality>) {
        self.init(
            left: localities.contains(.leftHandle),
            right: localities.contains(.rightHandle),
            both: localities.contains(.handles)
        )
    }
}

extension RumbleMotor {
    nonisolated var locality: GCHapticsLocality {
        switch self {
        case .left: .leftHandle
        case .both: .handles
        case .right: .rightHandle
        }
    }
}
