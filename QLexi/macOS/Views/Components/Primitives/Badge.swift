import SwiftUI

// MARK: - Badge

internal struct Badge: View {
    internal enum Tone: CaseIterable, Equatable, Sendable {
        case neutral
        case brand
        case success
        case error
        case warning
    }

    internal struct Colors {
        internal let foreground: Color
        internal let background: Color
    }

    private let title: String
    private let tone: Tone
    private let systemImage: String?
    private let isProgress: Bool

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal init(
        _ title: String,
        tone: Tone = .neutral,
        systemImage: String? = nil,
        isProgress: Bool = false
    ) {
        self.title = title
        self.tone = tone
        self.systemImage = systemImage
        self.isProgress = isProgress
    }

    internal var body: some View {
        let colors = Self.resolveColors(for: tone, theme: theme)

        HStack(spacing: AppSpacing.xSmall) {
            if isProgress {
                ProgressView()
                    .controlSize(.mini)
            } else if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: AppLayout.iconSmall, weight: .semibold))
            }

            Text(title)
                .font(typography.metadataStrong)
        }
        .foregroundStyle(colors.foreground)
        .padding(.horizontal, AppSpacing.small)
        .padding(.vertical, AppSpacing.xxSmall)
        .background(colors.background, in: Capsule())
        .fixedSize()
    }

    internal static func resolveColors(
        for tone: Tone,
        theme: AnyThemeColors
    ) -> Colors {
        switch tone {
        case .neutral:
            return Colors(foreground: theme.textSecondary, background: theme.hoverOverlay)
        case .brand:
            return Colors(foreground: theme.brandPrimary, background: theme.brandPrimaryMuted)
        case .success:
            return Colors(foreground: theme.statusSuccess, background: theme.successTint)
        case .error:
            return Colors(foreground: theme.statusError, background: theme.errorTint)
        case .warning:
            return Colors(foreground: theme.statusWarning, background: theme.warningTint)
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    HStack(spacing: AppSpacing.small) {
        Badge("일반 번역", tone: .neutral)
        Badge("선택됨", tone: .brand)
        Badge("연결됨", tone: .success, systemImage: "checkmark.circle.fill")
        Badge("실패", tone: .error, systemImage: "exclamationmark.triangle.fill")
        Badge("확인 중", tone: .warning, isProgress: true)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    HStack(spacing: AppSpacing.small) {
        Badge("일반 번역", tone: .neutral)
        Badge("선택됨", tone: .brand)
        Badge("연결됨", tone: .success, systemImage: "checkmark.circle.fill")
        Badge("실패", tone: .error, systemImage: "exclamationmark.triangle.fill")
        Badge("확인 중", tone: .warning, isProgress: true)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
