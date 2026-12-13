import CoreGraphics
import GameController
import Testing
@testable import GamepadTester

struct TouchpadFingerTests {
    @Test func originMeansNoFinger() {
        #expect(TouchpadFinger(rawX: 0, rawY: 0) == nil)
    }

    @Test func fingerOnOneAxisIsPresent() {
        #expect(TouchpadFinger(rawX: 0, rawY: 0.25) != nil)
        #expect(TouchpadFinger(rawX: -0.25, rawY: 0) != nil)
    }

    @Test func rawCoordinatesMapToTopLeftUnitSquare() throws {
        let topLeft = try #require(TouchpadFinger(rawX: -1, rawY: 1))
        #expect(topLeft.unitX == 0)
        #expect(topLeft.unitY == 0)

        let bottomRight = try #require(TouchpadFinger(rawX: 1, rawY: -1))
        #expect(bottomRight.unitX == 1)
        #expect(bottomRight.unitY == 1)

        let quarter = try #require(TouchpadFinger(rawX: -0.5, rawY: 0.5))
        #expect(quarter.unitX == 0.25)
        #expect(quarter.unitY == 0.25)
    }

    @Test func outOfRangeIsClamped() throws {
        let finger = try #require(TouchpadFinger(rawX: 1.5, rawY: -2))
        #expect(finger.rawX == 1)
        #expect(finger.rawY == -1)
    }
}

struct StickValueTests {
    @Test func valuesAreClampedToUnitRange() {
        let stick = StickValue(x: 1.2, y: -3)
        #expect(stick.x == 1)
        #expect(stick.y == -1)
    }

    @Test func offsetFlipsYBecauseScreenYGrowsDown() {
        let offset = StickValue(x: 0.5, y: 0.25).offset(radius: 100)
        #expect(offset.width == 50)
        #expect(offset.height == -25)
    }
}

struct TriggerValueTests {
    @Test func valueIsClampedToZeroOne() {
        #expect(TriggerValue(value: -0.1, isPressed: false).value == 0)
        #expect(TriggerValue(value: 1.4, isPressed: true).value == 1)
        #expect(TriggerValue(value: 0.4, isPressed: false).value == 0.4)
    }
}

struct ReadoutFormatTests {
    @Test func signedHasFixedWidthAndExplicitSign() {
        #expect(ReadoutFormat.signed(0.1234) == "+0.123")
        #expect(ReadoutFormat.signed(-0.5) == "-0.500")
        #expect(ReadoutFormat.signed(1) == "+1.000")
    }

    @Test func signedValuesThatRoundToZeroHaveNoSign() {
        #expect(ReadoutFormat.signed(0) == "\u{2007}0.000")
        #expect(ReadoutFormat.signed(-0.0004) == "\u{2007}0.000")
        #expect(ReadoutFormat.signed(0.0004) == "\u{2007}0.000")
    }

    @Test func signedHonoursDigits() {
        #expect(ReadoutFormat.signed(-1.23456, digits: 2) == "-1.23")
    }

    @Test func unsignedTrigger() {
        #expect(ReadoutFormat.unsigned(0.42) == "0.420")
        #expect(ReadoutFormat.unsigned(0) == "0.000")
    }
}

struct BatterySnapshotTests {
    @Test func levelIsShownAsWholePercent() {
        #expect(BatterySnapshot(level: 0.784, state: .discharging).levelText == "78%")
        #expect(BatterySnapshot(level: 1, state: .full).levelText == "100%")
        #expect(BatterySnapshot(level: 1.2, state: .full).levelText == "100%")
    }

    @Test func stateText() {
        #expect(BatterySnapshot(level: 0.5, state: .charging).stateText == "Charging")
        #expect(BatterySnapshot(level: 0.5, state: .discharging).stateText == "On battery")
        #expect(BatterySnapshot(level: 1, state: .full).stateText == "Full")
        #expect(BatterySnapshot(level: 0, state: .unknown).stateText == "State unknown")
    }
}

struct RumbleSupportTests {
    @Test func mapsHandleLocalities() {
        let support = RumbleSupport(localities: [.default, .handles, .leftHandle, .rightHandle])
        #expect(support.left)
        #expect(support.right)
        #expect(support.both)
        #expect(support.any)
    }

    @Test func missingLocalitiesAreUnsupported() {
        let support = RumbleSupport(localities: [.default, .leftHandle])
        #expect(support.left)
        #expect(!support.right)
        #expect(!support.both)
        #expect(support.any)
    }

    @Test func noLocalitiesMeansNoRumble() {
        #expect(!RumbleSupport(localities: []).any)
    }

    @Test func supportsMatchesEachMotor() {
        let support = RumbleSupport(left: true, right: false, both: true)
        #expect(support.supports(.left))
        #expect(!support.supports(.right))
        #expect(support.supports(.both))
    }
}

#if DEBUG
struct DemoStateTests {
    @Test func launchArgumentsSelectDemoState() {
        #expect(DemoState.fromLaunchArguments(["app", "-demoState"]) == .dualShock(.demo))
        #expect(DemoState.fromLaunchArguments(["app", "-demoNoController"]) == .noController)
        #expect(DemoState.fromLaunchArguments(["app", "-demoNotDualShock"]) == .unsupported(name: "Xbox Wireless Controller"))
    }

    @Test func noArgumentMeansLiveControllers() {
        #expect(DemoState.fromLaunchArguments(["app"]) == nil)
    }
}
#endif
