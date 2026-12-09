//
//  TranslationSession.swift
//  QLexi
//
//  Created on 2026-01-21.
//

import Foundation

/// 번역 세션을 나타내는 모델
/// 사용자와 AI 간의 대화 흐름과 번역 설정을 관리합니다.
struct TranslationSession: Identifiable, Codable, Sendable {
    // MARK: - Properties

    /// 세션의 고유 식별자
    let id: UUID

    /// 세션 생성 일시
    let createdAt: Date

    /// 세션 내의 모든 메시지 목록
    var messages: [Message]

    /// 원본 언어 코드 (예: "ko", "en", "ja")
    var sourceLanguage: String

    /// 대상 언어 코드 (예: "ko", "en", "ja")
    var targetLanguage: String

    /// 즐겨찾기 여부
    var isFavorite: Bool

    // MARK: - CodingKeys

    private enum CodingKeys: String, CodingKey {
        case id, createdAt, messages, sourceLanguage, targetLanguage, isFavorite
    }

    // MARK: - Computed Properties

    /// 미리보기 텍스트 - 첫 번째 사용자 메시지의 앞 50자
    var preview: String {
        guard let firstUserMessage = messages.first(where: { $0.role == .user }) else {
            return "메시지 없음"
        }

        let content = firstUserMessage.content.trimmingCharacters(in: .whitespacesAndNewlines)
        if content.count <= 50 {
            return content
        }

        let index = content.index(content.startIndex, offsetBy: 50)
        return String(content[..<index]) + "..."
    }

    /// 세션 제목 - 첫 번째 사용자 메시지의 앞 30자 또는 "New Translation"
    var title: String {
        guard let firstUserMessage = messages.first(where: { $0.role == .user }) else {
            return "New Translation"
        }

        let content = firstUserMessage.content.trimmingCharacters(in: .whitespacesAndNewlines)
        if content.isEmpty {
            return "New Translation"
        }

        if content.count <= 30 {
            return content
        }

        let index = content.index(content.startIndex, offsetBy: 30)
        return String(content[..<index]) + "..."
    }

    // MARK: - Initialization

    /// 새로운 번역 세션을 생성합니다.
    /// - Parameters:
    ///   - id: 세션 고유 식별자 (기본값: UUID())
    ///   - createdAt: 생성 일시 (기본값: Date())
    ///   - messages: 초기 메시지 목록 (기본값: 빈 배열)
    ///   - sourceLanguage: 원본 언어
    ///   - targetLanguage: 대상 언어
    ///   - isFavorite: 즐겨찾기 여부 (기본값: false)
    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        messages: [Message] = [],
        sourceLanguage: String,
        targetLanguage: String,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.createdAt = createdAt
        self.messages = messages
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.isFavorite = isFavorite
    }

    // MARK: - Decodable

    /// 기존 JSON 데이터와 호환되는 커스텀 디코더
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
        self.messages = try container.decode([Message].self, forKey: .messages)
        self.sourceLanguage = try container.decode(String.self, forKey: .sourceLanguage)
        self.targetLanguage = try container.decode(String.self, forKey: .targetLanguage)
        self.isFavorite = try container.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
    }
}

// MARK: - Convenience Methods

extension TranslationSession {
    /// 새 메시지를 세션에 추가합니다.
    /// - Parameter message: 추가할 메시지
    mutating func addMessage(_ message: Message) {
        messages.append(message)
    }

    /// 세션이 비어있는지 확인합니다.
    var isEmpty: Bool {
        messages.isEmpty
    }

    /// 마지막 메시지를 반환합니다.
    var lastMessage: Message? {
        messages.last
    }
}
