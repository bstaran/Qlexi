//
//  InsightsPaneView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

// MARK: - Insights Pane View
struct InsightsPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    let viewModel: ChatViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            Label("인사이트", systemImage: "sparkles")
                .font(typography.sectionTitle)
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, AppSpacing.xSmall)

            if viewModel.hasFollowUpResults {
                ScrollView {
                    VStack(spacing: AppSpacing.small + 2) {
                        if let grammar = viewModel.lastGrammarExplanation {
                            InsightCard(
                                icon: "lightbulb",
                                iconColor: theme.primaryColor,
                                title: "문법 팁",
                                content: grammar
                            )
                        }

                        if let alternatives = viewModel.lastAlternativeSuggestions {
                            InsightCard(
                                icon: "sparkles",
                                iconColor: theme.statusInfo,
                                title: "일상 표현",
                                content: alternatives
                            )
                        }

                        if let vocabulary = viewModel.lastVocabularyExplanation {
                            InsightCard(
                                icon: "character.book.closed",
                                iconColor: theme.statusWarning,
                                title: "어휘",
                                content: vocabulary
                            )
                        }
                    }
                }
            } else if viewModel.isLoading && viewModel.hasRequestedFollowUp {
                ProgressView("인사이트 생성 중…")
                    .font(typography.supporting)
                    .controlSize(.small)
                    .tint(theme.primaryColor)
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, AppSpacing.small)
            } else if viewModel.canShowFollowUpButtons {
                insightFollowUpButtons
            } else {
                ContentUnavailableView(
                    "아직 인사이트가 없습니다",
                    systemImage: "sparkles",
                    description: Text("번역 후 문법·표현 팁이 여기에 표시됩니다.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(AppSpacing.medium)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(theme.insightsBackground)
    }

    // MARK: - Follow-up Buttons

    private var insightFollowUpButtons: some View {
        VStack(spacing: AppSpacing.small) {
            InsightActionButton(
                icon: "lightbulb",
                title: "문법 팁",
                description: "문법 패턴 설명",
                action: { viewModel.explainGrammar() }
            )

            InsightActionButton(
                icon: "sparkles",
                title: "다른 표현",
                description: "비슷한 말 제안",
                action: { viewModel.suggestAlternatives() }
            )

            InsightActionButton(
                icon: "character.book.closed",
                title: "어휘",
                description: "단어 설명",
                action: { viewModel.explainVocabulary() }
            )
        }
    }
}

// MARK: - Insight Action Button
struct InsightActionButton: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    let icon: String
    let title: String
    let description: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.small + 2) {
                Image(systemName: icon)
                    .font(typography.supporting)
                    .foregroundStyle(theme.primaryColor)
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
            .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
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
