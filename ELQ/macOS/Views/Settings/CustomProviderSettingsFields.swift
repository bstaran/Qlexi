//
//  CustomProviderSettingsFields.swift
//  ELQ
//

import OSLog
import SwiftUI

// MARK: - Custom Provider Settings Fields

internal struct CustomProviderSettingsFields: View {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "CustomProviderSettingsFields"
    )

    internal let provider: CustomOpenAIProvider
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: (ProviderConnectionViewState, String?) -> Void
    internal let onProviderDeletionStarted: (UUID) -> Void
    internal let onProviderDeleted: (UUID) -> Void

    @Environment(\.typography) private var typography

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
        .alert("커스텀 Provider 삭제", isPresented: $showDeleteConfirmation) {
            Button("삭제", role: .destructive) {
                deleteProvider()
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("이 Provider를 삭제할까요? 저장된 API 키도 함께 삭제됩니다.")
        }
    }

    // MARK: - Fields

    private var nameField: some View {
        SettingsControlRow(
            title: "Name",
            description: "Name shown in the provider picker"
        ) {
            TextField("My Provider", text: $name)
                .font(typography.body)
                .elqSettingsInputField()
        }
    }

    private var apiKeyField: some View {
        SettingsControlRow(
            title: "API Key",
            description: "Optional. Stored securely in your keychain"
        ) {
            SettingsSecretField(
                placeholder: "Enter API key",
                text: $apiKey,
                isRevealed: $showAPIKey
            )
        }
    }

    private var modelNameField: some View {
        SettingsControlRow(
            title: "Model Name",
            description: "Model identifier used for translation requests"
        ) {
            SettingsTextField("Enter model name", text: $modelName)
        }
    }

    private var baseURLField: some View {
        SettingsControlRow(
            title: "Base URL",
            description: "API root ending in /v1. Do not include /chat/completions"
        ) {
            SettingsTextField("https://api.groq.com/openai/v1", text: $baseURL, isMonospaced: true)
        }
    }

    private var actionRow: some View {
        HStack(spacing: AppSpacing.medium) {
            Button("Delete Provider", role: .destructive) {
                showDeleteConfirmation = true
            }
            .buttonStyle(.bordered)
            .fixedSize()
            .disabled(connectionVerifier.isBusy)

            Spacer(minLength: AppSpacing.medium)

            SettingsSaveVerifyButton(
                isBusy: connectionVerifier.isBusy,
                accessibilityLabel: "Save custom provider settings",
                action: saveAndCheckConnection
            )
        }
        .padding(.vertical, AppSpacing.xSmall)
        .elqSettingsRowSurface()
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
            onStateChanged: onConnectionStateChanged
        )
    }

    private func deleteProvider() {
        connectionVerifier.cancel()
        onProviderDeletionStarted(provider.id)
        CustomOpenAIProviderStore.delete(id: provider.id)
        onProviderDeleted(provider.id)
    }
}
