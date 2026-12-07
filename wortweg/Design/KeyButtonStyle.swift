import SwiftUI

/// Squishes on touch-down (not release) with a light tick: the core "native feel" rule
/// (docs/decisions/0015-native-feel-rules.md).
struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pressed in pressed }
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
