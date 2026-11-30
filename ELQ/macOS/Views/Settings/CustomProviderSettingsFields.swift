//
//  CustomProviderSettingsFields.swift
//  ELQ
//

import OSLog
import SwiftUI

// MARK: - Custom Provider Settings Fields

internal struct CustomProviderSettingsFields: View {
    @Environment(\.theme) private var theme

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "CustomProviderSettingsFields"
    )

    internal let provider: CustomOpenAIProvider
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: (ProviderConnectionViewState, String?) -> Void
    internal let onProviderDeletionStarted: (UUID) -> Void
    internal let onProviderDeleted: (UUID) -> Void

    @State private var name = ""
    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var baseURL = ""
    @State private var reasoningEffort = ""
    @State private var connectionState = ProviderConnectionViewState.idle
    @State private var connectionTask: Task<Void, Never>?
    @State private var showAPIKey = false
    @State private var showDeleteConfirmation = false

    internal var body: some View {
        Group {
            nameField
            apiKeyField
            modelNameField
            baseURLField
            reasoningEffortField
            actionRow
        }
        .onAppear {
            loadSettings()
        }
        .onChange(of: provider.id) { _, _ in
            loadSettings()
        }
        .onDisappear {
            connectionTask?.cancel()
            connectionTask = nil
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
                .font(AppTypography.body)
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

    private var reasoningEffortField: some View {
        SettingsControlRow(
            title: "Reasoning Effort",
            description: "Optional. Sent as reasoning.effort in the request body"
        ) {
            SettingsTextField("high", text: $reasoningEffort)
        }
    }

    private var actionRow: some View {
        HStack(spacing: AppSpacing.medium) {
            Button("Delete Provider", role: .destructive) {
                showDeleteConfirmation = true
            }
            .buttonStyle(.bordered)
            .fixedSize()
            .disabled(connectionState.isBusy)

            Spacer(minLength: AppSpacing.medium)

            Button {
                saveAndCheckConnection()
            } label: {
                if connectionState.isBusy {
                    HStack(spacing: AppSpacing.small) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Saving...")
                    }
                } else {
                    Text("Save & Verify")
                }
            }
            .disabled(connectionState.isBusy)
            .buttonStyle(.borderedProminent)
            .fixedSize()
            .layoutPriority(1)
            .accessibilityLabel("Save custom provider settings")
        }
        .padding(.vertical, AppSpacing.xSmall)
        .elqSettingsRowSurface()
    }

    // MARK: - Private Methods

    private func loadSettings() {
        connectionTask?.cancel()
        connectionTask = nil
        showAPIKey = false
        name = provider.name
        apiKey = CustomOpenAIProviderStore.apiKey(for: provider.id)
        modelName = provider.modelName
        baseURL = provider.baseURL
        reasoningEffort = provider.reasoningEffort ?? ""
        connectionState = .idle
        onConnectionStateChanged(.idle, nil)
    }

    private func saveAndCheckConnection() {
        connectionTask?.cancel()
        connectionTask = nil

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
            connectionState = .failed
            onConnectionStateChanged(connectionState, error.localizedDescription)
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
            connectionState = .failed
            onConnectionStateChanged(
                connectionState,
                "API 키를 안전하게 저장하지 못했습니다. Keychain 접근을 확인한 후 다시 시도해 주세요."
            )
            onSettingsChanged()
            return false
        }
    }

    private func connectCurrentProvider() {
        guard let parsedBaseURL = CustomOpenAIProviderStore.validateBaseURL(baseURL) else {
            CustomOpenAIProviderStore.setConnected(false, id: provider.id)
            connectionState = .failed
            onConnectionStateChanged(connectionState, CustomOpenAIProviderStoreError.invalidBaseURL.localizedDescription)
            onSettingsChanged()
            return
        }

        connectionState = .checking
        onConnectionStateChanged(connectionState, "Saving settings and checking connection...")

        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let providerID = provider.id

        connectionTask = Task {
            let checker = AIProviderConnectionChecker()

            do {
                let result = try await checker.connect(
                    provider: .openai,
                    apiKey: trimmedAPIKey,
                    customBaseURL: parsedBaseURL
                )
                guard Task.isCancelled == false else { return }

                CustomOpenAIProviderStore.setConnected(true, id: providerID)
                connectionState = .connected
                onConnectionStateChanged(connectionState, result.message)
                onSettingsChanged()
            } catch {
                guard Task.isCancelled == false else { return }

                CustomOpenAIProviderStore.setConnected(false, id: providerID)
                connectionState = .failed
                onConnectionStateChanged(connectionState, error.localizedDescription)
                onSettingsChanged()
            }
        }
    }

    private func deleteProvider() {
        connectionTask?.cancel()
        connectionTask = nil
        onProviderDeletionStarted(provider.id)
        CustomOpenAIProviderStore.delete(id: provider.id)
        onProviderDeleted(provider.id)
    }
}
