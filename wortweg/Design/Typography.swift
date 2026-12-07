import SwiftUI

/// Type roles for Puls · Fokus: SF Pro, expanded width for display text (docs/design-system.md).
extension Font {
    /// Giant display text: hero numbers, card words, XP.
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .black).width(.expanded)
    }

    /// Buttons and article labels.
    static func displayBold(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold).width(.expanded)
    }

    /// Meanings and captions.
    static func label(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy)
    }
}

enum Fit {
    /// Largest display size (up to `max`) at which `text` stays on one line in `width` points.
    /// Expanded black glyphs average about 0.92 em wide.
    static func displaySize(for text: String, width: CGFloat, max: CGFloat = 64) -> CGFloat {
        let count = CGFloat(Swift.max(text.count, 1))
        return Swift.min(max, (width / (count * 0.92)).rounded(.down))
    }
}
