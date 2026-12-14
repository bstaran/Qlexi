import SwiftUI

// MARK: - Accent Color Swatch Button

internal struct AccentColorSwatchButton: View {
    internal let accent: AppAccentColor
    internal let isSelected: Bool
    internal let action: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    internal var body: some View {
        let title = accent.title(in: language)

        Button(action: action) {
            ZStack {
                Circle()
                    .fill(accent.color)
                    .frame(width: AppLayout.iconMedium, height: AppLayout.iconMedium)

                if isSelected {
                    Circle()
                        .strokeBorder(theme.textPrimary, lineWidth: AppStroke.focus)
                        .frame(width: AppLayout.controlSmall, height: AppLayout.controlSmall)
                } else if isHovered {
                    Circle()
                        .strokeBorder(theme.borderColor, lineWidth: AppStroke.hairline)
                        .frame(width: AppLayout.controlSmall, height: AppLayout.controlSmall)
                }
            }
            .frame(width: AppLayout.controlSmall, height: AppLayout.controlSmall)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isSelected)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
