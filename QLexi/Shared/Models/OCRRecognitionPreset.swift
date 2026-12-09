import Foundation

enum OCRRecognitionPreset: String, CaseIterable, Sendable, Identifiable {
    case koreanEnglish
    case english
    case japanese
    case chinese

    static let `default` = OCRRecognitionPreset.koreanEnglish

    var id: String { rawValue }

    var displayName: String {
        displayName(in: L10n.resolvedLanguage())
    }

    func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .koreanEnglish:
            return language.text(ko: "한국어 + 영어", en: "Korean + English")
        case .english:
            return language.text(ko: "영어", en: "English")
        case .japanese:
            return language.text(ko: "일본어", en: "Japanese")
        case .chinese:
            return language.text(ko: "중국어", en: "Chinese")
        }
    }

    var visionLanguages: [OCRLanguage] {
        switch self {
        case .koreanEnglish: return [.korean, .english]
        case .english: return [.english]
        case .japanese: return [.japanese, .english]
        case .chinese: return [.chineseSimplified, .chineseTraditional, .english]
        }
    }

    var translationSourceCode: String {
        switch self {
        case .koreanEnglish: return "ko"
        case .english: return "en"
        case .japanese: return "ja"
        case .chinese: return "zh-Hans"
        }
    }

    static func parse(_ raw: String?) -> OCRRecognitionPreset {
        guard let raw, let value = OCRRecognitionPreset(rawValue: raw) else {
            return .default
        }
        return value
    }
}
