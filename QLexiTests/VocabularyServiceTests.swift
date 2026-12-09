//
//  VocabularyServiceTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class VocabularyServiceTests: XCTestCase {

    // MARK: - Properties

    private var service: VocabularyService!
    private var tempFileURL: URL!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        let tempDir = FileManager.default.temporaryDirectory
        tempFileURL = tempDir.appendingPathComponent("test_vocabulary_\(UUID().uuidString).json")
        service = try VocabularyService(customURL: tempFileURL)
    }

    override func tearDown() async throws {
        if FileManager.default.fileExists(atPath: tempFileURL.path) {
            try? FileManager.default.removeItem(at: tempFileURL)
        }
        service = nil
        tempFileURL = nil
        try await super.tearDown()
    }

    // MARK: - Helper

    private func makeWord(
        word: String = "hello",
        meaning: String = "greeting",
        usage: String = "",
        forms: String? = nil,
        baseForm: String? = nil,
        status: MemorizationStatus = .new
    ) -> VocabularyWord {
        VocabularyWord(
            word: word,
            meaning: meaning,
            usage: usage,
            forms: forms,
            baseForm: baseForm,
            originalSentence: "Hello, how are you?",
            translatedSentence: "안녕하세요, 어떻게 지내세요?",
            sourceLanguage: "en",
            targetLanguage: "ko",
            status: status
        )
    }

    // MARK: - Tests

    func testLoadWordsEmpty() async throws {
        let words = try await service.loadWords()
        XCTAssertTrue(words.isEmpty)
    }

    func testAddWord() async throws {
        let word = makeWord(usage: "인사할 때 사용")
        try await service.addWord(word)

        let loaded = try await service.loadWords()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.word, "hello")
        XCTAssertEqual(loaded.first?.meaning, "greeting")
        XCTAssertEqual(loaded.first?.usage, "인사할 때 사용")
    }

    func testDecodeLegacyJSONWithoutUsageDefaultsToEmpty() throws {
        let legacyJSON = """
        {
            "id": "11111111-1111-1111-1111-111111111111",
            "word": "legacy",
            "meaning": "옛 데이터",
            "originalSentence": "This is legacy.",
            "translatedSentence": "이것은 옛 데이터입니다.",
            "sourceLanguage": "en",
            "targetLanguage": "ko",
            "status": "new",
            "reviewCount": 0,
            "createdAt": 0
        }
        """
        let data = Data(legacyJSON.utf8)
        let decoded = try JSONDecoder().decode(VocabularyWord.self, from: data)

        XCTAssertEqual(decoded.word, "legacy")
        XCTAssertEqual(decoded.meaning, "옛 데이터")
        XCTAssertEqual(decoded.usage, "")
    }

    func testDecodeLegacyJSONWithoutFormsDefaultsToNil() throws {
        let legacyJSON = """
        {
            "id": "11111111-1111-1111-1111-111111111111",
            "word": "legacy",
            "meaning": "옛 데이터",
            "originalSentence": "This is legacy.",
            "translatedSentence": "이것은 옛 데이터입니다.",
            "sourceLanguage": "en",
            "targetLanguage": "ko",
            "status": "new",
            "reviewCount": 0,
            "createdAt": 0
        }
        """
        let decoded = try JSONDecoder().decode(VocabularyWord.self, from: Data(legacyJSON.utf8))
        XCTAssertNil(decoded.forms)
        XCTAssertNil(decoded.baseForm)
    }

    func testAddWordPersistsFormsAndBaseForm() async throws {
        let word = makeWord(forms: "past: went, p.p.: gone", baseForm: "go")
        try await service.addWord(word)

        let loaded = try await service.loadWords()
        XCTAssertEqual(loaded.first?.forms, "past: went, p.p.: gone")
        XCTAssertEqual(loaded.first?.baseForm, "go")
    }

    func testResolvedMeaningUsageSplitsLegacyCombinedMeaning() {
        let word = makeWord(
            meaning: "달리다 / 문장에서 진행을 나타냄 / past: ran, p.p.: run",
            usage: ""
        )

        XCTAssertEqual(word.resolvedMeaning, "달리다")
        XCTAssertEqual(word.resolvedUsage, "문장에서 진행을 나타냄")
    }

    func testResolvedMeaningUsageKeepsSeparateFields() {
        let word = makeWord(meaning: "달리다", usage: "문장에서 진행을 나타냄")

        XCTAssertEqual(word.resolvedMeaning, "달리다")
        XCTAssertEqual(word.resolvedUsage, "문장에서 진행을 나타냄")
    }

    func testDeleteWord() async throws {
        let word = makeWord()
        try await service.addWord(word)

        try await service.deleteWord(id: word.id)

        let loaded = try await service.loadWords()
        XCTAssertTrue(loaded.isEmpty)
    }

    func testDeleteWordNotFound() async throws {
        let randomID = UUID()

        do {
            try await service.deleteWord(id: randomID)
            XCTFail("Expected wordNotFound error")
        } catch {
            XCTAssertTrue(error is VocabularyService.VocabularyError)
        }
    }

    func testUpdateWordStatus() async throws {
        var word = makeWord(status: .new)
        try await service.addWord(word)

        word.status = .learning
        word.reviewCount = 1
        try await service.updateWord(word)

        let loaded = try await service.loadWords()
        XCTAssertEqual(loaded.first?.status, .learning)
        XCTAssertEqual(loaded.first?.reviewCount, 1)
    }

    func testClearAllWords() async throws {
        try await service.addWord(makeWord(word: "hello"))
        try await service.addWord(makeWord(word: "world"))

        let beforeClear = try await service.loadWords()
        XCTAssertEqual(beforeClear.count, 2)

        try await service.clearAllWords()

        let afterClear = try await service.loadWords()
        XCTAssertTrue(afterClear.isEmpty)
    }

    func testLoadWordsSortedByCreatedAt() async throws {
        let older = VocabularyWord(
            word: "older",
            meaning: "first",
            originalSentence: "test",
            translatedSentence: "test",
            sourceLanguage: "en",
            targetLanguage: "ko",
            createdAt: Date().addingTimeInterval(-100)
        )
        let newer = VocabularyWord(
            word: "newer",
            meaning: "second",
            originalSentence: "test",
            translatedSentence: "test",
            sourceLanguage: "en",
            targetLanguage: "ko",
            createdAt: Date()
        )

        try await service.addWord(older)
        try await service.addWord(newer)

        let loaded = try await service.loadWords()
        XCTAssertEqual(loaded.first?.word, "newer")
        XCTAssertEqual(loaded.last?.word, "older")
    }

    func testMemorizationStatusNext() {
        XCTAssertEqual(MemorizationStatus.new.next, .learning)
        XCTAssertEqual(MemorizationStatus.learning.next, .memorized)
        XCTAssertEqual(MemorizationStatus.memorized.next, .new)
    }

    func testSavedFileHasSecurePOSIXPermissions() async throws {
        let word = makeWord(word: "secure")
        try await service.addWord(word)

        let fileURL = await service.getFileURL()
        let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
        let permissions = attributes[.posixPermissions] as? NSNumber

        XCTAssertEqual(permissions?.intValue, 0o600)
    }
}
