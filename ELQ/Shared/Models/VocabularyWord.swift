//
//  VocabularyWord.swift
//  ELQ
//

import Foundation

// MARK: - Memorization Status

enum MemorizationStatus: String, Codable, Sendable, CaseIterable {
    case new
    case learning
    case memorized

    var displayName: String {
        switch self {
        case .new: return "New"
        case .learning: return "Learning"
        case .memorized: return "Memorized"
        }
    }

    var iconName: String {
        switch self {
        case .new: return "star"
        case .learning: return "brain"
        case .memorized: return "checkmark.seal"
        }
    }

    /// 다음 상태로 순환: new -> learning -> memorized -> new
    var next: MemorizationStatus {
        switch self {
        case .new: return .learning
        case .learning: return .memorized
        case .memorized: return .new
        }
    }
}

// MARK: - Vocabulary Word

struct VocabularyWord: Identifiable, Codable, Sendable {
    let id: UUID
    let word: String
    var meaning: String
    let originalSentence: String
    let translatedSentence: String
    let sourceLanguage: String
    let targetLanguage: String
    var status: MemorizationStatus
    var reviewCount: Int
    var lastReviewedAt: Date?
    let createdAt: Date

    init(
        id: UUID = UUID(),
        word: String,
        meaning: String = "",
        originalSentence: String,
        translatedSentence: String,
        sourceLanguage: String,
        targetLanguage: String,
        status: MemorizationStatus = .new,
        reviewCount: Int = 0,
        lastReviewedAt: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.word = word
        self.meaning = meaning
        self.originalSentence = originalSentence
        self.translatedSentence = translatedSentence
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.status = status
        self.reviewCount = reviewCount
        self.lastReviewedAt = lastReviewedAt
        self.createdAt = createdAt
    }
}
