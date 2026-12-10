//
//  AIServiceRefreshable.swift
//  QLexi
//

import Foundation

// MARK: - AIServiceHelper

/// AI 서비스 생성에 필요한 공통 로직을 제공합니다.
/// ChatViewModel과 DirectTranslationViewModel에서 중복되는 refreshAIService() 로직을 통합합니다.
enum AIServiceHelper {
    // MARK: - Public Methods

    /// UserDefaults에서 설정을 읽어 AI 서비스 인스턴스를 생성합니다.
    /// - Parameters:
    ///   - preferences: 프로바이더 선택을 읽을 preferences (기본값: standard)
    ///   - purpose: 일반 번역 / OCR 번역 등 사용 용도
    ///   - providerKey: preferences 대신 직접 키를 쓸 때 (레거시/테스트용)
    /// - Returns: 생성된 AI 서비스 인스턴스 또는 nil (API 키 미설정 시)
    static func createAIService(
        preferences: TranslationPreferences = TranslationPreferences(),
        purpose: AIUsagePurpose = .generalTranslation,
        providerKey: String? = nil
    ) -> (any AIService)? {
        let selection: AIProviderSelection
        if let providerKey {
            let raw = UserDefaults.standard.string(forKey: providerKey)
            selection = AIProviderSelection.parse(raw)
        } else {
            selection = preferences.apiProviderSelection(for: purpose)
        }

        switch selection {
        case .builtIn(let provider):
            let snapshot = ProviderSettingsStore.load(for: provider, purpose: purpose)
            let apiKey = snapshot.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)

            let trimmedModelName = snapshot.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
            let modelName = trimmedModelName.isEmpty ? nil : trimmedModelName

            let trimmedCustomBaseURL = snapshot.customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            let customBaseURL = trimmedCustomBaseURL.isEmpty ? nil : validateCustomBaseURL(trimmedCustomBaseURL)

            let requiresAPIKey = provider != .ollama
                && !(provider == .openai && customBaseURL != nil)
            if requiresAPIKey && apiKey.isEmpty {
                return nil
            }

            let configuration = AIServiceConfiguration(
                apiKey: apiKey,
                provider: provider,
                model: modelName,
                customBaseURL: customBaseURL,
                providerOptions: snapshot.options
            )
            return AIServiceFactory.create(configuration: configuration)

        case .custom(let id):
            guard let custom = CustomOpenAIProviderStore.provider(id: id) else {
                return nil
            }
            guard let baseURL = CustomOpenAIProviderStore.validateBaseURL(custom.baseURL) else {
                return nil
            }

            let apiKey = CustomOpenAIProviderStore.apiKey(for: id)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let modelName = custom.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !modelName.isEmpty else {
                return nil
            }

            let configuration = AIServiceConfiguration(
                apiKey: apiKey,
                provider: .openai,
                model: modelName,
                customBaseURL: baseURL,
                providerOptions: .openAI(reasoningEffort: custom.reasoningEffort)
            )
            return AIServiceFactory.create(configuration: configuration)

        case .profile(let id):
            guard let profile = AIProviderProfileStore.profile(id: id) else {
                return nil
            }
            let apiKey = AIProviderProfileStore.apiKey(for: id)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let modelName = profile.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard modelName.isEmpty == false else {
                return nil
            }
            if profile.template.requiresAPIKey && apiKey.isEmpty {
                return nil
            }
            let customBaseURL = profile.resolvedCustomBaseURL
            if profile.template.requiresBaseURL && customBaseURL == nil {
                return nil
            }

            let configuration = AIServiceConfiguration(
                apiKey: apiKey,
                provider: profile.aiProvider,
                model: modelName,
                customBaseURL: customBaseURL,
                providerOptions: profile.providerOptions
            )
            return AIServiceFactory.create(configuration: configuration)
        }
    }

    // MARK: - Private Methods

    /// Custom Base URL을 검증합니다.
    /// - Parameter urlString: 검증할 URL 문자열
    /// - Returns: 유효한 URL이면 URL 객체 반환, 그렇지 않으면 nil
    private static func validateCustomBaseURL(_ urlString: String) -> URL? {
        guard let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            return nil
        }
        return url
    }
}
