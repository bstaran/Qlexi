//
//  CustomProviderSettingsFields.swift
//  QLexi
//

import OSLog
import SwiftUI

// MARK: - Custom Provider Settings Fields

internal struct CustomProviderSettingsFields: View {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "CustomProviderSettingsFields"
    )

    internal let provider: CustomOpenAIProvider
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: @MainActor @Sendable (ProviderConnectionViewState, String?) -> Void
    internal let onProviderDeletionStarted: (UUID) -> Void
    internal let onProviderDeleted: (UUID) -> Void

    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    @State private var name = ""
    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var baseURL = ""
    @State private var reasoningEffort = ""
    @State private var showAPIKey = false
    @State private var showDeleteConfirmation = false
    @State private var connectionVerifier = ProviderConnectionVerifier()

    internal var body: some View {
        Group {
            nameField
            apiKeyField
            modelNameField
            baseURLField
            SettingsReasoningEffortRow(text: $reasoningEffort)
            actionRow
        }
        .onAppear {
            loadSettings()
        }
        .onChange(of: provider.id) { _, _ in
            loadSettings()
        }
        .onDisappear {
            connectionVerifier.cancel()
            showAPIKey = false
            apiKey = ""
        }
        .alert(
            language.text(ko: "커스텀 프로바이더 삭제", en: "Delete Custom Provider"),
            isPresented: $showDeleteConfirmation
        ) {
            Button(language.text(ko: "삭제", en: "Delete"), role: .destructive) {
                deleteProvider()
            }
            Button(language.text(ko: "취소", en: "Cancel"), role: .cancel) {}
        } message: {
            Text(
                language.text(
                    ko: "이 프로바이더를 삭제할까요? 저장된 API 키도 함께 삭제됩니다.",
                    en: "Delete this provider? Its saved API key will also be removed."
                )
            )
        }
    }

    // MARK: - Fields

    private var nameField: some View {
        SettingsControlRow(
            title: language.text(ko: "이름", en: "Name"),
            description: language.text(
                ko: "프로바이더 목록에 표시될 이름입니다",
                en: "Name shown in the provider picker"
            )
        ) {
            TextField(language.text(ko: "내 프로바이더", en: "My Provider"), text: $name)
                .font(typography.body)
                .qlexiSettingsInputField()
        }
    }

    private var apiKeyField: some View {
        SettingsControlRow(
            title: language.text(ko: "API 키", en: "API Key"),
            description: language.text(
                ko: "선택 사항. 키체인에 안전하게 저장됩니다",
                en: "Optional. Stored securely in your keychain"
            )
        ) {
            SettingsSecretField(
                placeholder: language.text(ko: "API 키 입력", en: "Enter API key"),
                text: $apiKey,
                isRevealed: $showAPIKey
            )
        }
    }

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

    private var baseURLField: some View {
        SettingsControlRow(
            title: "Base URL",
            description: language.text(
                ko: "/v1로 끝나는 API 루트 주소입니다. /chat/completions는 제외하세요",
                en: "API root ending in /v1. Do not include /chat/completions"
            )
        ) {
            SettingsTextField("https://api.groq.com/openai/v1", text: $baseURL, isMonospaced: true)
        }
    }

    private var actionRow: some View {
        HStack(spacing: AppSpacing.medium) {
            Button(language.text(ko: "프로바이더 삭제", en: "Delete Provider"), role: .destructive) {
                showDeleteConfirmation = true
            }
            .buttonStyle(.bordered)
            .fixedSize()
            .disabled(connectionVerifier.isBusy)

            Spacer(minLength: AppSpacing.medium)

            SettingsSaveVerifyButton(
                isBusy: connectionVerifier.isBusy,
                accessibilityLabel: language.text(
                    ko: "커스텀 프로바이더 설정 저장",
                    en: "Save custom provider settings"
                ),
                action: saveAndCheckConnection
            )
        }
        .padding(.vertical, AppSpacing.xSmall)
        .qlexiSettingsRowSurface()
    }

    // MARK: - Private Methods

    private func loadSettings() {
        showAPIKey = false
        name = provider.name
        apiKey = CustomOpenAIProviderStore.apiKey(for: provider.id)
        modelName = provider.modelName
        baseURL = provider.baseURL
        reasoningEffort = provider.reasoningEffort ?? ""
        connectionVerifier.reset(onStateChanged: onConnectionStateChanged)
    }

    private func saveAndCheckConnection() {
        connectionVerifier.cancel()

        guard saveCurrentSettings() else { return }

        CustomOpenAIProviderStore.setConnected(false, id: provider.id)
        onSettingsChanged()
        connectCurrentProvider()
    }

    private func saveCurrentSettings() -> Bool {
        var updatedProvider = provider
        updatedProvider.name = name
        updatedProvider.modelName = modelName
        updatedProvider.baseURL = baseURL

        let trimmedEffort = reasoningEffort.trimmingCharacters(in: .whitespacesAndNewlines)
        updatedProvider.reasoningEffort = trimmedEffort.isEmpty ? nil : trimmedEffort
        updatedProvider.updatedAt = Date()

        do {
            try CustomOpenAIProviderStore.upsert(updatedProvider)
        } catch {
            connectionVerifier.reportFailure(
                error.localizedDescription,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return false
        }

        switch CustomOpenAIProviderStore.setApiKey(apiKey, for: provider.id) {
        case .success:
            return true
        case .failure(let error):
            Self.logger.error(
                "Failed to save API key securely: \(error.localizedDescription, privacy: .public)"
            )
            CustomOpenAIProviderStore.setConnected(false, id: provider.id)
            connectionVerifier.reportFailure(
                ProviderSettingsErrorMessage.keychainSaveFailed,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return false
        }
    }

    private func connectCurrentProvider() {
        guard let parsedBaseURL = CustomOpenAIProviderStore.validateBaseURL(baseURL) else {
            CustomOpenAIProviderStore.setConnected(false, id: provider.id)
            connectionVerifier.reportFailure(
                CustomOpenAIProviderStoreError.invalidBaseURL.localizedDescription,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return
        }

        let providerID = provider.id
        connectionVerifier.verify(
            provider: .openai,
            apiKey: apiKey,
            customBaseURL: parsedBaseURL,
            onConnectedChanged: { connected in
                CustomOpenAIProviderStore.setConnected(connected, id: providerID)
                onSettingsChanged()
            },
            onStateChanged: { state, message in
                onConnectionStateChanged(state, message)
            }
        )
    }

    private func deleteProvider() {
        connectionVerifier.cancel()
        onProviderDeletionStarted(provider.id)
        CustomOpenAIProviderStore.delete(id: provider.id)
        onProviderDeleted(provider.id)
    }
}
