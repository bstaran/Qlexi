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
        ZStack {
            // 상단 우측 블루 글로우
            Circle()
                .fill(GlassTheme.glowBlue)
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: 200, y: 30)  // 타이틀바 아래에서 시작

            // 하단 좌측 퍼플 글로우
            Circle()
                .fill(GlassTheme.glowPurple)
                .frame(width: 250, height: 250)
                .blur(radius: 60)
                .offset(x: -200, y: 150)
        }
        .allowsHitTesting(false)
    }
}
