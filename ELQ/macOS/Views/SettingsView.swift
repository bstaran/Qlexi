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
        .frame(width: 450, height: 300)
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
    @AppStorage("apiKey") private var apiKey = ""
    @AppStorage("modelName") private var modelName = "claude-sonnet-4-20250514"

    @State private var showAPIKey = false

    private var currentProvider: AIProvider {
        AIProvider(rawValue: selectedProvider) ?? .claude
    }

    private var availableModels: [String] {
        switch currentProvider {
        case .claude:
            return [
                "claude-sonnet-4-20250514",
                "claude-3-5-sonnet-20241022",
                "claude-3-5-haiku-20241022"
            ]
        case .openai:
            return [
                "gpt-4o",
                "gpt-4o-mini"
            ]
        case .gemini:
            return [
                "gemini-2.5-flash-lite"
            ]
        }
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
                Text("API 제공자 선택")
            }

            Section {
                Picker("모델", selection: $modelName) {
                    ForEach(availableModels, id: \.self) { model in
                        Text(model).tag(model)
                    }
                }
                .pickerStyle(.menu)
            } header: {
                Text("모델 선택")
            } footer: {
                Text("제공자에 따라 선택 가능한 모델이 달라집니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                HStack {
                    if showAPIKey {
                        TextField("\(currentProvider.displayName) API Key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                    } else {
                        SecureField("\(currentProvider.displayName) API Key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                    }
                    Button {
                        showAPIKey.toggle()
                    } label: {
                        Image(systemName: showAPIKey ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.borderless)
                }
            } header: {
                Text("API 키")
            } footer: {
                Text("API 키는 로컬에 안전하게 저장됩니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear {
            normalizeModelName()
        }
        .onChange(of: selectedProvider) { _, _ in
            normalizeModelName()
        }
    }

    private func normalizeModelName() {
        let trimmed = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        let models = availableModels

        guard !models.isEmpty else {
            return
        }

        if trimmed.isEmpty || !models.contains(trimmed) {
            modelName = models[0]
        } else if trimmed != modelName {
            modelName = trimmed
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
