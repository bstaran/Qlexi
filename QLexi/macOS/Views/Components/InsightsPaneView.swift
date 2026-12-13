//
//  InsightsPaneView.swift
//  QLexi
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

// MARK: - Insights Pane View
struct InsightsPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.compactMode) private var compactMode
    @Environment(\.appLanguage) private var language
    let viewModel: ChatViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            Label(language.text(ko: "인사이트", en: "Insights"), systemImage: "sparkles")
                .font(typography.sectionTitle)
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, AppSpacing.xSmall)

            if viewModel.hasFollowUpResults {
                ScrollView {
                    LiquidGlassContainer(spacing: AppSpacing.medium) {
                        VStack(spacing: AppSpacing.medium) {
                            if let grammar = viewModel.lastGrammarExplanation {
                                InsightCard(
                                    icon: "lightbulb",
                                    iconColor: theme.brandPrimary,
                                    chipBackground: theme.brandPrimaryMuted,
                                    title: language.text(ko: "문법 팁", en: "Grammar Tips"),
                                    content: grammar
                                )
                            }

                            if let alternatives = viewModel.lastAlternativeSuggestions {
                                InsightCard(
                                    icon: "sparkles",
                                    iconColor: theme.statusInfo,
                                    title: language.text(ko: "일상 표현", en: "Alternatives"),
                                    content: alternatives
                                )
                            }

                            if let vocabulary = viewModel.lastVocabularyExplanation {
                                InsightCard(
                                    icon: "character.book.closed",
                                    iconColor: theme.statusWarning,
                                    title: language.text(ko: "어휘", en: "Vocabulary"),
                                    content: vocabulary
                                )
                            }
                        }
                        .padding(AppSpacing.xSmall)
                    }
                }
                .scrollIndicators(.never)
            } else if viewModel.isLoading && viewModel.hasRequestedFollowUp {
                ProgressView(language.text(ko: "인사이트 생성 중…", en: "Generating insights…"))
                    .font(typography.supporting)
                    .controlSize(.small)
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, AppSpacing.small)
            } else if viewModel.canShowFollowUpButtons {
                insightFollowUpButtons
            } else {
                ContentUnavailableView(
                    language.text(ko: "아직 인사이트가 없습니다", en: "No Insights Yet"),
                    systemImage: "sparkles",
                    description: Text(
                        language.text(
                            ko: "번역 후 문법과 표현 팁이 여기에 표시됩니다.",
                            en: "Grammar and expression tips will appear here after translation."
                        )
                    )
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(compactMode ? AppSpacing.small : AppSpacing.medium)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(theme.insightsBackground)
    }

    // MARK: - Follow-up Buttons

    private var insightFollowUpButtons: some View {
        VStack(spacing: AppSpacing.small) {
            InsightActionButton(
                icon: "lightbulb",
                title: language.text(ko: "문법 팁", en: "Grammar Tips"),
                description: language.text(ko: "문법 패턴 설명", en: "Explain grammar patterns"),
                action: { viewModel.explainGrammar() }
            )

            InsightActionButton(
                icon: "sparkles",
                title: language.text(ko: "다른 표현", en: "Alternative Expressions"),
                description: language.text(ko: "비슷한 말 제안", en: "Suggest similar phrasing"),
                action: { viewModel.suggestAlternatives() }
            )

            InsightActionButton(
                icon: "character.book.closed",
                title: language.text(ko: "어휘", en: "Vocabulary"),
                description: language.text(ko: "단어 설명", en: "Explain key words"),
                action: { viewModel.explainVocabulary() }
            )
        }
    }
}

// MARK: - Insight Action Button
struct InsightActionButton: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let icon: String
    let title: String
    let description: String
    let action: () -> Void

    @State private var isHovered = false

    private var buttonShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.small + 2) {
                Image(systemName: icon)
                    .font(typography.supporting)
                    .foregroundStyle(isHovered ? theme.textPrimary : theme.textSecondary)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(typography.control)
                        .foregroundStyle(theme.textPrimary)
                    Text(description)
                        .font(typography.metadata)
                        .foregroundStyle(theme.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
            }
            .padding(.horizontal, AppSpacing.xSmall)
            .padding(.vertical, AppSpacing.xSmall + 2)
            .background(isHovered ? theme.hoverOverlay : .clear, in: buttonShape)
            .contentShape(buttonShape)
        }
        .buttonStyle(.borderless)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preview

#Preview("Dark") {
    InsightsPaneView(viewModel: ChatViewModel())
        .frame(width: 360, height: 400)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    InsightsPaneView(viewModel: ChatViewModel())
        .frame(width: 360, height: 400)
        .withTheme()
        .preferredColorScheme(.light)
}
