import SwiftUI
import UIKit
import WortwegCore

/// Colour tokens for Puls · Fokus. Values and rationale: docs/design-system.md.
enum Palette {
    /// Calm background while thinking.
    static let ground = Color(light: 0xF5F4F0, dark: 0x111113)
    /// Text and primary buttons on `ground`.
    static let ink = Color(light: 0x141414, dark: 0xF2F2F0)

    /// The noun's colour, so grammatical gender becomes a visual cue.
    static func article(_ article: Article?) -> Color {
        switch article {
        case .der: Color(light: 0x2554FF, dark: 0x8AA4FF)
        case .die: Color(light: 0xD1234A, dark: 0xFF8099)
        case .das: Color(light: 0x0A7A46, dark: 0x46D394)
        case nil: ink
        }
    }

    /// A picked option that is right: the flood green, with its dark ink.
    static let right = Flood(ground: Color(hex: 0x19C27A), ink: Color(hex: 0x06140D))
    /// A picked option that is wrong.
    static let wrong = Flood(ground: Color(hex: 0xE5484D), ink: Color(hex: 0xFFFFFF))

    /// A full-screen celebration colour with its own readable ink.
    struct Flood: Equatable, Sendable {
        let ground: Color
        let ink: Color
    }

    /// Used only at combo milestones and the sprint beat (docs/decisions/0020-direction-puls-fokus.md).
    static let floods: [Flood] = [
        Flood(ground: Color(hex: 0xFFD21F), ink: Color(hex: 0x170803)),
        Flood(ground: Color(hex: 0x2346FF), ink: Color(hex: 0xFFFFFF)),
        Flood(ground: Color(hex: 0xFF8FC2), ink: Color(hex: 0x170803)),
        Flood(ground: Color(hex: 0x19C27A), ink: Color(hex: 0x06140D)),
    ]
}

extension EnvironmentValues {
    /// The flood currently covering the screen, if any. Views switch to its ink while it is set.
    @Entry var flood: Palette.Flood?
}

extension Color {
    nonisolated init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    nonisolated init(light: UInt32, dark: UInt32) {
        self.init(
            uiColor: UIColor { traits in
                UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
            })
    }
}

extension UIColor {
    nonisolated convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1)
    }
}

extension View {
    /// Keeps a phone-shaped column on iPad and Mac (0040): lines stay short and the big type keeps
    /// its weight instead of stretching across a 13-inch screen.
    func readableColumn() -> some View {
        frame(maxWidth: 640).frame(maxWidth: .infinity)
    }
}
