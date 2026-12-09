//
//  AIServiceError.swift
//  QLexi
//

import Foundation

// MARK: - AI Service Error

enum AIServiceError: LocalizedError {
    case invalidAPIKey
    case missingModel
    case networkError(Error)
    case invalidResponse
    case rateLimitExceeded
    case serverError(statusCode: Int, message: String?)
    case encodingError
    case decodingError(Error)
    case unsupportedProvider
    case contextLengthExceeded
    case cancelled
    case streamingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidAPIKey:
            return "유효하지 않은 API 키입니다."
        case .missingModel:
            return L10n.text(
                ko: "모델 이름이 설정되지 않았습니다. 설정에서 모델 이름을 입력해 주세요.",
                en: "No model name is configured. Please enter a model name in Settings."
            )
        case .networkError(let error):
            return "네트워크 오류: \(error.localizedDescription)"
        case .invalidResponse:
            return "유효하지 않은 응답입니다."
        case .rateLimitExceeded:
            return "API 요청 한도를 초과했습니다. 잠시 후 다시 시도해주세요."
        case .serverError(let statusCode, let message):
            return "서버 오류 (\(statusCode)): \(message ?? "알 수 없는 오류")"
        case .encodingError:
            return "요청 인코딩 오류입니다."
        case .decodingError(let error):
            return "응답 디코딩 오류: \(error.localizedDescription)"
        case .unsupportedProvider:
            return "지원하지 않는 AI 제공자입니다."
        case .contextLengthExceeded:
            return "컨텍스트 길이 제한을 초과했습니다."
        case .cancelled:
            return "요청이 취소되었습니다."
        case .streamingError(let message):
            return "스트리밍 오류: \(message)"
        }
    }
}
