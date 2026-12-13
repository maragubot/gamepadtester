import SwiftUI

/// A schematic DualShock 4 or DualSense seen from the front, drawn on a fixed 640 x 440 canvas and
/// scaled to fit. The two share a layout; the DualSense gets a wider touchpad, Create instead of
/// Share, and its mute button.
struct ControllerDiagram: View {
    let snapshot: ControllerSnapshot

    nonisolated static let size = CGSize(width: 640, height: 440)

    var body: some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width / Self.size.width, proxy.size.height / Self.size.height)
            drawing
                .frame(width: Self.size.width, height: Self.size.height)
                .scaleEffect(scale)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Controller diagram")
    }

    private var drawing: some View {
        ZStack(alignment: .topLeading) {
            TriggerBar(label: "L2", trigger: snapshot.l2)
                .frame(width: 140, height: 32)
                .offset(x: 60, y: 0)
            TriggerBar(label: "R2", trigger: snapshot.r2)
                .frame(width: 140, height: 32)
                .offset(x: 440, y: 0)
            Bumper(label: "L1", isPressed: snapshot.isPressed(.l1))
                .frame(width: 120, height: 24)
                .offset(x: 70, y: 44)
            Bumper(label: "R1", isPressed: snapshot.isPressed(.r1))
                .frame(width: 120, height: 24)
                .offset(x: 450, y: 44)

            ControllerBody()
                .fill(Color(.secondarySystemBackground))
                .overlay(ControllerBody().stroke(Palette.outline, lineWidth: 2))

            TouchpadView(
                isPressed: snapshot.isPressed(.touchpad),
                primary: snapshot.touchpadPrimary,
                secondary: snapshot.touchpadSecondary
            )
            .frame(width: layout.touchpadWidth, height: 98)
            .offset(x: 320 - layout.touchpadWidth / 2, y: 86)

            SmallButton(label: snapshot.kind.shareLabel, isPressed: snapshot.isPressed(.share))
                .offset(x: 320 - layout.smallButtonSpread - SmallButton.width / 2, y: 92)
            SmallButton(label: "OPTIONS", isPressed: snapshot.isPressed(.options))
                .offset(x: 320 + layout.smallButtonSpread - SmallButton.width / 2, y: 92)

            DPadView(snapshot: snapshot)
                .frame(width: 104, height: 104)
                .offset(x: 130 - 52, y: 185 - 52)
            FaceButtonsView(snapshot: snapshot)
                .frame(width: 118, height: 118)
                .offset(x: 510 - 59, y: 185 - 59)

            StickView(label: "L3", value: snapshot.leftStick, isPressed: snapshot.isPressed(.l3))
                .frame(width: 88, height: 108)
                .offset(x: 235 - 44, y: 270 - 44)
            StickView(label: "R3", value: snapshot.rightStick, isPressed: snapshot.isPressed(.r3))
                .frame(width: 88, height: 108)
                .offset(x: 405 - 44, y: 270 - 44)

            PSButton(isPressed: snapshot.isPressed(.ps), isAvailable: snapshot.psButtonAvailable)
                .frame(width: 32, height: 32)
                .offset(x: 320 - 16, y: 262 - 16)

            if snapshot.kind.hasMuteButton {
                MuteButton()
                    .offset(x: 320 - MuteButton.width / 2, y: 290)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
    }

    private var layout: Layout {
        switch snapshot.kind {
        case .dualShock4: Layout(touchpadWidth: 200, smallButtonSpread: 124)
        case .dualSense: Layout(touchpadWidth: 216, smallButtonSpread: 130)
        }
    }

    /// The measurements that differ between the two controllers.
    private struct Layout {
        let touchpadWidth: CGFloat
        /// Distance from the centre line to Share or Create, and to Options.
        let smallButtonSpread: CGFloat
    }
}

enum Palette {
    static let outline = Color(.systemGray3)
    static let idle = Color(.systemGray5)
    static let well = Color(.systemBackground)
    static let lit = Color.accentColor
}

/// The controller silhouette: a top edge, two grips, and the bridge between them.
nonisolated struct ControllerBody: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / ControllerDiagram.size.width
        let sy = rect.height / ControllerDiagram.size.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }

        var path = Path()
        path.move(to: p(120, 80))
        path.addLine(to: p(520, 80))
        path.addQuadCurve(to: p(595, 120), control: p(585, 82))
        path.addQuadCurve(to: p(615, 370), control: p(632, 230))
        path.addQuadCurve(to: p(540, 425), control: p(612, 442))
        path.addQuadCurve(to: p(450, 338), control: p(482, 402))
        path.addQuadCurve(to: p(190, 338), control: p(320, 368))
        path.addQuadCurve(to: p(100, 425), control: p(158, 402))
        path.addQuadCurve(to: p(25, 370), control: p(28, 442))
        path.addQuadCurve(to: p(45, 120), control: p(8, 230))
        path.addQuadCurve(to: p(120, 80), control: p(55, 82))
        path.closeSubpath()
        return path
    }
}

private struct TriggerBar: View {
    let label: String
    let trigger: TriggerValue

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                shape.fill(Palette.idle)
                Rectangle()
                    .fill(Palette.lit.opacity(trigger.isPressed ? 1 : 0.6))
                    .frame(width: proxy.size.width * trigger.value)
            }
            .clipShape(shape)
            .overlay(shape.stroke(trigger.isPressed ? Palette.lit : Palette.outline, lineWidth: trigger.isPressed ? 3 : 1.5))
            .overlay(
                Text(label)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
            )
        }
    }
}

private struct Bumper: View {
    let label: String
    let isPressed: Bool

    var body: some View {
        Capsule()
            .fill(isPressed ? Palette.lit : Palette.idle)
            .overlay(Capsule().stroke(Palette.outline, lineWidth: 1.5))
            .overlay(
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isPressed ? .white : .primary)
            )
    }
}

private struct SmallButton: View {
    static let width: CGFloat = 60

    let label: String
    let isPressed: Bool

    var body: some View {
        VStack(spacing: 4) {
            Capsule()
                .fill(isPressed ? Palette.lit : Palette.idle)
                .overlay(Capsule().stroke(Palette.outline, lineWidth: 1.5))
                .frame(width: 14, height: 28)
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .frame(width: Self.width)
    }
}

/// The DualSense microphone mute button. GameController doesn't expose it, so it is drawn dimmed and
/// dashed, like a missing PS button, and never lights up.
private struct MuteButton: View {
    static let width: CGFloat = 40

    var body: some View {
        VStack(spacing: 3) {
            Capsule()
                .stroke(Palette.outline, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                .frame(width: 26, height: 9)
            Text("MUTE")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .frame(width: Self.width)
        .opacity(0.6)
    }
}

private struct TouchpadView: View {
    let isPressed: Bool
    let primary: TouchpadFinger?
    let secondary: TouchpadFinger?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                shape.fill(isPressed ? Palette.lit.opacity(0.25) : Palette.well)
                shape.stroke(isPressed ? Palette.lit : Palette.outline, lineWidth: isPressed ? 3 : 1.5)
                if let primary {
                    FingerDot(number: 1, color: .orange)
                        .position(x: proxy.size.width * primary.unitX, y: proxy.size.height * primary.unitY)
                }
                if let secondary {
                    FingerDot(number: 2, color: .purple)
                        .position(x: proxy.size.width * secondary.unitX, y: proxy.size.height * secondary.unitY)
                }
            }
        }
    }
}

private struct FingerDot: View {
    let number: Int
    let color: Color

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 20, height: 20)
            .overlay(
                Text("\(number)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            )
    }
}

private struct DPadView: View {
    let snapshot: ControllerSnapshot

    var body: some View {
        ZStack {
            arm(.dpadUp, rotation: 0)
            arm(.dpadRight, rotation: 90)
            arm(.dpadDown, rotation: 180)
            arm(.dpadLeft, rotation: 270)
        }
    }

    private func arm(_ button: PadButton, rotation: Double) -> some View {
        let isPressed = snapshot.isPressed(button)
        return DPadArm()
            .fill(isPressed ? Palette.lit : Palette.idle)
            .overlay(DPadArm().stroke(Palette.outline, lineWidth: 1.5))
            .frame(width: 32, height: 38)
            .offset(y: -32)
            .rotationEffect(.degrees(rotation))
    }
}

/// One D-pad arm pointing up, with its tip toward the centre of the pad.
private nonisolated struct DPadArm: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius: CGFloat = 5
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addQuadCurve(to: CGPoint(x: rect.minX + radius, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + radius), control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - rect.width / 2))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - rect.width / 2))
        path.closeSubpath()
        return path
    }
}

private struct FaceButtonsView: View {
    let snapshot: ControllerSnapshot

    var body: some View {
        ZStack {
            FaceButton(glyph: .triangle, color: Color(red: 0.20, green: 0.74, blue: 0.60), isPressed: snapshot.isPressed(.triangle))
                .offset(y: -40)
            FaceButton(glyph: .circle, color: Color(red: 0.93, green: 0.33, blue: 0.36), isPressed: snapshot.isPressed(.circle))
                .offset(x: 40)
            FaceButton(glyph: .cross, color: Color(red: 0.36, green: 0.56, blue: 0.96), isPressed: snapshot.isPressed(.cross))
                .offset(y: 40)
            FaceButton(glyph: .square, color: Color(red: 0.84, green: 0.43, blue: 0.75), isPressed: snapshot.isPressed(.square))
                .offset(x: -40)
        }
    }
}

private struct FaceButton: View {
    enum Glyph {
        case cross, circle, square, triangle
    }

    let glyph: Glyph
    let color: Color
    let isPressed: Bool

    var body: some View {
        Circle()
            .fill(isPressed ? color : Palette.idle)
            .overlay(Circle().stroke(isPressed ? color : Palette.outline, lineWidth: 1.5))
            .overlay(glyphShape.stroke(isPressed ? Color.white : color, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)))
            .frame(width: 38, height: 38)
    }

    private var glyphShape: some Shape {
        GlyphShape(glyph: glyph)
    }
}

private nonisolated struct GlyphShape: Shape {
    let glyph: FaceButton.Glyph

    func path(in rect: CGRect) -> Path {
        let size: CGFloat = 16
        let box = CGRect(x: rect.midX - size / 2, y: rect.midY - size / 2, width: size, height: size)
        var path = Path()
        switch glyph {
        case .cross:
            path.move(to: CGPoint(x: box.minX, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
            path.move(to: CGPoint(x: box.maxX, y: box.minY))
            path.addLine(to: CGPoint(x: box.minX, y: box.maxY))
        case .circle:
            path.addEllipse(in: box)
        case .square:
            path.addRect(box.insetBy(dx: 1, dy: 1))
        case .triangle:
            path.move(to: CGPoint(x: box.midX, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX, y: box.maxY - 2))
            path.addLine(to: CGPoint(x: box.minX, y: box.maxY - 2))
            path.closeSubpath()
        }
        return path
    }
}

/// A thumbstick well. The dot sits exactly at the reported position, with a faint ring at 10% of
/// full deflection so small drift stands out.
private struct StickView: View {
    let label: String
    let value: StickValue
    let isPressed: Bool

    var body: some View {
        let diameter: CGFloat = 88
        let radius = diameter / 2
        let offset = value.offset(radius: radius)
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isPressed ? Palette.lit.opacity(0.2) : Palette.well)
                Circle()
                    .stroke(isPressed ? Palette.lit : Palette.outline, lineWidth: isPressed ? 3 : 1.5)
                Path { path in
                    path.move(to: CGPoint(x: 0, y: radius))
                    path.addLine(to: CGPoint(x: diameter, y: radius))
                    path.move(to: CGPoint(x: radius, y: 0))
                    path.addLine(to: CGPoint(x: radius, y: diameter))
                }
                .stroke(Palette.outline.opacity(0.6), lineWidth: 0.5)
                Circle()
                    .stroke(Palette.outline, style: StrokeStyle(lineWidth: 0.75, dash: [2, 2]))
                    .frame(width: diameter * 0.1, height: diameter * 0.1)
                Path { path in
                    path.move(to: CGPoint(x: radius, y: radius))
                    path.addLine(to: CGPoint(x: radius + offset.width, y: radius + offset.height))
                }
                .stroke(Palette.lit.opacity(0.5), lineWidth: 1.5)
                Circle()
                    .fill(Palette.lit)
                    .frame(width: isPressed ? 18 : 14, height: isPressed ? 18 : 14)
                    .offset(offset)
            }
            .frame(width: diameter, height: diameter)
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isPressed ? Palette.lit : .secondary)
        }
    }
}

private struct PSButton: View {
    let isPressed: Bool
    let isAvailable: Bool

    var body: some View {
        Circle()
            .fill(isPressed ? Palette.lit : Palette.idle)
            .overlay(
                Circle().stroke(Palette.outline, style: StrokeStyle(lineWidth: 1.5, dash: isAvailable ? [] : [3, 3]))
            )
            .overlay(
                Text("PS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isPressed ? .white : (isAvailable ? .primary : .secondary))
            )
    }
}
