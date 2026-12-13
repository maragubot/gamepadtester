import CoreGraphics
import GameController

/// What the app knows about connected controllers, as a plain value the views render.
nonisolated enum ConnectionState: Equatable {
    case noController
    /// A controller is connected, but it isn't a DualShock 4.
    case unsupported(name: String)
    case dualShock(ControllerSnapshot)
}

/// Every DualShock 4 button the app shows as pressed or released.
nonisolated enum DS4Button: CaseIterable, Hashable {
    case cross, circle, square, triangle
    case l1, r1, l2, r2, l3, r3
    case options, share, ps, touchpad
    case dpadUp, dpadDown, dpadLeft, dpadRight
}

/// The full state of a DualShock 4 at one moment, independent of GameController.
nonisolated struct ControllerSnapshot: Equatable {
    var name: String
    var pressed: Set<DS4Button> = []
    var leftStick = StickValue(x: 0, y: 0)
    var rightStick = StickValue(x: 0, y: 0)
    var l2 = TriggerValue(value: 0, isPressed: false)
    var r2 = TriggerValue(value: 0, isPressed: false)
    var touchpadPrimary: TouchpadFinger?
    var touchpadSecondary: TouchpadFinger?
    /// False when GameController exposes no home (PS) button element for this controller.
    var psButtonAvailable = true
    var motion: MotionSnapshot?
    var battery: BatterySnapshot?
    var rumble = RumbleSupport(localities: [])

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

    var magnitude: Double {
        (x * x + y * y).squareRoot()
    }

    /// The offset of the stick dot from the centre of a circle with the given radius, in screen space.
    func offset(radius: CGFloat) -> CGSize {
        CGSize(width: x * radius, height: -y * radius)
    }
}

/// An analog trigger: its pull (0...1) and whether GameController considers it pressed.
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
/// finger reads as exactly (0, 0), so that value means "no finger" (the same rule SDL uses).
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

    /// Position in a unit square with the origin at the top left, for drawing.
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

/// Which rumble motors the controller lets the app drive.
nonisolated struct RumbleSupport: Equatable {
    var left: Bool
    var right: Bool
    var both: Bool

    init(localities: Set<GCHapticsLocality>) {
        left = localities.contains(.leftHandle)
        right = localities.contains(.rightHandle)
        both = localities.contains(.handles)
    }

    var any: Bool { left || right || both }
}

/// Fixed-width number formatting for the readout, so digits don't jump around as values change.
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
