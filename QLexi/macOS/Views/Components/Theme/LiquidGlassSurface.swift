import SwiftUI

// MARK: - Liquid Glass Container

/// Groups floating Liquid Glass surfaces using native `GlassEffectContainer` on macOS 26+.
internal struct LiquidGlassContainer<Content: View>: View {
    private let spacing: CGFloat?
    private let content: Content

    internal init(
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.spacing = spacing
        self.content = content()
    }

    internal var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
    }
}

// MARK: - Liquid Glass Surface Modifier

/// Applies native SwiftUI Liquid Glass on macOS 26+ and `.regularMaterial` on earlier macOS versions.
internal struct LiquidGlassSurfaceModifier<SurfaceShape: Shape>: ViewModifier {
    internal let shape: SurfaceShape
    internal let isInteractive: Bool

    internal func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(
                isInteractive ? .regular.interactive() : .regular,
                in: shape
            )
        } else {
            content.background(.regularMaterial, in: shape)
        }
    }
}

internal extension View {
    /// Styles a floating UI surface with native Liquid Glass (or `.regularMaterial` fallback).
    func liquidGlassSurface<SurfaceShape: Shape>(
        in shape: SurfaceShape,
        interactive: Bool = false
    ) -> some View {
        modifier(LiquidGlassSurfaceModifier(shape: shape, isInteractive: interactive))
    }
}
