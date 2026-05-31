import AppKit
import SwiftUI

/// NSVisualEffectView를 SwiftUI에서 사용하기 위한 래퍼
struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    var state: NSVisualEffectView.State = .active
    var isEmphasized: Bool = false

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        view.isEmphasized = isEmphasized
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
        nsView.isEmphasized = isEmphasized
    }
}

// MARK: - Adaptive Visual Effect View (Theme-aware)
struct AdaptiveVisualEffectView: View {
    @Environment(\.colorScheme) private var colorScheme

    var darkMaterial: NSVisualEffectView.Material = .hudWindow
    var lightMaterial: NSVisualEffectView.Material = .contentBackground
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    var body: some View {
        VisualEffectView(
            material: colorScheme == .dark ? darkMaterial : lightMaterial,
            blendingMode: blendingMode
        )
    }
}

// MARK: - Convenience Extensions
extension View {
    /// 글래스모피즘 배경 효과 적용 (Theme-aware)
    func glassBackground() -> some View {
        modifier(GlassBackgroundModifier())
    }

    /// 다크 글래스 배경 효과 적용 (Theme-aware)
    func darkGlassBackground(ignoresSafeArea: Bool = false) -> some View {
        modifier(DarkGlassBackgroundModifier(ignoresSafeArea: ignoresSafeArea))
    }

    /// 사이드바 스타일 글래스 배경 (Theme-aware)
    func sidebarGlassBackground() -> some View {
        modifier(SidebarGlassBackgroundModifier())
    }
}

// MARK: - Glass Background Modifiers
struct GlassBackgroundModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.background(
            VisualEffectView(
                material: colorScheme == .dark ? .hudWindow : .contentBackground,
                blendingMode: .behindWindow
            )
        )
    }
}

struct DarkGlassBackgroundModifier: ViewModifier {
    let ignoresSafeArea: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if ignoresSafeArea {
            content.background(DarkGlassBackgroundView().ignoresSafeArea())
        } else {
            content.background(DarkGlassBackgroundView())
        }
    }
}

struct DarkGlassBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.theme) private var theme
    @AppStorage("panelTransparency") private var panelTransparency = 0.85
    @AppStorage("blurIntensity") private var blurIntensity = 20.0

    var body: some View {
        ZStack {
            VisualEffectView(
                material: colorScheme == .dark ? .hudWindow : .contentBackground,
                blendingMode: .behindWindow
            )
            .opacity(blurIntensity / 40.0)

            theme.windowBackgroundTranslucent
                .opacity(panelTransparency)
        }
        .allowsHitTesting(false)
    }
}

struct SidebarGlassBackgroundModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.background(
            VisualEffectView(
                material: colorScheme == .dark ? .sidebar : .sidebar,
                blendingMode: .behindWindow
            )
        )
    }
}

// MARK: - Glow Background View (Theme-aware)
struct GlowBackgroundView: View {
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if colorScheme == .dark {
                    // Dark mode: Glow effects
                    RadialGradient(
                        colors: [theme.glowBlue, Color.clear],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: min(geometry.size.width, geometry.size.height) * 0.8
                    )

                    RadialGradient(
                        colors: [theme.primaryColor.opacity(0.1), Color.clear],
                        center: .bottomTrailing,
                        startRadius: 0,
                        endRadius: min(geometry.size.width, geometry.size.height) * 0.8
                    )

                    RadialGradient(
                        colors: [theme.glowPurple, Color.clear],
                        center: UnitPoint(x: 0.3, y: 0.7),
                        startRadius: 0,
                        endRadius: min(geometry.size.width, geometry.size.height) * 0.6
                    )
                } else {
                    // Light mode: Subtle gradient
                    LinearGradient(
                        colors: [
                            theme.glowBlue.opacity(0.3),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Overlay Scroll Bar Styler
struct OverlayScrollBarStyler: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.setFrameSize(.zero)
        DispatchQueue.main.async {
            view.enclosingScrollView?.scrollerStyle = .overlay
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
