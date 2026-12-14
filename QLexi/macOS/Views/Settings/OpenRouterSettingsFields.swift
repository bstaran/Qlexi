//
//  OpenRouterSettingsFields.swift
//  QLexi
//

import OSLog
import SwiftUI

// MARK: - OpenRouter Settings Fields

internal struct OpenRouterSettingsFields: View {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "OpenRouterSettingsFields"
    )

    internal let purpose: AIUsagePurpose
    internal let isActive: Bool
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: ProviderConnectionStateHandler

    @Environment(\.appLanguage) private var language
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
        onConnectionStateChanged: @escaping ProviderConnectionStateHandler = { _, _ in }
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
            title: language.text(ko: "API 키", en: "API Key"),
            description: language.text(
                ko: "OpenRouter 키를 키체인에 안전하게 저장합니다",
                en: "OpenRouter key from Credits. Stored in keychain"
            )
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
            title: language.text(ko: "모델 ID", en: "Model ID"),
            description: language.text(
                ko: "author/model 형식의 OpenRouter 모델 식별자입니다",
                en: "OpenRouter slug in author/model form"
            )
        ) {
            SettingsTextField("author/model", text: $modelID, isMonospaced: true)
        }
    }

    private var routingModeField: some View {
        SettingsControlRow(
            title: language.text(ko: "라우팅", en: "Routing"),
            description: routingMode.detail(in: language)
        ) {
            MenuPicker(
                title: language.text(ko: "라우팅", en: "Routing"),
                selection: $routingMode,
                selectedLabel: routingMode.displayName(in: language)
            ) {
                ForEach(OpenRouterRoutingMode.allCases) { mode in
                    Text(mode.displayName(in: language)).tag(mode)
                }
            }
        }
    }

    private var preferredProvidersField: some View {
        SettingsControlRow(
            title: language.text(ko: "선호 프로바이더", en: "Preferred Providers"),
            description: language.text(
                ko: "선택 사항. 고정할 업스트림 프로바이더를 쉼표로 구분해 입력합니다",
                en: "Optional pinned upstream slugs, comma-separated"
            )
        ) {
            SettingsTextField("groq, cerebras", text: $preferredProvidersRaw, isMonospaced: true)
        }
    }

    private var saveButton: some View {
        SettingsSaveVerifyRow(
            isBusy: connectionVerifier.isBusy,
            accessibilityLabel: language.text(ko: "OpenRouter 설정 저장", en: "Save OpenRouter settings"),
            action: saveAndCheckConnection
        )
    }

    // MARK: - Private Methods

    private func loadSettings() {
        showAPIKey = false
        let snapshot = ProviderSettingsStore.load(for: .openrouter, purpose: purpose)
        apiKey = snapshot.apiKey
        modelID = snapshot.modelName
        let options = snapshot.openRouterOptions
        routingMode = options.routingMode
        preferredProvidersRaw = OpenRouterRequestOptions.preferredProvidersRaw(
            from: options.preferredProviders
        )
        reasoningEffort = snapshot.reasoningEffort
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
        let trimmedModelID = modelID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedModelID.isEmpty == false else {
            ProviderSettingsStore.setConnected(false, for: .openrouter)
            connectionVerifier.reportFailure(
                ProviderSettingsErrorMessage.missingModelName,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return false
        }
        modelID = trimmedModelID

        let options = OpenRouterRequestOptions(
            routingMode: routingMode,
            preferredProviders: OpenRouterRequestOptions.preferredProviders(from: preferredProvidersRaw)
        )
        let snapshot = ProviderSettingsSnapshot(
            provider: .openrouter,
            purpose: purpose,
            apiKey: apiKey,
            modelName: trimmedModelID,
            options: .openRouter(options: options, reasoningEffort: reasoningEffort)
        )

        switch ProviderSettingsStore.save(snapshot) {
        case .success:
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
            onStateChanged: { state, message in
                onConnectionStateChanged(state, message)
            }
        )
    }
}
