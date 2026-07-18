import XCTest
@testable import ELQ

@MainActor
final class VocabularyViewModelTests: XCTestCase {

    private var tempFileURL: URL!
    private var service: VocabularyService!
    private var viewModel: VocabularyViewModel!

    override func setUp() async throws {
        try await super.setUp()
        tempFileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("vocabulary_vm_\(UUID().uuidString).json")
        service = try VocabularyService(customURL: tempFileURL)
        viewModel = VocabularyViewModel(vocabularyService: service)
    }

    override func tearDown() async throws {
        if FileManager.default.fileExists(atPath: tempFileURL.path) {
            try? FileManager.default.removeItem(at: tempFileURL)
        }
        viewModel = nil
        service = nil
        tempFileURL = nil
        try await super.tearDown()
    }

    private func makeWord(
        word: String,
        meaning: String,
        usage: String = "",
        status: MemorizationStatus = .new,
        createdAt: Date = Date()
    ) -> VocabularyWord {
        VocabularyWord(
            word: word,
            meaning: meaning,
            usage: usage,
            originalSentence: "original \(word)",
            translatedSentence: "translated \(word)",
            sourceLanguage: "en",
            targetLanguage: "ko",
            status: status,
            createdAt: createdAt
        )
    }

    func testLoadWordsAndFilterBySearchAndStatus() async {
        await viewModel.addWord(makeWord(word: "apple", meaning: "사과", status: .new))
        await viewModel.addWord(makeWord(word: "banana", meaning: "바나나", status: .memorized))
        await viewModel.loadWords()

        XCTAssertEqual(viewModel.words.count, 2)

        viewModel.searchText = "apple"
        XCTAssertEqual(viewModel.filteredWords.count, 1)
        XCTAssertEqual(viewModel.filteredWords.first?.word, "apple")

        viewModel.searchText = ""
        viewModel.filterStatus = .memorized
        XCTAssertEqual(viewModel.filteredWords.count, 1)
        XCTAssertEqual(viewModel.filteredWords.first?.word, "banana")
    }

    func testSearchMatchesUsageField() async {
        await viewModel.addWord(
            makeWord(word: "run", meaning: "달리다", usage: "문장에서 진행을 나타냄")
        )
        await viewModel.addWord(makeWord(word: "walk", meaning: "걷다", usage: "산책 맥락"))

        viewModel.searchText = "진행"
        XCTAssertEqual(viewModel.filteredWords.count, 1)
        XCTAssertEqual(viewModel.filteredWords.first?.word, "run")
    }

    func testAddWordStoresMeaningAndUsageSeparately() async {
        let word = makeWord(
            word: "serendipity",
            meaning: "우연한 발견",
            usage: "예상치 못한 좋은 결과를 가리킬 때 쓰임"
        )
        await viewModel.addWord(word)

        guard let saved = viewModel.words.first else {
            return XCTFail("저장된 단어가 없습니다.")
        }

        XCTAssertEqual(saved.meaning, "우연한 발견")
        XCTAssertEqual(saved.usage, "예상치 못한 좋은 결과를 가리킬 때 쓰임")
        XCTAssertFalse(saved.meaning.contains(saved.usage))
    }

    func testToggleStatusUpdatesReviewMetadata() async {
        let word = makeWord(word: "learn", meaning: "배우다", status: .new)
        await viewModel.addWord(word)

        guard let savedWord = viewModel.words.first else {
            return XCTFail("저장된 단어가 없습니다.")
        }

        await viewModel.toggleStatus(for: savedWord)

        guard let updatedWord = viewModel.words.first else {
            return XCTFail("갱신된 단어가 없습니다.")
        }

        XCTAssertEqual(updatedWord.status, .learning)
        XCTAssertEqual(updatedWord.reviewCount, 1)
        XCTAssertNotNil(updatedWord.lastReviewedAt)
    }

    func testDeleteAllWordsClearsState() async {
        await viewModel.addWord(makeWord(word: "one", meaning: "하나"))
        await viewModel.addWord(makeWord(word: "two", meaning: "둘"))
        XCTAssertEqual(viewModel.words.count, 2)

        await viewModel.deleteAllWords()
        XCTAssertTrue(viewModel.words.isEmpty)
    }

    func testLoadWordsFailureSetsErrorMessage() async throws {
        let invalidDirectoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("vocabulary_vm_invalid_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: invalidDirectoryURL,
            withIntermediateDirectories: true
        )

        let brokenService = try VocabularyService(customURL: invalidDirectoryURL)
        let brokenViewModel = VocabularyViewModel(vocabularyService: brokenService)

        await brokenViewModel.loadWords()

        XCTAssertFalse(brokenViewModel.isLoading)
        XCTAssertNotNil(brokenViewModel.errorMessage)

        try? FileManager.default.removeItem(at: invalidDirectoryURL)
    }
}
