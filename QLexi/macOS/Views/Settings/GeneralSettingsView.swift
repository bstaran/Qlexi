//
//  GeneralSettingsView.swift
//  QLexi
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
    @Environment(\.appLanguage) private var language

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "GeneralSettingsView"
    )

    // MARK: - AppStorage Properties

    @AppStorage(AppLanguage.storageKey) private var appLanguageRaw = AppLanguage.defaultLanguage.rawValue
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

    private var selectedAppLanguageLabel: String {
        (AppLanguage(rawValue: appLanguageRaw) ?? AppLanguage.defaultLanguage).displayName(in: language)
    }

    private var selectedAutoDismissDelayLabel: String {
        language.text(
            ko: "\(Int(directTranslationAutoDismissDelay))초",
            en: "\(Int(directTranslationAutoDismissDelay)) seconds"
        )
    }

    private var selectedOCRRecognitionLabel: String {
        (OCRRecognitionPreset(rawValue: ocrRecognitionPreset) ?? .default).displayName(in: language)
    }

    private func languageLabel(
        for id: String,
        in options: [LanguageOption]
    ) -> String {
        options.first { $0.id == id }?.label(in: language) ?? id
    }

    // MARK: - Body

    internal var body: some View {
        Form {
            Section(language.text(ko: "애플리케이션", en: "Application")) {
                SettingsControlRow(
                    title: language.text(ko: "앱 언어", en: "App Language"),
                    description: language.text(
                        ko: "메뉴와 화면에 표시할 언어를 선택합니다",
                        en: "Choose the language used for menus and interface labels"
                    )
                ) {
                    MenuPicker(
                        title: language.text(ko: "앱 언어", en: "App Language"),
                        selection: $appLanguageRaw,
                        selectedLabel: selectedAppLanguageLabel
                    ) {
                        ForEach(AppLanguage.allCases) { option in
                            Text(option.displayName(in: language)).tag(option.rawValue)
                        }
                    }
                }

                SettingsControlRow(
                    title: language.text(ko: "로그인 시 실행", en: "Launch at Login"),
                    description: language.text(
                        ko: "macOS에 로그인할 때 Qlexi를 자동으로 시작합니다",
                        en: "Automatically start Qlexi when you log in"
                    )
                ) {
                    Toggle("", isOn: $launchAtLogin)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(theme.brandPrimary)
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
                        .appButtonStyle(.lightweight)
                        .accessibilityLabel(
                            language.text(ko: "로그인 시 실행 오류 닫기", en: "Dismiss launch at login error")
                        )
                        .help(language.text(ko: "닫기", en: "Dismiss"))
                    }
                    .font(typography.supporting)
                    .foregroundStyle(theme.statusError)
                    .padding(.horizontal, AppSpacing.medium)
                    .padding(.vertical, AppSpacing.small)
                    .background(
                        theme.statusError.opacity(0.10),
                        in: AppRadius.shape(AppRadius.small)
                    )
                    .overlay {
                        AppRadius.shape(AppRadius.small)
                            .stroke(theme.statusError.opacity(0.24), lineWidth: AppStroke.hairline)
                    }
                    .qlexiSettingsRowSurface()
                }

                SettingsControlRow(
                    title: language.text(ko: "메뉴 막대에 표시", en: "Show in Menu Bar"),
                    description: language.text(
                        ko: "상단 메뉴 막대에서 언제든 Qlexi를 열 수 있습니다",
                        en: "Keep Qlexi available from the menu bar"
                    )
                ) {
                    Toggle("", isOn: $showInMenuBar)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(theme.brandPrimary)
                }

                SettingsControlRow(
                    title: language.text(ko: "스트리밍 응답", en: "Streaming Response"),
                    description: language.text(
                        ko: "번역 결과를 생성되는 즉시 실시간으로 표시합니다",
                        en: "Show translation results as they are generated"
                    )
                ) {
                    Toggle("", isOn: $enableStreaming)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(theme.brandPrimary)
                }
            }

            Section(language.text(ko: "빠른 실행", en: "Quick Access")) {
                SettingsControlRow(
                    title: language.text(ko: "전역 단축키", en: "Global Shortcut"),
                    description: language.text(
                        ko: "어느 앱에서든 Qlexi를 바로 활성화합니다",
                        en: "Activate Qlexi from anywhere"
                    )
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
                        .padding(.horizontal, AppSpacing.medium)
                        .frame(minHeight: AppLayout.controlMedium)
                        .background(theme.inputBackground, in: Capsule())
                        .overlay {
                            Capsule()
                                .stroke(theme.subtleBorder, lineWidth: AppStroke.hairline)
                        }

                        Button(language.text(ko: "편집", en: "Edit")) {
                            navigateToShortcuts()
                        }
                        .appButtonStyle(.secondary)
                    }
                }

                SettingsControlRow(
                    title: language.text(ko: "빠른 번역 표시 방식", en: "Quick Access Display"),
                    description: quickAccessDescription
                ) {
                    Picker("", selection: $directTranslationDisplayMode) {
                        ForEach(DirectTranslationDisplayMode.allCases) { mode in
                            Text(mode.title(in: language)).tag(mode.rawValue)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .tint(theme.brandPrimary)
                    .fixedSize()
                }

                SettingsControlRow(
                    title: language.text(ko: "플로팅 창 자동 닫기", en: "Auto-dismiss Floating Window"),
                    description: language.text(
                        ko: "번역이 완료되면 일정 시간 후 플로팅 창을 자동으로 닫습니다",
                        en: "Close the floating window automatically after completion"
                    )
                ) {
                    Toggle("", isOn: $directTranslationAutoDismissEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(theme.brandPrimary)
                }
                .opacity(isFloatingHUDMode ? 1 : 0.52)
                .disabled(!isFloatingHUDMode)

                SettingsControlRow(
                    title: language.text(ko: "자동 닫기 시간", en: "Dismiss After"),
                    description: language.text(
                        ko: "완료된 번역 결과를 화면에 유지할 시간을 선택합니다",
                        en: "Choose how long a completed translation remains visible"
                    )
                ) {
                    MenuPicker(
                        title: language.text(ko: "자동 닫기 시간", en: "Dismiss After"),
                        selection: $directTranslationAutoDismissDelay,
                        selectedLabel: selectedAutoDismissDelayLabel
                    ) {
                        ForEach(
                            DirectTranslationQuickAccessSettings.supportedAutoDismissDelays,
                            id: \.self
                        ) { delay in
                            Text(
                                language.text(
                                    ko: "\(Int(delay))초",
                                    en: "\(Int(delay)) seconds"
                                )
                            ).tag(delay)
                        }
                    }
                }
                .opacity(isFloatingHUDMode && directTranslationAutoDismissEnabled ? 1 : 0.52)
                .disabled(!isFloatingHUDMode || !directTranslationAutoDismissEnabled)
            }

            Section(language.text(ko: "직접 번역 언어", en: "Direct Translation Languages")) {
                SettingsControlRow(
                    title: language.text(ko: "기본 언어", en: "Primary"),
                    description: language.text(
                        ko: "직접 번역 시 우선적으로 사용할 언어입니다",
                        en: "Preferred language for direct translation"
                    )
                ) {
                    MenuPicker(
                        title: language.text(ko: "기본 언어", en: "Primary"),
                        selection: $directPrimaryLanguage,
                        selectedLabel: languageLabel(
                            for: directPrimaryLanguage,
                            in: LanguageConstants.directTranslationOptions
                        )
                    ) {
                        ForEach(LanguageConstants.directTranslationOptions) { option in
                            Text(option.label(in: language)).tag(option.id)
                        }
                    }
                }

                SettingsControlRow(
                    title: language.text(ko: "보조 언어", en: "Secondary"),
                    description: language.text(
                        ko: "원문이 기본 언어일 때 번역할 대체 언어입니다",
                        en: "Fallback language for direct translation"
                    )
                ) {
                    MenuPicker(
                        title: language.text(ko: "보조 언어", en: "Secondary"),
                        selection: $directSecondaryLanguage,
                        selectedLabel: languageLabel(
                            for: directSecondaryLanguage,
                            in: LanguageConstants.directTranslationOptions
                        )
                    ) {
                        ForEach(LanguageConstants.directTranslationOptions) { option in
                            Text(option.label(in: language)).tag(option.id)
                        }
                    }
                }
            }

            Section(language.text(ko: "OCR 번역", en: "OCR Translation")) {
                SettingsControlRow(
                    title: language.text(ko: "인식 언어", en: "Recognition Language"),
                    description: language.text(
                        ko: "화면에서 텍스트를 읽을 때 사용할 언어입니다",
                        en: "Languages used to read screen text"
                    )
                ) {
                    MenuPicker(
                        title: language.text(ko: "인식 언어", en: "Recognition Language"),
                        selection: $ocrRecognitionPreset,
                        selectedLabel: selectedOCRRecognitionLabel
                    ) {
                        ForEach(OCRRecognitionPreset.allCases) { preset in
                            Text(preset.displayName(in: language)).tag(preset.rawValue)
                        }
                    }
                }

                SettingsControlRow(
                    title: language.text(ko: "번역 언어", en: "Translation Target"),
                    description: language.text(
                        ko: "OCR로 인식한 텍스트를 번역할 언어입니다",
                        en: "Language for OCR translation results"
                    )
                ) {
                    MenuPicker(
                        title: language.text(ko: "번역 언어", en: "Translation Target"),
                        selection: $ocrTranslationTargetLanguage,
                        selectedLabel: languageLabel(
                            for: ocrTranslationTargetLanguage,
                            in: LanguageConstants.targetOptions
                        )
                    ) {
                        ForEach(LanguageConstants.targetOptions) { option in
                            Text(option.label(in: language)).tag(option.id)
                        }
                    }
                }
            }
        }
        .qlexiSettingsFormStyle()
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
            launchAtLoginError = language.text(
                ko: "로그인 시 실행 설정을 변경하지 못했습니다. 잠시 후 다시 시도해 주세요.",
                en: "Could not update Launch at Login. Please try again shortly."
            )
            isRevertingLaunchAtLogin = true
            launchAtLogin = previousValue
        }
    }

    private var quickAccessDescription: String {
        let mode = DirectTranslationDisplayMode(rawValue: directTranslationDisplayMode) ?? .floatingHUD
        return mode.description(in: language)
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
