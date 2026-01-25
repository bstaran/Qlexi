//
//  ChatViewModel.swift
//  ELQ
//

import Foundation
import SwiftUI

@Observable
final class ChatViewModel {
    // MARK: - Published Properties

    var messages: [Message] = []
    var inputText: String = ""
    var isLoading: Bool = false
    var errorMessage: String?

    // MARK: - Private Properties

    private var aiService: (any AIService)?
    private var currentTask: Task<Void, Never>?

    // MARK: - AppStorage Keys

    private enum StorageKeys {
        static let provider = "apiProvider"
        static let sourceLanguage = "sourceLanguage"
        static let targetLanguage = "targetLanguage"
    }

    // MARK: - Initialization

    init() {
        refreshAIService()
    }

    // MARK: - Public Methods

    /// API 설정이 변경되었을 때 AI 서비스를 새로고침합니다.
    func refreshAIService() {
        let providerString = UserDefaults.standard.string(forKey: StorageKeys.provider) ?? AIProvider.claude.rawValue
        let provider = AIProvider(rawValue: providerString) ?? .claude
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        let rawApiKey = ProviderSettingsStore.apiKey(for: provider)
        let apiKey = rawApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawModelName = ProviderSettingsStore.modelName(for: provider)
        let trimmedModelName = rawModelName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let modelName = (trimmedModelName?.isEmpty == false) ? trimmedModelName : nil
        let rawCustomBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
        let trimmedCustomBaseURL = rawCustomBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let customBaseURL = trimmedCustomBaseURL.isEmpty ? nil : validateCustomBaseURL(trimmedCustomBaseURL)

        if provider != .ollama && apiKey.isEmpty {
            aiService = nil
            return
        }

        let configuration = AIServiceConfiguration(
            apiKey: apiKey,
            provider: provider,
            model: modelName,
            customBaseURL: customBaseURL
        )
        aiService = AIServiceFactory.create(configuration: configuration)
    }

    /// 사용자가 입력한 Custom Base URL을 검증합니다.
    /// - Parameter urlString: 검증할 URL 문자열
    /// - Returns: 유효한 URL이면 URL 객체 반환, 그렇지 않으면 nil
    private func validateCustomBaseURL(_ urlString: String) -> URL? {
        guard let url = URL(string: urlString),
              let scheme = url.scheme,
              ["http", "https"].contains(scheme),
              url.host != nil else {
            return nil
        }
        return url
    }

    /// 텍스트를 번역합니다.
    /// - Parameter text: 번역할 텍스트 (nil이면 inputText 사용)
    func translate(text: String? = nil) {
        let textToTranslate = text ?? inputText
        guard !textToTranslate.isEmpty else { return }

        let rawSourceLanguage = UserDefaults.standard.string(forKey: StorageKeys.sourceLanguage) ?? "auto"
        let trimmedSourceLanguage = rawSourceLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
        let sourceLanguage = trimmedSourceLanguage.isEmpty ? "auto" : trimmedSourceLanguage

        let rawTargetLanguage = UserDefaults.standard.string(forKey: StorageKeys.targetLanguage) ?? "en"
        let trimmedTargetLanguage = rawTargetLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetLanguage = trimmedTargetLanguage.isEmpty ? "en" : trimmedTargetLanguage

        addUserMessage(textToTranslate)
        clearInput()

        performAsyncTask { [weak self] service in
            let result = try await service.translate(
                text: textToTranslate,
                from: sourceLanguage,
                to: targetLanguage
            )
            await self?.addAssistantMessage(result)
        }
    }

    /// 텍스트에 대해 질문하거나 대화를 진행합니다.
    /// - Parameter text: 질문/대화 텍스트 (nil이면 inputText 사용)
    func chat(text: String? = nil) {
        let userInput = text ?? inputText
        guard !userInput.isEmpty else { return }

        addUserMessage(userInput)
        clearInput()

        performAsyncTask { [weak self] service in
            guard let self else { return }
            let result = try await service.chat(messages: self.messages)
            await self.addAssistantMessage(result)
        }
    }

    /// 텍스트의 의미와 문법을 설명합니다.
    /// - Parameter text: 설명할 텍스트
    func explain(text: String) {
        guard !text.isEmpty else { return }

        addUserMessage(text)

        performAsyncTask { [weak self] service in
            let result = try await service.explain(text: text)
            await self?.addAssistantMessage(result)
        }
    }

    /// 대화 히스토리를 초기화합니다.
    func clearHistory() {
        cancelCurrentTask()
        messages.removeAll()
        inputText = ""
        errorMessage = nil
        isLoading = false
    }

    /// 현재 진행 중인 요청을 취소합니다.
    func cancelRequest() {
        cancelCurrentTask()
        isLoading = false
    }

    /// 에러 메시지를 지웁니다.
    func clearError() {
        errorMessage = nil
    }

    // MARK: - Private Methods

    private func addUserMessage(_ content: String) {
        let message = Message(role: .user, content: content)
        messages.append(message)
    }

    @MainActor
    private func addAssistantMessage(_ content: String) {
        let message = Message(role: .assistant, content: content)
        messages.append(message)
    }

    private func clearInput() {
        inputText = ""
    }

    private func cancelCurrentTask() {
        currentTask?.cancel()
        currentTask = nil
    }

    private func performAsyncTask(_ operation: @escaping (any AIService) async throws -> Void) {
        refreshAIService()
        cancelCurrentTask()

        guard let service = aiService else {
            errorMessage = "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
            return
        }

        isLoading = true
        errorMessage = nil

        currentTask = Task { @MainActor [weak self] in
            defer {
                self?.isLoading = false
                self?.currentTask = nil
            }

            do {
                try await operation(service)
            } catch is CancellationError {
                self?.errorMessage = "요청이 취소되었습니다."
            } catch let error as AIServiceError {
                self?.errorMessage = error.localizedDescription
            } catch {
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
        }
    }
}
