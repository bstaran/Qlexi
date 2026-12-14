import AppKit
import SwiftUI

// MARK: - Floating Surface Metrics

internal enum FloatingSurfaceMetrics {
    internal static let cornerRadius: CGFloat = AppRadius.medium
    internal static let borderWidth: CGFloat = AppStroke.hairline

    /// Transparent inset around floating panel content so `appShadow(.floating)` is not clipped.
    internal static var shadowInsets: EdgeInsets {
        let spec = AppShadowToken.floating.spec(for: .light)
        let spread = spec.radius + AppSpacing.small
        return EdgeInsets(
            top: max(AppSpacing.small, spread - spec.y),
            leading: spread,
            bottom: spread + spec.y,
            trailing: spread
        )
    }

    internal static var horizontalShadowInset: CGFloat {
        shadowInsets.leading + shadowInsets.trailing
    }

    internal static var verticalShadowInset: CGFloat {
        shadowInsets.top + shadowInsets.bottom
    }

    /// Expands a visible floating-card frame into the borderless `NSPanel` frame (AppKit coordinates).
    internal static func panelFrame(forContentFrame contentFrame: CGRect) -> CGRect {
        let insets = shadowInsets
        return CGRect(
            x: contentFrame.minX - insets.leading,
            y: contentFrame.minY - insets.bottom,
            width: contentFrame.width + horizontalShadowInset,
            height: contentFrame.height + verticalShadowInset
        )
    }

    /// Extracts the visible floating-card frame from a borderless `NSPanel` frame (AppKit coordinates).
    internal static func contentFrame(forPanelFrame panelFrame: CGRect) -> CGRect {
        let insets = shadowInsets
        return CGRect(
            x: panelFrame.minX + insets.leading,
            y: panelFrame.minY + insets.bottom,
            width: max(0, panelFrame.width - horizontalShadowInset),
            height: max(0, panelFrame.height - verticalShadowInset)
        )
    }

    internal static func panelSize(forContentSize contentSize: CGSize) -> CGSize {
        CGSize(
            width: contentSize.width + horizontalShadowInset,
            height: contentSize.height + verticalShadowInset
        )
    }
}

// MARK: - Floating Surface Modifier

/// Applies the unified floating-window material surface: popover vibrancy, `hudBackground` (82%),
/// `AppRadius.medium` corner radius, hairline `borderColor`, and `appShadow(.floating)`.
internal struct FloatingSurfaceModifier: ViewModifier {
    @Environment(\.theme) private var theme
    internal let includeShadowInset: Bool

    internal func body(content: Content) -> some View {
        let shape = AppRadius.shape(FloatingSurfaceMetrics.cornerRadius)

        content
            .background {
                ZStack {
                    VisualEffectView(
                        material: .popover,
                        blendingMode: .behindWindow
                    )
                    theme.hudBackground
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(
                    theme.borderColor,
                    lineWidth: FloatingSurfaceMetrics.borderWidth
                )
            }
            .appShadow(.floating)
            .padding(includeShadowInset ? FloatingSurfaceMetrics.shadowInsets : EdgeInsets())
    }
}

internal extension View {
    /// Styles a floating window with popover material, `hudBackground`, hairline border, and floating shadow.
    func floatingSurface(includeShadowInset: Bool = true) -> some View {
        modifier(FloatingSurfaceModifier(includeShadowInset: includeShadowInset))
    }
}
