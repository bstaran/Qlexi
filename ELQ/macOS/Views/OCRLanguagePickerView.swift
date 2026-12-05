import SwiftUI

/// 캡처 직전 또는 빈 OCR 재시도용 인식 언어 / 번역 타겟 미니 패널 뷰.
struct OCRLanguagePickerView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    @State private var recognitionPreset: OCRRecognitionPreset
    @State private var targetLanguage: String

    private let mode: OCRLanguagePickerMode
    private let onContinue: (OCRTranslationSessionLanguages) -> Void
    private let onCancel: () -> Void

    init(
        initial: OCRTranslationSessionLanguages,
        mode: OCRLanguagePickerMode = .configure,
        onContinue: @escaping (OCRTranslationSessionLanguages) -> Void,
        onCancel: @escaping () -> Void
    ) {
        _recognitionPreset = State(initialValue: initial.recognitionPreset)
        _targetLanguage = State(initialValue: initial.targetLanguage)
        self.mode = mode
        self.onContinue = onContinue
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.large) {
            VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                Text(mode.title(in: language))
                    .font(typography.sectionTitle)
                    .foregroundStyle(theme.textPrimary)

                if let subtitle = mode.subtitle(in: language) {
                    Text(subtitle)
                        .font(typography.supporting)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(alignment: .leading, spacing: AppSpacing.medium) {
                pickerRow(title: language.text(ko: "인식 언어", en: "Recognition Language")) {
                    Picker("", selection: $recognitionPreset) {
                        ForEach(OCRRecognitionPreset.allCases) { preset in
                            Text(preset.displayName(in: language)).tag(preset)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }

                pickerRow(title: language.text(ko: "번역 언어", en: "Translation Target")) {
                    Picker("", selection: $targetLanguage) {
                        ForEach(LanguageConstants.targetOptions) { option in
                            Text(option.label(in: language)).tag(option.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }
            }

            HStack(spacing: AppSpacing.small) {
                Spacer(minLength: 0)

                Button(language.text(ko: "취소", en: "Cancel")) {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)
                .buttonStyle(.bordered)
                .controlSize(.large)
                .font(typography.control)
                .accessibilityLabel(language.text(ko: "취소", en: "Cancel"))

                Button(mode.continueTitle(in: language)) {
                    onContinue(
                        OCRTranslationSessionLanguages(
                            recognitionPreset: recognitionPreset,
                            targetLanguage: targetLanguage
                        )
                    )
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .tint(theme.brandPrimary)
                .controlSize(.large)
                .font(typography.control)
                .accessibilityLabel(mode.continueTitle(in: language))
            }
        }
        .padding(AppSpacing.xLarge)
        .frame(width: 320)
        .background(panelBackground)
        .clipShape(RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .shadow(color: theme.shadowColor, radius: 15, x: 0, y: 10)
    }

    // MARK: - Subviews

    private func pickerRow<Content: View>(
        title: String,
        @ViewBuilder control: () -> Content
    ) -> some View {
        HStack(alignment: .center, spacing: AppSpacing.medium) {
            Text(title)
                .font(typography.font(for: .control, weight: .medium))
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            control()
        }
    }

    private var panelBackground: some View {
        ZStack {
            VisualEffectView(
                material: .popover,
                blendingMode: .behindWindow
            )
            theme.glassPanelBackground.opacity(0.82)
        }
    }
}

// MARK: - Preview

#Preview("Dark") {
    OCRLanguagePickerView(
        initial: .fromPreferences(),
        onContinue: { _ in },
        onCancel: {}
    )
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Retry") {
    OCRLanguagePickerView(
        initial: .fromPreferences(),
        mode: .retryEmptyOCR,
        onContinue: { _ in },
        onCancel: {}
    )
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    OCRLanguagePickerView(
        initial: .fromPreferences(),
        onContinue: { _ in },
        onCancel: {}
    )
    .withTheme()
    .preferredColorScheme(.light)
}
