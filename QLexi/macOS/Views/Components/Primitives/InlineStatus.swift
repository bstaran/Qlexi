import SwiftUI

// MARK: - Inline Status

internal struct InlineStatus: View {
    internal enum Kind: CaseIterable, Equatable, Sendable {
        case progress
        case success
        case error
    }

    internal enum Size: CaseIterable, Equatable, Sendable {
        case regular
        case small
    }

    private let kind: Kind
    private let message: String
    private let size: Size

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal init(
        _ kind: Kind,
        _ message: String,
        size: Size = .regular
    ) {
        self.kind = kind
        self.message = message
        self.size = size
    }

    internal static func progress(
        _ message: String,
        size: Size = .regular
    ) -> InlineStatus {
        InlineStatus(.progress, message, size: size)
    }

    internal static func success(
        _ message: String,
        size: Size = .small
    ) -> InlineStatus {
        InlineStatus(.success, message, size: size)
    }

    internal static func error(
        _ message: String,
        size: Size = .regular
    ) -> InlineStatus {
        InlineStatus(.error, message, size: size)
    }

    internal var body: some View {
        HStack(spacing: Self.spacing(for: size)) {
            leadingElement

            Text(message)
                .font(typography.font(for: Self.typographyRole(for: size)))
                .foregroundStyle(Self.textColor(for: kind, theme: theme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .transition(AppMotion.opacityTransition)
    }

    @ViewBuilder
    private var leadingElement: some View {
        switch kind {
        case .progress:
            ProgressView()
                .controlSize(.small)
        case .success, .error:
            if let iconName = Self.systemImage(for: kind) {
                Image(systemName: iconName)
                    .font(.system(size: AppLayout.iconSmall, weight: .medium))
                    .foregroundStyle(Self.iconColor(for: kind, theme: theme))
            }
        }
    }

    internal static func systemImage(for kind: Kind) -> String? {
        switch kind {
        case .progress:
            return nil
        case .success:
            return "checkmark.circle.fill"
        case .error:
            return "exclamationmark.triangle"
        }
    }

    internal static func spacing(for size: Size) -> CGFloat {
        switch size {
        case .regular:
            return AppSpacing.small
        case .small:
            return AppSpacing.xSmall
        }
    }

    internal static func typographyRole(for size: Size) -> AppTypographyRole {
        switch size {
        case .regular:
            return .supporting
        case .small:
            return .metadata
        }
    }

    internal static func iconColor(
        for kind: Kind,
        theme: AnyThemeColors
    ) -> Color {
        switch kind {
        case .progress:
            return theme.textSecondary
        case .success:
            return theme.statusSuccess
        case .error:
            return theme.statusError
        }
    }

    internal static func textColor(
        for kind: Kind,
        theme: AnyThemeColors
    ) -> Color {
        switch kind {
        case .progress, .success:
            return theme.textSecondary
        case .error:
            return theme.statusError
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    VStack(alignment: .leading, spacing: AppSpacing.small) {
        InlineStatus.progress("조회 중…")
        InlineStatus.success("단어장에 저장되었습니다")
        InlineStatus.error("연결에 실패했습니다")
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack(alignment: .leading, spacing: AppSpacing.small) {
        InlineStatus.progress("조회 중…")
        InlineStatus.success("단어장에 저장되었습니다")
        InlineStatus.error("연결에 실패했습니다")
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
