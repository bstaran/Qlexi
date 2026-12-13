//
//  ProviderSettingsFields.swift
//  QLexi
//

import OSLog
import SwiftUI

// MARK: - Provider Settings Fields

internal struct ProviderSettingsFields: View {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "ProviderSettingsFields"
    )

    internal let provider: AIProvider
    internal let purpose: AIUsagePurpose
    internal let isActive: Bool
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: @MainActor @Sendable (ProviderConnectionViewState, String?) -> Void

    @Environment(\.appLanguage) private var language
    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var customBaseURL = ""
    @State private var reasoningEffort = ""
    @State private var geminiThinkingConfig = ""
    @State private var showAPIKey = false
    @State private var connectionVerifier = ProviderConnectionVerifier()

    internal init(
        provider: AIProvider,
        purpose: AIUsagePurpose = .generalTranslation,
        isActive: Bool,
        onSettingsChanged: @escaping () -> Void = {},
        onConnectionStateChanged: @escaping @MainActor @Sendable (ProviderConnectionViewState, String?) -> Void = { _, _ in }
    ) {
        self.provider = provider
        self.purpose = purpose
        self.isActive = isActive
        self.onSettingsChanged = onSettingsChanged
        self.onConnectionStateChanged = onConnectionStateChanged
    }

    /// Flattened Form rows (not a nested VStack) so Configuration matches other settings sections.
    internal var body: some View {
        Group {
            apiKeyField

            modelNameField

            if provider == .ollama {
                baseURLField
            }

            if provider.supportsReasoningEffort {
                SettingsReasoningEffortRow(
                    text: $reasoningEffort,
                    parameterName: provider == .xai ? "reasoning_effort" : "reasoning.effort"
                )
            }

            if provider == .gemini {
                thinkingConfigField
            }

            saveButton
        }
        .disabled(!isActive)
        .onAppear {
            loadSettings()
        }
        .onChange(of: provider) { _, _ in
            loadSettings()
        }
        .onChange(of: purpose) { _, _ in
            loadSettings()
        }
        .onDisappear {
            connectionVerifier.cancel()
            showAPIKey = false
            apiKey = ""
        }
    }

    // MARK: - API Key Field

    private var apiKeyField: some View {
        SettingsControlRow(
            title: language.text(ko: "API 키", en: "API Key"),
            description: language.text(
                ko: "키체인에 안전하게 저장됩니다",
                en: "Stored securely in your keychain"
            )
        ) {
            SettingsSecretField(
                placeholder: language.text(ko: "API 키 입력", en: "Enter API key"),
                text: $apiKey,
                isRevealed: $showAPIKey
            )
        }
    }

    // MARK: - Model Name Field

    private var modelNameField: some View {
        SettingsControlRow(
            title: language.text(ko: "모델 이름", en: "Model Name"),
            description: language.text(
                ko: "번역 요청에 사용할 모델 식별자입니다",
                en: "Model identifier used for translation requests"
            )
        ) {
            SettingsTextField(language.text(ko: "모델 이름 입력", en: "Enter model name"), text: $modelName)
        }
    }

    // MARK: - Base URL Field

    private var baseURLField: some View {
        SettingsControlRow(
            title: "Base URL",
            description: language.text(
                ko: "Ollama 서버 주소입니다",
                en: "Address of the Ollama server"
            )
        ) {
            SettingsTextField("http://localhost:11434", text: $customBaseURL, isMonospaced: true)
        }
    }

    // MARK: - Gemini Thinking Field

    private var thinkingConfigField: some View {
        SettingsControlRow(
            title: "Thinking",
            description: language.text(
                ko: "선택 사항. off, auto, minimal/low/medium/high 또는 토큰 예산 숫자를 입력합니다",
                en: "Optional. off, auto, minimal/low/medium/high or a token budget number"
            )
        ) {
            SettingsTextField("auto", text: $geminiThinkingConfig)
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        SettingsSaveVerifyRow(
            isBusy: connectionVerifier.isBusy,
            accessibilityLabel: language.text(
                ko: "\(provider.displayName) 설정 저장",
                en: "Save \(provider.displayName) settings"
            ),
            action: saveAndCheckConnection
        )
    }

    // MARK: - Private Methods

    private func loadSettings() {
        showAPIKey = false
        let snapshot = ProviderSettingsStore.load(for: provider, purpose: purpose)
        apiKey = snapshot.apiKey
        modelName = snapshot.modelName
        customBaseURL = snapshot.customBaseURL
        reasoningEffort = snapshot.reasoningEffort
        geminiThinkingConfig = snapshot.geminiThinkingConfig
        connectionVerifier.reset(onStateChanged: onConnectionStateChanged)
    }

    private func saveAndCheckConnection() {
        connectionVerifier.cancel()
        guard saveCurrentSettings() else { return }

        ProviderSettingsStore.setConnected(false, for: provider)
        onSettingsChanged()

        connectCurrentAIProvider()
    }

    private func saveCurrentSettings() -> Bool {
        let trimmedModelName = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedModelName.isEmpty == false else {
            ProviderSettingsStore.setConnected(false, for: provider)
            connectionVerifier.reportFailure(
                ProviderSettingsErrorMessage.missingModelName,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return false
        }
        modelName = trimmedModelName

        let snapshot = ProviderSettingsSnapshot(
            provider: provider,
            purpose: purpose,
            apiKey: apiKey,
            modelName: trimmedModelName,
            customBaseURL: customBaseURL,
            options: currentProviderOptions
        )

        switch ProviderSettingsStore.save(snapshot) {
        case .success:
            return true
        case .failure(let error):
            Self.logger.error(
                "Failed to save API key securely: \(error.localizedDescription, privacy: .public)"
            )
            ProviderSettingsStore.setConnected(false, for: provider)
            connectionVerifier.reportFailure(
                ProviderSettingsErrorMessage.keychainSaveFailed,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return false
        }
    }

    private var currentProviderOptions: AIProviderOptions {
        switch provider {
        case .openai:
            return .openAI(reasoningEffort: reasoningEffort)
        case .xai:
            return .xAI(reasoningEffort: reasoningEffort)
        case .gemini:
            return .gemini(thinkingConfig: geminiThinkingConfig)
        case .claude, .ollama, .openrouter:
            return .none
        }
    }

    private func connectCurrentAIProvider() {
        let trimmedBaseURL = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        var baseURL: URL?

        if provider == .ollama, trimmedBaseURL.isEmpty == false {
            guard let parsedURL = URL(string: trimmedBaseURL) else {
                ProviderSettingsStore.setConnected(false, for: provider)
                connectionVerifier.reportFailure(
                    ProviderSettingsErrorMessage.invalidBaseURL,
                    onStateChanged: onConnectionStateChanged
                )
                onSettingsChanged()
                return
            }
            baseURL = parsedURL
        }

        let currentProvider = provider
        connectionVerifier.verify(
            provider: currentProvider,
            apiKey: apiKey,
            customBaseURL: baseURL,
            onConnectedChanged: { connected in
                ProviderSettingsStore.setConnected(connected, for: currentProvider)
                onSettingsChanged()
            },
            onStateChanged: { state, message in
                onConnectionStateChanged(state, message)
            }
        )
    }
}
