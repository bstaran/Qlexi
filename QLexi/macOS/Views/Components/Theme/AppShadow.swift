import SwiftUI

// MARK: - App Shadow Spec

internal struct AppShadowSpec: Equatable, Sendable {
    internal let opacity: Double
    internal let radius: CGFloat
    internal let y: CGFloat
}

// MARK: - App Shadow Token

internal enum AppShadowToken: CaseIterable, Sendable {
    case control
    case floating
    case modal

    internal func spec(for scheme: ColorScheme) -> AppShadowSpec {
        switch self {
        case .control:
            return AppShadowSpec(
                opacity: scheme == .dark ? 0.30 : 0.12,
                radius: 1,
                y: 1
            )
        case .floating:
            return AppShadowSpec(
                opacity: scheme == .dark ? 0.40 : 0.18,
                radius: 15,
                y: 10
            )
        case .modal:
            return AppShadowSpec(
                opacity: scheme == .dark ? 0.48 : 0.22,
                radius: 28,
                y: 14
            )
        }
    }
}

// MARK: - App Shadow Modifier

private struct AppShadowModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let token: AppShadowToken

    func body(content: Content) -> some View {
        let spec = token.spec(for: colorScheme)
        content.shadow(
            color: Color.black.opacity(spec.opacity),
            radius: spec.radius,
            x: 0,
            y: spec.y
        )
    }
}

internal extension View {
    func appShadow(_ token: AppShadowToken) -> some View {
        modifier(AppShadowModifier(token: token))
    }
}
