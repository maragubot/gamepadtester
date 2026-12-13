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

struct ControllerKindTests {
    @Test func createReplacesShareOnTheDualSense() {
        #expect(ControllerKind.dualShock4.shareLabel == "SHARE")
        #expect(ControllerKind.dualSense.shareLabel == "CREATE")
    }

    @Test func fallbackNames() {
        #expect(ControllerKind.dualShock4.fallbackName == "DualShock 4")
        #expect(ControllerKind.dualSense.fallbackName == "DualSense")
    }

    @Test func onlyTheDualSenseHasAMuteButton() {
        #expect(!ControllerKind.dualShock4.hasMuteButton)
        #expect(ControllerKind.dualSense.hasMuteButton)
    }

    @Test func genericGamepadIsNotAPlayStationController() {
        #expect(ControllerKind(profile: nil) == nil)
        #expect(ControllerKind(profile: GCController.withExtendedGamepad().extendedGamepad) == nil)
    }
}

struct ControllerSelectionTests {
    /// A stand-in controller: a name and whether it is a supported kind.
    struct Pad: Equatable {
        let name: String
        let supported: Bool
    }

    let ds4 = Pad(name: "ds4", supported: true)
    let dualSense = Pad(name: "dualSense", supported: true)
    let xbox = Pad(name: "xbox", supported: false)

    func choose(_ pads: [Pad], current: Pad?) -> Pad? {
        ControllerSelection.choose(from: pads, current: current, isSupported: \.supported, isSame: ==)
    }

    @Test func keepsCurrentWhileItStaysConnected() {
        #expect(choose([ds4, dualSense], current: dualSense) == dualSense)
    }

    @Test func picksFirstSupportedWhenCurrentIsGone() {
        #expect(choose([xbox, dualSense, ds4], current: nil) == dualSense)
        #expect(choose([xbox, ds4], current: dualSense) == ds4)
    }

    @Test func neverPicksAnUnsupportedController() {
        #expect(choose([xbox], current: nil) == nil)
        #expect(choose([xbox], current: xbox) == nil)
        #expect(choose([], current: ds4) == nil)
    }
}

struct TriggerEffectTests {
    @Test func presetsInOrder() {
        #expect(TriggerEffect.allCases == [.off, .resistance, .weapon, .vibration])
        #expect(TriggerEffect.allCases.map(\.label) == ["Off", "Resistance", "Weapon", "Vibration"])
    }

    @Test func eachPresetUsesItsMode() {
        #expect(TriggerEffect.off.parameters == .off)
        if case .feedback = TriggerEffect.resistance.parameters {} else {
            Issue.record("Resistance is \(TriggerEffect.resistance.parameters)")
        }
        if case .weapon = TriggerEffect.weapon.parameters {} else {
            Issue.record("Weapon is \(TriggerEffect.weapon.parameters)")
        }
        if case .vibration = TriggerEffect.vibration.parameters {} else {
            Issue.record("Vibration is \(TriggerEffect.vibration.parameters)")
        }
    }

    /// Every value is normalized, the weapon's end is past its start, and each effect starts early in
    /// the pull at a strength that is clearly felt.
    @Test func presetParametersAreValidAndStrong() {
        let unit: ClosedRange<Float> = 0...1
        for effect in TriggerEffect.allCases {
            switch effect.parameters {
            case .off:
                break
            case .feedback(let start, let strength):
                #expect(unit.contains(start) && start <= 0.3, "\(effect)")
                #expect(unit.contains(strength) && strength >= 0.5, "\(effect)")
            case .weapon(let start, let end, let strength):
                #expect(unit.contains(start) && start <= 0.3, "\(effect)")
                #expect(unit.contains(end) && end > start, "\(effect)")
                #expect(unit.contains(strength) && strength >= 0.5, "\(effect)")
            case .vibration(let start, let amplitude, let frequency):
                #expect(unit.contains(start) && start <= 0.3, "\(effect)")
                #expect(unit.contains(amplitude) && amplitude >= 0.5, "\(effect)")
                #expect(unit.contains(frequency) && frequency > 0, "\(effect)")
            }
        }
    }

    @Test func selectionStartsOffAndIsAddressedBySide() {
        var selection = TriggerSelection()
        #expect(selection[.l2] == .off)
        #expect(selection[.r2] == .off)
        selection[.r2] = .weapon
        #expect(selection[.l2] == .off)
        #expect(selection[.r2] == .weapon)
    }
}

struct AdaptiveTriggerReportTests {
    @Test func mapsReportedModes() {
        #expect(AdaptiveTriggerReport.Mode(GCDualSenseAdaptiveTrigger.Mode.off) == .off)
        #expect(AdaptiveTriggerReport.Mode(GCDualSenseAdaptiveTrigger.Mode.feedback) == .feedback)
        #expect(AdaptiveTriggerReport.Mode(GCDualSenseAdaptiveTrigger.Mode.weapon) == .weapon)
        #expect(AdaptiveTriggerReport.Mode(GCDualSenseAdaptiveTrigger.Mode.vibration) == .vibration)
        #expect(AdaptiveTriggerReport.Mode(GCDualSenseAdaptiveTrigger.Mode.slopeFeedback) == .slopeFeedback)
    }

    @Test func unrecognizedModeIsUnknownRatherThanOff() throws {
        let future = try #require(GCDualSenseAdaptiveTrigger.Mode(rawValue: 99))
        #expect(AdaptiveTriggerReport.Mode(future) == .unknown)
        #expect(AdaptiveTriggerReport(mode: .unknown, status: .unknown).text == "Unknown mode")
    }

    @Test func mapsReportedStatuses() {
        typealias GCStatus = GCDualSenseAdaptiveTrigger.Status
        #expect(AdaptiveTriggerReport.Status(GCStatus.unknown) == .unknown)
        #expect(AdaptiveTriggerReport.Status(GCStatus.feedbackNoLoad) == .feedbackNoLoad)
        #expect(AdaptiveTriggerReport.Status(GCStatus.feedbackLoadApplied) == .feedbackLoadApplied)
        #expect(AdaptiveTriggerReport.Status(GCStatus.weaponReady) == .weaponReady)
        #expect(AdaptiveTriggerReport.Status(GCStatus.weaponFiring) == .weaponFiring)
        #expect(AdaptiveTriggerReport.Status(GCStatus.weaponFired) == .weaponFired)
        #expect(AdaptiveTriggerReport.Status(GCStatus.vibrationNotVibrating) == .vibrationNotVibrating)
        #expect(AdaptiveTriggerReport.Status(GCStatus.vibrationIsVibrating) == .vibrationIsVibrating)
        #expect(AdaptiveTriggerReport.Status(GCStatus.slopeFeedbackReady) == .slopeFeedbackReady)
        #expect(AdaptiveTriggerReport.Status(GCStatus.slopeFeedbackApplyingLoad) == .slopeFeedbackApplyingLoad)
        #expect(AdaptiveTriggerReport.Status(GCStatus.slopeFeedbackFinished) == .slopeFeedbackFinished)
    }

    @Test func textNamesModeAndStatus() {
        #expect(AdaptiveTriggerReport(mode: .off, status: .unknown).text == "Off")
        #expect(AdaptiveTriggerReport(mode: .feedback, status: .feedbackNoLoad).text == "Feedback, no load")
        #expect(AdaptiveTriggerReport(mode: .feedback, status: .feedbackLoadApplied).text == "Feedback, load applied")
        #expect(AdaptiveTriggerReport(mode: .weapon, status: .weaponReady).text == "Weapon, ready")
        #expect(AdaptiveTriggerReport(mode: .weapon, status: .weaponFiring).text == "Weapon, firing")
        #expect(AdaptiveTriggerReport(mode: .weapon, status: .weaponFired).text == "Weapon, fired")
        #expect(AdaptiveTriggerReport(mode: .vibration, status: .vibrationNotVibrating).text == "Vibration, idle")
        #expect(AdaptiveTriggerReport(mode: .vibration, status: .vibrationIsVibrating).text == "Vibration, vibrating")
        #expect(AdaptiveTriggerReport(mode: .slopeFeedback, status: .slopeFeedbackApplyingLoad).text == "Slope feedback, applying load")
        #expect(AdaptiveTriggerReport(mode: .weapon, status: .unknown).text == "Weapon")
    }
}

/// The selection bookkeeping in `AdaptiveTriggers`. The controllers here are generic gamepads, which
/// have no adaptive triggers, so nothing reaches hardware.
struct AdaptiveTriggersTests {
    @Test func setChoosesAPresetAndResetTurnsEverythingOff() {
        let triggers = AdaptiveTriggers()
        triggers.set(.weapon, for: .r2)
        #expect(triggers.selection == TriggerSelection(l2: .off, r2: .weapon))
        triggers.reset()
        #expect(triggers.selection == TriggerSelection())
    }

    @Test func switchingControllersTurnsEverythingOff() {
        let first = GCController.withExtendedGamepad()
        let second = GCController.withExtendedGamepad()
        let triggers = AdaptiveTriggers()
        triggers.attach(first)
        triggers.set(.resistance, for: .l2)
        triggers.attach(second)
        #expect(triggers.selection == TriggerSelection())

        triggers.set(.vibration, for: .r2)
        triggers.attach(nil)
        #expect(triggers.selection == TriggerSelection())
    }

    @Test func reattachingTheSameControllerKeepsThePresets() {
        let controller = GCController.withExtendedGamepad()
        let triggers = AdaptiveTriggers()
        triggers.attach(controller)
        triggers.set(.weapon, for: .l2)
        triggers.attach(controller)
        #expect(triggers.selection == TriggerSelection(l2: .weapon, r2: .off))
    }
}

#if DEBUG
struct DemoStateTests {
    @Test func launchArgumentsSelectDemoState() {
        #expect(DemoState.fromLaunchArguments(["app", "-demoState"]) == .connected(.demoDualShock4))
        #expect(DemoState.fromLaunchArguments(["app", "-demoDualSense"]) == .connected(.demoDualSense))
        #expect(DemoState.fromLaunchArguments(["app", "-demoNoController"]) == .noController)
        #expect(DemoState.fromLaunchArguments(["app", "-demoNotDualShock"]) == .unsupported(name: "Xbox Wireless Controller"))
    }

    @Test func noArgumentMeansLiveControllers() {
        #expect(DemoState.fromLaunchArguments(["app"]) == nil)
    }

    @Test func demoSnapshotsMatchTheirKind() {
        #expect(ControllerSnapshot.demoDualShock4.kind == .dualShock4)
        #expect(ControllerSnapshot.demoDualShock4.adaptiveTriggers == nil)
        #expect(ControllerSnapshot.demoDualSense.kind == .dualSense)
        #expect(ControllerSnapshot.demoDualSense.adaptiveTriggers != nil)
    }
}
#endif
