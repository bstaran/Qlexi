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

internal struct GeneralSettingsView: View {
    internal var navigateToShortcuts: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "GeneralSettingsView"
    )

    // MARK: - AppStorage Properties

    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("showInMenuBar") private var showInMenuBar = true
    @AppStorage("enableStreaming") private var enableStreaming = true
    @AppStorage("directTranslationDisplayMode") private var directTranslationDisplayMode =
        DirectTranslationDisplayMode.floatingHUD.rawValue
    @AppStorage("directTranslationAutoDismissEnabled") private var directTranslationAutoDismissEnabled = true
    @AppStorage("directTranslationAutoDismissDelay") private var directTranslationAutoDismissDelay = 10.0
    @AppStorage("directPrimaryLanguage") private var directPrimaryLanguage = "ko"
    @AppStorage("directSecondaryLanguage") private var directSecondaryLanguage = "en"
    @AppStorage("ocrRecognitionPreset") private var ocrRecognitionPreset = OCRRecognitionPreset.default.rawValue
    @AppStorage("ocrTranslationTargetLanguage") private var ocrTranslationTargetLanguage = "ko"

    @State private var launchAtLoginError: String?
    @State private var isRevertingLaunchAtLogin = false

    // MARK: - Computed Properties

    private var shortcutDisplayText: String {
        HotkeyService.shared.displayString(for: .activateApp)
    }

    private var shortcutKeyComponents: [String] {
        ShortcutKeyParser.components(from: shortcutDisplayText)
    }

    private var isFloatingHUDMode: Bool {
        DirectTranslationDisplayMode(rawValue: directTranslationDisplayMode) != .mainWindow
    }

    // MARK: - Body

    internal var body: some View {
        Form {
            Section("Application") {
                SettingsControlRow(
                    title: "Launch at Login",
                    description: "Automatically start ELQ when you log in"
                ) {
                    Toggle("", isOn: $launchAtLogin)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
                .onChange(of: launchAtLogin) { oldValue, newValue in
                    setLaunchAtLogin(enabled: newValue, previousValue: oldValue)
                }

                if let launchAtLoginError {
                    HStack(alignment: .top, spacing: AppSpacing.small) {
                        Label {
                            Text(SettingsTextWrapping.format(launchAtLoginError))
                                .multilineTextAlignment(.leading)
                                .lineSpacing(2)
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                        }
                        .labelStyle(.titleAndIcon)
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            self.launchAtLoginError = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Dismiss launch at login error")
                        .help("Dismiss")
                    }
                    .font(typography.supporting)
                    .foregroundStyle(theme.statusError)
                    .padding(.horizontal, AppSpacing.medium)
                    .padding(.vertical, AppSpacing.small + 2)
                    .background(
                        theme.statusError.opacity(0.10),
                        in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                            .stroke(theme.statusError.opacity(0.24), lineWidth: 1)
                    }
                    .elqSettingsRowSurface()
                }

                SettingsControlRow(
                    title: "Show in Menu Bar",
                    description: "Keep ELQ available from the menu bar"
                ) {
                    Toggle("", isOn: $showInMenuBar)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }

                SettingsControlRow(
                    title: "Streaming Response",
                    description: "Show translation results as they are generated"
                ) {
                    Toggle("", isOn: $enableStreaming)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
            }

            Section("Quick Access") {
                SettingsControlRow(
                    title: "Global Shortcut",
                    description: "Activate ELQ from anywhere"
                ) {
                    HStack(spacing: AppSpacing.small) {
                        HStack(spacing: AppSpacing.xSmall) {
                            ForEach(
                                Array(shortcutKeyComponents.enumerated()),
                                id: \.offset
                            ) { _, key in
                                Text(key)
                                    .font(typography.control.monospacedDigit())
                                    .foregroundStyle(theme.textPrimary)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 28)
                        .background(theme.inputBackground, in: Capsule())
                        .overlay {
                            Capsule()
                                .stroke(theme.subtleBorder, lineWidth: 1)
                        }

                        Button("Edit") {
                            navigateToShortcuts()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                    }
                }

                SettingsControlRow(
                    title: "Quick Access Display",
                    description: quickAccessDescription
                ) {
                    Picker("", selection: $directTranslationDisplayMode) {
                        ForEach(DirectTranslationDisplayMode.allCases) { mode in
                            Text(mode.title).tag(mode.rawValue)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .fixedSize()
                }

                SettingsControlRow(
                    title: "Auto-dismiss Floating HUD",
                    description: "Close quick translations automatically after completion"
                ) {
                    Toggle("", isOn: $directTranslationAutoDismissEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
                .opacity(isFloatingHUDMode ? 1 : 0.52)
                .disabled(!isFloatingHUDMode)

                SettingsControlRow(
                    title: "Dismiss After",
                    description: "Choose how long a completed translation remains visible"
                ) {
                    Picker("", selection: $directTranslationAutoDismissDelay) {
                        ForEach(
                            DirectTranslationQuickAccessSettings.supportedAutoDismissDelays,
                            id: \.self
                        ) { delay in
                            Text("\(Int(delay)) seconds").tag(delay)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }
                .opacity(isFloatingHUDMode && directTranslationAutoDismissEnabled ? 1 : 0.52)
                .disabled(!isFloatingHUDMode || !directTranslationAutoDismissEnabled)
            }

            Section("Direct Translation Languages") {
                SettingsControlRow(
                    title: "Primary",
                    description: "Preferred language for direct translation"
                ) {
                    Picker("", selection: $directPrimaryLanguage) {
                        ForEach(LanguageConstants.directTranslationOptions) { option in
                            Text(option.label).tag(option.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }

                SettingsControlRow(
                    title: "Secondary",
                    description: "Fallback language for direct translation"
                ) {
                    Picker("", selection: $directSecondaryLanguage) {
                        ForEach(LanguageConstants.directTranslationOptions) { option in
                            Text(option.label).tag(option.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }
            }

            Section("OCR Translation") {
                SettingsControlRow(
                    title: "Recognition Language",
                    description: "Languages used to read screen text"
                ) {
                    Picker("", selection: $ocrRecognitionPreset) {
                        ForEach(OCRRecognitionPreset.allCases) { preset in
                            Text(preset.displayName).tag(preset.rawValue)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }

                SettingsControlRow(
                    title: "Translation Target",
                    description: "Language for OCR translation results"
                ) {
                    Picker("", selection: $ocrTranslationTargetLanguage) {
                        ForEach(LanguageConstants.targetOptions) { option in
                            Text(option.label).tag(option.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }
            }
        }
        .elqSettingsFormStyle()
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
        .frame(width: 720, height: 640)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    GeneralSettingsView {}
        .frame(width: 720, height: 640)
        .withTheme()
        .preferredColorScheme(.light)
}
