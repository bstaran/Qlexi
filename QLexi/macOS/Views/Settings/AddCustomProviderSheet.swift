//
//  AddCustomProviderSheet.swift
//  QLexi
//

import SwiftUI

// MARK: - Add Custom Provider Sheet

internal struct AddCustomProviderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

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
                Section(language.text(ko: "프로바이더 정보", en: "Provider Details")) {
                    SettingsControlRow(
                        title: language.text(ko: "이름", en: "Name"),
                        description: language.text(
                            ko: "프로바이더 목록에 표시될 이름입니다",
                            en: "Name shown in the provider picker"
                        )
                    ) {
                        SettingsTextField(language.text(ko: "내 프로바이더", en: "My Provider"), text: $name)
                    }

                    SettingsControlRow(
                        title: "Base URL",
                        description: language.text(
                            ko: "/v1로 끝나는 API 루트 주소입니다. /chat/completions는 제외하세요",
                            en: "API root ending in /v1. Do not include /chat/completions"
                        )
                    ) {
                        SettingsTextField(
                            "https://api.groq.com/openai/v1",
                            text: $baseURL,
                            isMonospaced: true
                        )
                    }

                    apiKeyField

                    SettingsControlRow(
                        title: language.text(ko: "모델 이름", en: "Model Name"),
                        description: language.text(
                            ko: "번역 요청에 사용할 모델 식별자입니다",
                            en: "Model identifier used for translation requests"
                        )
                    ) {
                        SettingsTextField(language.text(ko: "모델 이름 입력", en: "Enter model name"), text: $modelName)
                    }

                    reasoningEffortField

                    if let errorMessage {
                        SettingsCalloutBanner(
                            message: errorMessage,
                            tint: theme.statusError
                        )
                        .qlexiSettingsRowSurface()
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .contentMargins(.horizontal, AppSpacing.large, for: .scrollContent)
            .contentMargins(.vertical, AppSpacing.small, for: .scrollContent)
            .background(theme.stageBackground)

            Divider()

            HStack(spacing: AppSpacing.small) {
                Spacer()

                Button(language.text(ko: "취소", en: "Cancel")) {
                    dismiss()
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.cancelAction)

                Button(language.text(ko: "저장", en: "Save")) {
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
                .foregroundStyle(theme.textPrimary)
                .frame(width: 36, height: 36)
                .background(
                    theme.hoverOverlay,
                    in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(language.text(ko: "커스텀 프로바이더 추가", en: "Add Custom Provider"))
                    .font(typography.workspaceTitle)
                    .foregroundStyle(theme.textPrimary)

                Text(
                    language.text(
                        ko: "OpenAI 호환 API 엔드포인트를 연결합니다",
                        en: "Connect an OpenAI-compatible API endpoint"
                    )
                )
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

    // MARK: - Reasoning Effort Field

    private var reasoningEffortField: some View {
        SettingsControlRow(
            title: "Reasoning Effort",
            description: language.text(
                ko: "선택 사항. 요청 본문에 reasoning.effort 값으로 전달됩니다",
                en: "Optional. Sent as reasoning.effort in the request body"
            )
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
            errorMessage = ProviderSettingsErrorMessage.keychainSaveFailed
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
