import SwiftUI

// MARK: - Workspace Header Leading Clearance

private struct WorkspaceHeaderLeadingClearanceKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var workspaceHeaderLeadingClearance: CGFloat {
        get { self[WorkspaceHeaderLeadingClearanceKey.self] }
        set { self[WorkspaceHeaderLeadingClearanceKey.self] = newValue }
    }
}

// MARK: - Workspace Header

internal struct WorkspaceHeader<Leading: View, Trailing: View>: View {
    @Environment(\.typography) private var typography
    @Environment(\.workspaceHeaderLeadingClearance) private var leadingClearance
    private let height: CGFloat
    private let leading: Leading
    private let trailing: Trailing

    internal init(
        height: CGFloat,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.height = height
        self.leading = leading()
        self.trailing = trailing()
    }

    internal var body: some View {
        HStack(spacing: AppSpacing.medium) {
            leading
            Spacer(minLength: AppSpacing.medium)
            WorkspaceHeaderToolbar {
                trailing
            }
        }
        .font(typography.control)
        .padding(.leading, AppSpacing.large + leadingClearance)
        .padding(.trailing, AppSpacing.large)
        .frame(height: height)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Workspace Header Toolbar Metrics

internal enum WorkspaceHeaderToolbarMetrics {
    internal static let height: CGFloat = 32
    internal static let controlHeight: CGFloat = 24
    internal static let cornerRadius: CGFloat = GlassRadius.large
    internal static let controlCornerRadius: CGFloat = GlassRadius.medium
    internal static let itemSpacing: CGFloat = 2
    internal static let searchWidth: CGFloat = 180
}

// MARK: - Workspace Header Toolbar

/// Groups trailing workspace header controls inside a single floating Liquid Glass capsule.
internal struct WorkspaceHeaderToolbar<Content: View>: View {
    private let content: Content

    internal init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    internal var body: some View {
        LiquidGlassContainer {
            HStack(spacing: WorkspaceHeaderToolbarMetrics.itemSpacing) {
                content
            }
            .padding(.horizontal, AppSpacing.xSmall)
            .padding(.vertical, AppSpacing.xSmall)
            .frame(minHeight: WorkspaceHeaderToolbarMetrics.height)
            .liquidGlassSurface(in: Capsule())
        }
    }
}

// MARK: - Workspace Header Search Container

/// Hosts a plain search `TextField` on a subtle `hover-overlay` capsule inside `WorkspaceHeaderToolbar`.
internal struct WorkspaceHeaderSearchContainer<Field: View>: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    private let hasText: Bool
    private let clearHelp: String
    private let onClear: () -> Void
    private let field: Field

    internal init(
        hasText: Bool = false,
        clearHelp: String = "",
        onClear: @escaping () -> Void = {},
        @ViewBuilder field: () -> Field
    ) {
        self.hasText = hasText
        self.clearHelp = clearHelp
        self.onClear = onClear
        self.field = field()
    }

    internal var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .accessibilityHidden(true)

            field
                .textFieldStyle(.plain)
                .font(typography.supporting)
                .foregroundStyle(theme.textPrimary)

            if hasText {
                Button(action: onClear) {
                    Image(systemName: "xmark.circle.fill")
                        .font(typography.metadata)
                        .foregroundStyle(theme.textSecondary)
                }
                .buttonStyle(.plain)
                .help(clearHelp)
                .accessibilityLabel(clearHelp)
            }
        }
        .padding(.horizontal, AppSpacing.small)
        .padding(.vertical, 3)
        .frame(width: WorkspaceHeaderToolbarMetrics.searchWidth)
        .frame(minHeight: WorkspaceHeaderToolbarMetrics.controlHeight)
        .background(
            theme.hoverOverlay,
            in: RoundedRectangle(
                cornerRadius: WorkspaceHeaderToolbarMetrics.controlCornerRadius,
                style: .continuous
            )
        )
    }
}

// MARK: - Workspace Header Toolbar Control Label

/// Capsule-fitting label for toolbar menus and icon toggles inside `WorkspaceHeaderToolbar`.
internal struct WorkspaceHeaderToolbarChipLabel<Content: View>: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let isActive: Bool
    private let isDestructive: Bool
    private let isDisabled: Bool
    private let content: Content

    @State private var isHovered = false

    internal init(
        isActive: Bool = false,
        isDestructive: Bool = false,
        isDisabled: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.isActive = isActive
        self.isDestructive = isDestructive
        self.isDisabled = isDisabled
        self.content = content()
    }

    private var chipShape: RoundedRectangle {
        RoundedRectangle(
            cornerRadius: WorkspaceHeaderToolbarMetrics.controlCornerRadius,
            style: .continuous
        )
    }

    internal var body: some View {
        content
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, AppSpacing.small)
            .padding(.vertical, 2)
            .frame(minWidth: 28, minHeight: WorkspaceHeaderToolbarMetrics.controlHeight)
            .background(backgroundColor, in: chipShape)
            .contentShape(chipShape)
            .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
            .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isActive)
            .onHover { isHovered = $0 }
    }

    private var backgroundColor: Color {
        if isDisabled {
            return .clear
        }
        if isActive {
            return theme.brandPrimaryMuted
        }
        return isHovered ? theme.hoverOverlay : .clear
    }

    private var foregroundColor: Color {
        if isDisabled {
            return theme.textTertiary
        }
        if isDestructive {
            return theme.deleteAction
        }
        if isActive {
            return theme.brandPrimary
        }
        return isHovered ? theme.textPrimary : theme.textSecondary
    }
}
