//
//  SettingsModalView.swift
//  QLexi
//

import SwiftUI

// MARK: - Settings Modal Layout

internal enum SettingsModalLayout {
    internal static let maxWidth: CGFloat = 860
    internal static let maxHeight: CGFloat = 620
    internal static let horizontalMargin: CGFloat = 56
    internal static let verticalMargin: CGFloat = 44
    internal static let sidebarWidth: CGFloat = AppLayout.sidebarExpanded
    internal static let cornerRadius: CGFloat = GlassRadius.large

    internal static func modalSize(for containerSize: CGSize) -> CGSize {
        let availableWidth = max(0, containerSize.width - horizontalMargin * 2)
        let availableHeight = max(0, containerSize.height - verticalMargin * 2)
        return CGSize(
            width: min(maxWidth, availableWidth),
            height: min(maxHeight, availableHeight)
        )
    }
}

// MARK: - Settings Modal View

/// Centered, non-movable in-app modal dialog hosting Settings inside the main window.
internal struct SettingsModalView: View {
    @Binding internal var selectedCategory: SettingsWorkspace.Category
    internal let onClose: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    internal var body: some View {
        ZStack(alignment: .center) {
            backdropScrim

            GeometryReader { proxy in
                let size = SettingsModalLayout.modalSize(for: proxy.size)

                modalCard
                    .frame(width: size.width, height: size.height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
            .transition(modalTransition)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.container, edges: .top)
    }

    // MARK: - Backdrop

    private var backdropScrim: some View {
        Color.black
            .opacity(colorScheme == .dark ? 0.52 : 0.28)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture {
                onClose()
            }
            .transition(.opacity)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(language.text(ko: "설정 닫기", en: "Dismiss Settings"))
    }

    // MARK: - Modal Card

    private var modalCard: some View {
        let shape = RoundedRectangle(
            cornerRadius: SettingsModalLayout.cornerRadius,
            style: .continuous
        )

        return HStack(spacing: 0) {
            SettingsSidebarView(selectedCategory: $selectedCategory)
                .frame(width: SettingsModalLayout.sidebarWidth)

            SettingsWorkspace(
                selectedCategory: $selectedCategory,
                onClose: onClose
            )
        }
        .clipShape(shape)
        .overlay {
            shape.stroke(theme.borderColor, lineWidth: 1)
        }
        .shadow(
            color: Color.black.opacity(colorScheme == .dark ? 0.48 : 0.22),
            radius: 28,
            x: 0,
            y: 14
        )
    }

    // MARK: - Motion

    private var modalTransition: AnyTransition {
        if accessibilityReduceMotion {
            return .opacity
        }
        return .opacity.combined(with: .scale(scale: 0.97))
    }
}

// MARK: - Preview

#Preview("Dark") {
    ZStack {
        Color(nsColor: .windowBackgroundColor)
        SettingsModalView(
            selectedCategory: .constant(.general),
            onClose: {}
        )
    }
    .frame(width: 1180, height: 760)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    ZStack {
        Color(nsColor: .windowBackgroundColor)
        SettingsModalView(
            selectedCategory: .constant(.general),
            onClose: {}
        )
    }
    .frame(width: 1180, height: 760)
    .withTheme()
    .preferredColorScheme(.light)
}
