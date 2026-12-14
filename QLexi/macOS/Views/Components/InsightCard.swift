//
//  InsightCard.swift
//  QLexi
//

import SwiftUI

struct InsightCard: View {
    @Environment(\.typography) private var typography
    let icon: String
    let iconColor: Color
    let title: String
    let content: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            Label(title, systemImage: icon)
                .font(typography.control)
                .foregroundStyle(iconColor)

            HUDMarkdownDocumentView(markdown: content, bodyRole: .supporting)
        }
        .padding(.horizontal, AppSpacing.xSmall)
        .padding(.vertical, AppSpacing.small)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Dark") {
    VStack(spacing: AppSpacing.medium) {
        InsightCard(
            icon: "lightbulb",
            iconColor: SystemThemeColors().textSecondary,
            title: "문법 팁",
            content: "Use \"O-genki desu ka\" for a more standard polite greeting in Japanese."
        )

        InsightCard(
            icon: "sparkles",
            iconColor: SystemThemeColors().textSecondary,
            title: "일상 표현",
            content: "Casual form: informal greeting used with friends."
        )
    }
    .padding()
    .frame(width: 220)
    .background(Color(nsColor: .windowBackgroundColor))
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    VStack(spacing: AppSpacing.medium) {
        InsightCard(
            icon: "lightbulb",
            iconColor: SystemThemeColors().textSecondary,
            title: "문법 팁",
            content: "Use \"O-genki desu ka\" for a more standard polite greeting in Japanese."
        )

        InsightCard(
            icon: "sparkles",
            iconColor: SystemThemeColors().textSecondary,
            title: "일상 표현",
            content: "Casual form: informal greeting used with friends."
        )
    }
    .padding()
    .frame(width: 220)
    .background(Color(nsColor: .windowBackgroundColor))
    .withTheme()
    .preferredColorScheme(.light)
}
