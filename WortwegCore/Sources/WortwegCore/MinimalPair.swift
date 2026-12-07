import Foundation

/// Two words that differ by one sound a learner whose first language is Indonesian tends to
/// merge, e.g. "schon" and "schön" (docs/decisions/0028-minimal-pairs.md).
public struct MinimalPair: Identifiable, Hashable, Sendable {
    public let id: String
    /// Which sounds are being told apart, shown as a hint, e.g. "o / ö".
    public let contrast: String
    public let words: [String]
    /// Indonesian meanings, same order as `words`, shown after answering.
    public let glosses: [String]

    public init(_ contrast: String, _ first: (String, String), _ second: (String, String)) {
        self.contrast = contrast
        words = [first.0, second.0]
        glosses = [first.1, second.1]
        id = words.map { Dictation.key($0, keepCase: false) }.joined(separator: "-")
    }
}

/// One minimal-pair question: one of the two words is played, the learner taps which.
public struct PairQuestion: Sendable, Equatable {
    public let pair: MinimalPair
    /// Index into `pair.words` of the word that is played.
    public let target: Int

    public init(pair: MinimalPair, target: Int) {
        self.pair = pair
        self.target = target
    }

    public var played: String { pair.words[target] }
    public func isCorrect(_ choice: Int) -> Bool { choice == target }
}

public enum MinimalPairs {
    /// One past answer, for choosing what to drill next.
    public struct Attempt: Sendable, Equatable {
        public let pairID: String
        public let correct: Bool
        public let at: Date

        public init(pairID: String, correct: Bool, at: Date) {
            self.pairID = pairID
            self.correct = correct
            self.at = at
        }
    }

    /// How many recent answers per contrast decide whether it is mastered.
    public static let window = 10
    /// Right answers out of the last `window` that count as mastered.
    public static let masteredAt = 9

    /// The bundled pairs: A1 words where possible, grouped by the contrast they train.
    /// Unverified like the starter deck (0009) until a tutor has listened to them.
    public static let all: [MinimalPair] = [
        MinimalPair("u / ü", ("Mutter", "ibu"), ("Mütter", "ibu-ibu")),
        MinimalPair("u / ü", ("Bruder", "saudara laki-laki"), ("Brüder", "saudara-saudara laki-laki")),
        MinimalPair("u / ü", ("fuhr", "berkendara (lampau)"), ("für", "untuk")),
        MinimalPair("u / ü", ("Kuchen", "kue"), ("Küchen", "dapur-dapur")),
        MinimalPair("u / ü", ("drucken", "mencetak"), ("drücken", "menekan")),
        MinimalPair("o / ö", ("schon", "sudah"), ("schön", "indah")),
        MinimalPair("o / ö", ("Tochter", "anak perempuan"), ("Töchter", "anak-anak perempuan")),
        MinimalPair("o / ö", ("konnte", "bisa (lampau)"), ("könnte", "bisa (seandainya)")),
        MinimalPair("o / ö", ("Ofen", "oven"), ("Öfen", "oven-oven")),
        MinimalPair("a / ä", ("Vater", "ayah"), ("Väter", "ayah-ayah")),
        MinimalPair("a / ä", ("Apfel", "apel"), ("Äpfel", "apel-apel")),
        MinimalPair("a / ä", ("hatte", "punya (lampau)"), ("hätte", "akan punya (seandainya)")),
        MinimalPair("panjang / pendek", ("Staat", "negara"), ("Stadt", "kota")),
        MinimalPair("panjang / pendek", ("Miete", "sewa"), ("Mitte", "tengah")),
        MinimalPair("panjang / pendek", ("Ofen", "oven"), ("offen", "terbuka")),
        MinimalPair("panjang / pendek", ("bieten", "menawarkan"), ("bitten", "meminta")),
        MinimalPair("panjang / pendek", ("den", "artikel (akusatif)"), ("denn", "karena")),
        MinimalPair("panjang / pendek", ("ihn", "dia (laki-laki)"), ("in", "di dalam")),
        MinimalPair("panjang / pendek", ("Beet", "petak kebun"), ("Bett", "tempat tidur")),
        MinimalPair("ch / sch", ("Kirche", "gereja"), ("Kirsche", "ceri")),
        MinimalPair("ch / sch", ("mich", "aku (akusatif)"), ("misch", "campur!")),
        MinimalPair("ch / k", ("Nacht", "malam"), ("nackt", "telanjang")),
        MinimalPair("ch / k", ("lachen", "tertawa"), ("Laken", "seprai")),
        MinimalPair("h / tanpa h", ("Haus", "rumah"), ("aus", "dari; keluar")),
        MinimalPair("h / tanpa h", ("Hund", "anjing"), ("und", "dan")),
        MinimalPair("h / tanpa h", ("halt", "berhenti"), ("alt", "tua")),
        MinimalPair("z / s", ("Zeit", "waktu"), ("seit", "sejak")),
        MinimalPair("z / s", ("Zoo", "kebun binatang"), ("so", "begitu")),
        MinimalPair("ie / ei", ("Lied", "lagu"), ("Leid", "derita")),
        MinimalPair("ie / ei", ("Wien", "Wina"), ("Wein", "anggur (minuman)")),
        MinimalPair("ie / ei", ("Biene", "lebah"), ("Beine", "kaki-kaki")),
        MinimalPair("-n / -m", ("den", "artikel (akusatif)"), ("dem", "artikel (datif)")),
        MinimalPair("-n / -m", ("einen", "sebuah (akusatif)"), ("einem", "sebuah (datif)")),
    ]

    /// Contrasts with at least `masteredAt` right of the last `window` answers.
    public static func mastered(in pairs: [MinimalPair], history: [Attempt]) -> Set<String> {
        let contrastOf = Dictionary(pairs.map { ($0.id, $0.contrast) }, uniquingKeysWith: { first, _ in first })
        var recent: [String: [Bool]] = [:]
        for attempt in history.sorted(by: { $0.at > $1.at }) {
            guard let contrast = contrastOf[attempt.pairID], recent[contrast, default: []].count < window else {
                continue
            }
            recent[contrast, default: []].append(attempt.correct)
        }
        return Set(
            recent.filter { $0.value.count == window && $0.value.filter { $0 }.count >= masteredAt }.keys)
    }

    /// The next question. Contrasts take turns, least recently drilled first; mastered ones
    /// drop out until every contrast is mastered. Within a contrast the least recently heard
    /// pair goes next. Which of the two words is played is random.
    public static func next(
        from pairs: [MinimalPair] = all, history: [Attempt], using random: inout some RandomNumberGenerator
    ) -> PairQuestion? {
        guard !pairs.isEmpty else { return nil }
        let mastered = mastered(in: pairs, history: history)
        let open = pairs.filter { !mastered.contains($0.contrast) }
        let candidates = open.isEmpty ? pairs : open
        var lastPair: [String: Date] = [:]
        for attempt in history { lastPair[attempt.pairID] = max(lastPair[attempt.pairID] ?? .distantPast, attempt.at) }
        let contrastOf = Dictionary(pairs.map { ($0.id, $0.contrast) }, uniquingKeysWith: { first, _ in first })
        var lastContrast: [String: Date] = [:]
        for (pairID, at) in lastPair {
            guard let contrast = contrastOf[pairID] else { continue }
            lastContrast[contrast] = max(lastContrast[contrast] ?? .distantPast, at)
        }
        // Stable order: first appearance in the list breaks ties, so the drill is predictable.
        let order = Dictionary(
            pairs.enumerated().map { ($0.element.contrast, $0.offset) }, uniquingKeysWith: { first, _ in first })
        guard
            let contrast = Set(candidates.map(\.contrast)).min(by: {
                (lastContrast[$0] ?? .distantPast, order[$0] ?? 0) < (lastContrast[$1] ?? .distantPast, order[$1] ?? 0)
            }),
            let pair = candidates.filter({ $0.contrast == contrast })
                .min(by: { (lastPair[$0.id] ?? .distantPast) < (lastPair[$1.id] ?? .distantPast) })
        else { return nil }
        return PairQuestion(pair: pair, target: Int.random(in: 0...1, using: &random))
    }
}
