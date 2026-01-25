//
//  InsightCard.swift
//  ELQ
//

import SwiftUI

struct InsightCard: View {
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
                .foregroundColor(GlassTheme.textSecondary)
                .lineLimit(6)
                .lineSpacing(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.03))
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.small)
                .stroke(GlassTheme.borderColor, lineWidth: 1)
        )
        .cornerRadius(GlassRadius.small)
    }
}

#Preview {
    VStack(spacing: 12) {
        InsightCard(
            icon: "lightbulb",
            iconColor: GlassTheme.primaryColor,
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
    .background(GlassTheme.windowBackground)
}
