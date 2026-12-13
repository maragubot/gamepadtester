import CoreGraphics
import Foundation

/// Whether a DualShock 4, another controller, or nothing is connected.
nonisolated enum ConnectionState: Equatable {
    case noController
    /// A controller is connected, but it isn't a DualShock 4.
    case unsupported(name: String)
    case dualShock(ControllerSnapshot)
}

/// The DualShock 4's digital buttons. L2 and R2 are analog and live in `TriggerValue` instead.
nonisolated enum DS4Button: Hashable {
    case cross, circle, square, triangle
    case l1, r1, l3, r3
    case options, share, ps, touchpad
    case dpadUp, dpadDown, dpadLeft, dpadRight
}

/// The rumble motors, addressed individually or together.
nonisolated enum RumbleMotor: Hashable {
    case left, both, right
}

/// The full state of a DualShock 4 at one moment.
nonisolated struct ControllerSnapshot: Equatable {
    var name: String
    var pressed: Set<DS4Button> = []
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

    func isPressed(_ button: DS4Button) -> Bool {
        pressed.contains(button)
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
/// GameController reports DualShock 4 touchpad fingers as direction pads with no touch state. A lifted
/// finger reads as exactly (0, 0), so that value means "no finger".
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
