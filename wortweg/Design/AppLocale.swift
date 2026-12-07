import Foundation

extension Locale {
    /// The language the app is showing, for numbers and dates inside its sentences.
    static var app: Locale { Locale(identifier: Bundle.main.preferredLocalizations.first ?? "id") }
}

/// The app's own language, Indonesian unless the learner picks English (0039). Stored in the app's
/// `AppleLanguages`, the same key iOS's per-app language setting writes, so both stay in step.
enum AppLanguage: String, CaseIterable {
    case indonesian = "id"
    case english = "en"

    private static let key = "AppleLanguages"
    private static var domain: [String: Any] {
        UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "") ?? [:]
    }

    /// Indonesian first: a device set to English still opens in Indonesian until the learner
    /// chooses otherwise. Call before any text is looked up.
    static func applyDefault() {
        guard domain[key] == nil else { return }
        UserDefaults.standard.set([AppLanguage.indonesian.rawValue], forKey: key)
    }

    /// The chosen language; takes effect from the next launch.
    static var chosen: AppLanguage {
        get {
            let first = (domain[key] as? [String])?.first ?? "id"
            return first.hasPrefix("en") ? .english : .indonesian
        }
        set { UserDefaults.standard.set([newValue.rawValue], forKey: key) }
    }

    /// The language the app is showing right now.
    static var current: AppLanguage {
        (Bundle.main.preferredLocalizations.first ?? "id").hasPrefix("en") ? .english : .indonesian
    }

    var name: String {
        switch self {
        case .indonesian: "Indonesia"
        case .english: "English"
        }
    }
}
