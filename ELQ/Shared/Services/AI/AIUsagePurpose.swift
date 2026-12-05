import Foundation

/// AI provider/model 설정의 사용 용도.
enum AIUsagePurpose: String, CaseIterable, Identifiable, Sendable {
    case generalTranslation
    case ocrTranslation

    var id: String { rawValue }

    var displayName: String {
        displayName(in: L10n.resolvedLanguage())
    }

    func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .generalTranslation:
            return language.text(ko: "일반 번역", en: "General Translation")
        case .ocrTranslation:
            return language.text(ko: "OCR 번역", en: "OCR Translation")
        }
    }
}
