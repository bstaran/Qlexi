//
//  InsightCard.swift
//  QLexi
//

import SwiftUI

struct InsightCard: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.compactMode) private var compactMode
    let icon: String
    let iconColor: Color
    var chipBackground: Color?
    let title: String
    let content: String

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: GlassRadius.large, style: .continuous)
    }

    private var iconChipShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            HStack(spacing: AppSpacing.small) {
                Image(systemName: icon)
                    .font(typography.control)
                    .foregroundStyle(iconColor)
                    .frame(width: 28, height: 28)
                    .background(chipBackground ?? theme.hoverOverlay, in: iconChipShape)
                    .accessibilityHidden(true)

                Text(title)
                    .font(typography.control)
                    .foregroundStyle(theme.textPrimary)
            }

            HUDMarkdownDocumentView(markdown: content, bodyRole: .supporting)
        }
        .padding(compactMode ? AppSpacing.small : AppSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassSurface(in: cardShape)
    }
}

#Preview("Dark") {
    VStack(spacing: AppSpacing.medium) {
        InsightCard(
            icon: "lightbulb",
            iconColor: SystemThemeColors().brandPrimary,
            title: "문법 팁",
            content: "Use \"O-genki desu ka\" for a more standard polite greeting in Japanese."
        )

        InsightCard(
            icon: "sparkles",
            iconColor: SystemThemeColors().statusInfo,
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
            iconColor: SystemThemeColors().brandPrimary,
            title: "문법 팁",
            content: "Use \"O-genki desu ka\" for a more standard polite greeting in Japanese."
        )

        InsightCard(
            icon: "sparkles",
            iconColor: SystemThemeColors().statusInfo,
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
