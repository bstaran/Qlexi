import SwiftUI

// MARK: - Liquid Glass Rendering Mode

/// Resolved rendering path for Liquid Glass surfaces.
///
/// macOS 26 and later render the native `.glassEffect()`, while earlier
/// systems fall back to a `.regularMaterial` surface. The branching lives
/// here only, so individual screens never scatter availability checks.
internal enum LiquidGlassRenderingMode: Equatable {
    case nativeGlass
    case materialFallback

    internal static func resolve(isNativeGlassAvailable: Bool) -> LiquidGlassRenderingMode {
        isNativeGlassAvailable ? .nativeGlass : .materialFallback
    }

    internal static var current: LiquidGlassRenderingMode {
        if #available(macOS 26, *) {
            return resolve(isNativeGlassAvailable: true)
        }
        return resolve(isNativeGlassAvailable: false)
    }

    /// The top inner highlight is part of the material fallback recipe;
    /// native glass draws its own specular edge.
    internal var showsTopHighlight: Bool {
        self == .materialFallback
    }
}

// MARK: - Liquid Glass Style Tokens

internal enum LiquidGlassStyle {
    internal static let shadowRadius: CGFloat = AppSpacing.xLarge
    internal static let shadowYOffset: CGFloat = AppSpacing.small
    internal static let topHighlightHeight: CGFloat = 1

    /// Inner top highlight from the `logo-paper` token: 70% in Light, 14% in Dark.
    internal static func topHighlightOpacity(isDark: Bool) -> Double {
        isDark ? 0.14 : 0.70
    }

    /// Translucent `glass-panel-background` fill for insight cards:
    /// 62% in Light, 55% in Dark.
    internal static func insightCardFillOpacity(isDark: Bool) -> Double {
        isDark ? 0.55 : 0.62
    }
}

// MARK: - Liquid Glass Modifier

internal struct LiquidGlassModifier<S: Shape>: ViewModifier {
    @Environment(\.theme) private var theme

    internal let shape: S
    internal var tintColor: Color?
    internal var fallbackFill: Color?
    internal var showsShadow = true
    internal var showsBorder = true
    internal var showsTrailingBorder = true
    internal var clipsContent = true

    internal func body(content: Content) -> some View {
        Group {
            switch LiquidGlassRenderingMode.current {
            case .nativeGlass:
                nativeGlassContent(content)
            case .materialFallback:
                fallbackContent(content)
            }
        }
        .overlay {
            if showsBorder {
                Group {
                    if showsTrailingBorder {
                        shape.stroke(theme.subtleBorder, lineWidth: 1)
                    } else {
                        shape
                            .stroke(theme.subtleBorder, lineWidth: 1)
                            .padding(.trailing, -1)
                            .padding(.bottom, -1)
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .shadow(
            color: showsShadow ? theme.shadowColor : .clear,
            radius: LiquidGlassStyle.shadowRadius,
            x: 0,
            y: LiquidGlassStyle.shadowYOffset
        )
    }

    // MARK: - Rendering Branches

    @ViewBuilder
    private func nativeGlassContent(_ content: Content) -> some View {
        if #available(macOS 26, *) {
            prepared(content)
                .glassEffect(makeGlass(), in: shape)
        } else {
            fallbackContent(content)
        }
    }

    @ViewBuilder
    private func fallbackContent(_ content: Content) -> some View {
        prepared(content)
            .background {
                ZStack {
                    shape.fill(.regularMaterial)
                    if let fallbackFill {
                        shape.fill(fallbackFill)
                    }
                }
            }
            .modifier(
                LiquidGlassTopHighlightModifier(
                    shape: shape,
                    isEnabled: LiquidGlassRenderingMode.current.showsTopHighlight
                )
            )
    }

    @ViewBuilder
    private func prepared(_ content: Content) -> some View {
        if clipsContent {
            content.clipShape(shape)
        } else {
            content
        }
    }

    @available(macOS 26, *)
    private func makeGlass() -> Glass {
        var glass = Glass.regular
        // Without an explicit tint, the fallback fill doubles as the native
        // tint so role surface tones (stage, pane) survive on macOS 26.
        if let effectiveTint = tintColor ?? fallbackFill {
            glass = glass.tint(effectiveTint)
        }
        return glass
    }
}

// MARK: - Liquid Glass Top Highlight Modifier

/// Inner 1pt top highlight clipped to `shape`, using the `logo-paper`
/// opacity for the current color scheme.
internal struct LiquidGlassTopHighlightModifier<S: Shape>: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    internal let shape: S
    internal var isEnabled = true

    internal func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if isEnabled {
                ZStack(alignment: .top) {
                    Rectangle()
                        .fill(
                            Color.white.opacity(
                                LiquidGlassStyle.topHighlightOpacity(
                                    isDark: colorScheme == .dark
                                )
                            )
                        )
                        .frame(height: LiquidGlassStyle.topHighlightHeight)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .clipShape(shape)
                .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - Liquid Glass Search Field Modifier

private struct LiquidGlassSearchFieldModifier: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .padding(.horizontal, AppSpacing.small)
            .frame(height: 24)
            .background(
                theme.hoverOverlay,
                in: RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
                    .stroke(theme.subtleBorder, lineWidth: 1)
            }
    }
}

// MARK: - View Liquid Glass Extensions

internal extension View {
    /// Applies the shared Liquid Glass surface in `shape`: native
    /// `.glassEffect()` on macOS 26+, otherwise a `.regularMaterial`
    /// fallback with a translucent `fallbackFill` wash, the top inner
    /// highlight, a `subtle-border` stroke, and the `shadow-color` shadow.
    /// Without an explicit `tintColor`, `fallbackFill` also tints the
    /// native glass so role surface tones survive on every system.
    func liquidGlass<S: Shape>(
        in shape: S,
        tintColor: Color? = nil,
        fallbackFill: Color? = nil,
        showsShadow: Bool = true,
        clipsContent: Bool = true,
        showsTrailingBorder: Bool = true
    ) -> some View {
        modifier(
            LiquidGlassModifier(
                shape: shape,
                tintColor: tintColor,
                fallbackFill: fallbackFill,
                showsShadow: showsShadow,
                showsBorder: true,
                showsTrailingBorder: showsTrailingBorder,
                clipsContent: clipsContent
            )
        )
    }

    /// Floating rounded-rectangle glass panel (cards, banners, floating windows).
    func liquidGlassPanel(
        cornerRadius: CGFloat = GlassRadius.large,
        tintColor: Color? = nil,
        fallbackFill: Color? = nil,
        showsShadow: Bool = true,
        clipsContent: Bool = true,
        showsTrailingBorder: Bool = true
    ) -> some View {
        liquidGlass(
            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
            tintColor: tintColor,
            fallbackFill: fallbackFill,
            showsShadow: showsShadow,
            clipsContent: clipsContent,
            showsTrailingBorder: showsTrailingBorder
        )
    }

    /// Inline glass banner (error/recoverable notices) with `radius-small`
    /// corners and no shadow, for collection panels that avoid radius tokens.
    func liquidGlassBanner(fallbackFill: Color? = nil) -> some View {
        liquidGlassPanel(
            cornerRadius: GlassRadius.small,
            fallbackFill: fallbackFill,
            showsShadow: false
        )
    }

    /// Pill-shaped glass surface for capsule toolbars and tooltips.
    func liquidGlassPill(
        fallbackFill: Color? = nil,
        showsShadow: Bool = true
    ) -> some View {
        liquidGlass(
            in: Capsule(style: .continuous),
            fallbackFill: fallbackFill,
            showsShadow: showsShadow
        )
    }

    /// Full-bleed glass pane (no border or shadow) for workspace regions.
    func liquidGlassPane(fallbackFill: Color? = nil) -> some View {
        modifier(
            LiquidGlassModifier(
                shape: Rectangle(),
                tintColor: nil,
                fallbackFill: fallbackFill,
                showsShadow: false,
                showsBorder: false,
                showsTrailingBorder: true,
                clipsContent: false
            )
        )
    }

    /// Height-32 glass capsule toolbar with `space-xs` inner horizontal padding.
    func liquidGlassToolbarCapsule(fallbackFill: Color? = nil) -> some View {
        padding(.horizontal, AppSpacing.xSmall)
            .frame(height: 32)
            .liquidGlassPill(fallbackFill: fallbackFill)
    }

    /// Inner top highlight clipped to `shape` (icon chips, selected states).
    func liquidGlassTopHighlight<S: Shape>(
        in shape: S,
        isEnabled: Bool = true
    ) -> some View {
        modifier(LiquidGlassTopHighlightModifier(shape: shape, isEnabled: isEnabled))
    }

    /// Search field surface for capsule toolbars: `hover-overlay` fill,
    /// `radius-medium` corners, and a `subtle-border` stroke.
    func liquidGlassSearchField() -> some View {
        modifier(LiquidGlassSearchFieldModifier())
    }
}
