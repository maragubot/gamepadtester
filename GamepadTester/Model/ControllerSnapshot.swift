import CoreGraphics
import Foundation

/// Whether a supported PlayStation controller, another controller, or nothing is connected.
nonisolated enum ConnectionState: Equatable {
    case noController
    /// A controller is connected, but it is neither a DualShock 4 nor a DualSense.
    case unsupported(name: String)
    case connected(ControllerSnapshot)
}

/// The PlayStation controllers the app can test. Their layouts match closely, so they share one
/// diagram and differ in labels and a few extras.
nonisolated enum ControllerKind: Equatable {
    case dualShock4
    case dualSense

    /// The name to show when the controller reports no vendor name.
    var fallbackName: String {
        switch self {
        case .dualShock4: "DualShock 4"
        case .dualSense: "DualSense"
        }
    }

    /// The label on the button left of the touchpad, which the DualSense renamed.
    var shareLabel: String {
        switch self {
        case .dualShock4: "SHARE"
        case .dualSense: "CREATE"
        }
    }

    var hasAdaptiveTriggers: Bool { self == .dualSense }

    /// Whether the controller physically has a microphone mute button. GameController doesn't expose
    /// it, so it can be drawn but not tested.
    var hasMuteButton: Bool { self == .dualSense }
}

/// The digital buttons shared by the DualShock 4 and DualSense. L2 and R2 are analog and live in
/// `TriggerValue` instead.
nonisolated enum PadButton: Hashable {
    case cross, circle, square, triangle
    case l1, r1, l3, r3
    /// Share on the DualShock 4, Create on the DualSense.
    case share
    case options, ps, touchpad
    case dpadUp, dpadDown, dpadLeft, dpadRight
}

/// The rumble motors, addressed individually or together.
nonisolated enum RumbleMotor: Hashable {
    case left, both, right
}

/// Picks the controller to show from those connected.
nonisolated enum ControllerSelection {
    /// The current controller while it is still connected and supported, otherwise the first supported
    /// one. `controllers` must already exclude any controller that is disconnecting.
    static func choose<C>(
        from controllers: [C],
        current: C?,
        isSupported: (C) -> Bool,
        isSame: (C, C) -> Bool
    ) -> C? {
        let supported = controllers.filter(isSupported)
        if let current, let kept = supported.first(where: { isSame($0, current) }) {
            return kept
        }
        return supported.first
    }
}

/// The full state of a DualShock 4 or DualSense at one moment.
nonisolated struct ControllerSnapshot: Equatable {
    var kind: ControllerKind
    var name: String
    var pressed: Set<PadButton> = []
    var leftStick = StickValue(x: 0, y: 0)
    var rightStick = StickValue(x: 0, y: 0)
    var l2 = TriggerValue(value: 0, isPressed: false)
    var r2 = TriggerValue(value: 0, isPressed: false)
    var touchpadPrimary: TouchpadFinger?
    var touchpadSecondary: TouchpadFinger?
    /// False when the controller exposes no home (PS) button element.
    var psButtonAvailable = true
    /// True when the user has remapped buttons in system settings, so a button reports as the one it
    /// is mapped to rather than the one physically pressed.
    var buttonsRemapped = false
    var motion: MotionSnapshot?
    var battery: BatterySnapshot?
    var rumble = RumbleSupport(left: false, right: false, both: false)
    /// The adaptive triggers' reported state; nil for controllers without adaptive triggers.
    var adaptiveTriggers: AdaptiveTriggerReports?

    func isPressed(_ button: PadButton) -> Bool {
        pressed.contains(button)
    }
}

/// L2 and R2, for addressing the adaptive triggers.
nonisolated enum TriggerSide: Hashable, CaseIterable {
    case l2, r2

    var label: String {
        switch self {
        case .l2: "L2"
        case .r2: "R2"
        }
    }
}

/// An adaptive trigger preset the user can pick.
nonisolated enum TriggerEffect: Hashable, CaseIterable {
    case off, resistance, weapon, vibration

    /// The parameters sent to the trigger. Each preset starts early in the pull and at a strength
    /// that is clearly felt, so a working trigger is obvious.
    nonisolated enum Parameters: Equatable {
        case off
        case feedback(start: Float, strength: Float)
        case weapon(start: Float, end: Float, strength: Float)
        case vibration(start: Float, amplitude: Float, frequency: Float)

        var mode: AdaptiveTriggerReport.Mode {
            switch self {
            case .off: .off
            case .feedback: .feedback
            case .weapon: .weapon
            case .vibration: .vibration
            }
        }
    }

    var label: String {
        switch self {
        case .off: "Off"
        case .resistance: "Resistance"
        case .weapon: "Weapon"
        case .vibration: "Vibration"
        }
    }

    var parameters: Parameters {
        switch self {
        case .off: .off
        case .resistance: .feedback(start: 0.1, strength: 0.8)
        case .weapon: .weapon(start: 0.3, end: 0.6, strength: 1)
        case .vibration: .vibration(start: 0.1, amplitude: 1, frequency: 0.2)
        }
    }
}

/// The preset chosen for each adaptive trigger.
nonisolated struct TriggerSelection: Equatable {
    var l2: TriggerEffect = .off
    var r2: TriggerEffect = .off

    subscript(side: TriggerSide) -> TriggerEffect {
        get {
            switch side {
            case .l2: l2
            case .r2: r2
            }
        }
        set {
            switch side {
            case .l2: l2 = newValue
            case .r2: r2 = newValue
            }
        }
    }
}

/// What both adaptive triggers report about themselves.
nonisolated struct AdaptiveTriggerReports: Equatable {
    var l2: AdaptiveTriggerReport
    var r2: AdaptiveTriggerReport

    subscript(side: TriggerSide) -> AdaptiveTriggerReport {
        switch side {
        case .l2: l2
        case .r2: r2
        }
    }
}

/// The mode and status an adaptive trigger reports. The controller reports these itself, so they lag
/// a moment behind a newly chosen preset.
nonisolated struct AdaptiveTriggerReport: Equatable {
    nonisolated enum Mode: Equatable {
        case off, feedback, weapon, vibration, slopeFeedback
    }

    nonisolated enum Status: Equatable {
        case unknown
        case feedbackNoLoad, feedbackLoadApplied
        case weaponReady, weaponFiring, weaponFired
        case vibrationNotVibrating, vibrationIsVibrating
        case slopeFeedbackReady, slopeFeedbackApplyingLoad, slopeFeedbackFinished
    }

    var mode: Mode
    var status: Status

    /// The mode, followed by the status when one is known, such as "Weapon, firing".
    var text: String {
        let modeText = switch mode {
        case .off: "Off"
        case .feedback: "Feedback"
        case .weapon: "Weapon"
        case .vibration: "Vibration"
        case .slopeFeedback: "Slope feedback"
        }
        let statusText: String? = switch status {
        case .unknown: nil
        case .feedbackNoLoad: "no load"
        case .feedbackLoadApplied: "load applied"
        case .weaponReady: "ready"
        case .weaponFiring: "firing"
        case .weaponFired: "fired"
        case .vibrationNotVibrating: "idle"
        case .vibrationIsVibrating: "vibrating"
        case .slopeFeedbackReady: "ready"
        case .slopeFeedbackApplyingLoad: "applying load"
        case .slopeFeedbackFinished: "finished"
        }
        guard let statusText else { return modeText }
        return "\(modeText), \(statusText)"
    }
}

/// A thumbstick position, each axis clamped to -1...1 with +y pointing up.
nonisolated struct StickValue: Equatable {
    let x: Double
    let y: Double

    init(x: Double, y: Double) {
        self.x = x.clamped(to: -1...1)
        self.y = y.clamped(to: -1...1)
    }

    /// The offset from the centre of a circle with the given radius, in screen space (+y down).
    func offset(radius: CGFloat) -> CGSize {
        CGSize(width: x * radius, height: -y * radius)
    }
}

/// An analog trigger: its pull (0...1) and whether it counts as pressed.
nonisolated struct TriggerValue: Equatable {
    let value: Double
    let isPressed: Bool

    init(value: Double, isPressed: Bool) {
        self.value = value.clamped(to: 0...1)
        self.isPressed = isPressed
    }
}

/// A finger on the touchpad.
///
/// GameController reports DualShock 4 and DualSense touchpad fingers as direction pads with no touch
/// state. A lifted finger reads as exactly (0, 0), so that value means "no finger".
nonisolated struct TouchpadFinger: Equatable {
    /// Raw position, -1...1 on each axis, +y up.
    let rawX: Double
    let rawY: Double

    init?(rawX: Double, rawY: Double) {
        if rawX == 0 && rawY == 0 {
            return nil
        }
        self.rawX = rawX.clamped(to: -1...1)
        self.rawY = rawY.clamped(to: -1...1)
    }

    /// Position in a unit square with the origin at the top left.
    var unitX: Double { (rawX + 1) / 2 }
    var unitY: Double { (1 - rawY) / 2 }
}

nonisolated struct Vector3: Equatable {
    var x: Double
    var y: Double
    var z: Double
}

nonisolated struct MotionSnapshot: Equatable {
    var sensorsActive: Bool
    /// Rotation rate in radians per second, if the controller reports it.
    var rotationRate: Vector3?
    /// Total acceleration in g (gravity plus user acceleration).
    var acceleration: Vector3
    /// Only set when the controller separates gravity from user acceleration.
    var gravity: Vector3?
    var userAcceleration: Vector3?
}

nonisolated struct BatterySnapshot: Equatable {
    nonisolated enum State: Equatable {
        case unknown, discharging, charging, full
    }

    let level: Double
    let state: State

    init(level: Double, state: State) {
        self.level = level.clamped(to: 0...1)
        self.state = state
    }

    var levelText: String {
        "\(Int((level * 100).rounded()))%"
    }

    var stateText: String {
        switch state {
        case .unknown: "State unknown"
        case .discharging: "On battery"
        case .charging: "Charging"
        case .full: "Full"
        }
    }
}

/// Which rumble motors can be driven.
nonisolated struct RumbleSupport: Equatable {
    var left: Bool
    var right: Bool
    var both: Bool

    var any: Bool { left || right || both }

    func supports(_ motor: RumbleMotor) -> Bool {
        switch motor {
        case .left: left
        case .both: both
        case .right: right
        }
    }
}

/// Number formatting with three decimals and an explicit sign, for monospaced display.
nonisolated enum ReadoutFormat {
    /// Formats with an explicit sign; values that round to zero get a figure space instead of a sign.
    static func signed(_ value: Double, digits: Int = 3) -> String {
        let magnitude = String(format: "%.\(digits)f", abs(value))
        let roundsToZero = magnitude.allSatisfy { $0 == "0" || $0 == "." }
        let sign = roundsToZero ? "\u{2007}" : (value < 0 ? "-" : "+")
        return sign + magnitude
    }

    static func unsigned(_ value: Double, digits: Int = 3) -> String {
        String(format: "%.\(digits)f", value)
    }
}

nonisolated extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
