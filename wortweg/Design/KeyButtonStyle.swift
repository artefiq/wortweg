import SwiftUI
import WortwegCore

/// A physical key: the face sits on a darker ledge and travels down onto it on touch-down,
/// with a firm click; on release it springs back up with a softer click, like a real switch
/// (docs/decisions/0021-tactile-key-buttons.md).
struct KeyButtonStyle: ButtonStyle {
    /// Face fill. Must be opaque so the ledge never shows through.
    var face: Color
    /// Text and icon colour on the face.
    var ink: Color
    /// The side of the key. Defaults to the face in shadow.
    var ledge: Color? = nil
    var radius: CGFloat = 24
    /// How far the face travels. On the spacing scale.
    var depth: CGFloat = Spacing.xs
    /// Answer buttons play their own result haptic right after release, so they skip this one.
    var releaseClick = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        configuration.label
            .foregroundStyle(ink)
            .background(face, in: shape)
            .overlay(shape.fill(.black.opacity(pressed ? 0.06 : 0)))
            .offset(y: pressed ? depth : 0)
            .background {
                shape.fill(ledge ?? face.mix(with: .black, by: 0.28)).offset(y: depth)
            }
            .padding(.bottom, depth)
            .animation(
                pressed
                    ? .snappy(duration: 0.06)
                    : reduceMotion ? .easeOut(duration: 0.12) : .spring(duration: 0.32, bounce: 0.5),
                value: pressed
            )
            .sensoryFeedback(trigger: pressed) { _, down in
                if down { return .impact(flexibility: .rigid, intensity: 1) }
                return releaseClick ? .impact(flexibility: .soft, intensity: 0.45) : nil
            }
    }
}

extension KeyButtonStyle {
    /// The quiet key: an opaque tint of the ground. Its ledge is a stronger tint, which is darker
    /// than the face on a light ground and lighter on a dark one, so it never vanishes into a
    /// dark ground the way a shadow would.
    static func secondary(
        ground: Color, ink: Color, radius: CGFloat = 24, depth: CGFloat = Spacing.xs, releaseClick: Bool = true
    ) -> KeyButtonStyle {
        KeyButtonStyle(
            face: ground.mix(with: ink, by: 0.12), ink: ink, ledge: ground.mix(with: ink, by: 0.28),
            radius: radius, depth: depth, releaseClick: releaseClick)
    }
}

/// Horizontal shake for a wrong answer. Animate `travel` by whole numbers.
nonisolated struct Shake: GeometryEffect {
    var travel: CGFloat
    var amount: CGFloat = 12

    var animatableData: CGFloat {
        get { travel }
        set { travel = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(travel * .pi * 4), y: 0))
    }
}
