import CoreHaptics
import GameController
import Observation

/// Plays short rumble pulses on the controller's motors through Core Haptics.
@Observable
final class RumblePlayer {
    enum Motor: CaseIterable, Hashable {
        case left, both, right

        var locality: GCHapticsLocality {
            switch self {
            case .left: .leftHandle
            case .both: .handles
            case .right: .rightHandle
            }
        }
    }

    /// The last rumble failure, shown under the rumble controls so a hardware test can report it.
    private(set) var failure: String?

    @ObservationIgnored private weak var controller: GCController?
    @ObservationIgnored private var engines: [Motor: CHHapticEngine] = [:]

    func attach(_ controller: GCController?) {
        for engine in engines.values {
            engine.stop()
        }
        engines = [:]
        failure = nil
        self.controller = controller
    }

    func pulse(_ motor: Motor) {
        do {
            let engine = try engine(for: motor)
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
            failure = nil
        } catch {
            engines[motor] = nil
            failure = "Rumble failed: \(error.localizedDescription)"
        }
    }

    private func engine(for motor: Motor) throws -> CHHapticEngine {
        if let engine = engines[motor] {
            return engine
        }
        guard let engine = controller?.haptics?.createEngine(withLocality: motor.locality) else {
            throw RumbleError.noEngine
        }
        // Core Haptics calls these on its own queue; drop the engine so the next tap makes a fresh one.
        let forget: @Sendable () -> Void = { [weak self] in
            Task { @MainActor in
                self?.engines[motor] = nil
            }
        }
        engine.stoppedHandler = { @Sendable _ in forget() }
        engine.resetHandler = { @Sendable in forget() }
        try engine.start()
        engines[motor] = engine
        return engine
    }
}

private enum RumbleError: LocalizedError {
    case noEngine

    var errorDescription: String? {
        "the controller did not provide a haptic engine"
    }
}
