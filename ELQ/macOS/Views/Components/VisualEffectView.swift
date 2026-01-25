import SwiftUI
import AppKit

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

// MARK: - Convenience Extensions
extension View {
    /// 글래스모피즘 배경 효과 적용 (HUD Window 스타일)
    func glassBackground() -> some View {
        self.background(
            VisualEffectView(
                material: .hudWindow,
                blendingMode: .behindWindow
            )
        )
    }

    /// 다크 글래스 배경 효과 적용
    func darkGlassBackground() -> some View {
        self.background(
            ZStack {
                VisualEffectView(
                    material: .hudWindow,
                    blendingMode: .behindWindow
                )
                GlassTheme.windowBackgroundTranslucent
            }
        )
    }

    /// 사이드바 스타일 글래스 배경
    func sidebarGlassBackground() -> some View {
        self.background(
            VisualEffectView(
                material: .sidebar,
                blendingMode: .behindWindow
            )
        )
    }
}

// MARK: - Glow Background View
struct GlowBackgroundView: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 좌상단 블루 글로우 (Stitch: at 0% 0%)
                RadialGradient(
                    colors: [GlassTheme.glowBlue, Color.clear],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: min(geometry.size.width, geometry.size.height) * 0.8
                )

                // 우하단 블루 글로우 (Stitch: at 100% 100%)
                RadialGradient(
                    colors: [GlassTheme.primaryColor.opacity(0.1), Color.clear],
                    center: .bottomTrailing,
                    startRadius: 0,
                    endRadius: min(geometry.size.width, geometry.size.height) * 0.8
                )

                // 중앙 하단 퍼플 글로우
                RadialGradient(
                    colors: [GlassTheme.glowPurple, Color.clear],
                    center: UnitPoint(x: 0.3, y: 0.7),
                    startRadius: 0,
                    endRadius: min(geometry.size.width, geometry.size.height) * 0.6
                )
            }
        }
        .allowsHitTesting(false)
    }
}
