import GameController
import Observation

/// Applies adaptive trigger presets to the attached DualSense. Attaching a controller, or calling
/// `reset()`, turns the triggers off, so the chosen presets always match what was last sent.
@Observable
final class AdaptiveTriggers {
    /// The preset chosen for each trigger.
    private(set) var selection = TriggerSelection()

    @ObservationIgnored private weak var controller: GCController?

    /// Switches to a new controller. Both controllers' triggers are turned off: the outgoing one so it
    /// isn't left with an effect, the incoming one because it may arrive with an effect already set.
    func attach(_ controller: GCController?) {
        guard controller !== self.controller else { return }
        reset()
        self.controller = controller
        reset()
    }

    func set(_ effect: TriggerEffect, for side: TriggerSide) {
        selection[side] = effect
        if let trigger = trigger(side) {
            Self.apply(effect.parameters, to: trigger)
        }
    }

    /// Turns both triggers off and forgets the chosen presets.
    func reset() {
        for side in TriggerSide.allCases {
            trigger(side)?.setModeOff()
        }
        selection = TriggerSelection()
    }

    #if DEBUG
    /// Sets the chosen presets without sending anything to a controller.
    func showDemo(_ selection: TriggerSelection) {
        self.selection = selection
    }
    #endif

    private func trigger(_ side: TriggerSide) -> GCDualSenseAdaptiveTrigger? {
        guard let pad = controller?.extendedGamepad as? GCDualSenseGamepad else {
            return nil
        }
        return switch side {
        case .l2: pad.leftTrigger
        case .r2: pad.rightTrigger
        }
    }

    private static func apply(_ parameters: TriggerEffect.Parameters, to trigger: GCDualSenseAdaptiveTrigger) {
        switch parameters {
        case .off:
            trigger.setModeOff()
        case .feedback(let start, let strength):
            trigger.setModeFeedbackWithStartPosition(start, resistiveStrength: strength)
        case .weapon(let start, let end, let strength):
            trigger.setModeWeaponWithStartPosition(start, endPosition: end, resistiveStrength: strength)
        case .vibration(let start, let amplitude, let frequency):
            trigger.setModeVibrationWithStartPosition(start, amplitude: amplitude, frequency: frequency)
        }
    }
}
