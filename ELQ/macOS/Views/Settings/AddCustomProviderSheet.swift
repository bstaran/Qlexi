//
//  AddCustomProviderSheet.swift
//  ELQ
//

import SwiftUI

// MARK: - Add Custom Provider Sheet

internal struct AddCustomProviderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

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
            Form {
                Section("Custom Provider") {
                    SettingsControlRow(
                        title: "Name",
                        description: "Name shown in the provider picker"
                    ) {
                        TextField("My Provider", text: $name)
                            .textFieldStyle(.roundedBorder)
                            .font(AppTypography.body)
                            .frame(minWidth: 180, maxWidth: 280)
                    }

                    SettingsControlRow(
                        title: "Base URL",
                        description: "API root ending in /v1. Do not include /chat/completions"
                    ) {
                        TextField("https://api.groq.com/openai/v1", text: $baseURL)
                            .textFieldStyle(.roundedBorder)
                            .font(AppTypography.body)
                            .frame(minWidth: 180, maxWidth: 280)
                    }

                    apiKeyField

                    SettingsControlRow(
                        title: "Model Name",
                        description: "Model identifier used for translation requests"
                    ) {
                        TextField("Enter model name", text: $modelName)
                            .textFieldStyle(.roundedBorder)
                            .font(AppTypography.body)
                            .frame(minWidth: 180, maxWidth: 280)
                    }

                    reasoningEffortField

                    if let errorMessage {
                        Text(errorMessage)
                            .font(AppTypography.supporting)
                            .foregroundStyle(theme.statusError)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save") {
                    saveProvider()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding(AppSpacing.medium)
        }
        .frame(width: 560, height: 450)
    }

    // MARK: - API Key Field

    private var apiKeyField: some View {
        SettingsControlRow(
            title: "API Key",
            description: "Optional. Stored securely in your keychain"
        ) {
            HStack(spacing: AppSpacing.small) {
                Group {
                    if showAPIKey {
                        TextField("Enter API key", text: $apiKey)
                    } else {
                        SecureField("Enter API key", text: $apiKey)
                    }
                }
                .textFieldStyle(.roundedBorder)
                .font(.body.monospaced())
                .frame(minWidth: 180, maxWidth: 280)

                Button {
                    showAPIKey.toggle()
                } label: {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(theme.textSecondary)
                .accessibilityLabel(showAPIKey ? "Hide API key" : "Show API key")
                .help(showAPIKey ? "Hide API key" : "Show API key")
            }
        }
    }

    // MARK: - Reasoning Effort Field

    private var reasoningEffortField: some View {
        SettingsControlRow(
            title: "Reasoning Effort",
            description: "Optional. Sent as reasoning.effort in the request body"
        ) {
            TextField("high", text: $reasoningEffort)
                .textFieldStyle(.roundedBorder)
                .font(AppTypography.body)
                .frame(minWidth: 180, maxWidth: 280)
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
