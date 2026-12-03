//
//  OpenRouterSettingsFields.swift
//  ELQ
//

import OSLog
import SwiftUI

// MARK: - OpenRouter Settings Fields

internal struct OpenRouterSettingsFields: View {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "OpenRouterSettingsFields"
    )

    internal let purpose: AIUsagePurpose
    internal let isActive: Bool
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: (ProviderConnectionViewState, String?) -> Void

    @State private var apiKey = ""
    @State private var modelID = ""
    @State private var routingMode: OpenRouterRoutingMode = .balanced
    @State private var preferredProvidersRaw = ""
    @State private var reasoningEffort = ""
    @State private var showAPIKey = false
    @State private var connectionVerifier = ProviderConnectionVerifier()

    internal init(
        purpose: AIUsagePurpose = .generalTranslation,
        isActive: Bool,
        onSettingsChanged: @escaping () -> Void = {},
        onConnectionStateChanged: @escaping (ProviderConnectionViewState, String?) -> Void = { _, _ in }
    ) {
        self.purpose = purpose
        self.isActive = isActive
        self.onSettingsChanged = onSettingsChanged
        self.onConnectionStateChanged = onConnectionStateChanged
    }

    internal var body: some View {
        Group {
            apiKeyField
            modelIDField
            routingModeField
            preferredProvidersField
            SettingsReasoningEffortRow(text: $reasoningEffort)
            saveButton
        }
        .disabled(!isActive)
        .onAppear {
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

    // MARK: - Fields

    private var apiKeyField: some View {
        SettingsControlRow(
            title: "API Key",
            description: "OpenRouter key from Credits. Stored in keychain"
        ) {
            SettingsSecretField(
                placeholder: "sk-or-...",
                text: $apiKey,
                isRevealed: $showAPIKey
            )
        }
    }

    private var modelIDField: some View {
        SettingsControlRow(
            title: "Model ID",
            description: "OpenRouter slug in author/model form"
        ) {
            SettingsTextField("author/model", text: $modelID, isMonospaced: true)
        }
    }

    private var routingModeField: some View {
        SettingsControlRow(
            title: "Routing",
            description: routingMode.detail
        ) {
            Picker("", selection: $routingMode) {
                ForEach(OpenRouterRoutingMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
        }
    }

    private var preferredProvidersField: some View {
        SettingsControlRow(
            title: "Preferred Providers",
            description: "Optional pinned upstream slugs, comma-separated"
        ) {
            SettingsTextField("groq, cerebras", text: $preferredProvidersRaw, isMonospaced: true)
        }
    }

    private var saveButton: some View {
        SettingsSaveVerifyRow(
            isBusy: connectionVerifier.isBusy,
            accessibilityLabel: "Save OpenRouter settings",
            action: saveAndCheckConnection
        )
    }

    // MARK: - Private Methods

    private func loadSettings() {
        showAPIKey = false
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: .openrouter)
        apiKey = ProviderSettingsStore.apiKey(for: .openrouter)
        modelID = ProviderSettingsStore.modelName(for: .openrouter, purpose: purpose) ?? ""
        routingMode = ProviderSettingsStore.openRouterRoutingMode()
        preferredProvidersRaw = OpenRouterRequestOptions.preferredProvidersRaw(
            from: ProviderSettingsStore.openRouterPreferredProviders()
        )
        reasoningEffort = ProviderSettingsStore.reasoningEffort(for: .openrouter) ?? ""
        connectionVerifier.reset(onStateChanged: onConnectionStateChanged)
    }

    private func saveAndCheckConnection() {
        connectionVerifier.cancel()
        guard saveCurrentSettings() else { return }

        ProviderSettingsStore.setConnected(false, for: .openrouter)
        onSettingsChanged()
        connectOpenRouter()
    }

    private func saveCurrentSettings() -> Bool {
        switch ProviderSettingsStore.setApiKey(apiKey, for: .openrouter) {
        case .success:
            ProviderSettingsStore.setModelName(modelID, for: .openrouter, purpose: purpose)
            ProviderSettingsStore.setOpenRouterRoutingMode(routingMode)
            ProviderSettingsStore.setOpenRouterPreferredProviders(
                OpenRouterRequestOptions.preferredProviders(from: preferredProvidersRaw)
            )
            ProviderSettingsStore.setReasoningEffort(reasoningEffort, for: .openrouter)
            return true
        case .failure(let error):
            Self.logger.error(
                "Failed to save OpenRouter API key: \(error.localizedDescription, privacy: .public)"
            )
            ProviderSettingsStore.setConnected(false, for: .openrouter)
            connectionVerifier.reportFailure(
                ProviderSettingsErrorMessage.keychainSaveFailed,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return false
        }
    }

    private func connectOpenRouter() {
        connectionVerifier.verify(
            provider: .openrouter,
            apiKey: apiKey,
            onConnectedChanged: { connected in
                ProviderSettingsStore.setConnected(connected, for: .openrouter)
                onSettingsChanged()
            },
            onStateChanged: onConnectionStateChanged
        )
    }
}
