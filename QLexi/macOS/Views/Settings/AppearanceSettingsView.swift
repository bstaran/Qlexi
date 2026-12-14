import SwiftUI

// MARK: - Appearance Settings View

internal struct AppearanceSettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    // MARK: - AppStorage Properties

    @AppStorage(ThemeSettings.Keys.appearanceMode)
    private var appearanceModeRaw = ThemeSettings.defaultAppearanceMode.rawValue

    @AppStorage(ThemeSettings.Keys.accentColor)
    private var accentColorRaw = ThemeSettings.defaultAccentColor.rawValue

    @AppStorage(ThemeSettings.Keys.fontFamily)
    private var fontFamilyRaw = ThemeSettings.defaultFontChoice.rawValue

    @AppStorage(ThemeSettings.Keys.fontSize)
    private var fontSize = ThemeSettings.defaultFontSize

    @AppStorage(ThemeSettings.Keys.compactMode)
    private var compactMode = ThemeSettings.defaultCompactMode

    @State private var installedFontFamilies: [String] = []

    // MARK: - Computed Properties

    private var selectedAppearance: AppAppearanceMode {
        AppAppearanceMode(rawValue: appearanceModeRaw) ?? ThemeSettings.defaultAppearanceMode
    }

    private var selectedAccent: AppAccentColor {
        AppAccentColor(rawValue: accentColorRaw) ?? ThemeSettings.defaultAccentColor
    }

    private var selectedFontChoice: AppFontChoice {
        AppFontChoice(rawValue: fontFamilyRaw)
    }

    private var clampedFontSize: Double {
        ThemeSettings.clampedFontSize(fontSize)
    }

    private var currentSettings: ThemeSettings {
        ThemeSettings(
            appearanceMode: selectedAppearance,
            accentColor: selectedAccent,
            fontChoice: selectedFontChoice,
            fontSize: clampedFontSize,
            compactMode: compactMode
        )
    }

    private var missingCustomFontFamily: String? {
        guard case let .custom(familyName) = selectedFontChoice,
              !installedFontFamilies.contains(familyName) else {
            return nil
        }
        return familyName
    }

    private var selectedFontDisplayName: String {
        if let missingFamily = missingCustomFontFamily {
            return language.text(
                ko: "\(missingFamily) (사용 불가)",
                en: "\(missingFamily) (Unavailable)"
            )
        }
        return selectedFontChoice.displayName(in: language)
    }

    // MARK: - Body

    internal var body: some View {
        Form {
            Section(language.text(ko: "테마", en: "Theme")) {
                appearanceRow
                accentColorRow
                compactModeRow
            }

            Section(language.text(ko: "타이포그래피", en: "Typography")) {
                fontFamilyRow
                fontSizeRow
            }

            Section(language.text(ko: "미리보기", en: "Preview")) {
                typographyPreviewRow
            }

            Section(language.text(ko: "초기화", en: "Defaults")) {
                resetRow
            }
        }
        .qlexiSettingsFormStyle()
        .onAppear {
            if installedFontFamilies.isEmpty {
                installedFontFamilies = ThemeTypography.availableSystemFontFamilies()
            }
            if fontSize != clampedFontSize {
                fontSize = clampedFontSize
            }
        }
    }

    // MARK: - Theme Rows

    private var appearanceRow: some View {
        SettingsControlRow(
            title: language.text(ko: "화면 모드", en: "Appearance"),
            description: language.text(
                ko: "라이트 모드, 다크 모드 또는 macOS 시스템 설정을 따릅니다",
                en: "Choose light mode, dark mode, or match macOS automatically"
            )
        ) {
            Picker("", selection: $appearanceModeRaw) {
                ForEach(AppAppearanceMode.allCases) { mode in
                    Text(mode.title(in: language)).tag(mode.rawValue)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .tint(theme.brandPrimary)
            .fixedSize()
            .accessibilityLabel(language.text(ko: "화면 모드", en: "Appearance"))
        }
    }

    private var accentColorRow: some View {
        SettingsControlRow(
            title: language.text(ko: "강조 색상", en: "Accent Color"),
            description: language.text(
                ko: "주요 버튼, 선택 상태 및 포커스 링에 사용되는 색상입니다",
                en: "Highlight color for primary actions, active selections, and focus rings"
            )
        ) {
            HStack(spacing: AppSpacing.small) {
                ForEach(AppAccentColor.allCases) { accent in
                    AccentColorSwatchButton(
                        accent: accent,
                        isSelected: selectedAccent == accent
                    ) {
                        accentColorRaw = accent.rawValue
                    }
                }
            }
        }
    }

    private var compactModeRow: some View {
        SettingsControlRow(
            title: language.text(ko: "컴팩트 레이아웃", en: "Compact Layout"),
            description: language.text(
                ko: "번역 작업 공간의 여백을 더 좁게 표시합니다",
                en: "Use tighter padding across the translation workspace"
            )
        ) {
            Toggle("", isOn: $compactMode)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(theme.brandPrimary)
        }
    }

    // MARK: - Typography Rows

    private var fontFamilyRow: some View {
        SettingsControlRow(
            title: language.text(ko: "폰트", en: "Font Family"),
            description: language.text(
                ko: "번역 텍스트, 플로팅 창 결과 및 인터페이스에 사용할 폰트입니다",
                en: "Font used for translation text, floating window results, and interface labels"
            )
        ) {
            MenuPicker(
                title: language.text(ko: "폰트", en: "Font Family"),
                selection: $fontFamilyRaw,
                selectedLabel: selectedFontDisplayName,
                maxWidth: AppLayout.searchFieldWidth
            ) {
                ForEach(AppFontChoice.presetCases) { choice in
                    Text(choice.displayName(in: language)).tag(choice.rawValue)
                }

                if let missingFamily = missingCustomFontFamily {
                    Divider()
                    Text(
                        language.text(
                            ko: "\(missingFamily) (사용 불가)",
                            en: "\(missingFamily) (Unavailable)"
                        )
                    )
                    .tag(AppFontChoice.custom(missingFamily).rawValue)
                }

                if !installedFontFamilies.isEmpty {
                    Divider()
                    ForEach(installedFontFamilies, id: \.self) { family in
                        Text(family).tag(AppFontChoice.custom(family).rawValue)
                    }
                }
            }
        }
    }

    private var fontSizeRow: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.large) {
                SettingsRowLabel(
                    title: language.text(ko: "폰트 크기", en: "Font Size"),
                    description: language.text(
                        ko: "앱 전체의 글자 크기를 비례하여 조절합니다",
                        en: "Adjust text size proportionally across the entire app"
                    )
                )

                Text("\(Int(clampedFontSize)) pt")
                    .font(typography.control.monospacedDigit())
                    .foregroundStyle(theme.textPrimary)
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, AppSpacing.xSmall)
                    .background(
                        theme.inputBackground,
                        in: AppRadius.shape(AppRadius.small)
                    )
                    .overlay {
                        AppRadius.shape(AppRadius.small)
                            .stroke(theme.subtleBorder, lineWidth: AppStroke.hairline)
                    }
                    .fixedSize()
            }

            HStack(spacing: AppSpacing.medium) {
                FontSizeStepButton(
                    systemImage: "minus",
                    isDisabled: clampedFontSize <= ThemeSettings.minFontSize,
                    help: language.text(ko: "폰트 크기 줄이기", en: "Decrease font size")
                ) {
                    adjustFontSize(by: -ThemeSettings.fontSizeStep)
                }

                Slider(
                    value: $fontSize,
                    in: ThemeSettings.minFontSize...ThemeSettings.maxFontSize,
                    step: ThemeSettings.fontSizeStep
                )
                .labelsHidden()
                .controlSize(.small)
                .tint(theme.brandPrimary)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(language.text(ko: "폰트 크기", en: "Font Size"))
                .accessibilityValue(
                    language.text(
                        ko: "\(Int(clampedFontSize)) 포인트",
                        en: "\(Int(clampedFontSize)) points"
                    )
                )

                FontSizeStepButton(
                    systemImage: "plus",
                    isDisabled: clampedFontSize >= ThemeSettings.maxFontSize,
                    help: language.text(ko: "폰트 크기 키우기", en: "Increase font size")
                ) {
                    adjustFontSize(by: ThemeSettings.fontSizeStep)
                }
            }
        }
        .padding(.vertical, SettingsLayout.rowVerticalPadding)
        .qlexiSettingsRowSurface()
    }

    // MARK: - Preview Row

    private var typographyPreviewRow: some View {
        SurfaceCard(.inset) {
            VStack(alignment: .leading, spacing: AppSpacing.small) {
                HStack(alignment: .center, spacing: AppSpacing.small) {
                    Text(language.text(ko: "번역 미리보기", en: "Translation Preview"))
                        .font(typography.sectionTitle)
                        .foregroundStyle(theme.textPrimary)

                    Spacer(minLength: 0)

                    Badge(
                        "\(selectedFontChoice.displayName(in: language)), \(Int(clampedFontSize)) pt",
                        tone: .neutral
                    )
                }

                Text("The quick brown fox jumps over the lazy dog.")
                    .font(typography.body)
                    .foregroundStyle(theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text("빠른 갈색 여우가 게으른 개를 뛰어넘습니다.")
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, SettingsLayout.rowVerticalPadding)
        .qlexiSettingsRowSurface()
    }

    // MARK: - Reset Row

    private var resetRow: some View {
        SettingsControlRow(
            title: language.text(ko: "외관 초기화", en: "Reset Appearance"),
            description: language.text(
                ko: "테마, 강조 색상, 폰트 및 글자 크기를 기본값으로 되돌립니다",
                en: "Restore default theme, accent color, font, and text size"
            )
        ) {
            Button(language.text(ko: "기본값 복원", en: "Reset to Defaults")) {
                resetToDefaults()
            }
            .appButtonStyle(.secondary)
            .disabled(currentSettings.isDefault)
        }
    }

    // MARK: - Private Methods

    private func adjustFontSize(by delta: Double) {
        fontSize = ThemeSettings.clampedFontSize(clampedFontSize + delta)
    }

    private func resetToDefaults() {
        appearanceModeRaw = ThemeSettings.defaultAppearanceMode.rawValue
        accentColorRaw = ThemeSettings.defaultAccentColor.rawValue
        fontFamilyRaw = ThemeSettings.defaultFontChoice.rawValue
        fontSize = ThemeSettings.defaultFontSize
        compactMode = ThemeSettings.defaultCompactMode
    }
}

// MARK: - Font Size Step Button

private struct FontSizeStepButton: View {
    let systemImage: String
    let isDisabled: Bool
    let help: String
    let action: () -> Void

    @Environment(\.theme) private var theme
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: AppLayout.iconSmall, weight: .semibold))
                .foregroundStyle(isDisabled ? theme.textTertiary : theme.textPrimary)
                .frame(width: AppLayout.controlSmall, height: AppLayout.controlSmall)
                .background(
                    isHovered && !isDisabled ? theme.hoverOverlay : theme.inputBackground,
                    in: AppRadius.shape(AppRadius.small)
                )
                .overlay {
                    AppRadius.shape(AppRadius.small)
                        .stroke(theme.subtleBorder, lineWidth: AppStroke.hairline)
                }
                .contentShape(AppRadius.shape(AppRadius.small))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? AppOpacity.disabled : 1)
        .animation(AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
        .help(help)
        .accessibilityLabel(help)
    }
}

// MARK: - Accent Color Swatch Button

private struct AccentColorSwatchButton: View {
    let accent: AppAccentColor
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    var body: some View {
        let title = accent.title(in: language)

        Button(action: action) {
            ZStack {
                Circle()
                    .fill(accent.color)
                    .frame(width: AppLayout.iconMedium, height: AppLayout.iconMedium)

                if isSelected {
                    Circle()
                        .strokeBorder(theme.textPrimary, lineWidth: AppStroke.focus)
                        .frame(width: AppLayout.controlSmall, height: AppLayout.controlSmall)
                } else if isHovered {
                    Circle()
                        .strokeBorder(theme.borderColor, lineWidth: AppStroke.hairline)
                        .frame(width: AppLayout.controlSmall, height: AppLayout.controlSmall)
                }
            }
            .frame(width: AppLayout.controlSmall, height: AppLayout.controlSmall)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isSelected)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Preview

#Preview("Dark") {
    AppearanceSettingsView()
        .frame(width: 720, height: 640)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    AppearanceSettingsView()
        .frame(width: 720, height: 640)
        .withTheme()
        .preferredColorScheme(.light)
}
