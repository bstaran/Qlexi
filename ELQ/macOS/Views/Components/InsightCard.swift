//
//  InsightCard.swift
//  ELQ
//

import SwiftUI

struct InsightCard: View {
    @Environment(\.theme) private var theme
    let icon: String
    let iconColor: Color
    let title: String
    let content: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(AppTypography.control)
                .foregroundStyle(iconColor)

            Text(content)
                .font(AppTypography.supporting)
                .foregroundStyle(theme.textPrimary)
                .textSelection(.enabled)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Dark") {
    VStack(spacing: 12) {
        InsightCard(
            icon: "lightbulb",
            iconColor: .accentColor,
            title: "Grammar Tip",
            content: "Use \"O-genki desu ka\" for a more standard polite greeting in Japanese."
        )

        InsightCard(
            icon: "sparkles",
            iconColor: Color.purple,
            title: "Daily Usage",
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
    VStack(spacing: 12) {
        InsightCard(
            icon: "lightbulb",
            iconColor: .accentColor,
            title: "Grammar Tip",
            content: "Use \"O-genki desu ka\" for a more standard polite greeting in Japanese."
        )

        InsightCard(
            icon: "sparkles",
            iconColor: Color.purple,
            title: "Daily Usage",
            content: "Casual form: informal greeting used with friends."
        )
    }
    .padding()
    .frame(width: 220)
    .background(Color(nsColor: .windowBackgroundColor))
    .withTheme()
    .preferredColorScheme(.light)
}
