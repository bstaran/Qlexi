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
        VStack(alignment: .leading, spacing: 12) {
            Text("AI INSIGHTS")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(theme.textTertiary)
                .tracking(1.5)
                .padding(.horizontal, 4)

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
                HStack {
                    ProgressView()
                        .scaleEffect(0.6)
                        .tint(theme.primaryColor)
                    Text("Generating...")
                        .font(.system(size: 11))
                        .foregroundColor(theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
            } else if viewModel.canShowFollowUpButtons {
                insightFollowUpButtons
            } else {
                Text("Translate text to see AI insights")
                    .font(.system(size: 11))
                    .foregroundColor(theme.textPlaceholder)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
            }

            Spacer()
        }
        .padding(12)
    }

    // MARK: - Follow-up Buttons

    private var insightFollowUpButtons: some View {
        VStack(spacing: 8) {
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

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundColor(theme.primaryColor)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text(description)
                        .font(.system(size: 9))
                        .foregroundColor(theme.textTertiary)
                }

                Spacer()
            }
            .padding(10)
            .background(
                isHovered
                    ? theme.buttonSecondaryHover.opacity(0.5)
                    : theme.buttonSecondaryBackground.opacity(0.3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
            .cornerRadius(GlassRadius.small)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Follow-up Button (Legacy - kept for compatibility)
struct FollowUpButton: View {
    @Environment(\.theme) private var theme
    let title: String
    let systemImage: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 10))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(theme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isHovered ? theme.buttonSecondaryHover : theme.buttonSecondaryBackground)
            .cornerRadius(GlassRadius.small)
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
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
