import SwiftUI
import WortwegCore

/// Üli, the mascot (docs/decisions/0036-mascot-uli.md): a bold "ü" whose umlaut dots are its eyes.
/// Drawn, not an image, so it takes the current ink (calm or flood) and scales cleanly.
struct Mascot: View {
    enum Mood: Equatable {
        /// Blinks now and then.
        case idle
        /// Eyes curve up, a small hop. After a good sprint.
        case happy
        /// Bigger hop and a tilt. A record, a mastered point, the weekly recap.
        case proud
        /// Eyes closed. Nothing left for today.
        case sleepy
    }

    var mood: Mood = .idle
    var size: CGFloat = 64
    @State private var blink = false
    @State private var hop = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Canvas { context, canvas in
            let s = canvas.width
            let stroke = s * 0.17
            var body = Path()
            body.move(to: CGPoint(x: s * 0.22, y: s * 0.36))
            body.addLine(to: CGPoint(x: s * 0.22, y: s * 0.6))
            body.addArc(
                center: CGPoint(x: s * 0.5, y: s * 0.6), radius: s * 0.28, startAngle: .degrees(180),
                endAngle: .degrees(0), clockwise: true)
            body.addLine(to: CGPoint(x: s * 0.78, y: s * 0.36))
            context.stroke(body, with: .foreground, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
            for x in [s * 0.3, s * 0.7] {
                eye(at: CGPoint(x: x, y: s * 0.13), radius: s * 0.085, in: &context)
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(mood == .proud && hop ? -8 : 0))
        .offset(y: hop ? -size * (mood == .proud ? 0.25 : 0.12) : 0)
        .accessibilityElement()
        .accessibilityLabel("Üli")
        .accessibilityIdentifier("mascot")
        .task(id: mood) { await animate() }
    }

    private func eye(at center: CGPoint, radius: CGFloat, in context: inout GraphicsContext) {
        let closed = blink || mood == .sleepy
        if mood == .happy || mood == .proud {
            // An upturned arc: ^
            var arc = Path()
            arc.addArc(
                center: CGPoint(x: center.x, y: center.y + radius * 0.6), radius: radius, startAngle: .degrees(200),
                endAngle: .degrees(340), clockwise: false)
            context.stroke(arc, with: .foreground, style: StrokeStyle(lineWidth: radius * 0.8, lineCap: .round))
        } else if closed {
            var line = Path()
            line.move(to: CGPoint(x: center.x - radius, y: center.y))
            line.addLine(to: CGPoint(x: center.x + radius, y: center.y))
            context.stroke(line, with: .foreground, style: StrokeStyle(lineWidth: radius * 0.7, lineCap: .round))
        } else {
            context.fill(
                Path(
                    ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                ),
                with: .foreground)
        }
    }

    private func animate() async {
        guard !reduceMotion else { return }
        switch mood {
        case .happy, .proud:
            for _ in 0..<(mood == .proud ? 3 : 2) {
                withAnimation(.spring(duration: 0.25, bounce: 0.5)) { hop = true }
                try? await Task.sleep(for: .milliseconds(250))
                withAnimation(.spring(duration: 0.3, bounce: 0.6)) { hop = false }
                try? await Task.sleep(for: .milliseconds(300))
            }
        case .idle:
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 2.5...5)))
                blink = true
                try? await Task.sleep(for: .milliseconds(140))
                blink = false
            }
        case .sleepy:
            break
        }
    }
}

#Preview {
    HStack(spacing: Spacing.m) {
        Mascot(mood: .idle)
        Mascot(mood: .happy)
        Mascot(mood: .proud)
        Mascot(mood: .sleepy)
    }
}
