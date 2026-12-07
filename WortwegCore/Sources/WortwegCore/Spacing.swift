/// The only spacing values the app may use (see docs/design-system.md).
///
/// Any other literal padding, gap or offset is treated as a bug.
public enum Spacing {
    public static let xxs: Double = 4
    public static let xs: Double = 8
    public static let s: Double = 16
    public static let m: Double = 24
    public static let l: Double = 32
    public static let xl: Double = 48
    public static let xxl: Double = 64

    /// Every allowed value, smallest first.
    public static let scale: [Double] = [xxs, xs, s, m, l, xl, xxl]
}
