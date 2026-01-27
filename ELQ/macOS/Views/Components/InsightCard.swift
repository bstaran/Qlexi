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
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundColor(iconColor)
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(iconColor)
            }

            Text(content)
                .font(.system(size: 11))
                .foregroundColor(theme.textSecondary)
                .lineLimit(6)
                .lineSpacing(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.buttonSecondaryBackground.opacity(0.3))
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.small)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .cornerRadius(GlassRadius.small)
    }
}

#Preview("Dark") {
    VStack(spacing: 12) {
        InsightCard(
            icon: "lightbulb",
            iconColor: Color(red: 38/255, green: 140/255, blue: 242/255),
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
    .background(Color(red: 16/255, green: 25/255, blue: 34/255))
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    VStack(spacing: 12) {
        InsightCard(
            icon: "lightbulb",
            iconColor: Color(red: 38/255, green: 140/255, blue: 242/255),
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
    .background(Color(red: 248/255, green: 250/255, blue: 252/255))
    .withTheme()
    .preferredColorScheme(.light)
}
