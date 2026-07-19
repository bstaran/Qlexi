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
    let viewModel: ChatViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            Label("AI Insights", systemImage: "sparkles")
                .font(AppTypography.sectionTitle)
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, AppSpacing.xSmall)

            if viewModel.hasFollowUpResults {
                ScrollView {
                    VStack(spacing: 10) {
                        if let grammar = viewModel.lastGrammarExplanation {
                            InsightCard(
                                icon: "lightbulb",
                                iconColor: theme.primaryColor,
                                title: "Grammar Tip",
                                content: grammar
                            )
                        }

                        if let alternatives = viewModel.lastAlternativeSuggestions {
                            InsightCard(
                                icon: "sparkles",
                                iconColor: theme.statusInfo,
                                title: "Daily Usage",
                                content: alternatives
                            )
                        }

                        if let vocabulary = viewModel.lastVocabularyExplanation {
                            InsightCard(
                                icon: "character.book.closed",
                                iconColor: theme.statusWarning,
                                title: "Vocabulary",
                                content: vocabulary
                            )
                        }
                    }
                }
            } else if viewModel.isLoading && viewModel.hasRequestedFollowUp {
                ProgressView("Generating insights…")
                    .font(AppTypography.supporting)
                    .controlSize(.small)
                    .tint(theme.primaryColor)
                    .foregroundStyle(theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, AppSpacing.small)
            } else if viewModel.canShowFollowUpButtons {
                insightFollowUpButtons
            } else {
                ContentUnavailableView(
                    "No Insights Yet",
                    systemImage: "sparkles",
                    description: Text("Translate text to explore grammar, alternatives, and vocabulary.")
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
                title: "Grammar Tips",
                description: "Explain grammar patterns",
                action: { viewModel.explainGrammar() }
            )

            InsightActionButton(
                icon: "sparkles",
                title: "Alternatives",
                description: "Other ways to say it",
                action: { viewModel.suggestAlternatives() }
            )

            InsightActionButton(
                icon: "character.book.closed",
                title: "Vocabulary",
                description: "Word explanations",
                action: { viewModel.explainVocabulary() }
            )
        }
    }
}

// MARK: - Insight Action Button
struct InsightActionButton: View {
    @Environment(\.theme) private var theme
    let icon: String
    let title: String
    let description: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(AppTypography.supporting)
                    .foregroundStyle(theme.primaryColor)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(AppTypography.control)
                        .foregroundStyle(theme.textPrimary)
                    Text(description)
                        .font(AppTypography.metadata)
                        .foregroundStyle(theme.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(AppTypography.metadata)
                    .foregroundStyle(theme.textSecondary)
            }
            .padding(.horizontal, AppSpacing.xSmall)
            .padding(.vertical, 6)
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
