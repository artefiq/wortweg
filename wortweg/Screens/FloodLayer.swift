import SwiftUI

/// A colour that grows as a circle from where you tapped, then shrinks back to calm.
struct FloodLayer: View {
    let flood: Palette.Flood?
    /// Tap point in global coordinates.
    let origin: CGPoint

    @State private var shown: Palette.Flood?
    @State private var progress: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let frame = geo.frame(in: .global)
            let center = CGPoint(x: origin.x - frame.minX, y: origin.y - frame.minY)
            let diameter = 2 * hypot(geo.size.width, geo.size.height) * progress
            (shown?.ground ?? .clear)
                .mask {
                    Circle()
                        .frame(width: diameter, height: diameter)
                        .position(center)
                }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: flood) { _, new in
            if let new {
                shown = new
                progress = 0
                withAnimation(reduceMotion ? nil : .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.34)) { progress = 1 }
            } else {
                withAnimation(reduceMotion ? nil : .timingCurve(0.5, 0, 0.7, 0.4, duration: 0.42)) {
                    progress = 0
                } completion: {
                    if flood == nil { shown = nil }
                }
            }
        }
    }
}
