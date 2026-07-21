import AppKit
import NaturalLanguage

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

    // MARK: - TranslationTaskHost

    var aiService: (any AIService)?
    var currentTask: Task<Void, Never>?
    var activeTaskID: UUID?

    // MARK: - Private Properties

    private let historyService: HistoryService
    private let aiServiceFactory: () -> (any AIService)?
    private let preferences: TranslationPreferences

    private var enableStreaming: Bool {
        preferences.enableStreaming
    }

    // MARK: - Initialization

    init(
        historyService: HistoryService = .shared,
        userDefaults: UserDefaults = .standard,
        aiServiceFactory: (() -> (any AIService)?)? = nil
    ) {
        self.historyService = historyService
        let preferences = TranslationPreferences(defaults: userDefaults)
        self.preferences = preferences
        self.aiServiceFactory = aiServiceFactory ?? {
            AIServiceHelper.createAIService(preferences: preferences)
        }
        refreshAIService()
    }

    // MARK: - Public Methods

    /// 텍스트를 번역합니다.
    func translate(text: String) {
        sourceText = text
        translatedText = ""
        streamingText = ""
        errorMessage = nil
        completedSession = nil

        let detectedCode = detectLanguage(for: text)
        let languages = resolveDirectTranslationLanguages(detectedCode: detectedCode)
        let sourceLanguage = languages.source
        let targetLanguage = languages.target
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
                    targetLanguage: targetLanguage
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
        cancelTranslationTask()
        isLoading = false
        isStreaming = false
    }

    // MARK: - Language Detection

    private func detectLanguage(for text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let language = recognizer.dominantLanguage,
              let hypotheses = recognizer.languageHypotheses(withMaximum: 1).first,
              hypotheses.value >= 0.5 else {
            return nil
        }
        return mapNLLanguageToCode(language)
    }

    private func mapNLLanguageToCode(_ language: NLLanguage) -> String? {
        switch language {
        case .korean: return "ko"
        case .english: return "en"
        case .japanese: return "ja"
        case .simplifiedChinese: return "zh-Hans"
        case .spanish: return "es"
        case .french: return "fr"
        case .german: return "de"
        default: return nil
        }
    }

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

    // MARK: - TranslationTaskHost

    func refreshAIService() {
        aiService = aiServiceFactory()
    }

    // MARK: - Streaming Methods

    private func translateStreaming(text: String, sourceLanguage: String, targetLanguage: String) {
        performStreamingTask { [weak self] service in
            guard let self else { return }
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
                targetLanguage: targetLanguage
            )
        }
    }

    private func saveToHistoryIfCompleted(
        original: String,
        translated: String,
        sourceLanguage: String,
        targetLanguage: String
    ) async {
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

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
