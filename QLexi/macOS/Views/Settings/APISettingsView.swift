//
//  APISettingsView.swift
//  QLexi
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - API Settings View

internal struct APISettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    @AppStorage("apiProvider") private var apiProviderRaw = AIProvider.claude.rawValue
    @AppStorage("ocrApiProvider") private var ocrApiProviderRaw = AIProvider.claude.rawValue
    @AppStorage("enableiCloudSync") private var enableiCloudSync = false
    @State private var editingPurpose: AIUsagePurpose = .generalTranslation
    @State private var settingsRefreshToken = 0
    @State private var connectionState = ProviderConnectionViewState.idle
    @State private var connectionMessage: String?
    @State private var connectionTask: Task<Void, Never>?
    @State private var connectingCustomProviderID: UUID?
    @State private var customProviders: [CustomOpenAIProvider] = []
    @State private var isPresentingAddCustomProvider = false

    // MARK: - Computed Properties

    private var selectedProviderRaw: Binding<String> {
        Binding(
            get: {
                switch editingPurpose {
                case .generalTranslation:
                    return apiProviderRaw
                case .ocrTranslation:
                    return ocrApiProviderRaw
                }
            },
            set: { newValue in
                switch editingPurpose {
                case .generalTranslation:
                    apiProviderRaw = newValue
                case .ocrTranslation:
                    ocrApiProviderRaw = newValue
                }
            }
        )
    }

    private var currentSelection: AIProviderSelection {
        AIProviderSelection(rawValue: selectedProviderRaw.wrappedValue) ?? .builtIn(.claude)
    }

    private var providerDescription: String {
        switch editingPurpose {
        case .generalTranslation:
            return language.text(
                ko: "일반 번역에 사용할 AI 서비스를 선택합니다",
                en: "Choose the AI service used for general translations"
            )
        case .ocrTranslation:
            return language.text(
                ko: "OCR 번역에 사용할 AI 서비스를 선택합니다",
                en: "Choose the AI service used for OCR translations"
            )
        }
    }

    private var currentProvider: AIProvider? {
        guard case .builtIn(let provider) = currentSelection else {
            return nil
        }
        return provider
    }

    private var currentCustomProvider: CustomOpenAIProvider? {
        guard case .custom(let id) = currentSelection else {
            return nil
        }
        return customProviders.first { $0.id == id }
    }

    private var isConnected: Bool {
        _ = settingsRefreshToken
        switch currentSelection {
        case .builtIn(let provider):
            return ProviderSettingsStore.isConnected(for: provider)
        case .custom(let id):
            return CustomOpenAIProviderStore.isConnected(id: id)
        }
    }

    private var statusTitle: String {
        if connectionState.isBusy {
            return language.text(ko: "저장 중...", en: "Saving...")
        }
        if connectionState == .failed {
            return language.text(ko: "실패", en: "Failed")
        }
        if isConnected || connectionState == .connected {
            return language.text(ko: "연결됨", en: "Connected")
        }
        return language.text(ko: "연결 안 됨", en: "Not connected")
    }

    private var statusIcon: String {
        if connectionState.isBusy {
            return "arrow.triangle.2.circlepath"
        }
        if connectionState == .failed {
            return "exclamationmark.triangle.fill"
        }
        if isConnected || connectionState == .connected {
            return "checkmark.circle.fill"
        }
        return "exclamationmark.circle"
    }

    private var statusColor: Color {
        if connectionState.isBusy {
            return theme.statusWarning
        }
        if connectionState == .failed {
            return theme.statusError
        }
        if isConnected || connectionState == .connected {
            return theme.statusSuccess
        }
        return theme.textSecondary
    }

    private var statusBadgeBackground: Color {
        statusColor.opacity(0.14)
    }

    private var connectionMessageColor: Color {
        switch connectionState {
        case .failed:
            return theme.statusError
        case .connected:
            return theme.statusSuccess
        case .idle, .checking:
            return theme.textSecondary
        }
    }

    private var accessibilityStatusValue: String {
        if let connectionMessage, connectionState != .idle, connectionMessage.isEmpty == false {
            return "\(statusTitle). \(connectionMessage)"
        }
        return statusTitle
    }

    // MARK: - Body

    internal var body: some View {
        Form {
            Section {
                statusStrip
                    .qlexiSettingsRowSurface()
            }

            Section(language.text(ko: "AI 프로바이더", en: "AI Provider")) {
                SettingsControlRow(
                    title: language.text(ko: "용도", en: "Usage"),
                    description: language.text(
                        ko: "설정할 번역 경로를 선택합니다",
                        en: "Choose which translation path you are configuring"
                    )
                ) {
                    Picker("", selection: $editingPurpose) {
                        ForEach(AIUsagePurpose.allCases) { purpose in
                            Text(purpose.displayName(in: language)).tag(purpose)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .fixedSize()
                }

                SettingsControlRow(
                    title: language.text(ko: "프로바이더", en: "Provider"),
                    description: providerDescription
                ) {
                    Picker("", selection: selectedProviderRaw) {
                        ForEach(AIProvider.settingsSelectableProviders) { provider in
                            Text(provider.displayName).tag(provider.rawValue)
                        }

                        if customProviders.isEmpty == false {
                            Divider()

                            ForEach(customProviders) { provider in
                                Text(provider.name)
                                    .tag(AIProviderSelection.custom(provider.id).rawValue)
                            }
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }

                SettingsControlRow(
                    title: language.text(ko: "커스텀 프로바이더", en: "Custom Provider"),
                    description: language.text(
                        ko: "OpenAI 호환 API 엔드포인트를 연결합니다",
                        en: "Connect any OpenAI-compatible API endpoint"
                    )
                ) {
                    Button {
                        isPresentingAddCustomProvider = true
                    } label: {
                        Label(
                            language.text(ko: "커스텀 프로바이더 추가", en: "Add Custom Provider"),
                            systemImage: "plus"
                        )
                            .labelStyle(.titleAndIcon)
                    }
                    .buttonStyle(.bordered)
                    .fixedSize()
                }
            }

            Section(
                language.text(
                    ko: "\(currentSelection.displayName()) 설정",
                    en: "\(currentSelection.displayName()) Configuration"
                )
            ) {
                if let provider = currentProvider, provider == .openrouter {
                    OpenRouterSettingsFields(
                        purpose: editingPurpose,
                        isActive: true,
                        onSettingsChanged: {
                            settingsRefreshToken += 1
                        },
                        onConnectionStateChanged: { state, message in
                            connectionState = state
                            connectionMessage = message
                        }
                    )
                    .id("\(editingPurpose.rawValue)-openrouter")
                } else if let provider = currentProvider {
                    ProviderSettingsFields(
                        provider: provider,
                        purpose: editingPurpose,
                        isActive: true,
                        onSettingsChanged: {
                            settingsRefreshToken += 1
                        },
                        onConnectionStateChanged: { state, message in
                            connectionState = state
                            connectionMessage = message
                        }
                    )
                    .id("\(editingPurpose.rawValue)-\(provider.rawValue)")
                } else if let provider = currentCustomProvider {
                    CustomProviderSettingsFields(
                        provider: provider,
                        onSettingsChanged: {
                            reloadCustoms()
                            settingsRefreshToken += 1
                        },
                        onConnectionStateChanged: { state, message in
                            connectionState = state
                            connectionMessage = message
                        },
                        onProviderDeletionStarted: { id in
                            cancelConnection(for: id)
                        },
                        onProviderDeleted: { id in
                            resetDeletedCustomProvider(id)
                            reloadCustoms()
                            settingsRefreshToken += 1
                        }
                    )
                    .id("\(editingPurpose.rawValue)-custom-\(provider.id.uuidString)")
                }
            }

            Section(language.text(ko: "동기화", en: "Sync")) {
                SettingsControlRow(
                    title: language.text(ko: "iCloud 설정 동기화", en: "iCloud Settings Sync"),
                    description: language.text(
                        ko: "iCloud를 통해 기기 간 설정을 동기화합니다. 준비 중입니다.",
                        en: "Sync settings across your devices using iCloud. Coming soon."
                    )
                ) {
                    HStack(spacing: AppSpacing.small) {
                        Text(language.text(ko: "준비 중", en: "Soon"))
                            .font(typography.font(for: .metadata, weight: .medium))
                            .foregroundStyle(theme.textSecondary)
                            .padding(.horizontal, AppSpacing.small)
                            .padding(.vertical, 2)
                            .background(theme.hoverOverlay, in: Capsule())

                        Toggle("", isOn: $enableiCloudSync)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .disabled(true)
                    }
                }
                .opacity(0.68)
                // TODO: Implement actual iCloud sync logic
            }
        }
        .qlexiSettingsFormStyle()
        .animation(
            accessibilityReduceMotion ? nil : AppMotion.stateChangeAnimation,
            value: connectionState
        )
        .animation(
            accessibilityReduceMotion ? nil : AppMotion.stateChangeAnimation,
            value: selectedProviderRaw.wrappedValue
        )
        .animation(
            accessibilityReduceMotion ? nil : AppMotion.stateChangeAnimation,
            value: editingPurpose
        )
        .onAppear {
            seedOCRProviderIfNeeded()
            reloadCustoms()
            ensureSelectableProvider()
        }
        .onChange(of: apiProviderRaw) { _, _ in
            handleProviderSelectionChange()
        }
        .onChange(of: ocrApiProviderRaw) { _, _ in
            handleProviderSelectionChange()
        }
        .onChange(of: editingPurpose) { _, _ in
            cancelConnection()
            ensureSelectableProvider()
            connectionState = .idle
            connectionMessage = nil
        }
        .onDisappear {
            cancelConnection()
        }
        .sheet(isPresented: $isPresentingAddCustomProvider) {
            AddCustomProviderSheet(
                selectedProviderRaw: selectedProviderRaw,
                onProviderAdded: { provider, apiKey in
                    reloadCustoms()
                    settingsRefreshToken += 1
                    connectCustomProvider(provider, apiKey: apiKey)
                }
            )
        }
    }

    private var statusStrip: some View {
        HStack(alignment: .top, spacing: AppSpacing.medium) {
            Image(systemName: providerIcon(for: currentSelection))
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.textPrimary)
                .frame(width: 40, height: 40)
                .background(
                    theme.hoverOverlay,
                    in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                )

            VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                HStack(spacing: AppSpacing.small) {
                    Text(currentSelection.displayName())
                        .font(typography.sectionTitle)
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)

                    statusBadge
                        .fixedSize()

                    Spacer(minLength: AppSpacing.small)

                    Text(editingPurpose.displayName(in: language))
                        .font(typography.font(for: .metadata, weight: .medium))
                        .foregroundStyle(theme.textSecondary)
                        .padding(.horizontal, AppSpacing.small)
                        .padding(.vertical, 3)
                        .background(theme.hoverOverlay, in: Capsule())
                        .fixedSize()
                }

                if let connectionMessage,
                   connectionState != .idle,
                   connectionMessage.isEmpty == false {
                    Text(SettingsTextWrapping.format(connectionMessage))
                        .font(typography.supporting)
                        .foregroundStyle(connectionMessageColor)
                        .lineSpacing(2)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(SettingsTextWrapping.format(providerDescription))
                        .font(typography.supporting)
                        .foregroundStyle(theme.textSecondary)
                        .lineSpacing(2)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, AppSpacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(language.text(ko: "프로바이더 상태", en: "Provider Status"))
        .accessibilityValue(accessibilityStatusValue)
    }

    private var statusBadge: some View {
        HStack(spacing: 5) {
            if connectionState.isBusy {
                ProgressView()
                    .controlSize(.mini)
            } else {
                Image(systemName: statusIcon)
                    .font(.caption2.weight(.semibold))
            }

            Text(statusTitle)
                .font(typography.font(for: .metadata, weight: .semibold))
        }
        .foregroundStyle(statusColor)
        .padding(.horizontal, AppSpacing.small)
        .padding(.vertical, 3)
        .background(statusBadgeBackground, in: Capsule())
    }

    // MARK: - Private Methods

    private func providerIcon(for selection: AIProviderSelection) -> String {
        switch selection {
        case .builtIn(let provider):
            return [
                .claude: "brain.head.profile",
                .openai: "cpu",
                .xai: "bolt",
                .openrouter: "arrow.triangle.branch",
                .gemini: "sparkles",
                .ollama: "server.rack"
            ][provider] ?? "gearshape"
        case .custom:
            return "server.rack"
        }
    }

    private func seedOCRProviderIfNeeded() {
        if UserDefaults.standard.object(forKey: TranslationPreferences.Keys.ocrApiProvider) == nil {
            ocrApiProviderRaw = apiProviderRaw
        }
    }

    private func handleProviderSelectionChange() {
        cancelConnection()
        ensureSelectableProvider()
        connectionState = .idle
        connectionMessage = nil
    }

    private func ensureSelectableProvider() {
        switch AIProviderSelection(rawValue: selectedProviderRaw.wrappedValue) {
        case .builtIn(let provider)
            where AIProvider.settingsSelectableProviders.contains(provider):
            return
        case .custom(let id)
            where CustomOpenAIProviderStore.provider(id: id) != nil:
            return
        default:
            selectedProviderRaw.wrappedValue = AIProvider.claude.rawValue
        }
    }

    private func resetDeletedCustomProvider(_ id: UUID) {
        let customRaw = AIProviderSelection.custom(id).rawValue
        if apiProviderRaw == customRaw {
            apiProviderRaw = AIProvider.claude.rawValue
        }
        if ocrApiProviderRaw == customRaw {
            ocrApiProviderRaw = AIProvider.claude.rawValue
        }
    }

    private func reloadCustoms() {
        customProviders = CustomOpenAIProviderStore.all()
    }

    private func connectCustomProvider(_ provider: CustomOpenAIProvider, apiKey: String) {
        guard let parsedBaseURL = CustomOpenAIProviderStore.validateBaseURL(provider.baseURL) else {
            return
        }

        cancelConnection()

        let providerID = provider.id
        let expectedSelection = AIProviderSelection.custom(providerID).rawValue
        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        connectingCustomProviderID = providerID

        connectionTask = Task {
            await Task.yield()
            guard Task.isCancelled == false,
                  CustomOpenAIProviderStore.provider(id: providerID) != nil,
                  selectedProviderRaw.wrappedValue == expectedSelection else {
                return
            }

            connectionState = .checking
            connectionMessage = language.text(
                ko: "설정을 저장하고 연결을 확인하는 중...",
                en: "Saving settings and checking connection..."
            )

            let checker = AIProviderConnectionChecker()

            do {
                let result = try await checker.connect(
                    provider: .openai,
                    apiKey: trimmedAPIKey,
                    customBaseURL: parsedBaseURL
                )
                guard Task.isCancelled == false else { return }
                guard CustomOpenAIProviderStore.provider(id: providerID) != nil,
                      selectedProviderRaw.wrappedValue == expectedSelection else {
                    return
                }

                CustomOpenAIProviderStore.setConnected(true, id: providerID)
                connectionState = .connected
                connectionMessage = result.message
                settingsRefreshToken += 1
            } catch {
                guard Task.isCancelled == false else { return }
                guard CustomOpenAIProviderStore.provider(id: providerID) != nil,
                      selectedProviderRaw.wrappedValue == expectedSelection else {
                    return
                }

                CustomOpenAIProviderStore.setConnected(false, id: providerID)
                connectionState = .failed
                connectionMessage = error.localizedDescription
                settingsRefreshToken += 1
            }
        }
    }

    private func cancelConnection(for providerID: UUID? = nil) {
        guard providerID == nil || connectingCustomProviderID == providerID else {
            return
        }

        connectionTask?.cancel()
        connectionTask = nil
        connectingCustomProviderID = nil
    }
}

// MARK: - Preview

#Preview("Dark") {
    APISettingsView()
        .frame(width: 720, height: 640)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    APISettingsView()
        .frame(width: 720, height: 640)
        .withTheme()
        .preferredColorScheme(.light)
}
