import Foundation

enum OCRLanguagePickerMode: Equatable, Sendable {
    case configure
    case retryEmptyOCR

    var title: String {
        title(in: L10n.resolvedLanguage())
    }

    func title(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .configure:
            return language.text(ko: "OCR 번역", en: "OCR Translation")
        case .retryEmptyOCR:
            return language.text(ko: "텍스트를 찾을 수 없습니다", en: "No Text Found")
        }
    }

    var subtitle: String? {
        subtitle(in: L10n.resolvedLanguage())
    }

    func subtitle(in language: ResolvedAppLanguage) -> String? {
        switch self {
        case .configure:
            return nil
        case .retryEmptyOCR:
            return language.text(
                ko: "인식 언어를 바꿔 같은 영역으로 다시 시도하세요.",
                en: "Change the recognition language and retry the same area."
            )
        }
    }

    var continueTitle: String {
        continueTitle(in: L10n.resolvedLanguage())
    }

    func continueTitle(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .configure:
            return language.text(ko: "계속", en: "Continue")
        case .retryEmptyOCR:
            return language.text(ko: "다시 시도", en: "Retry")
        }
    }
}
