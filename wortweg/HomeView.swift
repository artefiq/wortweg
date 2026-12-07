import SwiftUI
import WortwegCore

/// Placeholder home screen. Replaced by the real GO screen in week 1
/// (see docs/decisions/0004-home-screen.md).
struct HomeView: View {
    var body: some View {
        VStack(spacing: Spacing.xs) {
            Text("Wortweg")
                .font(.system(.largeTitle, design: .rounded, weight: .black))
            Text("Belajar bahasa Jerman, setiap hari.")
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(Spacing.m)
    }
}

#Preview {
    HomeView()
}
