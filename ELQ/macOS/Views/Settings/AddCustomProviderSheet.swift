//
//  AddCustomProviderSheet.swift
//  ELQ
//

import SwiftUI

// MARK: - Add Custom Provider Sheet

internal struct AddCustomProviderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    @Binding private var selectedProviderRaw: String

    private let onProviderAdded: (CustomOpenAIProvider, String) -> Void

    @State private var name = ""
    @State private var baseURL = ""
    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var reasoningEffort = ""
    @State private var showAPIKey = false
    @State private var errorMessage: String?
    @State private var providerID = UUID()
    @State private var createdAt = Date()

    internal init(
        selectedProviderRaw: Binding<String>,
        onProviderAdded: @escaping (CustomOpenAIProvider, String) -> Void
    ) {
        _selectedProviderRaw = selectedProviderRaw
        self.onProviderAdded = onProviderAdded
    }

    internal var body: some View {
        VStack(spacing: 0) {
            sheetHeader

            Divider()

            Form {
                Section("Provider Details") {
                    SettingsControlRow(
                        title: "Name",
                        description: "Name shown in the provider picker"
                    ) {
                        SettingsTextField("My Provider", text: $name)
                    }

                    SettingsControlRow(
                        title: "Base URL",
                        description: "API root ending in /v1. Do not include /chat/completions"
                    ) {
                        SettingsTextField(
                            "https://api.groq.com/openai/v1",
                            text: $baseURL,
                            isMonospaced: true
                        )
                    }

                    apiKeyField

                    SettingsControlRow(
                        title: "Model Name",
                        description: "Model identifier used for translation requests"
                    ) {
                        SettingsTextField("Enter model name", text: $modelName)
                    }

                    reasoningEffortField

                    if let errorMessage {
                        SettingsCalloutBanner(
                            message: errorMessage,
                            tint: theme.statusError
                        )
                        .elqSettingsRowSurface()
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .contentMargins(.horizontal, AppSpacing.large, for: .scrollContent)
            .contentMargins(.vertical, AppSpacing.small, for: .scrollContent)
            .background(theme.stageBackground)
            .tint(theme.brandPrimary)

            Divider()

            HStack(spacing: AppSpacing.small) {
                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save") {
                    saveProvider()
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.brandPrimary)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, AppSpacing.large)
            .padding(.vertical, AppSpacing.medium)
            .background(theme.stageBackground)
        }
        .frame(width: 640, height: 530)
    }

    // MARK: - Sheet Header

    private var sheetHeader: some View {
        HStack(spacing: AppSpacing.medium) {
            Image(systemName: "server.rack")
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.brandPrimary)
                .frame(width: 36, height: 36)
                .background(
                    theme.brandPrimaryMuted,
                    in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("Add Custom Provider")
                    .font(typography.workspaceTitle)
                    .foregroundStyle(theme.textPrimary)

                Text("Connect an OpenAI-compatible API endpoint")
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(.horizontal, AppSpacing.large)
        .padding(.vertical, AppSpacing.medium)
        .background(theme.stageBackground)
    }

    // MARK: - API Key Field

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

    // MARK: - Reasoning Effort Field

    private var reasoningEffortField: some View {
        SettingsControlRow(
            title: "Reasoning Effort",
            description: "Optional. Sent as reasoning.effort in the request body"
        ) {
            SettingsTextField("high", text: $reasoningEffort)
        }
    }

    // MARK: - Private Methods

    private func saveProvider() {
        let trimmedEffort = reasoningEffort.trimmingCharacters(in: .whitespacesAndNewlines)
        let provider = CustomOpenAIProvider(
            id: providerID,
            name: name,
            baseURL: baseURL,
            modelName: modelName,
            reasoningEffort: trimmedEffort.isEmpty ? nil : trimmedEffort,
            createdAt: createdAt,
            updatedAt: Date()
        )

        do {
            try CustomOpenAIProviderStore.upsert(provider)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        switch CustomOpenAIProviderStore.setApiKey(apiKey, for: provider.id) {
        case .success:
            break
        case .failure:
            CustomOpenAIProviderStore.setConnected(false, id: provider.id)
            errorMessage = "API 키를 안전하게 저장하지 못했습니다. Keychain 접근을 확인한 후 다시 시도해 주세요."
            return
        }

        guard CustomOpenAIProviderStore.validateBaseURL(baseURL) != nil else {
            errorMessage = CustomOpenAIProviderStoreError.invalidBaseURL.localizedDescription
            return
        }

        selectedProviderRaw = AIProviderSelection.custom(provider.id).rawValue
        onProviderAdded(provider, apiKey)
        dismiss()
    }
}
