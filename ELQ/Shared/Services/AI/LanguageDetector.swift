import Foundation
import NaturalLanguage

enum LanguageDetector {
    /// NLLanguageRecognizer로 텍스트 언어를 감지합니다.
    /// confidence가 0.5 미만이거나 미지원 언어면 nil을 반환합니다.
    static func detect(for text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let language = recognizer.dominantLanguage,
              let hypotheses = recognizer.languageHypotheses(withMaximum: 1).first,
              hypotheses.value >= 0.5 else {
            return nil
        }
        return mapCode(for: language)
    }

    /// 지원 NLLanguage를 앱 언어 코드로 매핑합니다.
    static func mapCode(for language: NLLanguage) -> String? {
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
}
