//
//  VocabularyViewModel.swift
//  QLexi
//

import Foundation

enum VocabularySaveResult: Equatable {
    case saved
    case alreadySaved
    case failed(String)
}

internal struct VocabularyStatusGroup: Identifiable {
    internal let status: MemorizationStatus
    internal let words: [VocabularyWord]

    internal var id: MemorizationStatus { status }
}

@MainActor
@Observable
final class VocabularyViewModel {
    // MARK: - Properties

    /// 저장된 모든 단어 목록
    private(set) var words: [VocabularyWord] = []

    /// 검색어
    var searchText: String = ""

    /// 상태 필터 (nil이면 전체)
    var filterStatus: MemorizationStatus?

    /// 로딩 상태
    var isLoading: Bool = false

    /// 에러 메시지
    var errorMessage: String?

    // MARK: - Private Properties

    private let vocabularyService: VocabularyService

    // MARK: - Computed Properties

    /// 검색어 및 필터로 정렬된 단어 목록
    var filteredWords: [VocabularyWord] {
        var result = words

        if let filterStatus {
            result = result.filter { $0.status == filterStatus }
        }

        if !searchText.isEmpty {
            let lowercased = searchText.lowercased()
            result = result.filter { word in
                word.word.lowercased().contains(lowercased)
                    || word.meaning.lowercased().contains(lowercased)
                    || word.usage.lowercased().contains(lowercased)
                    || word.originalSentence.lowercased().contains(lowercased)
            }
        }

        return result
    }

    /// 학습 상태별 그룹 목록 (빈 그룹 제외, 새 단어 -> 학습 중 -> 암기 완료 순서)
    var groupedWords: [VocabularyStatusGroup] {
        let visible = filteredWords
        return MemorizationStatus.allCases.compactMap { status in
            let items = visible.filter { $0.status == status }
            return items.isEmpty ? nil : VocabularyStatusGroup(status: status, words: items)
        }
    }

    /// 저장된 단어의 텍스트 Set (중복 확인용)
    var savedWordTexts: Set<String> {
        Set(words.map { $0.word.lowercased() })
    }

    /// 상태별 카운트
    var newCount: Int {
        words.filter { $0.status == .new }.count
    }

    var learningCount: Int {
        words.filter { $0.status == .learning }.count
    }

    var memorizedCount: Int {
        words.filter { $0.status == .memorized }.count
    }

    // MARK: - Initialization

    init(vocabularyService: VocabularyService = .shared) {
        self.vocabularyService = vocabularyService
    }

    // MARK: - Public Methods

    /// 단어 목록을 로드합니다.
    func loadWords() async {
        isLoading = true
        errorMessage = nil

        do {
            let loadedWords = try await vocabularyService.loadWords()
            self.words = loadedWords
        } catch {
            self.errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    /// 새 단어를 추가합니다.
    /// - Parameter word: 추가할 단어
    func addWord(_ word: VocabularyWord) async {
        _ = await addWordReturningResult(word)
    }

    /// 새 단어를 추가하고 저장 결과(성공/중복/실패)를 반환합니다.
    /// - Parameter word: 추가할 단어
    /// - Returns: 저장 결과
    func addWordReturningResult(_ word: VocabularyWord) async -> VocabularySaveResult {
        if savedWordTexts.contains(word.word.lowercased()) {
            return .alreadySaved
        }

        do {
            try await vocabularyService.addWord(word)
            self.words.insert(word, at: 0)
            return .saved
        } catch {
            let message = error.localizedDescription
            self.errorMessage = message
            return .failed(message)
        }
    }

    /// 단어를 삭제합니다.
    /// - Parameter id: 삭제할 단어 ID
    func deleteWord(id: UUID) async {
        do {
            try await vocabularyService.deleteWord(id: id)
            self.words.removeAll { $0.id == id }
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    /// 단어의 암기 상태를 토글합니다 (new -> learning -> memorized -> new).
    /// - Parameter word: 상태를 변경할 단어
    func toggleStatus(for word: VocabularyWord) async {
        guard let index = words.firstIndex(where: { $0.id == word.id }) else { return }

        var updatedWord = word
        updatedWord.status = word.status.next
        updatedWord.reviewCount += 1
        updatedWord.lastReviewedAt = Date()

        do {
            try await vocabularyService.updateWord(updatedWord)
            self.words[index] = updatedWord
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    /// 모든 단어를 삭제합니다.
    func deleteAllWords() async {
        do {
            try await vocabularyService.clearAllWords()
            self.words.removeAll()
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    /// 에러 메시지를 지웁니다.
    func clearError() {
        errorMessage = nil
    }
}
