import SwiftUI
import WortwegCore

/// The few settings there are (0031, 0032, 0039, 0044): the daily reminder, the voice speed and the
/// app's language.
/// A sheet, not a screen: nothing here is part of learning.
struct SettingsView: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var denied = false
    @State private var language = AppLanguage.chosen
    @AppStorage(Sounds.settingKey) private var soundEffects = true
    @AppStorage(DemoMode.key) private var demo = false

    var body: some View {
        // Scrolls, so every setting is reachable at the medium detent too.
        ScrollView {
            content
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(Palette.ink)
        .background(Palette.ground)
        .sensoryFeedback(.selection, trigger: store.speechSpeed)
        .sensoryFeedback(.selection, trigger: language)
    }

    private var content: some View {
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
                    .fixedSize(horizontal: false, vertical: true)
                voice
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Toggle(isOn: $soundEffects) {
                    Text("Suara efek").font(.label(17))
                }
                .tint(Palette.ink)
                .accessibilityIdentifier("settings.sounds")
                Text("Ketukan kayu pendek saat jawaban benar. Tetap berbunyi walau iPhone senyap.")
                    .font(.label(15))
                    .opacity(0.7)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Toggle(isOn: reminders) {
                    Text("Pengingat harian").font(.label(17))
                }
                .tint(Palette.ink)
                .accessibilityIdentifier("settings.reminders")
                Text(
                    denied
                        ? String(localized: "Notifikasi dimatikan di Pengaturan iPhone.")
                        : String(localized: "Satu pesan di jam kamu biasa belajar, hanya kalau ada kartu menunggu.")
                )
                .font(.label(15))
                .opacity(0.7)
                .fixedSize(horizontal: false, vertical: true)
                if denied, let url = URL(string: UIApplication.openSettingsURLString) {
                    Button("Buka Pengaturan iPhone") { openURL(url) }
                        .font(.displayBold(15))
                }
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Bahasa aplikasi").font(.label(17))
                Picker("Bahasa aplikasi", selection: $language) {
                    ForEach(AppLanguage.allCases, id: \.self) { language in
                        Text(verbatim: language.name).tag(language)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("settings.language")
                .onChange(of: language) { _, chosen in AppLanguage.chosen = chosen }
                Text(
                    language == AppLanguage.current
                        ? String(localized: "Arti kata tetap bahasa Indonesia.")
                        : String(localized: "Berlaku saat aplikasi dibuka lagi. Arti kata tetap bahasa Indonesia.")
                )
                .font(.label(15))
                .opacity(0.7)
                .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Toggle(isOn: $demo) {
                    Text("Mode demo").font(.label(17))
                }
                .tint(Palette.ink)
                .accessibilityIdentifier("settings.demo")
                Text(
                    "Untuk mencoba bersama teman: deck terpisah yang sudah berisi kata. Progress aslimu tidak berubah. Data demo hilang saat dimatikan."
                )
                .font(.label(15))
                .opacity(0.7)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Spacing.m)
    }

    /// Which German voice speaks, and how to get a better one when it is the basic one (0044).
    private var voice: some View {
        let speaker = Speaker.shared
        let name = speaker.voiceName
        return VStack(alignment: .leading, spacing: Spacing.xxs) {
            switch speaker.quality {
            case .premium:
                Text("Suara: \(name) · Premium").font(.label(15)).opacity(0.7)
            case .enhanced:
                Text("Suara: \(name) · Enhanced").font(.label(15)).opacity(0.7)
            case .basic:
                Text("Suara: \(name) · standar, terdengar seperti robot").font(.displayBold(15))
                Text(
                    "Unduh suara Jerman Premium di Pengaturan iPhone › Aksesibilitas › Konten Lisan › Suara › Jerman, lalu buka ulang Wortweg."
                )
                .font(.label(15))
                .opacity(0.7)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("settings.voice")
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
