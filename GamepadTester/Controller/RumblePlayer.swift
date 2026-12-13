import CoreHaptics
import GameController
import Observation

/// Plays short rumble pulses on a controller's motors through Core Haptics.
@Observable
final class RumblePlayer {
    /// A description of the last failed pulse, cleared by the next successful one.
    private(set) var failure: String?

    @ObservationIgnored private weak var controller: GCController?
    @ObservationIgnored private var engines: [RumbleMotor: CHHapticEngine] = [:]

    func attach(_ controller: GCController?) {
        for engine in engines.values {
            engine.stop()
        }
        engines = [:]
        failure = nil
        self.controller = controller
    }

    func pulse(_ motor: RumbleMotor) {
        do {
            try play(motor)
        } catch {
            // A cached engine may have been stopped by the system; retry once with a fresh one.
            engines[motor] = nil
            do {
                try play(motor)
            } catch {
                failure = "Rumble failed: \(error.localizedDescription)"
                return
            }
        }
        failure = nil
    }

    private func play(_ motor: RumbleMotor) throws {
        let engine = try engine(for: motor)
        try engine.start()
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
            ],
            relativeTime: 0,
            duration: 0.4
        )
        let pattern = try CHHapticPattern(events: [event], parameters: [])
        try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        // Release the controller's haptics between pulses; the next pulse starts the engine again.
        engine.notifyWhenPlayersFinished { @Sendable _ in .stopEngine }
    }

    private func engine(for motor: RumbleMotor) throws -> CHHapticEngine {
        if let engine = engines[motor] {
            return engine
        }
        guard let engine = controller?.haptics?.createEngine(withLocality: motor.locality) else {
            throw CocoaError(.featureUnsupported, userInfo: [
                NSLocalizedDescriptionKey: "the controller did not provide a haptic engine",
            ])
        }
        // Core Haptics calls these on its own queue. Forget this engine, but only if it is still the
        // cached one, so a late callback can't evict a replacement.
        let id = ObjectIdentifier(engine)
        let forget: @Sendable () -> Void = { [weak self] in
            Task { @MainActor in
                guard let self, let cached = self.engines[motor], ObjectIdentifier(cached) == id else {
                    return
                }
                self.engines[motor] = nil
            }
        }
        engine.stoppedHandler = { @Sendable _ in forget() }
        engine.resetHandler = { @Sendable in forget() }
        engines[motor] = engine
        return engine
    }
}
