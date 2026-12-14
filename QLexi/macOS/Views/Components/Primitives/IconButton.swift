import SwiftUI

// MARK: - Icon Button

internal struct IconButton: View {
    internal enum Size: CaseIterable, Equatable, Sendable {
        case regular
        case small

        internal var dimension: CGFloat {
            switch self {
            case .regular:
                return AppLayout.controlMedium
            case .small:
                return AppLayout.controlSmall
            }
        }
    }

    internal enum Emphasis: CaseIterable, Equatable, Sendable {
        case standard
        case favorite
    }

    internal struct Colors {
        internal let background: Color
        internal let foreground: Color
    }

    private let systemImage: String
    private let helpText: String
    private let accessibilityLabelText: String
    private let size: Size
    private let isOn: Bool
    private let emphasis: Emphasis
    private let action: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    internal init(
        _ systemImage: String,
        help: String,
        accessibilityLabel: String? = nil,
        size: Size = .regular,
        isOn: Bool = false,
        emphasis: Emphasis = .standard,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.helpText = help
        self.accessibilityLabelText = accessibilityLabel ?? help
        self.size = size
        self.isOn = isOn
        self.emphasis = emphasis
        self.action = action
    }

    internal var body: some View {
        let colors = Self.resolveColors(
            isHovered: isHovered,
            isOn: isOn,
            isEnabled: isEnabled,
            emphasis: emphasis,
            theme: theme
        )
        let shape = AppRadius.shape(AppRadius.small)

        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: AppLayout.iconSmall, weight: .medium))
                .foregroundStyle(colors.foreground)
                .frame(width: size.dimension, height: size.dimension)
                .background(colors.background, in: shape)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : AppOpacity.disabled)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isOn)
        .help(helpText)
        .accessibilityLabel(accessibilityLabelText)
        .onHover { isHovered = $0 }
    }

    internal static func resolveColors(
        isHovered: Bool,
        isOn: Bool,
        isEnabled: Bool = true,
        emphasis: Emphasis,
        theme: AnyThemeColors
    ) -> Colors {
        guard isEnabled else {
            return Colors(background: .clear, foreground: theme.textSecondary)
        }
        if isOn {
            switch emphasis {
            case .standard:
                return Colors(background: theme.brandPrimaryMuted, foreground: theme.brandPrimary)
            case .favorite:
                return Colors(background: .clear, foreground: theme.statusWarning)
            }
        }
        if isHovered {
            return Colors(background: theme.hoverOverlay, foreground: theme.textPrimary)
        }
        return Colors(background: .clear, foreground: theme.textSecondary)
    }
}

// MARK: - Icon Button Group

internal struct IconButtonGroup<Content: View>: View {
    private let content: Content

    internal init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    internal var body: some View {
        HStack(spacing: AppSpacing.xxSmall) {
            content
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    IconButtonGroup {
        IconButton("doc.on.doc", help: "복사") {}
        IconButton("speaker.wave.2", help: "읽기", isOn: true) {}
        IconButton("star.fill", help: "즐겨찾기", isOn: true, emphasis: .favorite) {}
        IconButton("eye", help: "보기", size: .small) {}
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    IconButtonGroup {
        IconButton("doc.on.doc", help: "복사") {}
        IconButton("speaker.wave.2", help: "읽기", isOn: true) {}
        IconButton("star.fill", help: "즐겨찾기", isOn: true, emphasis: .favorite) {}
        IconButton("eye", help: "보기", size: .small) {}
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
