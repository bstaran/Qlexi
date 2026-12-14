import SwiftUI

internal struct AppMotionPresentation: Equatable {
    internal let opacity: Double
    internal let offsetY: CGFloat

    internal static let identity = AppMotionPresentation(opacity: 1, offsetY: 0)
}

internal enum AppMotion {
    internal static let feedbackDuration: Double = 0.12
    internal static let stateChangeDuration: Double = 0.16
    internal static let sidebarDuration: Double = 0.18
    internal static let successFeedbackDuration: Double = AppFeedbackTiming.successDuration
    internal static let subtleOffset: CGFloat = AppSpacing.xSmall

    internal static let feedbackAnimation = Animation.easeOut(duration: feedbackDuration)
    internal static let stateChangeAnimation = Animation.easeOut(duration: stateChangeDuration)

    internal static func sidebarAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: sidebarDuration)
    }

    internal static var opacityTransition: AnyTransition {
        .opacity.animation(stateChangeAnimation)
    }

    internal static func subtleActivePresentation(
        reduceMotion: Bool,
        offset: CGFloat
    ) -> AppMotionPresentation {
        AppMotionPresentation(opacity: 0, offsetY: reduceMotion ? 0 : -offset)
    }

    internal static func subtleTransition(
        reduceMotion: Bool,
        offset: CGFloat
    ) -> AnyTransition {
        AnyTransition.modifier(
            active: AppMotionVisualEffect(
                presentation: subtleActivePresentation(
                    reduceMotion: reduceMotion,
                    offset: offset
                )
            ),
            identity: AppMotionVisualEffect(presentation: .identity)
        )
        .animation(stateChangeAnimation)
    }
}

private struct AppMotionVisualEffect: ViewModifier {
    let presentation: AppMotionPresentation

    func body(content: Content) -> some View {
        content
            .opacity(presentation.opacity)
            .offset(y: presentation.offsetY)
    }
}
