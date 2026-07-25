import Foundation

/// OCR 캡처 한 번에 적용할 인식/번역 언어 세션 값.
/// Settings 기본값에서 미리 채우며, 패널에서 바꾼 값은 이번 실행에만 사용한다.
struct OCRTranslationSessionLanguages: Equatable, Sendable {
    var recognitionPreset: OCRRecognitionPreset
    var targetLanguage: String

    var visionLanguages: [OCRLanguage] { recognitionPreset.visionLanguages }
    var sourceLanguage: String { recognitionPreset.translationSourceCode }

    static func fromPreferences(_ preferences: TranslationPreferences = TranslationPreferences()) -> Self {
        Self(
            recognitionPreset: preferences.ocrRecognitionPreset,
            targetLanguage: preferences.ocrTranslationTargetLanguage
        )
    }
}
