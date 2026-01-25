//
//  SettingsView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI
import ServiceManagement

// MARK: - Settings View

struct SettingsView: View {
    private enum Tabs: Hashable {
        case general
        case api
        case shortcuts
    }

    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gear")
                }
                .tag(Tabs.general)

            APISettingsView()
                .tabItem {
                    Label("API", systemImage: "key")
                }
                .tag(Tabs.api)

            ShortcutsSettingsView()
                .tabItem {
                    Label("Shortcuts", systemImage: "keyboard")
                }
                .tag(Tabs.shortcuts)
        }
        .frame(width: 450, height: 400)
    }
}

// MARK: - General Settings

struct GeneralSettingsView: View {
    @AppStorage("launchAtLogin") private var launchAtLogin = false

    var body: some View {
        Form {
            Section {
                Toggle("로그인 시 자동 시작", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        setLaunchAtLogin(enabled: newValue)
                    }
            } header: {
                Text("시작 옵션")
            }
        }
        .formStyle(.grouped)
        .padding()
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

// MARK: - API Settings

struct APISettingsView: View {
    @AppStorage("apiProvider") private var selectedProvider = AIProvider.claude.rawValue
    @State private var settingsTabProvider: AIProvider = .claude

    private var currentProvider: AIProvider {
        AIProvider(rawValue: selectedProvider) ?? .claude
    }

    var body: some View {
        Form {
            Section {
                Picker("API 제공자", selection: $selectedProvider) {
                    ForEach(AIProvider.allCases, id: \.rawValue) { provider in
                        Text(provider.displayName).tag(provider.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("번역에 사용할 Provider")
            } footer: {
                Text("선택한 Provider를 번역에 사용합니다. 아래에서 모든 Provider 설정을 관리하세요.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Picker("설정 관리", selection: $settingsTabProvider) {
                    ForEach(AIProvider.allCases) { provider in
                        Text(provider.displayName).tag(provider)
                    }
                }
                .pickerStyle(.segmented)

                ProviderSettingsSection(
                    provider: settingsTabProvider,
                    isActive: settingsTabProvider == currentProvider
                )
            } header: {
                HStack {
                    Image(systemName: "gear")
                    Text("Provider 세부 설정")
                }
            }
        }
        .formStyle(.grouped)
        .padding()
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

// MARK: - Shortcuts Settings

struct ShortcutsSettingsView: View {
    @State private var isRecordingMode = false

    var body: some View {
        Form {
            // 글로벌 단축키 섹션
            Section {
                ForEach(HotkeyType.allCases, id: \.self) { type in
                    HotkeyRecorderView(for: type)
                }
            } header: {
                Text("글로벌 단축키")
            } footer: {
                Text("글로벌 단축키는 다른 앱을 사용 중일 때도 동작합니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // 앱 내부 단축키 섹션 (읽기 전용)
            Section {
                AppShortcutRow(name: "번역", shortcut: "⌘↩")
                AppShortcutRow(name: "질문하기", shortcut: "⌘⇧↩")
                AppShortcutRow(name: "대화 기록 삭제", shortcut: "⌘⌫")
            } header: {
                Text("앱 내부 단축키")
            } footer: {
                Text("앱 내부 단축키는 ELQ 윈도우가 활성화되어 있을 때만 동작합니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

/// 앱 내부 단축키 표시 행 (읽기 전용)
struct AppShortcutRow: View {
    let name: String
    let shortcut: String

    var body: some View {
        HStack {
            Text(name)
            Spacer()
            Text(shortcut)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.secondary.opacity(0.2))
                .cornerRadius(6)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
}
