import SwiftUI

// MARK: - Appearance Settings View

internal struct AppearanceSettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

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

    // MARK: - Body

    internal var body: some View {
        Form {
            Section("Theme") {
                appearanceRow
                accentColorRow
                compactModeRow
            }

            Section("Typography") {
                fontFamilyRow
                fontSizeRow
            }

            Section("Preview") {
                typographyPreviewRow
            }

            Section("Defaults") {
                resetRow
            }
        }
        .elqSettingsFormStyle()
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
            title: "Appearance",
            description: "Choose light mode, dark mode, or match macOS automatically"
        ) {
            Picker("", selection: $appearanceModeRaw) {
                ForEach(AppAppearanceMode.allCases) { mode in
                    Text(mode.title).tag(mode.rawValue)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .fixedSize()
            .accessibilityLabel("Appearance")
        }
    }

    private var accentColorRow: some View {
        SettingsControlRow(
            title: "Accent Color",
            description: "Highlight color for active controls, focus rings, and badges"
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
            title: "Compact Layout",
            description: "Use tighter padding across the translation workspace"
        ) {
            Toggle("", isOn: $compactMode)
                .labelsHidden()
                .toggleStyle(.switch)
        }
    }

    // MARK: - Typography Rows

    private var fontFamilyRow: some View {
        SettingsControlRow(
            title: "Font Family",
            description: "Font used for translation text, HUD results, and interface labels"
        ) {
            Picker("", selection: $fontFamilyRaw) {
                ForEach(AppFontChoice.presetCases) { choice in
                    Text(choice.displayName).tag(choice.rawValue)
                }

                if let missingFamily = missingCustomFontFamily {
                    Divider()
                    Text("\(missingFamily) (Unavailable)")
                        .tag(AppFontChoice.custom(missingFamily).rawValue)
                }

                if !installedFontFamilies.isEmpty {
                    Divider()
                    ForEach(installedFontFamilies, id: \.self) { family in
                        Text(family).tag(AppFontChoice.custom(family).rawValue)
                    }
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 210, alignment: .trailing)
            .accessibilityLabel("Font Family")
        }
    }

    private var fontSizeRow: some View {
        SettingsControlRow(
            title: "Font Size",
            description: "Adjust text size proportionally across the entire app"
        ) {
            HStack(spacing: AppSpacing.small) {
                Button {
                    adjustFontSize(by: -ThemeSettings.fontSizeStep)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(clampedFontSize <= ThemeSettings.minFontSize)
                .help("Decrease font size")
                .accessibilityLabel("Decrease font size")

                Slider(
                    value: $fontSize,
                    in: ThemeSettings.minFontSize...ThemeSettings.maxFontSize,
                    step: ThemeSettings.fontSizeStep
                )
                .frame(width: 120)
                .accessibilityLabel("Font Size")
                .accessibilityValue("\(Int(clampedFontSize)) points")

                Button {
                    adjustFontSize(by: ThemeSettings.fontSizeStep)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(clampedFontSize >= ThemeSettings.maxFontSize)
                .help("Increase font size")
                .accessibilityLabel("Increase font size")

                Text("\(Int(clampedFontSize)) pt")
                    .font(typography.control.monospacedDigit())
                    .foregroundStyle(theme.textPrimary)
                    .frame(minWidth: 44, alignment: .trailing)
            }
        }
    }

    // MARK: - Preview Row

    private var typographyPreviewRow: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            HStack(alignment: .center, spacing: AppSpacing.small) {
                Text("번역 미리보기")
                    .font(typography.sectionTitle)
                    .foregroundStyle(theme.textPrimary)

                Spacer(minLength: 0)

                Text("\(selectedFontChoice.displayName), \(Int(clampedFontSize)) pt")
                    .font(typography.font(for: .metadata, weight: .medium))
                    .foregroundStyle(theme.brandPrimary)
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, 3)
                    .background(theme.brandPrimaryMuted, in: Capsule())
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
        .padding(compactMode ? AppSpacing.small + 2 : AppSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.inputBackground,
            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                .stroke(theme.subtleBorder, lineWidth: 1)
        }
        .padding(.vertical, SettingsLayout.rowVerticalPadding)
        .elqSettingsRowSurface()
    }

    // MARK: - Reset Row

    private var resetRow: some View {
        SettingsControlRow(
            title: "Reset Appearance",
            description: "Restore default theme, accent color, font, and text size"
        ) {
            Button("Reset to Defaults") {
                resetToDefaults()
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)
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

// MARK: - Accent Color Swatch Button

private struct AccentColorSwatchButton: View {
    let accent: AppAccentColor
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.theme) private var theme
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(accent.color)
                    .frame(width: 18, height: 18)

                if isSelected {
                    Circle()
                        .strokeBorder(theme.textPrimary, lineWidth: 2)
                        .frame(width: 24, height: 24)
                } else if isHovered {
                    Circle()
                        .strokeBorder(theme.borderColor, lineWidth: 1.5)
                        .frame(width: 24, height: 24)
                }
            }
            .frame(width: 24, height: 24)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(AppMotion.feedbackAnimation, value: isSelected)
        .animation(AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
        .help(accent.title)
        .accessibilityLabel(accent.title)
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
