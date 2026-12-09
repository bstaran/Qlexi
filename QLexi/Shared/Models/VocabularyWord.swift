//
//  VocabularyWord.swift
//  QLexi
//

import Foundation

// MARK: - Memorization Status

enum MemorizationStatus: String, Codable, Sendable, CaseIterable {
    case new
    case learning
    case memorized

    var displayName: String {
        displayName(in: L10n.resolvedLanguage())
    }

    func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .new:
            return language.text(ko: "새 단어", en: "New")
        case .learning:
            return language.text(ko: "학습 중", en: "Learning")
        case .memorized:
            return language.text(ko: "암기 완료", en: "Memorized")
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
    var usage: String
    var forms: String?
    var baseForm: String?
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
        usage: String = "",
        forms: String? = nil,
        baseForm: String? = nil,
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
        self.usage = usage
        self.forms = forms
        self.baseForm = baseForm
        self.originalSentence = originalSentence
        self.translatedSentence = translatedSentence
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.status = status
        self.reviewCount = reviewCount
        self.lastReviewedAt = lastReviewedAt
        self.createdAt = createdAt
    }

    /// 구버전에서 meaning에 `"뜻 / 해설"`로 합쳐 저장된 경우를 분리한다.
    var resolvedMeaning: String {
        legacyMeaningUsage.meaning
    }

    /// 구버전에서 meaning에 합쳐진 해설이 있으면 분리해 반환한다.
    var resolvedUsage: String {
        legacyMeaningUsage.usage
    }

    private var legacyMeaningUsage: (meaning: String, usage: String) {
        if !usage.isEmpty {
            return (meaning, usage)
        }

        let parts = meaning
            .components(separatedBy: " / ")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard parts.count >= 2 else {
            return (meaning, usage)
        }

        // ponytail: 구 저장 포맷 "meaning / usage [/ forms]"만 처리. 영구 마이그레이션은 필요 시 로드 시 persist로 승격.
        return (parts[0], parts[1])
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        word = try container.decode(String.self, forKey: .word)
        meaning = try container.decode(String.self, forKey: .meaning)
        usage = try container.decodeIfPresent(String.self, forKey: .usage) ?? ""
        forms = try container.decodeIfPresent(String.self, forKey: .forms)
        baseForm = try container.decodeIfPresent(String.self, forKey: .baseForm)
        originalSentence = try container.decode(String.self, forKey: .originalSentence)
        translatedSentence = try container.decode(String.self, forKey: .translatedSentence)
        sourceLanguage = try container.decode(String.self, forKey: .sourceLanguage)
        targetLanguage = try container.decode(String.self, forKey: .targetLanguage)
        status = try container.decode(MemorizationStatus.self, forKey: .status)
        reviewCount = try container.decode(Int.self, forKey: .reviewCount)
        lastReviewedAt = try container.decodeIfPresent(Date.self, forKey: .lastReviewedAt)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
}
