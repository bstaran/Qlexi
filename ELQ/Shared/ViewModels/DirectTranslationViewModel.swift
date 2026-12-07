import AppKit

/// 직접 번역 HUD 전용 경량 ViewModel
/// ChatViewModel에서 번역/스트리밍 핵심 로직만 추출
@Observable
@MainActor
final class DirectTranslationViewModel: TranslationTaskHost {
    // MARK: - Properties

    var translatedText: String = ""
    var streamingText: String = ""
    var isLoading: Bool = false
    var isStreaming: Bool = false
    var errorMessage: String?
    var sourceText: String = ""
    private(set) var completedSession: TranslationSession?
    private(set) var lastResolvedSourceLanguage: String = "auto"
    private(set) var lastResolvedTargetLanguage: String = "en"
    private(set) var purpose: AIUsagePurpose
    private(set) var captureContext: OCRCaptureContext?

    /// 단어 뜻 조회 상태 (HUD에서 원문 단어 클릭 시 사용).
    /// UI는 읽기만 하고, 변경은 DirectTranslationViewModel+WordLookup extension에서 수행합니다.
    internal var isOriginalTextExpanded: Bool = false
    internal var selectedWordForSave: String?
    internal var selectedWordMeaning: WordMeaningInfo?
    internal var isLookingUpWord: Bool = false
    internal var isAddingWord: Bool = false
    internal var addedWordFeedback: String?
    let vocabularyViewModel: VocabularyViewModel

    /// OCR HUD Recognition 변경 시 같은 캡처 영역으로 재인식하기 위한 주입 포인트.
    var ocrRegionRecognizer: ((OCRCaptureContext) async -> Result<String, Error>)?

    var showsOCRLanguageControls: Bool {
        purpose == .ocrTranslation
    }

    // MARK: - TranslationTaskHost

    var aiService: (any AIService)?
    var currentTask: Task<Void, Never>?
    var activeTaskID: UUID?

    // MARK: - Private Properties

    private let historyService: HistoryService
    private let aiServiceFactory: () -> (any AIService)?
    private let preferences: TranslationPreferences
    private var recognitionTask: Task<Void, Never>?

    /// 단어 조회/피드백 Task. WordLookup extension과 공유합니다.
    internal var lookupTask: Task<Void, Never>?
    internal var feedbackTask: Task<Void, Never>?

    private var enableStreaming: Bool {
        preferences.enableStreaming
    }

    // MARK: - Initialization

    init(
        historyService: HistoryService = .shared,
        userDefaults: UserDefaults = .standard,
        purpose: AIUsagePurpose = .generalTranslation,
        aiServiceFactory: (() -> (any AIService)?)? = nil,
        vocabularyViewModel: VocabularyViewModel? = nil
    ) {
        self.historyService = historyService
        self.purpose = purpose
        self.vocabularyViewModel = vocabularyViewModel ?? VocabularyViewModel()
        let preferences = TranslationPreferences(defaults: userDefaults)
        self.preferences = preferences
        self.aiServiceFactory = aiServiceFactory ?? {
            AIServiceHelper.createAIService(preferences: preferences, purpose: purpose)
        }
        refreshAIService()
    }

    // MARK: - Public Methods

    /// 텍스트를 번역합니다.
    /// - Parameters:
    ///   - text: 번역할 원문
    ///   - explicitSource: OCR 등에서 넘긴 명시적 원문 언어. `explicitTarget`과 함께 있을 때만 적용됩니다.
    ///   - explicitTarget: OCR 등에서 넘긴 명시적 목표 언어. `explicitSource`와 함께 있을 때만 적용됩니다.
    func translate(
        text: String,
        sourceLanguage explicitSource: String? = nil,
        targetLanguage explicitTarget: String? = nil
    ) {
        cancelRecognitionTask()
        resetWordWork()
        isOriginalTextExpanded = false
        sourceText = text
        translatedText = ""
        streamingText = ""
        errorMessage = nil
        completedSession = nil

        let sourceLanguage: String
        let targetLanguage: String
        if let explicitSource, let explicitTarget {
            sourceLanguage = explicitSource
            targetLanguage = explicitTarget
        } else {
            let detectedCode = LanguageDetector.detect(
                for: text,
                preferredLanguageCodes: [
                    preferences.directPrimaryLanguage,
                    preferences.directSecondaryLanguage
                ]
            )
            let languages = resolveDirectTranslationLanguages(detectedCode: detectedCode)
            sourceLanguage = languages.source
            targetLanguage = languages.target
        }
        lastResolvedSourceLanguage = sourceLanguage
        lastResolvedTargetLanguage = targetLanguage

        if enableStreaming {
            translateStreaming(
                text: text,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage
            )
        } else {
            performAsyncTask { [weak self] service in
                guard let self else { return }
                let taskID = self.activeTaskID
                let result = try await service.translate(
                    text: text,
                    from: sourceLanguage,
                    to: targetLanguage
                )
                try Task.checkCancellation()
                self.translatedText = result
                await self.saveToHistoryIfCompleted(
                    original: text,
                    translated: result,
                    sourceLanguage: sourceLanguage,
                    targetLanguage: targetLanguage,
                    taskID: taskID
                )
            }
        }
    }

    /// 번역 결과를 클립보드에 복사합니다.
    func copyToClipboard() {
        let text = translatedText.isEmpty ? streamingText : translatedText
        guard !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// 현재 진행 중인 요청을 취소합니다.
    func cancelRequest() {
        cancelRecognitionTask()
        cancelTranslationTask()
        activeTaskID = nil
        isLoading = false
        isStreaming = false
    }

    /// OCR 결과 HUD에서 Target 언어를 바꾸고, 필요하면 같은 원문으로 재번역합니다.
    func updateOCRTargetLanguage(_ language: String) {
        guard purpose == .ocrTranslation else { return }
        if language == lastResolvedTargetLanguage,
           preferences.ocrTranslationTargetLanguage == language {
            return
        }
        cancelRecognitionTask()
        preferences.ocrTranslationTargetLanguage = language
        let text = sourceText
        guard !text.isEmpty else {
            lastResolvedTargetLanguage = language
            return
        }
        translate(
            text: text,
            sourceLanguage: lastResolvedSourceLanguage,
            targetLanguage: language
        )
    }

    /// OCR 캡처 컨텍스트를 HUD 세션에 연결합니다.
    func attachOCRCaptureContext(_ context: OCRCaptureContext) {
        captureContext = context
    }

    /// OCR 결과 HUD에서 Recognition을 바꾸고, 같은 영역으로 재OCR 후 재번역합니다.
    func updateOCRRecognitionPreset(_ preset: OCRRecognitionPreset) {
        guard purpose == .ocrTranslation, var context = captureContext else { return }
        if context.recognitionPreset == preset {
            return
        }
        guard let recognizer = ocrRegionRecognizer else { return }

        preferences.ocrRecognitionPreset = preset
        context.recognitionPreset = preset
        captureContext = context

        cancelRecognitionTask()
        // 진행 중 번역을 취소한 뒤 activeTaskID를 비워, 이전 Task defer가 새 로딩을 지우지 않게 한다.
        cancelTranslationTask()
        activeTaskID = nil
        isLoading = true
        errorMessage = nil

        let targetLanguage = lastResolvedTargetLanguage.isEmpty
            ? preferences.ocrTranslationTargetLanguage
            : lastResolvedTargetLanguage

        recognitionTask = Task { @MainActor [weak self] in
            guard let self else { return }

            let result = await recognizer(context)
            guard !Task.isCancelled else { return }

            switch result {
            case .success(let recognizedText):
                self.translate(
                    text: recognizedText,
                    sourceLanguage: context.sourceLanguage,
                    targetLanguage: targetLanguage
                )
            case .failure(let error):
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Language Resolution

    private func resolveDirectTranslationLanguages(detectedCode: String?) -> (source: String, target: String) {
        let primary = preferences.directPrimaryLanguage
        let secondary = preferences.directSecondaryLanguage

        guard primary != secondary else {
            return (source: "auto", target: secondary)
        }

        guard let detected = detectedCode else {
            return (source: "auto", target: primary)
        }

        if detected == primary {
            return (source: primary, target: secondary)
        } else if detected == secondary {
            return (source: secondary, target: primary)
        } else {
            return (source: "auto", target: primary)
        }
    }

    private func cancelRecognitionTask() {
        recognitionTask?.cancel()
        recognitionTask = nil
    }

    // MARK: - TranslationTaskHost

    func refreshAIService() {
        aiService = aiServiceFactory()
    }

    // MARK: - Streaming Methods

    private func translateStreaming(text: String, sourceLanguage: String, targetLanguage: String) {
        performStreamingTask { [weak self] service in
            guard let self else { return }
            let taskID = self.activeTaskID
            let stream = try await service.translateStreaming(
                text: text,
                from: sourceLanguage,
                to: targetLanguage
            )
            for await chunk in stream {
                guard !Task.isCancelled else { break }
                self.streamingText += chunk
            }
            guard !Task.isCancelled else { return }
            self.translatedText = self.streamingText
            await self.saveToHistoryIfCompleted(
                original: text,
                translated: self.streamingText,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage,
                taskID: taskID
            )
        }
    }

    private func saveToHistoryIfCompleted(
        original: String,
        translated: String,
        sourceLanguage: String,
        targetLanguage: String,
        taskID: UUID?
    ) async {
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        // await 이전에 캡처한 taskID와 비교한다. 재번역으로 새 작업이 시작되면 쓰지 않는다.
        guard let taskID, activeTaskID == taskID else { return }

        let session = TranslationSession(
            messages: [
                Message(role: .user, content: original),
                Message(role: .assistant, content: translated)
            ],
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            isFavorite: false
        )
        completedSession = session

        do {
            try await historyService.addSession(session)
        } catch {
            #if DEBUG
            print("[DEBUG] Direct translation history save failed: \(error)")
            #endif
        }
    }
}
