//
//  GeneralSettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import ServiceManagement
import SwiftUI

// MARK: - General Settings View

struct GeneralSettingsView: View {
    @Environment(\.theme) private var theme

    var navigateToShortcuts: () -> Void

    // MARK: - AppStorage Properties

    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("showInMenuBar") private var showInMenuBar = true
    @AppStorage("enableStreaming") private var enableStreaming = true
    @AppStorage("autoTranslateClipboard") private var autoTranslateClipboard = false
    @AppStorage("directPrimaryLanguage") private var directPrimaryLanguage = "ko"
    @AppStorage("directSecondaryLanguage") private var directSecondaryLanguage = "en"
    @AppStorage("appThemeMode") private var appThemeMode = AppThemeMode.system.rawValue

    // MARK: - Computed Properties

    private var shortcutDisplayText: String {
        HotkeyService.shared.displayString(for: .activateApp)
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            launchSection
            menuBarSection
            streamingSection
            clipboardSection
            shortcutSection
            directTranslationSection
            themeSection
            footerSection
        }
    }

    // MARK: - Launch at Login

    private var launchSection: some View {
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
                    .onChange(of: launchAtLogin) { _, newValue in
                        setLaunchAtLogin(enabled: newValue)
                    }
            }
        }
    }

    // MARK: - Show in Menu Bar

    private var menuBarSection: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Show in Menu Bar")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text("Show ELQ icon in the menu bar")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }
                Spacer()
                Toggle("", isOn: $showInMenuBar)
                    .toggleStyle(.switch)
                    .tint(theme.primaryColor)
                    .labelsHidden()
            }
        }
    }

    // MARK: - Streaming Response

    private var streamingSection: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Streaming Response")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text("Show translation results as they are generated")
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
    }

    // MARK: - Auto-translate Clipboard

    private var clipboardSection: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Auto-translate Clipboard")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text("Automatically translate text copied to clipboard")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }
                Spacer()
                Toggle("", isOn: $autoTranslateClipboard)
                    .toggleStyle(.switch)
                    .tint(theme.primaryColor)
                    .labelsHidden()
            }
        }
    }

    // MARK: - Global Shortcut

    private var shortcutSection: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Global Shortcut")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text("Press to activate ELQ from anywhere")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }
                Spacer()
                HStack(spacing: 4) {
                    ForEach(
                        Array(shortcutDisplayText.map { String($0) }),
                        id: \.self
                    ) { key in
                        if !key.isEmpty {
                            KeyTag(key: key)
                        }
                    }
                }
                Button("Edit") {
                    navigateToShortcuts()
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.primaryColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(theme.primaryColor.opacity(0.1))
                .cornerRadius(6)
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Direct Translation Languages

    private var directTranslationSection: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Direct Translation Languages")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(theme.textPrimary)

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Primary")
                            .font(.system(size: 12))
                            .foregroundColor(theme.textPlaceholder)
                        Picker("", selection: $directPrimaryLanguage) {
                            ForEach(LanguageConstants.directTranslationOptions) { option in
                                Text(option.label).tag(option.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Secondary")
                            .font(.system(size: 12))
                            .foregroundColor(theme.textPlaceholder)
                        Picker("", selection: $directSecondaryLanguage) {
                            ForEach(LanguageConstants.directTranslationOptions) { option in
                                Text(option.label).tag(option.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    // MARK: - Theme

    private var themeSection: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Theme")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(theme.textPrimary)

                HStack(spacing: 12) {
                    ForEach(AppThemeMode.allCases, id: \.rawValue) { mode in
                        ThemeModeCard(
                            mode: mode,
                            isSelected: appThemeMode == mode.rawValue,
                            theme: theme
                        ) {
                            appThemeMode = mode.rawValue
                        }
                    }
                }
            }
        }
    }

    // MARK: - Footer

    private var footerSection: some View {
        HStack {
            Spacer()
            Text("ELQ v\(appVersion) (\(buildNumber))")
                .font(.system(size: 11))
                .foregroundColor(theme.textPlaceholder)
            Spacer()
        }
        .padding(.top, 8)
    }

    // MARK: - Private Methods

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

// MARK: - Theme Mode Card

private struct ThemeModeCard: View {
    let mode: AppThemeMode
    let isSelected: Bool
    let theme: AnyThemeColors
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: mode.icon)
                    .font(.system(size: 20))
                    .foregroundColor(isSelected ? theme.primaryColor : theme.textSecondary)

                Text(mode.displayName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isSelected ? theme.primaryColor : theme.textSecondary)

                Text(mode.description)
                    .font(.system(size: 10))
                    .foregroundColor(theme.textPlaceholder)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .background(
                isSelected
                    ? theme.primaryColor.opacity(0.1)
                    : (isHovered ? theme.buttonSecondaryHover.opacity(0.3) : Color.clear)
            )
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        isSelected ? theme.primaryColor : theme.borderColor,
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Preview

#Preview("Dark") {
    ScrollView {
        GeneralSettingsView(navigateToShortcuts: {})
            .padding(24)
    }
    .frame(width: 520, height: 600)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    ScrollView {
        GeneralSettingsView(navigateToShortcuts: {})
            .padding(24)
    }
    .frame(width: 520, height: 600)
    .withTheme()
    .preferredColorScheme(.light)
}
