import AppKit
import NaturalLanguage

/// 직접 번역 HUD 전용 경량 ViewModel
/// ChatViewModel에서 번역/스트리밍 핵심 로직만 추출
@Observable
@MainActor
final class DirectTranslationViewModel {
    // MARK: - Properties

    var translatedText: String = ""
    var streamingText: String = ""
    var isLoading: Bool = false
    var isStreaming: Bool = false
    var errorMessage: String?
    var sourceText: String = ""
    private(set) var lastResolvedSourceLanguage: String = "auto"
    private(set) var lastResolvedTargetLanguage: String = "en"

    // MARK: - Private Properties

    private let historyService: HistoryService
    private let aiServiceFactory: () -> (any AIService)?
    private let userDefaults: UserDefaults
    private var aiService: (any AIService)?
    private var currentTask: Task<Void, Never>?
    private var activeTaskID: UUID?

    private var enableStreaming: Bool {
        if userDefaults.object(forKey: "enableStreaming") == nil {
            return true
        }
        return userDefaults.bool(forKey: "enableStreaming")
    }

    private enum StorageKeys {
        static let provider = "apiProvider"
        static let sourceLanguage = "sourceLanguage"
        static let targetLanguage = "targetLanguage"
        static let directPrimaryLanguage = "directPrimaryLanguage"
        static let directSecondaryLanguage = "directSecondaryLanguage"
    }

    // MARK: - Initialization

    init(
        historyService: HistoryService = .shared,
        userDefaults: UserDefaults = .standard,
        aiServiceFactory: (() -> (any AIService)?)? = nil
    ) {
        self.historyService = historyService
        self.userDefaults = userDefaults
        self.aiServiceFactory = aiServiceFactory ?? { AIServiceHelper.createAIService() }
        refreshAIService()
    }

    // MARK: - Public Methods

    /// 텍스트를 번역합니다.
    func translate(text: String) {
        sourceText = text
        translatedText = ""
        streamingText = ""
        errorMessage = nil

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
        currentTask?.cancel()
        currentTask = nil
        activeTaskID = nil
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
        let primary = userDefaults.string(forKey: StorageKeys.directPrimaryLanguage) ?? "ko"
        let secondary = userDefaults.string(forKey: StorageKeys.directSecondaryLanguage) ?? "en"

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

    // MARK: - Private Methods

    private func refreshAIService() {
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

    private func performStreamingTask(_ operation: @escaping (any AIService) async throws -> Void) {
        refreshAIService()
        cancelRequest()

        guard let service = aiService else {
            errorMessage = "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
            return
        }

        streamingText = ""
        isStreaming = true
        isLoading = true
        errorMessage = nil

        let taskID = UUID()
        activeTaskID = taskID

        currentTask = Task { @MainActor [weak self] in
            defer {
                if self?.activeTaskID == taskID {
                    self?.isStreaming = false
                    self?.isLoading = false
                    self?.currentTask = nil
                    self?.activeTaskID = nil
                }
            }

            do {
                try await operation(service)
                try Task.checkCancellation()
            } catch is CancellationError {
                // 취소됨 - 에러 메시지 불필요
            } catch let error as AIServiceError {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = error.localizedDescription
            } catch {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
        }
    }

    private func performAsyncTask(_ operation: @escaping (any AIService) async throws -> Void) {
        refreshAIService()
        cancelRequest()

        guard let service = aiService else {
            errorMessage = "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
            return
        }

        isLoading = true
        errorMessage = nil

        let taskID = UUID()
        activeTaskID = taskID

        currentTask = Task { @MainActor [weak self] in
            defer {
                if self?.activeTaskID == taskID {
                    self?.isLoading = false
                    self?.currentTask = nil
                    self?.activeTaskID = nil
                }
            }

            do {
                try await operation(service)
            } catch is CancellationError {
                // 취소됨 - 에러 메시지 불필요
            } catch let error as AIServiceError {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = error.localizedDescription
            } catch {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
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

        do {
            try await historyService.addSession(session)
        } catch {
            #if DEBUG
            print("[DEBUG] Direct translation history save failed: \(error)")
            #endif
        }
    }
}
