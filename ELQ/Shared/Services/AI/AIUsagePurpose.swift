import Foundation

/// AI provider/model 설정의 사용 용도.
enum AIUsagePurpose: String, CaseIterable, Identifiable, Sendable {
    case generalTranslation
    case ocrTranslation

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .generalTranslation:
            return "General Translation"
        case .ocrTranslation:
            return "OCR Translation"
        }
    }
}
