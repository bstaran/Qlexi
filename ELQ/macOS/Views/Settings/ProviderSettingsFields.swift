//
//  ProviderSettingsFields.swift
//  ELQ
//

import OSLog
import SwiftUI

// MARK: - Provider Settings Fields

internal struct ProviderSettingsFields: View {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "ProviderSettingsFields"
    )

    internal let provider: AIProvider
    internal let purpose: AIUsagePurpose
    internal let isActive: Bool
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: (ProviderConnectionViewState, String?) -> Void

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
        onConnectionStateChanged: @escaping (ProviderConnectionViewState, String?) -> Void = { _, _ in }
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
                SettingsReasoningEffortRow(text: $reasoningEffort)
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
            title: "API Key",
            description: "Stored securely in your keychain"
        ) {
            SettingsSecretField(
                placeholder: "Enter API key",
                text: $apiKey,
                isRevealed: $showAPIKey
            )
        }
    }

    // MARK: - Model Name Field

    private var modelNameField: some View {
        SettingsControlRow(
            title: "Model Name",
            description: "Model identifier used for translation requests"
        ) {
            SettingsTextField("Enter model name", text: $modelName)
        }
    }

    // MARK: - Base URL Field

    private var baseURLField: some View {
        SettingsControlRow(
            title: "Base URL",
            description: "Address of the Ollama server"
        ) {
            SettingsTextField("http://localhost:11434", text: $customBaseURL, isMonospaced: true)
        }
    }

    // MARK: - Gemini Thinking Field

    private var thinkingConfigField: some View {
        SettingsControlRow(
            title: "Thinking",
            description: "Optional. off, auto, minimal/low/medium/high or a token budget number"
        ) {
            SettingsTextField("auto", text: $geminiThinkingConfig)
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        SettingsSaveVerifyRow(
            isBusy: connectionVerifier.isBusy,
            accessibilityLabel: "Save \(provider.displayName) settings",
            action: saveAndCheckConnection
        )
    }

    // MARK: - Private Methods

    private func loadSettings() {
        showAPIKey = false
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        apiKey = ProviderSettingsStore.apiKey(for: provider)
        modelName = ProviderSettingsStore.modelName(for: provider, purpose: purpose) ?? ""
        customBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
        reasoningEffort = ProviderSettingsStore.reasoningEffort(for: provider) ?? ""
        geminiThinkingConfig = ProviderSettingsStore.thinkingConfig(for: provider) ?? ""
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
        switch ProviderSettingsStore.setApiKey(apiKey, for: provider) {
        case .success:
            ProviderSettingsStore.setModelName(modelName, for: provider, purpose: purpose)

            if provider == .ollama {
                ProviderSettingsStore.setCustomBaseURL(customBaseURL, for: provider)
            }

            if provider.supportsReasoningEffort {
                ProviderSettingsStore.setReasoningEffort(reasoningEffort, for: provider)
            }

            if provider == .gemini {
                ProviderSettingsStore.setThinkingConfig(geminiThinkingConfig, for: provider)
            }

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
            onStateChanged: onConnectionStateChanged
        )
    }
}
