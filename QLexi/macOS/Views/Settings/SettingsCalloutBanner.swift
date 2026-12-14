import SwiftUI

// MARK: - Settings Callout Banner

internal struct SettingsCalloutBanner: View {
    internal enum Tone: CaseIterable, Equatable, Sendable {
        case error
        case warning

        internal func foregroundColor(in theme: AnyThemeColors) -> Color {
            switch self {
            case .error:
                return theme.statusError
            case .warning:
                return theme.statusWarning
            }
        }

        internal func backgroundColor(in theme: AnyThemeColors) -> Color {
            switch self {
            case .error:
                return theme.errorTint
            case .warning:
                return theme.warningTint
            }
        }
    }

    internal let message: String
    internal let tone: Tone
    internal let systemImage: String
    internal let dismissAccessibilityLabel: String?
    internal let onDismiss: (() -> Void)?

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    internal init(
        message: String,
        tone: Tone = .error,
        systemImage: String = "exclamationmark.triangle.fill",
        dismissAccessibilityLabel: String? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.message = message
        self.tone = tone
        self.systemImage = systemImage
        self.dismissAccessibilityLabel = dismissAccessibilityLabel
        self.onDismiss = onDismiss
    }

    internal var body: some View {
        let foreground = tone.foregroundColor(in: theme)
        let background = tone.backgroundColor(in: theme)

        HStack(alignment: .center, spacing: AppSpacing.small) {
            Image(systemName: systemImage)
                .font(.system(size: AppLayout.iconSmall, weight: .medium))
                .foregroundStyle(foreground)
                .accessibilityHidden(true)

            Text(SettingsTextWrapping.format(message))
                .font(typography.supporting)
                .foregroundStyle(foreground)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let onDismiss {
                IconButton(
                    "xmark",
                    help: language.text(ko: "닫기", en: "Dismiss"),
                    accessibilityLabel: dismissAccessibilityLabel,
                    size: .small,
                    action: onDismiss
                )
            }
        }
        .padding(.horizontal, AppSpacing.medium)
        .padding(.vertical, AppSpacing.small)
        .background(background, in: AppRadius.shape(AppRadius.small))
    }
}

// MARK: - Key Tag

internal struct KeyTag: View {
    internal let key: String
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal var body: some View {
        Text(key)
            .font(typography.metadataStrong.monospaced())
            .foregroundStyle(theme.textPrimary)
            .frame(minWidth: AppLayout.controlSmall, minHeight: AppLayout.controlSmall)
            .padding(.horizontal, AppSpacing.xSmall)
            .background(
                theme.inputBackground,
                in: AppRadius.shape(AppRadius.small)
            )
            .overlay {
                AppRadius.shape(AppRadius.small)
                    .stroke(theme.subtleBorder, lineWidth: AppStroke.hairline)
            }
            .appShadow(.control)
    }
}
