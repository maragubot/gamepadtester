import GameController

/// Maps live GameController state into a `ControllerSnapshot`.
///
/// GameController's DualShock 4 mapping (WWDC19 session 616, "Supporting New Game Controllers"):
/// Options is `buttonMenu`, Share is `buttonOptions`. The PS button is `buttonHome` (added in iOS 14).
/// Apple documents no DualSense mapping. It matches the DualShock 4's, with Create as `buttonOptions`,
/// which is also what SDL assumes. GameController exposes no DualSense mute button.
///
/// Both profiles report touchpad fingers as direction pads with no touch state, and a lifted finger
/// reads as (0, 0), which SDL relies on too.
enum SnapshotReader {
    static func read(_ controller: GCController) -> ControllerSnapshot? {
        guard let pad = controller.extendedGamepad else {
            return nil
        }

        // Both profiles declare their own touchpad properties rather than sharing a protocol.
        let kind: ControllerKind
        let touchpadButton: GCControllerButtonInput
        let touchpadPrimary: GCControllerDirectionPad
        let touchpadSecondary: GCControllerDirectionPad
        var adaptiveTriggers: AdaptiveTriggerReports?
        if let dualSense = pad as? GCDualSenseGamepad {
            kind = .dualSense
            touchpadButton = dualSense.touchpadButton
            touchpadPrimary = dualSense.touchpadPrimary
            touchpadSecondary = dualSense.touchpadSecondary
            adaptiveTriggers = AdaptiveTriggerReports(
                l2: report(dualSense.leftTrigger),
                r2: report(dualSense.rightTrigger)
            )
        } else if let dualShock = pad as? GCDualShockGamepad {
            kind = .dualShock4
            touchpadButton = dualShock.touchpadButton
            touchpadPrimary = dualShock.touchpadPrimary
            touchpadSecondary = dualShock.touchpadSecondary
        } else {
            return nil
        }

        var snapshot = ControllerSnapshot(kind: kind, name: controller.vendorName ?? kind.fallbackName)
        snapshot.adaptiveTriggers = adaptiveTriggers

        let buttons: [(GCControllerButtonInput?, PadButton)] = [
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
            (touchpadButton, .touchpad),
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

        snapshot.touchpadPrimary = finger(touchpadPrimary)
        snapshot.touchpadSecondary = finger(touchpadSecondary)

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

    private static func report(_ trigger: GCDualSenseAdaptiveTrigger) -> AdaptiveTriggerReport {
        AdaptiveTriggerReport(mode: .init(trigger.mode), status: .init(trigger.status))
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

extension ControllerKind {
    /// The kind for a controller profile, or nil if it is neither a DualShock 4 nor a DualSense.
    nonisolated init?(profile: GCExtendedGamepad?) {
        switch profile {
        case is GCDualSenseGamepad: self = .dualSense
        case is GCDualShockGamepad: self = .dualShock4
        default: return nil
        }
    }
}

extension AdaptiveTriggerReport.Mode {
    nonisolated init(_ mode: GCDualSenseAdaptiveTrigger.Mode) {
        switch mode {
        case .off: self = .off
        case .feedback: self = .feedback
        case .weapon: self = .weapon
        case .vibration: self = .vibration
        case .slopeFeedback: self = .slopeFeedback
        @unknown default: self = .unknown
        }
    }
}

extension AdaptiveTriggerReport.Status {
    nonisolated init(_ status: GCDualSenseAdaptiveTrigger.Status) {
        switch status {
        case .unknown: self = .unknown
        case .feedbackNoLoad: self = .feedbackNoLoad
        case .feedbackLoadApplied: self = .feedbackLoadApplied
        case .weaponReady: self = .weaponReady
        case .weaponFiring: self = .weaponFiring
        case .weaponFired: self = .weaponFired
        case .vibrationNotVibrating: self = .vibrationNotVibrating
        case .vibrationIsVibrating: self = .vibrationIsVibrating
        case .slopeFeedbackReady: self = .slopeFeedbackReady
        case .slopeFeedbackApplyingLoad: self = .slopeFeedbackApplyingLoad
        case .slopeFeedbackFinished: self = .slopeFeedbackFinished
        @unknown default: self = .unknown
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
