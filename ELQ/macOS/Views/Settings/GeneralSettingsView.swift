//
//  GeneralSettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import OSLog
import ServiceManagement
import SwiftUI

// MARK: - General Settings View

struct GeneralSettingsView: View {
    var navigateToShortcuts: () -> Void

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "GeneralSettingsView"
    )

    // MARK: - AppStorage Properties

    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("showInMenuBar") private var showInMenuBar = true
    @AppStorage("enableStreaming") private var enableStreaming = true
    @AppStorage("autoTranslateClipboard") private var autoTranslateClipboard =
        ClipboardTranslationSettings.defaultEnabled
    @AppStorage("directTranslationDisplayMode") private var directTranslationDisplayMode =
        DirectTranslationDisplayMode.floatingHUD.rawValue
    @AppStorage("directTranslationAutoDismissEnabled") private var directTranslationAutoDismissEnabled = true
    @AppStorage("directTranslationAutoDismissDelay") private var directTranslationAutoDismissDelay = 10.0
    @AppStorage("directPrimaryLanguage") private var directPrimaryLanguage = "ko"
    @AppStorage("directSecondaryLanguage") private var directSecondaryLanguage = "en"

    @State private var launchAtLoginError: String?
    @State private var isRevertingLaunchAtLogin = false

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

    private var isFloatingHUDMode: Bool {
        DirectTranslationDisplayMode(rawValue: directTranslationDisplayMode) != .mainWindow
    }

    // MARK: - Body

    var body: some View {
        Form {
            Section("Application") {
                Toggle(isOn: $launchAtLogin) {
                    SettingsRowLabel(
                        title: "Launch at Login",
                        description: "Automatically start ELQ when you log in"
                    )
                }
                .onChange(of: launchAtLogin) { oldValue, newValue in
                    setLaunchAtLogin(enabled: newValue, previousValue: oldValue)
                }

                if let launchAtLoginError {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Label {
                            Text(launchAtLoginError)
                                .fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                        }

                        Spacer()

                        Button {
                            self.launchAtLoginError = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Dismiss launch at login error")
                        .help("Dismiss")
                    }
                    .font(AppTypography.supporting)
                    .foregroundStyle(Color.red)
                }

                Toggle(isOn: $showInMenuBar) {
                    SettingsRowLabel(
                        title: "Show in Menu Bar",
                        description: "Keep ELQ available from the menu bar"
                    )
                }

                Toggle(isOn: $enableStreaming) {
                    SettingsRowLabel(
                        title: "Streaming Response",
                        description: "Show translation results as they are generated"
                    )
                }
            }

            Section("Quick Access") {
                Toggle(isOn: $autoTranslateClipboard) {
                    SettingsRowLabel(
                        title: "Double Copy Translation",
                        description: "Press ⌘C twice quickly to translate copied text"
                    )
                }

                LabeledContent {
                    HStack(spacing: 8) {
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
                        .buttonStyle(.bordered)
                    }
                } label: {
                    SettingsRowLabel(
                        title: "Global Shortcut",
                        description: "Activate ELQ from anywhere"
                    )
                }

                Picker(selection: $directTranslationDisplayMode) {
                    ForEach(DirectTranslationDisplayMode.allCases) { mode in
                        Text(mode.title).tag(mode.rawValue)
                    }
                } label: {
                    SettingsRowLabel(
                        title: "Quick Access Display",
                        description: quickAccessDescription
                    )
                }
                .pickerStyle(.segmented)

                Toggle(isOn: $directTranslationAutoDismissEnabled) {
                    SettingsRowLabel(
                        title: "Auto-dismiss Floating HUD",
                        description: "Close quick translations automatically after completion"
                    )
                }
                .disabled(!isFloatingHUDMode)

                Picker(selection: $directTranslationAutoDismissDelay) {
                    ForEach(DirectTranslationQuickAccessSettings.supportedAutoDismissDelays, id: \.self) { delay in
                        Text("\(Int(delay)) seconds").tag(delay)
                    }
                } label: {
                    SettingsRowLabel(
                        title: "Dismiss After",
                        description: "Choose how long a completed translation remains visible"
                    )
                }
                .disabled(!isFloatingHUDMode || !directTranslationAutoDismissEnabled)
            }

            Section("Direct Translation Languages") {
                Picker("Primary", selection: $directPrimaryLanguage) {
                    ForEach(LanguageConstants.directTranslationOptions) { option in
                        Text(option.label).tag(option.id)
                    }
                }

                Picker("Secondary", selection: $directSecondaryLanguage) {
                    ForEach(LanguageConstants.directTranslationOptions) { option in
                        Text(option.label).tag(option.id)
                    }
                }
            }

            Section {
                Text("ELQ v\(appVersion) (\(buildNumber))")
                    .font(AppTypography.metadata)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Private Methods

    private func setLaunchAtLogin(enabled: Bool, previousValue: Bool) {
        guard isRevertingLaunchAtLogin == false else {
            isRevertingLaunchAtLogin = false
            return
        }

        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLoginError = nil
        } catch {
            Self.logger.error("Failed to set launch at login: \(error.localizedDescription, privacy: .public)")
            launchAtLoginError = "로그인 시 실행 설정을 변경하지 못했습니다. 잠시 후 다시 시도해 주세요."
            isRevertingLaunchAtLogin = true
            launchAtLogin = previousValue
        }
    }

    private var quickAccessDescription: String {
        let mode = DirectTranslationDisplayMode(rawValue: directTranslationDisplayMode) ?? .floatingHUD
        return mode.description
    }
}

// MARK: - Preview

#Preview("Dark") {
    GeneralSettingsView {}
        .frame(width: 620, height: 600)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    GeneralSettingsView {}
        .frame(width: 620, height: 600)
        .withTheme()
        .preferredColorScheme(.light)
}
