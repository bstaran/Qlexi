import Foundation
import NaturalLanguage

internal enum LanguageDetector {
    private static let minimumConfidence: Double = 0.5

    /// Detects the language of the given text with NLLanguageRecognizer.
    /// Returns nil when confidence is below 0.5 or the language is unsupported.
    /// When unconstrained detection fails the confidence gate and at least two unique
    /// preferred languages are provided, retries once constrained to those languages.
    internal static func detect(
        for text: String,
        preferredLanguageCodes: [String] = []
    ) -> String? {
        if let primaryMatch = recognize(text: text, constraints: []) {
            return mapCode(for: primaryMatch)
        }

        let constraints = uniqueLanguages(from: preferredLanguageCodes)
        guard constraints.count >= 2,
              let fallbackMatch = recognize(text: text, constraints: constraints) else {
            return nil
        }
        return mapCode(for: fallbackMatch)
    }

    /// Maps a supported NLLanguage to the app language code.
    internal static func mapCode(for language: NLLanguage) -> String? {
        switch language {
        case .korean: return "ko"
        case .english: return "en"
        case .japanese: return "ja"
        case .simplifiedChinese: return "zh-Hans"
        case .spanish: return "es"
        case .french: return "fr"
        case .german: return "de"
        default: return nil
        }
    }

    /// Maps an app language code to a supported NLLanguage.
    internal static func nlLanguage(for code: String) -> NLLanguage? {
        switch code.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "ko": return .korean
        case "en": return .english
        case "ja": return .japanese
        case "zh-hans": return .simplifiedChinese
        case "es": return .spanish
        case "fr": return .french
        case "de": return .german
        default: return nil
        }
    }

    // MARK: - Private Helpers

    private static func recognize(text: String, constraints: [NLLanguage]) -> NLLanguage? {
        let recognizer = NLLanguageRecognizer()
        if !constraints.isEmpty {
            recognizer.languageConstraints = constraints
        }
        recognizer.processString(text)
        guard let language = recognizer.dominantLanguage,
              let confidence = recognizer.languageHypotheses(withMaximum: 1)[language],
              confidence >= minimumConfidence else {
            return nil
        }
        return language
    }

    private static func uniqueLanguages(from codes: [String]) -> [NLLanguage] {
        var seen: Set<NLLanguage> = []
        var result: [NLLanguage] = []
        for code in codes {
            guard let language = nlLanguage(for: code),
                  seen.insert(language).inserted else {
                continue
            }
            result.append(language)
        }
        return result
    }
}
