import SwiftUI

// MARK: - Selectable Row

internal struct SelectableRow: View {
    internal enum Size: CaseIterable, Equatable, Sendable {
        case row
        case tall
        case square

        internal var height: CGFloat {
            switch self {
            case .row:
                return AppLayout.controlMedium
            case .tall:
                return AppLayout.controlLarge
            case .square:
                return AppLayout.navButtonSize
            }
        }

        internal var iconSize: CGFloat {
            switch self {
            case .row, .tall:
                return AppLayout.iconMedium
            case .square:
                return AppLayout.iconLarge
            }
        }

        internal var cornerRadius: CGFloat {
            switch self {
            case .row, .tall:
                return AppRadius.small
            case .square:
                return AppRadius.medium
            }
        }
    }

    internal struct Colors {
        internal let background: Color
        internal let icon: Color
        internal let title: Color
    }

    private let title: String
    private let systemImage: String
    private let size: Size
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    internal init(
        _ title: String,
        systemImage: String,
        size: Size = .row,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.size = size
        self.isSelected = isSelected
        self.action = action
    }

    internal var body: some View {
        let colors = Self.resolveColors(
            isSelected: isSelected,
            isHovered: isHovered,
            theme: theme
        )
        let shape = AppRadius.shape(size.cornerRadius)

        Button(action: action) {
            rowLabel(colors: colors)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .background(colors.background, in: shape)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isSelected)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private func rowLabel(colors: Colors) -> some View {
        switch size {
        case .square:
            Image(systemName: systemImage)
                .font(.system(size: size.iconSize, weight: .regular))
                .foregroundStyle(colors.icon)
                .frame(width: size.height, height: size.height)
        case .row, .tall:
            HStack(spacing: AppSpacing.small) {
                Image(systemName: systemImage)
                    .font(.system(size: size.iconSize, weight: .medium))
                    .foregroundStyle(colors.icon)
                    .frame(width: size.iconSize, alignment: .center)

                Text(title)
                    .font(typography.control)
                    .foregroundStyle(colors.title)
                    .lineLimit(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, AppSpacing.small)
            .frame(maxWidth: .infinity, minHeight: size.height, alignment: .leading)
        }
    }

    internal static func resolveColors(
        isSelected: Bool,
        isHovered: Bool,
        theme: AnyThemeColors
    ) -> Colors {
        if isSelected {
            return Colors(
                background: theme.brandPrimaryMuted,
                icon: theme.brandPrimary,
                title: theme.textPrimary
            )
        }
        if isHovered {
            return Colors(
                background: theme.hoverOverlay,
                icon: theme.textPrimary,
                title: theme.textPrimary
            )
        }
        return Colors(
            background: .clear,
            icon: theme.textSecondary,
            title: theme.textPrimary
        )
    }
}

// MARK: - Preview

#Preview("Light") {
    VStack(alignment: .leading, spacing: AppSpacing.xxSmall) {
        SelectableRow("일반", systemImage: "gearshape", size: .tall, isSelected: true) {}
        SelectableRow("외관", systemImage: "paintbrush", size: .tall, isSelected: false) {}
        SelectableRow("설정", systemImage: "gearshape", size: .row, isSelected: false) {}
        SelectableRow("번역", systemImage: "character.bubble", size: .square, isSelected: true) {}
    }
    .frame(width: AppLayout.sidebarExpanded)
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack(alignment: .leading, spacing: AppSpacing.xxSmall) {
        SelectableRow("일반", systemImage: "gearshape", size: .tall, isSelected: true) {}
        SelectableRow("외관", systemImage: "paintbrush", size: .tall, isSelected: false) {}
        SelectableRow("설정", systemImage: "gearshape", size: .row, isSelected: false) {}
        SelectableRow("번역", systemImage: "character.bubble", size: .square, isSelected: true) {}
    }
    .frame(width: AppLayout.sidebarExpanded)
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
