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
    @State private var connectingProfileID: UUID?
    @State private var profiles: [AIProviderProfile] = []
    @State private var isPresentingAddProfile = false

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
        AIProviderSelection.parse(selectedProviderRaw.wrappedValue)
    }

    private var currentProfile: AIProviderProfile? {
        guard case .profile(let id) = currentSelection else { return nil }
        return profiles.first { $0.id == id }
    }

    private var providerDescription: String {
        switch editingPurpose {
        case .generalTranslation:
            return language.text(
                ko: "일반 번역에 사용할 프로바이더를 선택합니다",
                en: "Choose the configured provider used for general translations"
            )
        case .ocrTranslation:
            return language.text(
                ko: "OCR 번역에 사용할 프로바이더를 선택합니다",
                en: "Choose the configured provider used for OCR translations"
            )
        }
    }

    private var isConnected: Bool {
        _ = settingsRefreshToken
        guard let currentProfile else { return false }
        return AIProviderProfileStore.isConnected(id: currentProfile.id)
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
        if connectionState.isBusy { return "arrow.triangle.2.circlepath" }
        if connectionState == .failed { return "exclamationmark.triangle.fill" }
        if isConnected || connectionState == .connected { return "checkmark.circle.fill" }
        return "exclamationmark.circle"
    }

    private var statusColor: Color {
        if connectionState.isBusy { return theme.statusWarning }
        if connectionState == .failed { return theme.statusError }
        if isConnected || connectionState == .connected { return theme.statusSuccess }
        return theme.textSecondary
    }

    private var connectionMessageColor: Color {
        switch connectionState {
        case .failed: return theme.statusError
        case .connected: return theme.statusSuccess
        case .idle, .checking: return theme.textSecondary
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
                usageRow
                activeProviderRow
                addProviderRow
            }

            Section(language.text(ko: "등록된 프로바이더", en: "Configured Providers")) {
                if profiles.isEmpty {
                    emptyProfilesRow
                } else {
                    ForEach(profiles) { profile in
                        profileListRow(profile)
                    }
                }
            }

            if let currentProfile {
                Section(
                    language.text(
                        ko: "\(currentProfile.name) 설정",
                        en: "\(currentProfile.name) Configuration"
                    )
                ) {
                    ProviderProfileSettingsFields(
                        profile: currentProfile,
                        onSettingsChanged: {
                            reloadProfiles()
                            settingsRefreshToken += 1
                        },
                        onConnectionStateChanged: { state, message in
                            connectionState = state
                            connectionMessage = message
                        },
                        onProfileDeletionStarted: { id in
                            cancelConnection(for: id)
                        },
                        onProfileDeleted: { id in
                            resetDeletedProfile(id)
                            reloadProfiles()
                            ensureSelectableProfile()
                            settingsRefreshToken += 1
                        }
                    )
                    .id("\(editingPurpose.rawValue)-profile-\(currentProfile.id.uuidString)")
                }
            }

            syncSection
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
            AIProviderProfileStore.migrateLegacySettingsIfNeeded()
            seedOCRProviderIfNeeded()
            reloadProfiles()
            ensureSelectableProfile()
        }
        .onChange(of: apiProviderRaw) { _, _ in
            handleProviderSelectionChange()
        }
        .onChange(of: ocrApiProviderRaw) { _, _ in
            handleProviderSelectionChange()
        }
        .onChange(of: editingPurpose) { _, _ in
            cancelConnection()
            ensureSelectableProfile()
            connectionState = .idle
            connectionMessage = nil
        }
        .onDisappear {
            cancelConnection()
        }
        .sheet(isPresented: $isPresentingAddProfile) {
            AddProviderProfileSheet(
                selectedProviderRaw: selectedProviderRaw,
                initialTemplate: currentProfile?.template ?? .openrouter,
                onProfileAdded: { profile, apiKey in
                    reloadProfiles()
                    settingsRefreshToken += 1
                    connectAddedProfile(profile, apiKey: apiKey)
                }
            )
        }
    }

    // MARK: - Sections & Rows

    private var usageRow: some View {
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
            .tint(theme.brandPrimary)
            .fixedSize()
        }
    }

    private var activeProviderRow: some View {
        SettingsControlRow(
            title: language.text(ko: "프로바이더", en: "Provider"),
            description: providerDescription
        ) {
            if profiles.isEmpty {
                Text(language.text(ko: "등록된 항목 없음", en: "None configured"))
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
            } else {
                Picker("", selection: selectedProviderRaw) {
                    ForEach(profiles) { profile in
                        Text(profile.name)
                            .tag(AIProviderSelection.profile(profile.id).rawValue)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
            }
        }
    }

    private var addProviderRow: some View {
        SettingsControlRow(
            title: language.text(ko: "새 프로바이더", en: "New Provider"),
            description: language.text(
                ko: "템플릿을 선택해 같은 프로바이더의 다른 모델이나 설정을 추가합니다",
                en: "Create another provider profile from a template with its own model and options"
            )
        ) {
            Button {
                isPresentingAddProfile = true
            } label: {
                Label(
                    language.text(ko: "템플릿으로 추가", en: "Add from Template"),
                    systemImage: "plus"
                )
                .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.bordered)
            .fixedSize()
        }
    }

    private var emptyProfilesRow: some View {
        HStack(alignment: .center, spacing: AppSpacing.medium) {
            SettingsRowLabel(
                title: language.text(ko: "등록된 프로바이더가 없습니다", en: "No providers configured"),
                description: language.text(
                    ko: "템플릿으로 프로바이더를 추가한 뒤 번역에 사용할 항목을 선택하세요",
                    en: "Add a provider from a template and select it for translation"
                )
            )

            Button {
                isPresentingAddProfile = true
            } label: {
                Label(
                    language.text(ko: "프로바이더 추가", en: "Add Provider"),
                    systemImage: "plus"
                )
                .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.brandPrimary)
            .fixedSize()
        }
        .padding(.vertical, SettingsLayout.rowVerticalPadding)
        .qlexiSettingsRowSurface()
    }

    private func profileListRow(_ profile: AIProviderProfile) -> some View {
        let profileRaw = AIProviderSelection.profile(profile.id).rawValue
        let isSelectedForCurrentPurpose = selectedProviderRaw.wrappedValue == profileRaw
        let profileConnected = AIProviderProfileStore.isConnected(id: profile.id)
        _ = settingsRefreshToken

        return Button {
            selectedProviderRaw.wrappedValue = profileRaw
        } label: {
            HStack(alignment: .center, spacing: AppSpacing.medium) {
                Image(systemName: profile.template.systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(isSelectedForCurrentPurpose ? theme.brandPrimary : theme.textSecondary)
                    .frame(width: 28, height: 28)
                    .background(
                        theme.hoverOverlay,
                        in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.name)
                        .font(
                            typography.font(
                                for: .control,
                                weight: isSelectedForCurrentPurpose ? .semibold : .medium
                            )
                        )
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)

                    Text("\(profile.template.displayName(in: language)) / \(profile.modelName)")
                        .font(typography.supporting)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: AppSpacing.small)

                if profileConnected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(theme.statusSuccess)
                }

                if isSelectedForCurrentPurpose {
                    Text(language.text(ko: "선택됨", en: "Active"))
                        .font(typography.font(for: .metadata, weight: .semibold))
                        .foregroundStyle(theme.brandPrimary)
                        .padding(.horizontal, AppSpacing.small)
                        .padding(.vertical, 2)
                        .background(theme.brandPrimary.opacity(0.14), in: Capsule())
                }
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .qlexiSettingsRowSurface()
    }

    private var syncSection: some View {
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
                        .tint(theme.brandPrimary)
                        .disabled(true)
                }
            }
            .opacity(0.68)
        }
    }

    // MARK: - Status Strip

    private var statusStrip: some View {
        HStack(alignment: .top, spacing: AppSpacing.medium) {
            Image(systemName: currentProfile?.template.systemImage ?? "slider.horizontal.3")
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.textPrimary)
                .frame(width: 40, height: 40)
                .background(
                    theme.hoverOverlay,
                    in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                )

            VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                HStack(spacing: AppSpacing.small) {
                    Text(
                        currentProfile?.name
                            ?? language.text(ko: "프로바이더 미설정", en: "No Provider Configured")
                    )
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
        .background(statusColor.opacity(0.14), in: Capsule())
    }

    // MARK: - Private Methods

    private func seedOCRProviderIfNeeded() {
        if UserDefaults.standard.object(forKey: TranslationPreferences.Keys.ocrApiProvider) == nil {
            ocrApiProviderRaw = apiProviderRaw
        }
    }

    private func handleProviderSelectionChange() {
        cancelConnection()
        ensureSelectableProfile()
        connectionState = .idle
        connectionMessage = nil
    }

    private func ensureSelectableProfile() {
        if case .profile(let id) = AIProviderSelection(rawValue: selectedProviderRaw.wrappedValue),
           profiles.contains(where: { $0.id == id }) {
            return
        }
        if let first = profiles.first {
            selectedProviderRaw.wrappedValue = AIProviderSelection.profile(first.id).rawValue
        }
    }

    private func resetDeletedProfile(_ id: UUID) {
        let deletedRaw = AIProviderSelection.profile(id).rawValue
        let fallbackRaw = AIProviderProfileStore.all()
            .first
            .map { AIProviderSelection.profile($0.id).rawValue } ?? ""

        if apiProviderRaw == deletedRaw {
            apiProviderRaw = fallbackRaw
        }
        if ocrApiProviderRaw == deletedRaw {
            ocrApiProviderRaw = fallbackRaw
        }
    }

    private func reloadProfiles() {
        profiles = AIProviderProfileStore.all()
    }

    private func connectAddedProfile(_ profile: AIProviderProfile, apiKey: String) {
        cancelConnection()

        let profileID = profile.id
        let expectedSelection = AIProviderSelection.profile(profileID).rawValue
        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        connectingProfileID = profileID

        connectionTask = Task {
            await Task.yield()
            guard Task.isCancelled == false,
                  AIProviderProfileStore.profile(id: profileID) != nil,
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
                    provider: profile.aiProvider,
                    apiKey: trimmedAPIKey,
                    customBaseURL: profile.resolvedCustomBaseURL
                )
                guard Task.isCancelled == false,
                      AIProviderProfileStore.profile(id: profileID) != nil,
                      selectedProviderRaw.wrappedValue == expectedSelection else {
                    return
                }

                AIProviderProfileStore.setConnected(true, id: profileID)
                connectionState = .connected
                connectionMessage = result.message
                settingsRefreshToken += 1
            } catch {
                guard Task.isCancelled == false,
                      AIProviderProfileStore.profile(id: profileID) != nil,
                      selectedProviderRaw.wrappedValue == expectedSelection else {
                    return
                }

                AIProviderProfileStore.setConnected(false, id: profileID)
                connectionState = .failed
                connectionMessage = error.localizedDescription
                settingsRefreshToken += 1
            }
        }
    }

    private func cancelConnection(for profileID: UUID? = nil) {
        guard profileID == nil || connectingProfileID == profileID else {
            return
        }

        connectionTask?.cancel()
        connectionTask = nil
        connectingProfileID = nil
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
