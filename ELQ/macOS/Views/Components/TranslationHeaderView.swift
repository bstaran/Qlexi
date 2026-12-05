//
//  TranslationHeaderView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

// MARK: - Language Option Model
struct LanguageOption: Identifiable {
    let id: String
    let label: String
    let shortLabel: String

    init(id: String, label: String, shortLabel: String? = nil) {
        self.id = id
        self.label = label
        self.shortLabel = shortLabel ?? label
    }
}

// MARK: - Language Constants
enum LanguageConstants {
    static let sourceOptions: [LanguageOption] = [
        LanguageOption(id: "auto", label: "자동 감지", shortLabel: "자동"),
        LanguageOption(id: "ko", label: "한국어", shortLabel: "한국어"),
        LanguageOption(id: "en", label: "영어", shortLabel: "영어"),
        LanguageOption(id: "ja", label: "일본어", shortLabel: "일본어"),
        LanguageOption(id: "zh-Hans", label: "중국어 (간체)", shortLabel: "중국어"),
        LanguageOption(id: "es", label: "스페인어", shortLabel: "스페인어"),
        LanguageOption(id: "fr", label: "프랑스어", shortLabel: "프랑스어"),
        LanguageOption(id: "de", label: "독일어", shortLabel: "독일어")
    ]

    static let targetOptions: [LanguageOption] = [
        LanguageOption(id: "ko", label: "한국어", shortLabel: "한국어"),
        LanguageOption(id: "en", label: "영어", shortLabel: "영어"),
        LanguageOption(id: "ja", label: "일본어", shortLabel: "일본어"),
        LanguageOption(id: "zh-Hans", label: "중국어 (간체)", shortLabel: "중국어"),
        LanguageOption(id: "es", label: "스페인어", shortLabel: "스페인어"),
        LanguageOption(id: "fr", label: "프랑스어", shortLabel: "프랑스어"),
        LanguageOption(id: "de", label: "독일어", shortLabel: "독일어")
    ]

    static let directTranslationOptions: [LanguageOption] = targetOptions
}

// MARK: - Translation Header View
struct TranslationHeaderView: View {
    @Binding var sourceLanguage: String
    @Binding var targetLanguage: String
    @Binding var isInsightsPresented: Bool
    let headerHeight: CGFloat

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
                .help("언어 바꾸기")
                .accessibilityLabel("언어 바꾸기")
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
                Label("인사이트", systemImage: "sidebar.right")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("인사이트")
            .accessibilityValue(isInsightsPresented ? "표시됨" : "숨김")
            .help(isInsightsPresented ? "인사이트 숨기기" : "인사이트 보기")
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
                        Label(option.label, systemImage: "checkmark")
                    } else {
                        Text(option.label)
                    }
                }
            }
        } label: {
            HStack(spacing: AppSpacing.xSmall) {
                Text(currentLabel)
                    .font(typography.control)
                    .tracking(0.5)
                    .foregroundColor(isPrimary ? theme.primaryColor : theme.textSecondary)
                Image(systemName: "chevron.down")
                    .font(typography.metadata)
                    .foregroundColor(isPrimary ? theme.primaryColor : theme.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, AppSpacing.small)
            .padding(.vertical, AppSpacing.xSmall)
            .background(
                RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                    .fill(isHovered ? theme.brandPrimaryMuted : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    // MARK: - Private Properties

    private var accessibilityLabel: String {
        isPrimary ? "도착 언어" : "출발 언어"
    }

    private var accessibilityValue: String {
        options.first { $0.id == selection }?.label ?? "선택 안 됨"
    }

    private var currentLabel: String {
        options.first(where: { $0.id == selection })?.shortLabel ?? "선택"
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
