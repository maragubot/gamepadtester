import SwiftUI

struct ContentView: View {
    let state: ConnectionState
    let rumbleFailure: String?
    let triggerSelection: TriggerSelection
    let onRumble: (RumbleMotor) -> Void
    let onTriggerEffect: (TriggerSide, TriggerEffect) -> Void

    var body: some View {
        switch state {
        case .noController:
            MessageView(
                title: "No controller connected",
                message: "Hold PS + Share (DualShock 4) or PS + Create (DualSense) until the light flashes, then pair it in Settings > Bluetooth."
            )
        case .unsupported(let name):
            MessageView(
                title: name,
                message: "Not a PlayStation controller. This app tests DualShock 4 and DualSense controllers."
            )
        case .connected(let snapshot):
            TesterView(
                snapshot: snapshot,
                rumbleFailure: rumbleFailure,
                triggerSelection: triggerSelection,
                onRumble: onRumble,
                onTriggerEffect: onTriggerEffect
            )
        }
    }
}

/// A centred title and message.
struct MessageView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "gamecontroller")
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title.weight(.semibold))
            Text(message)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct TesterView: View {
    let snapshot: ControllerSnapshot
    let rumbleFailure: String?
    let triggerSelection: TriggerSelection
    let onRumble: (RumbleMotor) -> Void
    let onTriggerEffect: (TriggerSide, TriggerEffect) -> Void

    var body: some View {
        HStack(spacing: 32) {
            ControllerDiagram(snapshot: snapshot)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            ViewThatFits(in: .vertical) {
                panel
                ScrollView {
                    panel
                }
            }
            .frame(width: 380)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .padding(32)
    }

    private var panel: some View {
        ReadoutPanel(
            snapshot: snapshot,
            rumbleFailure: rumbleFailure,
            triggerSelection: triggerSelection,
            onRumble: onRumble,
            onTriggerEffect: onTriggerEffect
        )
    }
}

#if DEBUG
#Preview("DualShock 4", traits: .landscapeLeft) {
    ContentView(
        state: .connected(.demoDualShock4),
        rumbleFailure: nil,
        triggerSelection: TriggerSelection(),
        onRumble: { _ in },
        onTriggerEffect: { _, _ in }
    )
}

#Preview("DualSense", traits: .landscapeLeft) {
    ContentView(
        state: .connected(.demoDualSense),
        rumbleFailure: nil,
        triggerSelection: DemoState.triggerSelection,
        onRumble: { _ in },
        onTriggerEffect: { _, _ in }
    )
}

#Preview("No controller", traits: .landscapeLeft) {
    ContentView(
        state: .noController,
        rumbleFailure: nil,
        triggerSelection: TriggerSelection(),
        onRumble: { _ in },
        onTriggerEffect: { _, _ in }
    )
}
#endif
