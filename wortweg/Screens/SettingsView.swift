import SwiftUI
import WortwegCore

/// The few settings there are (0031, 0032): the daily reminder and the voice speed.
/// A sheet, not a screen: nothing here is part of learning.
struct SettingsView: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var denied = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack {
                Text("Pengaturan").font(.display(28)).kerning(-1)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .black))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(
                    KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink, radius: 22, depth: Spacing.xxs)
                )
                .accessibilityLabel("Tutup")
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Kecepatan suara").font(.label(17))
                Picker("Kecepatan suara", selection: speed) {
                    ForEach(DictationSpeed.allCases, id: \.self) { speed in
                        Text(speed.label).tag(speed.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("settings.speed")
                Text("Untuk kata dan kalimat. Diktat punya tangganya sendiri.")
                    .font(.label(15))
                    .opacity(0.7)
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Toggle(isOn: reminders) {
                    Text("Pengingat harian").font(.label(17))
                }
                .tint(Palette.ink)
                .accessibilityIdentifier("settings.reminders")
                Text(
                    denied
                        ? "Notifikasi dimatikan di Pengaturan iPhone."
                        : "Satu pesan di jam kamu biasa belajar, hanya kalau ada kartu menunggu."
                )
                .font(.label(15))
                .opacity(0.7)
                if denied, let url = URL(string: UIApplication.openSettingsURLString) {
                    Button("Buka Pengaturan iPhone") { openURL(url) }
                        .font(.displayBold(15))
                }
            }
            Spacer()
        }
        .padding(Spacing.m)
        .foregroundStyle(Palette.ink)
        .background(Palette.ground)
        .sensoryFeedback(.selection, trigger: store.speechSpeed)
    }

    private var speed: Binding<Double> {
        Binding(
            get: { store.speechSpeed },
            set: { newValue in
                store.speechSpeed = newValue
                Speaker.shared.say("Guten Morgen")
            })
    }

    private var reminders: Binding<Bool> {
        Binding(
            get: { store.remindersOn },
            set: { on in
                Task {
                    if on {
                        denied = !(await store.turnRemindersOn())
                    } else {
                        store.remindersOn = false
                        await store.refreshNudges()
                    }
                }
            })
    }
}
