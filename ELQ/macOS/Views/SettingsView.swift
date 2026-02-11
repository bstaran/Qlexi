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
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    private enum Tabs: String, CaseIterable, Hashable {
        case general
        case shortcuts
        case api
        case appearance

        var title: String {
            switch self {
            case .general: return "General"
            case .shortcuts: return "Shortcuts"
            case .api: return "API"
            case .appearance: return "Appearance"
            }
        }

        var icon: String {
            switch self {
            case .general: return "gearshape"
            case .shortcuts: return "keyboard"
            case .api: return "key"
            case .appearance: return "paintpalette"
            }
        }
    }

    @State private var selectedTab: Tabs = .general

    var body: some View {
        ZStack {
            GlowBackgroundView()

            HStack(spacing: 0) {
                sidebarView

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(width: 1)

                contentArea
            }
        }
        .frame(width: 720, height: 520)
        .darkGlassBackground()
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .ignoresSafeArea()
    }

    // MARK: - Sidebar
    private var sidebarView: some View {
        VStack(alignment: .leading, spacing: 4) {
            // 신호등 버튼 영역 (titlebar safe area)
            Spacer()
                .frame(height: 52)

            Text("APPLICATION")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(theme.textPlaceholder)
                .tracking(1.5)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)

            ForEach(Tabs.allCases, id: \.self) { tab in
                SidebarMenuItem(
                    icon: tab.icon,
                    title: tab.title,
                    isSelected: selectedTab == tab
                ) {
                    selectedTab = tab
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 4) {
                Text("ELQ")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(theme.primaryColor)
                Text("AI-Powered Translator")
                    .font(.system(size: 12))
                    .foregroundColor(theme.textSecondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .frame(width: 200)
        .background(theme.buttonSecondaryBackground.opacity(0.2))
    }

    // MARK: - Content Area
    private var contentArea: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                contentHeader

                switch selectedTab {
                case .general:
                    GeneralSettingsContent()
                case .shortcuts:
                    ShortcutsSettingsContent()
                case .api:
                    APISettingsContent()
                case .appearance:
                    AppearanceSettingsContent()
                }
            }
            .padding(24)
        }
    }

    private var contentHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(selectedTab.title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(theme.textPrimary)

            Text(headerDescription)
                .font(.system(size: 13))
                .foregroundColor(theme.textPlaceholder)
        }
    }

    private var headerDescription: String {
        switch selectedTab {
        case .general: return "Configure general application settings."
        case .shortcuts: return "Configure keyboard shortcuts for quick access."
        case .api: return "Manage API providers and keys."
        case .appearance: return "Customize the look and feel."
        }
    }

}

// MARK: - Sidebar Menu Item

struct SidebarMenuItem: View {
    @Environment(\.theme) private var theme
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .frame(width: 20)

                Text(title)
                    .font(.system(size: 13, weight: .medium))

                Spacer()
            }
            .foregroundColor(isSelected ? theme.primaryColor : theme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                isSelected
                    ? theme.primaryColor.opacity(0.15)
                    : (isHovered ? theme.buttonSecondaryHover.opacity(0.5) : Color.clear)
            )
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Settings Card Component

struct SettingsCard<Content: View>: View {
    @Environment(\.theme) private var theme
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.buttonSecondaryBackground.opacity(0.3))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.borderColor, lineWidth: 1)
        )
    }
}

// MARK: - General Settings Content

struct GeneralSettingsContent: View {
    @Environment(\.theme) private var theme
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("enableStreaming") private var enableStreaming = true
    @AppStorage("directPrimaryLanguage") private var directPrimaryLanguage = "ko"
    @AppStorage("directSecondaryLanguage") private var directSecondaryLanguage = "en"

    var body: some View {
        VStack(spacing: 12) {
            SettingsCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Launch at Login")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(theme.textPrimary)
                        Text("Automatically start ELQ when you log in")
                            .font(.system(size: 12))
                            .foregroundColor(theme.textPlaceholder)
                    }

                    Spacer()

                    Toggle("", isOn: $launchAtLogin)
                        .toggleStyle(.switch)
                        .tint(theme.primaryColor)
                        .labelsHidden()
                }
            }
            .onChange(of: launchAtLogin) { _, newValue in
                setLaunchAtLogin(enabled: newValue)
            }

            SettingsCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Streaming Response")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(theme.textPrimary)
                        Text("Show translation results in real-time as they are generated")
                            .font(.system(size: 12))
                            .foregroundColor(theme.textPlaceholder)
                    }

                    Spacer()

                    Toggle("", isOn: $enableStreaming)
                        .toggleStyle(.switch)
                        .tint(theme.primaryColor)
                        .labelsHidden()
                }
            }

            SettingsCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Direct Translation")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)

                    Text("Auto-detect input language and translate between your primary and secondary languages when using shortcuts.")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)

                    VStack(spacing: 8) {
                        HStack {
                            Text("Primary Language")
                                .font(.system(size: 13))
                                .foregroundColor(theme.textSecondary)
                                .frame(width: 140, alignment: .leading)

                            Picker("", selection: $directPrimaryLanguage) {
                                ForEach(LanguageConstants.directTranslationOptions) { option in
                                    Text(option.label).tag(option.id)
                                }
                            }
                            .labelsHidden()
                        }

                        HStack {
                            Text("Secondary Language")
                                .font(.system(size: 13))
                                .foregroundColor(theme.textSecondary)
                                .frame(width: 140, alignment: .leading)

                            Picker("", selection: $directSecondaryLanguage) {
                                ForEach(LanguageConstants.directTranslationOptions) { option in
                                    Text(option.label).tag(option.id)
                                }
                            }
                            .labelsHidden()
                        }
                    }
                }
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
            #if DEBUG
            print("[DEBUG] Failed to set launch at login: \(error.localizedDescription)")
            #endif
        }
    }
}

// MARK: - Shortcuts Settings Content

struct ShortcutsSettingsContent: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 12) {
            ForEach(HotkeyType.allCases, id: \.self) { type in
                StitchShortcutRow(hotkeyType: type)
            }

            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                    .font(.system(size: 14))
                Text("Click a shortcut field to record a new key combination.")
                    .font(.system(size: 11))
            }
            .foregroundColor(theme.textPlaceholder)
            .padding(.top, 16)
        }
    }
}

// MARK: - Stitch Shortcut Row

struct StitchShortcutRow: View {
    @Environment(\.theme) private var theme
    let hotkeyType: HotkeyType

    @State private var isRecording = false

    var body: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(hotkeyType.displayName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text(hotkeyType.description)
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }

                Spacer()

                ShortcutRecorderView(hotkeyType: hotkeyType, isActive: $isRecording)
            }
        }
    }
}

// MARK: - Shortcut Recorder View

struct ShortcutRecorderView: View {
    @Environment(\.theme) private var theme
    let hotkeyType: HotkeyType
    @Binding var isActive: Bool

    @State private var displayText: String = ""

    var body: some View {
        HStack(spacing: 4) {
            if displayText.isEmpty {
                Text("Click to record")
                    .font(.system(size: 11))
                    .foregroundColor(theme.textPlaceholder)
            } else {
                ForEach(Array(displayText.components(separatedBy: "")), id: \.self) { key in
                    if !key.isEmpty {
                        KeyTag(key: key)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minWidth: 120)
        .background(theme.inputBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(
                    isActive ? theme.primaryColor : theme.borderColor,
                    lineWidth: 1
                )
        )
        .shadow(color: isActive ? theme.primaryColor.opacity(0.3) : .clear, radius: 4)
        .onAppear {
            loadCurrentShortcut()
        }
        .onTapGesture {
            isActive.toggle()
        }
    }

    private func loadCurrentShortcut() {
        let key = hotkeyType.userDefaultsKey
        if let data = UserDefaults.standard.data(forKey: key),
           let hotkey = try? JSONDecoder().decode(HotkeyData.self, from: data) {
            displayText = hotkey.displayString
        } else {
            displayText = hotkeyType.defaultHotkey.displayString
        }
    }
}

// MARK: - Key Tag

struct KeyTag: View {
    @Environment(\.theme) private var theme
    let key: String

    var body: some View {
        Text(key)
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .foregroundColor(theme.textPrimary.opacity(0.9))
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(theme.buttonSecondaryBackground)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
    }
}

// MARK: - API Settings Content

struct APISettingsContent: View {
    @Environment(\.theme) private var theme
    @AppStorage("apiProvider") private var selectedProvider = AIProvider.claude.rawValue
    @State private var settingsTabProvider: AIProvider = .claude

    private var currentProvider: AIProvider {
        AIProvider(rawValue: selectedProvider) ?? .claude
    }

    var body: some View {
        VStack(spacing: 16) {
            SettingsCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Translation Provider")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)

                    Picker("", selection: $selectedProvider) {
                        ForEach(AIProvider.allCases, id: \.rawValue) { provider in
                            Text(provider.displayName).tag(provider.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    Text("Select the AI provider for translations.")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }
            }

            SettingsCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Provider Settings")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)

                    Picker("", selection: $settingsTabProvider) {
                        ForEach(AIProvider.allCases) { provider in
                            Text(provider.displayName).tag(provider)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    ProviderSettingsFields(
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

// MARK: - Provider Settings Fields

struct ProviderSettingsFields: View {
    @Environment(\.theme) private var theme
    let provider: AIProvider
    let isActive: Bool

    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var customBaseURL = ""
    @State private var showAPIKey = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if showAPIKey {
                    TextField(apiKeyPlaceholder, text: $apiKey)
                        .textFieldStyle(.plain)
                        .padding(10)
                        .background(theme.inputBackground)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(theme.borderColor, lineWidth: 1)
                        )
                } else {
                    SecureField(apiKeyPlaceholder, text: $apiKey)
                        .textFieldStyle(.plain)
                        .padding(10)
                        .background(theme.inputBackground)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(theme.borderColor, lineWidth: 1)
                        )
                }

                Button(action: { showAPIKey.toggle() }) {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                        .foregroundColor(theme.textSecondary)
                }
                .buttonStyle(.plain)
            }

            TextField("Model ID", text: $modelName)
                .textFieldStyle(.plain)
                .padding(10)
                .background(theme.inputBackground)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(theme.borderColor, lineWidth: 1)
                )

            if provider == .ollama {
                TextField("http://localhost:11434", text: $customBaseURL)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(theme.inputBackground)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(theme.borderColor, lineWidth: 1)
                    )
            }

            if isActive {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Currently active for translations")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textSecondary)
                }
            }
        }
        .onAppear { loadSettings() }
        .onChange(of: provider) { _, _ in loadSettings() }
        .onChange(of: apiKey) { _, newValue in
            ProviderSettingsStore.setApiKey(newValue, for: provider)
        }
        .onChange(of: modelName) { _, newValue in
            ProviderSettingsStore.setModelName(newValue, for: provider)
        }
        .onChange(of: customBaseURL) { _, newValue in
            ProviderSettingsStore.setCustomBaseURL(newValue, for: provider)
        }
    }

    private var apiKeyPlaceholder: String {
        provider == .ollama ? "API Key (optional)" : "\(provider.displayName) API Key"
    }

    private func loadSettings() {
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        apiKey = ProviderSettingsStore.apiKey(for: provider)
        modelName = ProviderSettingsStore.modelName(for: provider) ?? ""
        customBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
    }
}

// MARK: - Appearance Settings Content


// MARK: - Theme Mode Card

private struct ThemeModeCard: View {
    let mode: AppThemeMode
    let isSelected: Bool
    let theme: AnyThemeColors
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? theme.primaryColor.opacity(0.15) : theme.buttonSecondaryBackground)
                        .frame(width: 48, height: 36)

                    Image(systemName: mode.icon)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(isSelected ? theme.primaryColor : theme.textSecondary)
                }

                Text(mode.displayName)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(isSelected ? theme.primaryColor : theme.textSecondary)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? theme.primaryColor.opacity(0.08) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? theme.primaryColor.opacity(0.3) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct AppearanceSettingsContent: View {
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("appThemeMode") private var appThemeMode = AppThemeMode.system.rawValue

    private var currentMode: AppThemeMode {
        AppThemeMode(rawValue: appThemeMode) ?? .system
    }

    var body: some View {
        VStack(spacing: 12) {
            SettingsCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Theme")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)

                    HStack(spacing: 8) {
                        ForEach(AppThemeMode.allCases, id: \.self) { mode in
                            ThemeModeCard(
                                mode: mode,
                                isSelected: currentMode == mode,
                                theme: theme
                            ) {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    appThemeMode = mode.rawValue
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview("Dark") {
    SettingsView()
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    SettingsView()
        .withTheme()
        .preferredColorScheme(.light)
}
