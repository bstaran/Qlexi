//
//  ProviderProfileSettingsFields.swift
//  QLexi
//

import OSLog
import SwiftUI

// MARK: - Provider Profile Settings Fields

internal struct ProviderProfileSettingsFields: View {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "ProviderProfileSettingsFields"
    )

    internal let profile: AIProviderProfile
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: @MainActor @Sendable (ProviderConnectionViewState, String?) -> Void
    internal let onProfileDeletionStarted: (UUID) -> Void
    internal let onProfileDeleted: (UUID) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    @State private var name = ""
    @State private var baseURL = ""
    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var reasoningEffort = ""
    @State private var geminiThinkingConfig = ""
    @State private var openRouterRoutingMode: OpenRouterRoutingMode = .balanced
    @State private var openRouterPreferredProvidersRaw = ""
    @State private var showAPIKey = false
    @State private var isShowingDeleteConfirmation = false
    @State private var connectionVerifier = ProviderConnectionVerifier()

    internal init(
        profile: AIProviderProfile,
        onSettingsChanged: @escaping () -> Void = {},
        onConnectionStateChanged: @escaping @MainActor @Sendable (ProviderConnectionViewState, String?) -> Void = { _, _ in },
        onProfileDeletionStarted: @escaping (UUID) -> Void = { _ in },
        onProfileDeleted: @escaping (UUID) -> Void = { _ in }
    ) {
        self.profile = profile
        self.onSettingsChanged = onSettingsChanged
        self.onConnectionStateChanged = onConnectionStateChanged
        self.onProfileDeletionStarted = onProfileDeletionStarted
        self.onProfileDeleted = onProfileDeleted
    }

    internal var body: some View {
        Group {
            templateInfoRow
            nameField

            if profile.template.supportsCustomBaseURL {
                baseURLField
            }

            apiKeyField
            modelField

            if profile.template.supportsOpenRouterOptions {
                routingModeField
                preferredProvidersField
            }

            if profile.template.supportsReasoningEffort {
                SettingsReasoningEffortRow(
                    text: $reasoningEffort,
                    parameterName: profile.template.reasoningEffortParameterName
                )
            }

            if profile.template.supportsGeminiThinking {
                thinkingConfigField
            }

            saveButton
            deleteRow
        }
        .onAppear {
            loadSettings()
        }
        .onChange(of: profile.id) { _, _ in
            loadSettings()
        }
        .onDisappear {
            connectionVerifier.cancel()
            showAPIKey = false
            apiKey = ""
        }
        .alert(
            language.text(ko: "프로바이더 삭제", en: "Delete Provider"),
            isPresented: $isShowingDeleteConfirmation
        ) {
            Button(language.text(ko: "취소", en: "Cancel"), role: .cancel) {}
            Button(language.text(ko: "삭제", en: "Delete"), role: .destructive) {
                deleteProfile()
            }
        } message: {
            Text(
                language.text(
                    ko: "'\(profile.name)' 설정과 저장된 API 키를 삭제하시겠습니까?",
                    en: "Delete '\(profile.name)' and its stored API key?"
                )
            )
        }
    }

    // MARK: - Fields

    private var templateInfoRow: some View {
        SettingsControlRow(
            title: language.text(ko: "템플릿", en: "Template"),
            description: profile.template.description(in: language)
        ) {
            Label(profile.template.displayName(in: language), systemImage: profile.template.systemImage)
                .labelStyle(.titleAndIcon)
                .font(typography.font(for: .metadata, weight: .semibold))
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, AppSpacing.small + 2)
                .padding(.vertical, 4)
                .background(theme.hoverOverlay, in: Capsule())
        }
    }

    private var nameField: some View {
        SettingsControlRow(
            title: language.text(ko: "이름", en: "Name"),
            description: language.text(
                ko: "프로바이더 목록에 표시될 이름입니다",
                en: "Name shown in the provider list"
            )
        ) {
            SettingsTextField(profile.template.namePlaceholder(in: language), text: $name)
        }
    }

    private var baseURLField: some View {
        let description = profile.template == .ollama
            ? language.text(
                ko: "선택 사항. 비워두면 http://localhost:11434 를 사용합니다",
                en: "Optional. Defaults to http://localhost:11434 when empty"
            )
            : language.text(
                ko: "/v1로 끝나는 API 루트 주소입니다. /chat/completions는 제외하세요",
                en: "API root ending in /v1. Do not include /chat/completions"
            )
        let placeholder = profile.template == .ollama
            ? "http://localhost:11434"
            : "https://api.groq.com/openai/v1"

        return SettingsControlRow(title: "Base URL", description: description) {
            SettingsTextField(placeholder, text: $baseURL, isMonospaced: true)
        }
    }

    private var apiKeyField: some View {
        let description = profile.template.requiresAPIKey
            ? language.text(
                ko: "키체인에 안전하게 저장됩니다",
                en: "Stored securely in your keychain"
            )
            : language.text(
                ko: "선택 사항. 키체인에 안전하게 저장됩니다",
                en: "Optional. Stored securely in your keychain"
            )

        return SettingsControlRow(
            title: language.text(ko: "API 키", en: "API Key"),
            description: description
        ) {
            SettingsSecretField(
                placeholder: profile.template.apiKeyPlaceholder(in: language),
                text: $apiKey,
                isRevealed: $showAPIKey
            )
        }
    }

    private var modelField: some View {
        SettingsControlRow(
            title: profile.template.modelFieldTitle(in: language),
            description: profile.template.modelFieldDescription(in: language)
        ) {
            SettingsTextField(
                profile.template.modelPlaceholder(in: language),
                text: $modelName,
                isMonospaced: profile.template == .openrouter
            )
        }
    }

    private var routingModeField: some View {
        SettingsControlRow(
            title: language.text(ko: "라우팅", en: "Routing"),
            description: openRouterRoutingMode.detail(in: language)
        ) {
            Picker("", selection: $openRouterRoutingMode) {
                ForEach(OpenRouterRoutingMode.allCases) { mode in
                    Text(mode.displayName(in: language)).tag(mode)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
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

    private var saveButton: some View {
        SettingsSaveVerifyRow(
            isBusy: connectionVerifier.isBusy,
            accessibilityLabel: language.text(
                ko: "\(profile.name) 설정 저장",
                en: "Save \(profile.name) settings"
            ),
            action: saveAndCheckConnection
        )
    }

    private var deleteRow: some View {
        SettingsControlRow(
            title: language.text(ko: "프로바이더 삭제", en: "Delete Provider"),
            description: language.text(
                ko: "이 설정과 저장된 API 키를 영구적으로 삭제합니다",
                en: "Permanently removes this profile and its stored API key"
            )
        ) {
            Button(role: .destructive) {
                isShowingDeleteConfirmation = true
            } label: {
                Text(language.text(ko: "삭제", en: "Delete"))
            }
            .buttonStyle(.bordered)
            .fixedSize()
        }
    }

    // MARK: - Private Methods

    private func loadSettings() {
        showAPIKey = false
        name = profile.name
        baseURL = profile.baseURL
        modelName = profile.modelName
        reasoningEffort = profile.reasoningEffort ?? ""
        geminiThinkingConfig = profile.geminiThinkingConfig ?? ""
        openRouterRoutingMode = profile.openRouterRoutingMode ?? .balanced
        openRouterPreferredProvidersRaw = OpenRouterRequestOptions.preferredProvidersRaw(
            from: profile.openRouterPreferredProviders
        )
        apiKey = AIProviderProfileStore.apiKey(for: profile.id)
        connectionVerifier.reset(onStateChanged: onConnectionStateChanged)
    }

    private func saveAndCheckConnection() {
        connectionVerifier.cancel()
        guard let savedProfile = saveCurrentSettings() else { return }

        AIProviderProfileStore.setConnected(false, id: savedProfile.id)
        onSettingsChanged()
        connectProfile(savedProfile)
    }

    private func saveCurrentSettings() -> AIProviderProfile? {
        let trimmedEffort = reasoningEffort.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedThinking = geminiThinkingConfig.trimmingCharacters(in: .whitespacesAndNewlines)
        let preferredProviders = OpenRouterRequestOptions.preferredProviders(
            from: openRouterPreferredProvidersRaw
        )

        var updated = profile
        updated.name = name
        updated.baseURL = baseURL
        updated.modelName = modelName
        updated.reasoningEffort = trimmedEffort.isEmpty ? nil : trimmedEffort
        updated.geminiThinkingConfig = trimmedThinking.isEmpty ? nil : trimmedThinking
        updated.openRouterRoutingMode = profile.template.supportsOpenRouterOptions ? openRouterRoutingMode : nil
        updated.openRouterPreferredProviders = profile.template.supportsOpenRouterOptions ? preferredProviders : []
        updated.updatedAt = Date()

        do {
            try AIProviderProfileStore.upsert(updated)
        } catch {
            AIProviderProfileStore.setConnected(false, id: profile.id)
            connectionVerifier.reportFailure(
                error.localizedDescription,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return nil
        }

        switch AIProviderProfileStore.setApiKey(apiKey, for: profile.id) {
        case .success:
            break
        case .failure(let error):
            Self.logger.error(
                "Failed to save profile API key: \(error.localizedDescription, privacy: .public)"
            )
            AIProviderProfileStore.setConnected(false, id: profile.id)
            connectionVerifier.reportFailure(
                ProviderSettingsErrorMessage.keychainSaveFailed,
                onStateChanged: onConnectionStateChanged
            )
            onSettingsChanged()
            return nil
        }

        let normalized = AIProviderProfileStore.profile(id: profile.id) ?? updated
        name = normalized.name
        baseURL = normalized.baseURL
        modelName = normalized.modelName
        return normalized
    }

    private func connectProfile(_ savedProfile: AIProviderProfile) {
        let profileID = savedProfile.id
        connectionVerifier.verify(
            provider: savedProfile.aiProvider,
            apiKey: apiKey,
            customBaseURL: savedProfile.resolvedCustomBaseURL,
            onConnectedChanged: { connected in
                AIProviderProfileStore.setConnected(connected, id: profileID)
                onSettingsChanged()
            },
            onStateChanged: { state, message in
                onConnectionStateChanged(state, message)
            }
        )
    }

    private func deleteProfile() {
        connectionVerifier.cancel()
        onProfileDeletionStarted(profile.id)
        AIProviderProfileStore.delete(id: profile.id)
        onProfileDeleted(profile.id)
    }
}
