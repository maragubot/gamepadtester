import SwiftUI

/// Numeric values for every analog input, controller status, rumble controls, and on a DualSense the
/// adaptive trigger presets.
struct ReadoutPanel: View {
    let snapshot: ControllerSnapshot
    let rumbleFailure: String?
    let triggerSelection: TriggerSelection
    let onRumble: (RumbleMotor) -> Void
    let onTriggerEffect: (TriggerSide, TriggerEffect) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            ReadoutSection(title: "Sticks") {
                AxisRow(label: "Left", values: [("x", snapshot.leftStick.x), ("y", snapshot.leftStick.y)])
                AxisRow(label: "Right", values: [("x", snapshot.rightStick.x), ("y", snapshot.rightStick.y)])
            } footer: {
                Text("iOS applies a small dead zone, so drift inside it reads as 0.000.")
            }

            ReadoutSection(title: "Triggers") {
                TriggerRow(label: "L2", trigger: snapshot.l2)
                TriggerRow(label: "R2", trigger: snapshot.r2)
            }

            ReadoutSection(title: "Touchpad") {
                FingerRow(label: "Finger 1", finger: snapshot.touchpadPrimary)
                FingerRow(label: "Finger 2", finger: snapshot.touchpadSecondary)
            }

            motion

            RumbleControls(support: snapshot.rumble, failure: rumbleFailure, onRumble: onRumble)

            if let reports = snapshot.adaptiveTriggers {
                AdaptiveTriggerControls(selection: triggerSelection, reports: reports, onTriggerEffect: onTriggerEffect)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(snapshot.name)
                .font(.headline)
                .lineLimit(2)
            HStack(spacing: 6) {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
                Text("Connected")
                Text("·")
                if let battery = snapshot.battery {
                    Text("Battery \(battery.levelText), \(battery.stateText)")
                } else {
                    Text("Battery not reported")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if !snapshot.psButtonAvailable {
                Text("iOS does not expose the PS button for this controller.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if snapshot.kind.hasMuteButton {
                Text("iOS does not expose the mute button, so it can't be tested.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if snapshot.buttonsRemapped {
                Text("Buttons are remapped in Settings > General > Game Controller, so a press may light up a different button.")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
        }
    }

    @ViewBuilder
    private var motion: some View {
        if let motion = snapshot.motion {
            ReadoutSection(title: motion.sensorsActive ? "Motion" : "Motion (sensors off)") {
                if let rate = motion.rotationRate {
                    VectorRow(label: "Gyro", unit: "rad/s", vector: rate)
                } else {
                    UnavailableRow(label: "Gyro", text: "not reported")
                }
                VectorRow(label: "Accel", unit: "g", vector: motion.acceleration)
                if let gravity = motion.gravity {
                    VectorRow(label: "Gravity", unit: "g", vector: gravity)
                }
                if let user = motion.userAcceleration {
                    VectorRow(label: "User", unit: "g", vector: user)
                }
            }
        } else {
            ReadoutSection(title: "Motion") {
                UnavailableRow(label: "Sensors", text: "not reported")
            }
        }
    }
}

private struct ReadoutSection<Content: View, Footer: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .tracking(0.5)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
                content
            }
            footer
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

extension ReadoutSection where Footer == EmptyView {
    init(title: String, @ViewBuilder content: () -> Content) {
        self.init(title: title, content: content, footer: { EmptyView() })
    }
}

private struct RowLabel: View {
    let text: String
    var unit: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(text)
                .font(.callout)
            if let unit {
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 72, alignment: .leading)
    }
}

private struct Value: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.callout, design: .monospaced))
            .lineLimit(1)
            .fixedSize()
    }
}

private struct Axis: View {
    let name: String
    let value: Double

    var body: some View {
        HStack(spacing: 4) {
            Text(name)
                .font(.callout)
                .foregroundStyle(.secondary)
            Value(text: ReadoutFormat.signed(value))
        }
    }
}

private struct AxisRow: View {
    let label: String
    let values: [(String, Double)]

    var body: some View {
        GridRow {
            RowLabel(text: label)
            ForEach(values, id: \.0) { name, value in
                Axis(name: name, value: value)
            }
        }
    }
}

private struct VectorRow: View {
    let label: String
    let unit: String
    let vector: Vector3

    var body: some View {
        GridRow {
            RowLabel(text: label, unit: unit)
            Axis(name: "x", value: vector.x)
            Axis(name: "y", value: vector.y)
            Axis(name: "z", value: vector.z)
        }
    }
}

private struct TriggerRow: View {
    let label: String
    let trigger: TriggerValue

    var body: some View {
        GridRow {
            RowLabel(text: label)
            Value(text: ReadoutFormat.unsigned(trigger.value))
            Text(trigger.isPressed ? "pressed" : "released")
                .font(.callout)
                .foregroundStyle(trigger.isPressed ? Palette.lit : .secondary)
                .gridCellColumns(2)
        }
    }
}

private struct FingerRow: View {
    let label: String
    let finger: TouchpadFinger?

    var body: some View {
        GridRow {
            RowLabel(text: label)
            if let finger {
                Axis(name: "x", value: finger.rawX)
                Axis(name: "y", value: finger.rawY)
            } else {
                Text("not touching")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .gridCellColumns(2)
            }
        }
    }
}

private struct UnavailableRow: View {
    let label: String
    let text: String

    var body: some View {
        GridRow {
            RowLabel(text: label)
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
                .gridCellColumns(3)
        }
    }
}

private struct RumbleControls: View {
    let support: RumbleSupport
    let failure: String?
    let onRumble: (RumbleMotor) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("RUMBLE")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .tracking(0.5)
            if support.any {
                HStack(spacing: 10) {
                    button("Left", motor: .left)
                    button("Both", motor: .both)
                    button("Right", motor: .right)
                }
                if let failure {
                    Text(failure)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            } else {
                Text("This controller reports no rumble motors.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func button(_ title: String, motor: RumbleMotor) -> some View {
        Button {
            onRumble(motor)
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .disabled(!support.supports(motor))
    }
}

/// A preset picker for each adaptive trigger, with the mode and status the trigger reports.
private struct AdaptiveTriggerControls: View {
    let selection: TriggerSelection
    let reports: AdaptiveTriggerReports
    let onTriggerEffect: (TriggerSide, TriggerEffect) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ADAPTIVE TRIGGERS")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .tracking(0.5)
            ForEach(TriggerSide.allCases, id: \.self) { side in
                HStack(alignment: .top, spacing: 10) {
                    Text(side.label)
                        .font(.callout.weight(.semibold))
                        .frame(width: 26, alignment: .leading)
                        .padding(.top, 6)
                    VStack(alignment: .leading, spacing: 4) {
                        Picker(side.label, selection: binding(for: side)) {
                            ForEach(TriggerEffect.allCases, id: \.self) { effect in
                                Text(effect.label).tag(effect)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        Text("Reports: \(reports[side].text)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func binding(for side: TriggerSide) -> Binding<TriggerEffect> {
        Binding(
            get: { selection[side] },
            set: { onTriggerEffect(side, $0) }
        )
    }
}
