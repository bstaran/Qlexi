//
//  TranslationHeaderView.swift
//  QLexi
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

// MARK: - Language Option Model
struct LanguageOption: Identifiable {
    let id: String
    let labelKo: String
    let labelEn: String
    let shortLabelKo: String
    let shortLabelEn: String

    var label: String {
        label(in: L10n.resolvedLanguage())
    }

    var shortLabel: String {
        shortLabel(in: L10n.resolvedLanguage())
    }

    func label(in language: ResolvedAppLanguage) -> String {
        language.text(ko: labelKo, en: labelEn)
    }

    func shortLabel(in language: ResolvedAppLanguage) -> String {
        language.text(ko: shortLabelKo, en: shortLabelEn)
    }

    init(
        id: String,
        labelKo: String,
        labelEn: String,
        shortLabelKo: String? = nil,
        shortLabelEn: String? = nil
    ) {
        self.id = id
        self.labelKo = labelKo
        self.labelEn = labelEn
        self.shortLabelKo = shortLabelKo ?? labelKo
        self.shortLabelEn = shortLabelEn ?? labelEn
    }
}

// MARK: - Language Constants
enum LanguageConstants {
    static let sourceOptions: [LanguageOption] = [
        LanguageOption(id: "auto", labelKo: "자동 감지", labelEn: "Auto Detect", shortLabelKo: "자동", shortLabelEn: "Auto"),
        LanguageOption(id: "ko", labelKo: "한국어", labelEn: "Korean"),
        LanguageOption(id: "en", labelKo: "영어", labelEn: "English"),
        LanguageOption(id: "ja", labelKo: "일본어", labelEn: "Japanese"),
        LanguageOption(
            id: "zh-Hans",
            labelKo: "중국어 (간체)",
            labelEn: "Chinese (Simplified)",
            shortLabelKo: "중국어",
            shortLabelEn: "Chinese"
        ),
        LanguageOption(id: "es", labelKo: "스페인어", labelEn: "Spanish"),
        LanguageOption(id: "fr", labelKo: "프랑스어", labelEn: "French"),
        LanguageOption(id: "de", labelKo: "독일어", labelEn: "German")
    ]

    static let targetOptions: [LanguageOption] = [
        LanguageOption(id: "ko", labelKo: "한국어", labelEn: "Korean"),
        LanguageOption(id: "en", labelKo: "영어", labelEn: "English"),
        LanguageOption(id: "ja", labelKo: "일본어", labelEn: "Japanese"),
        LanguageOption(
            id: "zh-Hans",
            labelKo: "중국어 (간체)",
            labelEn: "Chinese (Simplified)",
            shortLabelKo: "중국어",
            shortLabelEn: "Chinese"
        ),
        LanguageOption(id: "es", labelKo: "스페인어", labelEn: "Spanish"),
        LanguageOption(id: "fr", labelKo: "프랑스어", labelEn: "French"),
        LanguageOption(id: "de", labelKo: "독일어", labelEn: "German")
    ]

    static let directTranslationOptions: [LanguageOption] = targetOptions
}

// MARK: - Translation Header View
struct TranslationHeaderView: View {
    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var sourceLanguage: String
    @Binding var targetLanguage: String
    @Binding var isInsightsPresented: Bool
    let headerHeight: CGFloat

    @State private var isInsightsHovered = false

    var body: some View {
        WorkspaceHeader(height: headerHeight) {
            HStack(spacing: AppSpacing.small + 2) {
                LanguageMenuButton(
                    options: LanguageConstants.sourceOptions,
                    selection: $sourceLanguage,
                    isPrimary: false
                )

                Button(action: swapLanguages) {
                    Image(systemName: "arrow.left.arrow.right")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(theme.textSecondary)
                .help(language.text(ko: "언어 바꾸기", en: "Swap languages"))
                .accessibilityLabel(language.text(ko: "언어 바꾸기", en: "Swap languages"))
                .disabled(sourceLanguage == "auto")

                LanguageMenuButton(
                    options: LanguageConstants.targetOptions,
                    selection: $targetLanguage,
                    isPrimary: true
                )
            }
        } trailing: {
            Button {
                isInsightsPresented.toggle()
            } label: {
                Label(language.text(ko: "인사이트", en: "Insights"), systemImage: "sidebar.right")
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, 2)
                    .frame(minHeight: WorkspaceHeaderToolbarMetrics.controlHeight)
                    .background(
                        isInsightsHovered ? theme.hoverOverlay : Color.clear,
                        in: RoundedRectangle(
                            cornerRadius: WorkspaceHeaderToolbarMetrics.controlCornerRadius,
                            style: .continuous
                        )
                    )
                    .contentShape(
                        RoundedRectangle(
                            cornerRadius: WorkspaceHeaderToolbarMetrics.controlCornerRadius,
                            style: .continuous
                        )
                    )
            }
            .buttonStyle(.borderless)
            .foregroundStyle(isInsightsPresented || isInsightsHovered ? theme.textPrimary : theme.textSecondary)
            .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isInsightsHovered)
            .onHover { isInsightsHovered = $0 }
            .accessibilityLabel(language.text(ko: "인사이트", en: "Insights"))
            .accessibilityValue(
                isInsightsPresented
                    ? language.text(ko: "표시됨", en: "Shown")
                    : language.text(ko: "숨김", en: "Hidden")
            )
            .help(
                isInsightsPresented
                    ? language.text(ko: "인사이트 숨기기", en: "Hide insights")
                    : language.text(ko: "인사이트 보기", en: "Show insights")
            )
        }
    }

    // MARK: - Private Methods

    private func swapLanguages() {
        guard sourceLanguage != "auto" else { return }
        let temp = sourceLanguage
        sourceLanguage = targetLanguage
        targetLanguage = temp
    }
}

// MARK: - Language Menu Button
struct LanguageMenuButton: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let options: [LanguageOption]
    @Binding var selection: String
    let isPrimary: Bool

    @State private var isHovered = false

    var body: some View {
        Menu {
            ForEach(options) { option in
                Button {
                    selection = option.id
                } label: {
                    if option.id == selection {
                        Label(option.label(in: language), systemImage: "checkmark")
                    } else {
                        Text(option.label(in: language))
                    }
                }
            }
        } label: {
            HStack(spacing: AppSpacing.xSmall) {
                Text(currentLabel)
                    .font(typography.control)
                    .tracking(0.5)
                    .foregroundStyle(theme.textPrimary)
                Image(systemName: "chevron.down")
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, AppSpacing.small)
            .padding(.vertical, AppSpacing.xSmall)
            .background(
                RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                    .fill(isHovered ? theme.hoverOverlay : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    // MARK: - Private Properties

    private var accessibilityLabel: String {
        isPrimary
            ? language.text(ko: "도착 언어", en: "Target language")
            : language.text(ko: "출발 언어", en: "Source language")
    }

    private var accessibilityValue: String {
        options.first { $0.id == selection }?.label(in: language)
            ?? language.text(ko: "선택 안 됨", en: "Not selected")
    }

    private var currentLabel: String {
        options.first(where: { $0.id == selection })?.shortLabel(in: language)
            ?? language.text(ko: "선택", en: "Select")
    }
}

// MARK: - Preview

#Preview("Dark") {
    TranslationHeaderView(
        sourceLanguage: .constant("auto"),
        targetLanguage: .constant("ko"),
        isInsightsPresented: .constant(false),
        headerHeight: 44
    )
    .frame(width: 360, height: 60)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    TranslationHeaderView(
        sourceLanguage: .constant("auto"),
        targetLanguage: .constant("ko"),
        isInsightsPresented: .constant(false),
        headerHeight: 44
    )
    .frame(width: 360, height: 60)
    .withTheme()
    .preferredColorScheme(.light)
}
