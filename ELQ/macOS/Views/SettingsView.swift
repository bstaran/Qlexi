//
//  SettingsView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI
import ServiceManagement

// MARK: - Settings Section Component

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(GlassTheme.textTertiary)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(alignment: .leading, spacing: 12) {
                content()
            }
            .padding(20)
            .background(Color.white.opacity(0.05))
            .cornerRadius(GlassRadius.large)
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.large)
                    .stroke(GlassTheme.borderColor, lineWidth: 1)
            )
        }
    }
}

// MARK: - Settings View

struct SettingsView: View {
    private enum Tabs: String, CaseIterable, Hashable {
        case general
        case api
        case shortcuts

        var title: String {
            switch self {
            case .general: return "General"
            case .api: return "API"
            case .shortcuts: return "Shortcuts"
            }
        }

        var icon: String {
            switch self {
            case .general: return "gear"
            case .api: return "key"
            case .shortcuts: return "keyboard"
            }
        }
    }

    @State private var selectedTab: Tabs = .general

    var body: some View {
        ZStack {
            // Glow 배경 효과
            GlowBackgroundView()

            VStack(spacing: 0) {
                // 커스텀 탭 바
                customTabBar
                    .padding(.top, 20)
                    .padding(.horizontal, 24)

                // 구분선
                Rectangle()
                    .fill(GlassTheme.dividerColor)
                    .frame(height: 1)
                    .padding(.top, 16)

                // 탭 컨텐츠
                ScrollView {
                    VStack(spacing: 24) {
                        switch selectedTab {
                        case .general:
                            GeneralSettingsContentView()
                        case .api:
                            APISettingsContentView()
                        case .shortcuts:
                            ShortcutsSettingsContentView()
                        }
                    }
                    .padding(24)
                }
            }
        }
        .frame(width: 500, height: 450)
        .darkGlassBackground()
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .stroke(GlassTheme.borderColor, lineWidth: 1)
        )
    }

    private var customTabBar: some View {
        HStack(spacing: 4) {
            ForEach(Tabs.allCases, id: \.self) { tab in
                Button(action: { selectedTab = tab }) {
                    HStack(spacing: 8) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 12))
                        Text(tab.title)
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundColor(selectedTab == tab ? GlassTheme.textPrimary : GlassTheme.textSecondary)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(selectedTab == tab ? Color.white.opacity(0.1) : Color.clear)
                    .cornerRadius(GlassRadius.small)
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }
}

// MARK: - General Settings Content

struct GeneralSettingsContentView: View {
    @AppStorage("launchAtLogin") private var launchAtLogin = false

    var body: some View {
        SettingsSection(title: "시작 옵션") {
            Toggle(isOn: $launchAtLogin) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("로그인 시 자동 시작")
                        .font(.system(size: 14))
                        .foregroundColor(GlassTheme.textPrimary)
                    Text("Mac 시작 시 ELQ가 자동으로 실행됩니다")
                        .font(.system(size: 12))
                        .foregroundColor(GlassTheme.textTertiary)
                }
            }
            .toggleStyle(.switch)
            .tint(GlassTheme.primaryColor)
            .onChange(of: launchAtLogin) { _, newValue in
                setLaunchAtLogin(enabled: newValue)
            }
        }
    }

    private func setLaunchAtLogin(enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("로그인 시 자동 시작 설정 실패: \(error.localizedDescription)")
        }
    }
}

// MARK: - API Settings Content

struct APISettingsContentView: View {
    @AppStorage("apiProvider") private var selectedProvider = AIProvider.claude.rawValue
    @State private var settingsTabProvider: AIProvider = .claude

    private var currentProvider: AIProvider {
        AIProvider(rawValue: selectedProvider) ?? .claude
    }

    var body: some View {
        VStack(spacing: 24) {
            SettingsSection(title: "번역에 사용할 Provider") {
                VStack(alignment: .leading, spacing: 12) {
                    Picker("", selection: $selectedProvider) {
                        ForEach(AIProvider.allCases, id: \.rawValue) { provider in
                            Text(provider.displayName).tag(provider.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    Text("선택한 Provider를 번역에 사용합니다. 아래에서 모든 Provider 설정을 관리하세요.")
                        .font(.system(size: 12))
                        .foregroundColor(GlassTheme.textTertiary)
                }
            }

            SettingsSection(title: "Provider 세부 설정") {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("설정 관리", selection: $settingsTabProvider) {
                        ForEach(AIProvider.allCases) { provider in
                            Text(provider.displayName).tag(provider)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    ProviderSettingsSection(
                        provider: settingsTabProvider,
                        isActive: settingsTabProvider == currentProvider
                    )
                }
            }
        }
        .onAppear {
            settingsTabProvider = currentProvider
        }
        .onChange(of: selectedProvider) { _, _ in
            settingsTabProvider = currentProvider
        }
    }
}

// MARK: - Provider Settings Section

struct ProviderSettingsSection: View {
    let provider: AIProvider
    let isActive: Bool

    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var customBaseURL = ""
    @State private var showAPIKey = false
    @State private var availableModels: [String] = []
    @State private var isLoadingModels = false
    @State private var modelLoadError: String?
    @State private var modelFetchTask: Task<Void, Never>?

    private var apiKeyPlaceholder: String {
        if provider == .ollama {
            return "API Key (선택적 - 원격 서버용)"
        } else {
            return "\(provider.displayName) API Key"
        }
    }

    private var apiKeyFooter: String {
        if provider == .ollama {
            return "로컬 Ollama 사용 시 API 키를 비워두세요. API 키는 로컬에 안전하게 저장되며 제공자별로 분리됩니다."
        } else {
            return "API 키는 로컬에 안전하게 저장되며 제공자별로 분리됩니다."
        }
    }

    private var trimmedAPIKey: String {
        apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var requiresAPIKey: Bool {
        provider != .ollama
    }

    private var canFetchModels: Bool {
        if requiresAPIKey {
            return trimmedAPIKey.isEmpty == false
        }
        return true
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Group {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        if showAPIKey {
                            TextField(apiKeyPlaceholder, text: $apiKey)
                                .textFieldStyle(.roundedBorder)
                        } else {
                            SecureField(apiKeyPlaceholder, text: $apiKey)
                                .textFieldStyle(.roundedBorder)
                        }
                        Button {
                            showAPIKey.toggle()
                        } label: {
                            Image(systemName: showAPIKey ? "eye.slash" : "eye")
                        }
                        .buttonStyle(.borderless)
                    }
                    Text(apiKeyFooter)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    if canFetchModels == false {
                        Text("\(provider.displayName) API 키를 입력하면 모델 목록을 불러올 수 있습니다.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        HStack {
                            if isLoadingModels {
                                HStack(spacing: 8) {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                    Text("모델 목록 불러오는 중…")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                if availableModels.isEmpty {
                                    TextField("모델 ID", text: $modelName)
                                        .textFieldStyle(.roundedBorder)
                                } else {
                                    Picker("모델", selection: $modelName) {
                                        ForEach(availableModels, id: \.self) { model in
                                            Text(model).tag(model)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                }
                            }
                            Spacer()
                            Button("새로고침") {
                                fetchModels()
                            }
                            .buttonStyle(.link)
                            .disabled(isLoadingModels || canFetchModels == false)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("제공자에 따라 선택 가능한 모델이 달라집니다.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let modelLoadError {
                                Text(modelLoadError)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                if provider == .ollama {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("http://localhost:11434", text: $customBaseURL)
                            .textFieldStyle(.roundedBorder)
                        Text("로컬 Ollama는 기본값 사용, 원격 서버는 URL 입력")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if isActive {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("현재 번역에 사용 중")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
            }
        }
        .onAppear {
            loadProviderSettings()
        }
        .onChange(of: provider) { _, _ in
            loadProviderSettings()
        }
        .onChange(of: apiKey) { _, newValue in
            ProviderSettingsStore.setApiKey(newValue, for: provider)
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if requiresAPIKey, trimmed.isEmpty {
                clearModelListState()
            }
        }
        .onChange(of: modelName) { _, newValue in
            ProviderSettingsStore.setModelName(newValue, for: provider)
        }
        .onChange(of: customBaseURL) { _, newValue in
            ProviderSettingsStore.setCustomBaseURL(newValue, for: provider)
        }
    }

    private func loadProviderSettings() {
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        apiKey = ProviderSettingsStore.apiKey(for: provider)
        modelName = ProviderSettingsStore.modelName(for: provider) ?? ""
        customBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
        if canFetchModels {
            fetchModels()
        } else {
            clearModelListState()
        }
    }

    private func normalizeModelName() {
        let trimmed = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard availableModels.isEmpty == false else {
            if trimmed != modelName {
                modelName = trimmed
            }
            return
        }

        if trimmed.isEmpty || !availableModels.contains(trimmed) {
            modelName = availableModels[0]
        } else if trimmed != modelName {
            modelName = trimmed
        }
    }

    private func clearModelListState() {
        modelFetchTask?.cancel()
        availableModels = []
        isLoadingModels = false
        modelLoadError = nil
    }

    private func fetchModels() {
        modelFetchTask?.cancel()
        let currentProvider = provider
        let apiKeyValue = trimmedAPIKey
        let customBaseURLValue = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let customURL = customBaseURLValue.isEmpty ? nil : URL(string: customBaseURLValue)

        if currentProvider != .ollama, apiKeyValue.isEmpty {
            clearModelListState()
            return
        }

        isLoadingModels = true
        modelLoadError = nil
        availableModels = []

        if currentProvider == .ollama, customBaseURLValue.isEmpty == false, customURL == nil {
            isLoadingModels = false
            modelLoadError = "유효하지 않은 Base URL입니다."
            return
        }

        modelFetchTask = Task {
            do {
                let models = try await ModelListService.fetchModels(
                    provider: currentProvider,
                    apiKey: apiKeyValue,
                    customBaseURL: customURL
                )
                if Task.isCancelled { return }
                let uniqueModels = Array(Set(models)).sorted { lhs, rhs in
                    lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
                }
                await MainActor.run {
                    guard currentProvider == provider else { return }
                    availableModels = uniqueModels
                    isLoadingModels = false
                    normalizeModelName()
                    if availableModels.isEmpty {
                        modelLoadError = "사용 가능한 모델이 없습니다."
                    }
                }
            } catch {
                if Task.isCancelled { return }
                await MainActor.run {
                    guard currentProvider == provider else { return }
                    isLoadingModels = false
                    availableModels = []
                    modelLoadError = (error as? LocalizedError)?.errorDescription ?? "모델 목록을 불러오지 못했습니다."
                }
            }
        }
    }
}

// MARK: - Shortcuts Settings Content

struct ShortcutsSettingsContentView: View {
    var body: some View {
        VStack(spacing: 24) {
            SettingsSection(title: "글로벌 단축키") {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(HotkeyType.allCases, id: \.self) { type in
                        HotkeyRecorderView(for: type)
                    }

                    Text("글로벌 단축키는 다른 앱을 사용 중일 때도 동작합니다.")
                        .font(.system(size: 12))
                        .foregroundColor(GlassTheme.textTertiary)
                        .padding(.top, 8)
                }
            }

            SettingsSection(title: "앱 내부 단축키") {
                VStack(alignment: .leading, spacing: 12) {
                    GlassAppShortcutRow(name: "번역", shortcut: "⌘↩")
                    GlassAppShortcutRow(name: "질문하기", shortcut: "⌘⇧↩")
                    GlassAppShortcutRow(name: "대화 기록 삭제", shortcut: "⌘⌫")

                    Text("앱 내부 단축키는 ELQ 윈도우가 활성화되어 있을 때만 동작합니다.")
                        .font(.system(size: 12))
                        .foregroundColor(GlassTheme.textTertiary)
                        .padding(.top, 8)
                }
            }
        }
    }
}

/// 앱 내부 단축키 표시 행 (읽기 전용) - Glass 테마
struct GlassAppShortcutRow: View {
    let name: String
    let shortcut: String

    var body: some View {
        HStack {
            Text(name)
                .font(.system(size: 14))
                .foregroundColor(GlassTheme.textPrimary)
            Spacer()
            Text(shortcut)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.1))
                .cornerRadius(GlassRadius.small)
                .foregroundColor(GlassTheme.textSecondary)
        }
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
}
