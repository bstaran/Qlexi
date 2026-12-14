//
//  AddProviderProfileSheet.swift
//  QLexi
//

import SwiftUI

// MARK: - Add Provider Profile Sheet

internal struct AddProviderProfileSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    @Binding private var selectedProviderRaw: String

    private let onProfileAdded: (AIProviderProfile, String) -> Void

    @State private var template: AIProviderTemplate = .openrouter
    @State private var name = ""
    @State private var baseURL = ""
    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var reasoningEffort = ""
    @State private var geminiThinkingConfig = ""
    @State private var openRouterRoutingMode: OpenRouterRoutingMode = .balanced
    @State private var openRouterPreferredProvidersRaw = ""
    @State private var showAPIKey = false
    @State private var didPrefillAPIKey = false
    @State private var hasEditedAPIKey = false
    @State private var errorMessage: String?
    @State private var profileID = UUID()
    @State private var createdAt = Date()

    internal init(
        selectedProviderRaw: Binding<String>,
        initialTemplate: AIProviderTemplate = .openrouter,
        onProfileAdded: @escaping (AIProviderProfile, String) -> Void
    ) {
        _selectedProviderRaw = selectedProviderRaw
        _template = State(initialValue: initialTemplate)
        self.onProfileAdded = onProfileAdded
    }

    internal var body: some View {
        VStack(spacing: 0) {
            sheetHeader

            Divider()

            Form {
                Section(language.text(ko: "템플릿", en: "Template")) {
                    templatePickerRow
                }

                Section(language.text(ko: "프로바이더 정보", en: "Provider Details")) {
                    nameField

                    if template.supportsCustomBaseURL {
                        baseURLField
                    }

                    apiKeyField

                    modelField

                    if template.supportsOpenRouterOptions {
                        routingModeField
                        preferredProvidersField
                    }

                    if template.supportsReasoningEffort {
                        SettingsReasoningEffortRow(
                            text: $reasoningEffort,
                            parameterName: template.reasoningEffortParameterName
                        )
                    }

                    if template.supportsGeminiThinking {
                        thinkingConfigField
                    }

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

            footerBar
        }
        .frame(width: 640, height: 580)
        .onAppear {
            prefillAPIKeyIfAvailable(for: template)
        }
        .onChange(of: template) { _, newTemplate in
            errorMessage = nil
            if hasEditedAPIKey == false {
                prefillAPIKeyIfAvailable(for: newTemplate)
            }
        }
        .onDisappear {
            showAPIKey = false
            apiKey = ""
        }
    }

    // MARK: - Header & Footer

    private var sheetHeader: some View {
        HStack(spacing: AppSpacing.medium) {
            Image(systemName: template.systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.textPrimary)
                .frame(width: 36, height: 36)
                .background(
                    theme.hoverOverlay,
                    in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                )

            VStack(alignment: .leading, spacing: AppSpacing.xxSmall) {
                Text(language.text(ko: "프로바이더 추가", en: "Add Provider"))
                    .font(typography.workspaceTitle)
                    .foregroundStyle(theme.textPrimary)

                Text(
                    language.text(
                        ko: "템플릿을 선택해 모델과 옵션이 지정된 API 설정을 추가합니다",
                        en: "Choose a template to add a configured API profile with its own model and options"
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

    private var footerBar: some View {
        HStack(spacing: AppSpacing.small) {
            Spacer()

            Button(language.text(ko: "취소", en: "Cancel")) {
                dismiss()
            }
            .appButtonStyle(.secondary)
            .keyboardShortcut(.cancelAction)

            Button(language.text(ko: "저장", en: "Save")) {
                saveProfile()
            }
            .appButtonStyle(.primary)
            .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, AppSpacing.large)
        .padding(.vertical, AppSpacing.medium)
        .background(theme.stageBackground)
    }

    // MARK: - Fields

    private var templatePickerRow: some View {
        SettingsControlRow(
            title: language.text(ko: "프로바이더 템플릿", en: "Provider Template"),
            description: template.description(in: language)
        ) {
            MenuPicker(
                title: language.text(ko: "프로바이더 템플릿", en: "Provider Template"),
                selection: $template,
                selectedLabel: template.displayName(in: language)
            ) {
                ForEach(AIProviderTemplate.allCases) { item in
                    Text(item.displayName(in: language)).tag(item)
                }
            }
        }
    }

    private var nameField: some View {
        SettingsControlRow(
            title: language.text(ko: "이름", en: "Name"),
            description: language.text(
                ko: "프로바이더 목록에 표시될 고유 이름입니다",
                en: "Unique name shown in the provider list"
            )
        ) {
            SettingsTextField(template.namePlaceholder(in: language), text: $name)
        }
    }

    private var baseURLField: some View {
        let description = template == .ollama
            ? language.text(
                ko: "선택 사항. 비워두면 http://localhost:11434 를 사용합니다",
                en: "Optional. Defaults to http://localhost:11434 when empty"
            )
            : language.text(
                ko: "/v1로 끝나는 API 루트 주소입니다. /chat/completions는 제외하세요",
                en: "API root ending in /v1. Do not include /chat/completions"
            )
        let placeholder = template == .ollama
            ? "http://localhost:11434"
            : "https://api.groq.com/openai/v1"

        return SettingsControlRow(title: "Base URL", description: description) {
            SettingsTextField(placeholder, text: $baseURL, isMonospaced: true)
        }
    }

    private var apiKeyField: some View {
        let description: String
        if didPrefillAPIKey {
            description = language.text(
                ko: "기존 \(template.displayName(in: language)) 설정의 API 키를 불러왔습니다. 키체인에 개별 저장됩니다",
                en: "Prefilled from an existing \(template.displayName(in: language)) profile. Stored in keychain"
            )
        } else if template.requiresAPIKey {
            description = language.text(
                ko: "키체인에 안전하게 저장됩니다",
                en: "Stored securely in your keychain"
            )
        } else {
            description = language.text(
                ko: "선택 사항. 키체인에 안전하게 저장됩니다",
                en: "Optional. Stored securely in your keychain"
            )
        }

        let binding = Binding(
            get: { apiKey },
            set: { newValue in
                apiKey = newValue
                hasEditedAPIKey = true
                didPrefillAPIKey = false
            }
        )

        return SettingsControlRow(
            title: language.text(ko: "API 키", en: "API Key"),
            description: description
        ) {
            SettingsSecretField(
                placeholder: template.apiKeyPlaceholder(in: language),
                text: binding,
                isRevealed: $showAPIKey
            )
        }
    }

    private var modelField: some View {
        SettingsControlRow(
            title: template.modelFieldTitle(in: language),
            description: template.modelFieldDescription(in: language)
        ) {
            SettingsTextField(
                template.modelPlaceholder(in: language),
                text: $modelName,
                isMonospaced: template == .openrouter
            )
        }
    }

    private var routingModeField: some View {
        SettingsControlRow(
            title: language.text(ko: "라우팅", en: "Routing"),
            description: openRouterRoutingMode.detail(in: language)
        ) {
            MenuPicker(
                title: language.text(ko: "라우팅", en: "Routing"),
                selection: $openRouterRoutingMode,
                selectedLabel: openRouterRoutingMode.displayName(in: language)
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
            SettingsTextField("groq, cerebras", text: $openRouterPreferredProvidersRaw, isMonospaced: true)
        }
    }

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

    // MARK: - Private Methods

    private func prefillAPIKeyIfAvailable(for selectedTemplate: AIProviderTemplate) {
        let existingKey = AIProviderProfileStore.latestAPIKey(for: selectedTemplate)
        apiKey = existingKey
        didPrefillAPIKey = existingKey.isEmpty == false
    }

    private func saveProfile() {
        errorMessage = nil

        let trimmedEffort = reasoningEffort.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedThinking = geminiThinkingConfig.trimmingCharacters(in: .whitespacesAndNewlines)
        let preferredProviders = OpenRouterRequestOptions.preferredProviders(
            from: openRouterPreferredProvidersRaw
        )

        let profile = AIProviderProfile(
            id: profileID,
            name: name,
            template: template,
            modelName: modelName,
            baseURL: baseURL,
            reasoningEffort: trimmedEffort.isEmpty ? nil : trimmedEffort,
            geminiThinkingConfig: trimmedThinking.isEmpty ? nil : trimmedThinking,
            openRouterRoutingMode: template.supportsOpenRouterOptions ? openRouterRoutingMode : nil,
            openRouterPreferredProviders: template.supportsOpenRouterOptions ? preferredProviders : [],
            createdAt: createdAt,
            updatedAt: Date()
        )

        do {
            try AIProviderProfileStore.upsert(profile)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        switch AIProviderProfileStore.setApiKey(apiKey, for: profile.id) {
        case .success:
            break
        case .failure:
            AIProviderProfileStore.setConnected(false, id: profile.id)
            errorMessage = ProviderSettingsErrorMessage.keychainSaveFailed
            return
        }

        let savedProfile = AIProviderProfileStore.profile(id: profile.id) ?? profile
        selectedProviderRaw = AIProviderSelection.profile(savedProfile.id).rawValue
        onProfileAdded(savedProfile, apiKey)
        dismiss()
    }
}
