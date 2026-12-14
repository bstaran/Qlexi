import SwiftUI

// MARK: - App Button Role

internal enum AppButtonRole: CaseIterable, Equatable, Sendable {
    case primary
    case secondary
    case secondaryLarge
    case saveWord
    case lightweight
    case stop

    internal var controlSize: ControlSize? {
        switch self {
        case .primary, .secondaryLarge, .stop:
            return .large
        case .secondary:
            return .regular
        case .saveWord:
            return .small
        case .lightweight:
            return nil
        }
    }

    internal var usesBrandTint: Bool {
        self == .primary || self == .saveWord
    }

    internal var usesErrorTint: Bool {
        self == .stop
    }
}

// MARK: - App Button Style Modifier

private struct AppButtonStyleModifier: ViewModifier {
    @Environment(\.theme) private var theme
    let role: AppButtonRole

    @ViewBuilder
    func body(content: Content) -> some View {
        switch role {
        case .primary:
            content
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.brandPrimary)
        case .secondary:
            content
                .buttonStyle(.bordered)
                .controlSize(.regular)
        case .secondaryLarge:
            content
                .buttonStyle(.bordered)
                .controlSize(.large)
        case .saveWord:
            content
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(theme.brandPrimary)
        case .lightweight:
            content
                .buttonStyle(.borderless)
        case .stop:
            content
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.statusError)
        }
    }
}

internal extension View {
    func appButtonStyle(_ role: AppButtonRole) -> some View {
        modifier(AppButtonStyleModifier(role: role))
    }
}

// MARK: - Preview

#Preview("Light") {
    HStack(spacing: AppSpacing.small) {
        Button("번역") {}
            .appButtonStyle(.primary)
        Button("취소") {}
            .appButtonStyle(.secondary)
        Button("저장") {}
            .appButtonStyle(.saveWord)
        Button("지우기") {}
            .appButtonStyle(.lightweight)
        Button("중지") {}
            .appButtonStyle(.stop)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    HStack(spacing: AppSpacing.small) {
        Button("번역") {}
            .appButtonStyle(.primary)
        Button("취소") {}
            .appButtonStyle(.secondary)
        Button("저장") {}
            .appButtonStyle(.saveWord)
        Button("지우기") {}
            .appButtonStyle(.lightweight)
        Button("중지") {}
            .appButtonStyle(.stop)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
