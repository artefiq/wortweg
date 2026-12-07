import Foundation
import FoundationModels
import WortwegCore

/// Corrects free writing with Apple's on-device language model (0034). Explanations come in
/// Indonesian. The larger Private Cloud Compute model needs a managed entitlement from Apple;
/// without it the framework traps instead of throwing, so it is not used until granted.
@MainActor
enum Corrector {
    @Generable
    struct GeneratedMistake {
        @Guide(description: "The wrong words exactly as the learner wrote them, copied from the text")
        var wrong: String
        @Guide(description: "The corrected words")
        var right: String
        @Guide(description: "Why it is wrong, one short sentence in Indonesian (Bahasa Indonesia)")
        var explanation: String
    }

    @Generable
    struct GeneratedCorrection {
        @Guide(
            description:
                "The learner's whole text rewritten in correct German. Keep their meaning, words and simple level; change only what is wrong."
        )
        var corrected: String
        @Guide(description: "Each grammar or spelling mistake, most important first", .maximumCount(5))
        var mistakes: [GeneratedMistake]
        @Guide(description: "One short, warm sentence in Indonesian about what was good")
        var note: String
    }

    enum Unavailable: Error {
        case noModel
    }

    /// Whether any model can run here. The simulator and older iPhones usually have none.
    static var isAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    static let instructions = """
        You are a patient German teacher. Your student speaks Indonesian and is learning German at level A1.
        The student writes German. You return the same German text with only real mistakes fixed:
        grammar, spelling, word order, articles, verb forms.
        The corrected text MUST stay in German. Never translate it. Keep correct sentences exactly as written.
        Do not add new content. Only the explanations and the note are written in Indonesian (Bahasa Indonesia).
        Example: "Ich habe ein Kaffee getrinkt." -> corrected "Ich habe einen Kaffee getrunken."
        mistakes: "ein Kaffee" -> "einen Kaffee" (Kaffee maskulin, Akkusativ: einen), "getrinkt" -> "getrunken" (trinken tidak beraturan).
        """

    static func correct(_ text: String, task: String) async throws -> Correction {
        let prompt = """
            Task the student was given (in Indonesian): \(task)

            Student's German text to correct (answer with corrected German, never Indonesian):
            \(text)
            """
        guard SystemLanguageModel.default.isAvailable else { throw Unavailable.noModel }
        let session = LanguageModelSession(instructions: instructions)
        let generated = try await session.respond(to: prompt, generating: GeneratedCorrection.self).content
        return correction(from: generated, original: text)
    }

    private static func correction(from generated: GeneratedCorrection, original: String) -> Correction {
        Correction(
            original: original, corrected: generated.corrected,
            mistakes: generated.mistakes.map {
                Correction.Mistake(wrong: $0.wrong, right: $0.right, explanation: $0.explanation)
            },
            note: generated.note)
    }
}
