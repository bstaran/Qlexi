//
//  InsightCard.swift
//  QLexi
//

import SwiftUI

struct InsightCard: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.colorScheme) private var colorScheme
    let icon: String
    let iconColor: Color
    let title: String
    let content: String

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.medium) {
            iconChip

            VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                Text(title)
                    .font(typography.control)
                    .foregroundStyle(theme.textPrimary)

                Text(content)
                    .font(typography.supporting)
                    .foregroundStyle(theme.textPrimary)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassPanel(
            tintColor: glassFill,
            fallbackFill: glassFill
        )
    }

    // MARK: - Icon Chip

    private var iconChip: some View {
        Image(systemName: icon)
            .font(typography.control)
            .foregroundStyle(iconColor)
            .frame(width: 28, height: 28)
            .background(
                chipBackground,
                in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
            )
            .liquidGlassTopHighlight(
                in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
            )
            .accessibilityHidden(true)
    }

    /// Primary cards sit on the muted brand tint; the info card sits on
    /// the neutral hover overlay instead.
    private var chipBackground: Color {
        iconColor == theme.statusInfo ? theme.hoverOverlay : iconColor.opacity(0.16)
    }

    private var glassFill: Color {
        theme.glassPanelBackground.opacity(
            LiquidGlassStyle.insightCardFillOpacity(isDark: colorScheme == .dark)
        )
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
