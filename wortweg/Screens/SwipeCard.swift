import SwiftUI
import WortwegCore

/// Makes a recognition card follow the finger: it slides, tilts from the bottom like a held card,
/// shows a Bisa / Lagi stamp as it nears the threshold, and ticks once when it crosses it
/// (docs/decisions/0015-native-feel-rules.md rule 1, 0024-swipe-to-answer.md).
struct SwipeCard: ViewModifier {
    @Binding var dragX: CGFloat
    let enabled: Bool
    /// Direction and the global point where the finger let go (the flood starts there).
    let onSwipe: (Swipe.Direction, CGPoint) -> Void

    @Environment(\.flood) private var flood
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var ink: Color { flood?.ink ?? Palette.ink }
    private var ground: Color { flood?.ground ?? Palette.ground }
    private var progress: Double { Swipe.progress(translation: dragX) }
    private var pastThreshold: Bool { abs(dragX) >= Swipe.threshold }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: dragX > 0 ? .topLeading : .topTrailing) { stamp }
            .offset(x: dragX)
            .rotationEffect(.degrees(reduceMotion ? 0 : dragX / 24), anchor: .bottom)
            .gesture(drag, isEnabled: enabled)
            .sensoryFeedback(trigger: pastThreshold) { _, crossed in
                crossed ? .impact(flexibility: .rigid, intensity: 0.7) : .impact(flexibility: .soft, intensity: 0.3)
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .onChanged { value in
                // A little resistance past the threshold, like a card held by a spring.
                let x = value.translation.width
                let limit = Swipe.threshold
                dragX = abs(x) <= limit ? x : (x > 0 ? 1 : -1) * (limit + (abs(x) - limit) * 0.6)
            }
            .onEnded { value in
                let direction = Swipe.decide(
                    translation: value.translation.width, predictedEnd: value.predictedEndTranslation.width)
                guard let direction else {
                    withAnimation(.spring(duration: 0.35, bounce: 0.4)) { dragX = 0 }
                    return
                }
                onSwipe(direction, value.location)
            }
    }

    @ViewBuilder private var stamp: some View {
        let isBisa = dragX > 0
        Text(isBisa ? "Bisa" : "Lagi")
            .font(.display(32))
            .padding(.horizontal, Spacing.s)
            .padding(.vertical, Spacing.xs)
            .foregroundStyle(isBisa ? ground : ink)
            .background(
                isBisa ? ink : ground.mix(with: ink, by: 0.12),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .rotationEffect(.degrees(isBisa ? -8 : 8))
            .scaleEffect(pastThreshold ? 1.08 : 0.9)
            .opacity(abs(progress))
            .animation(.spring(duration: 0.2, bounce: 0.5), value: pastThreshold)
            .padding(.top, Spacing.xl)
            .accessibilityHidden(true)
    }
}
