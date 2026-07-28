import Foundation

enum OCRLanguagePickerMode: Equatable, Sendable {
    case configure
    case retryEmptyOCR

    var title: String {
        switch self {
        case .configure:
            return "OCR Translation"
        case .retryEmptyOCR:
            return "텍스트를 찾을 수 없습니다"
        }
    }

    var subtitle: String? {
        switch self {
        case .configure:
            return nil
        case .retryEmptyOCR:
            return "인식 언어를 바꿔 같은 영역으로 다시 시도하세요."
        }
    }

    var continueTitle: String {
        switch self {
        case .configure:
            return "Continue"
        case .retryEmptyOCR:
            return "다시 시도"
        }
    }
}
