import Foundation

enum OCRRecognitionPreset: String, CaseIterable, Sendable, Identifiable {
    case koreanEnglish
    case english
    case japanese
    case chinese

    static let `default` = OCRRecognitionPreset.koreanEnglish

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .koreanEnglish: return "한국어 + 영어"
        case .english: return "영어"
        case .japanese: return "일본어"
        case .chinese: return "중국어"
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
