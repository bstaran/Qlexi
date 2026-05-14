//
//  AIServiceRefreshable.swift
//  ELQ
//

import Foundation

// MARK: - AIServiceHelper

/// AI 서비스 생성에 필요한 공통 로직을 제공합니다.
/// ChatViewModel과 DirectTranslationViewModel에서 중복되는 refreshAIService() 로직을 통합합니다.
enum AIServiceHelper {
    // MARK: - Public Methods

    /// UserDefaults에서 설정을 읽어 AI 서비스 인스턴스를 생성합니다.
    /// - Parameter providerKey: UserDefaults에서 provider를 읽어올 키 (기본값: "apiProvider")
    /// - Returns: 생성된 AI 서비스 인스턴스 또는 nil (API 키 미설정 시)
    static func createAIService(providerKey: String = "apiProvider") -> (any AIService)? {
        let providerString = UserDefaults.standard.string(forKey: providerKey) ?? AIProvider.claude.rawValue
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

        let rawCodexCLIPath = ProviderSettingsStore.codexCLIPath()
        let codexCLIPath = rawCodexCLIPath.trimmingCharacters(in: .whitespacesAndNewlines)

        if provider == .codex && codexCLIPath.isEmpty {
            return nil
        }

        if provider != .ollama && provider != .codex && apiKey.isEmpty {
            return nil
        }

        let configuration = AIServiceConfiguration(
            apiKey: apiKey,
            provider: provider,
            model: modelName,
            customBaseURL: customBaseURL,
            codexCLIPath: codexCLIPath.isEmpty ? nil : codexCLIPath
        )
        return AIServiceFactory.create(configuration: configuration)
    }

    // MARK: - Private Methods

    /// Custom Base URL을 검증합니다.
    /// - Parameter urlString: 검증할 URL 문자열
    /// - Returns: 유효한 URL이면 URL 객체 반환, 그렇지 않으면 nil
    private static func validateCustomBaseURL(_ urlString: String) -> URL? {
        guard let url = URL(string: urlString),
              let scheme = url.scheme,
              ["http", "https"].contains(scheme),
              url.host != nil else {
            return nil
        }
        return url
    }
}
