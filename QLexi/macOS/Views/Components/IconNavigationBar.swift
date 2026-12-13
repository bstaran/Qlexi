//
//  IconNavigationBar.swift
//  QLexi
//

import SwiftUI

struct IconNavigationBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    @Binding var selectedTab: NavigationTab
    var isSettingsPresented = false
    var onShowSettings: (() -> Void)?

    var body: some View {
        LiquidGlassContainer {
            VStack(spacing: AppSpacing.xSmall) {
                ForEach(MainNavigation.primaryTabs, id: \.self) { tab in
                    iconButton(for: tab)
                }

                Spacer(minLength: AppSpacing.small)

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(width: 28, height: 1)
                    .padding(.vertical, AppSpacing.xSmall)
                    .accessibilityHidden(true)

                settingsButton
                    .accessibilityHint(
                        language.text(
                            ko: "메인 창에서 설정 모달을 엽니다",
                            en: "Opens Settings modal in the main window"
                        )
                    )
            }
            .padding(.horizontal, AppSpacing.xSmall)
            .padding(.vertical, AppSpacing.medium)
            .liquidGlassSurface(in: Capsule())
        }
        .padding(.top, MainPopoverView.Layout.workspaceHeaderHeight)
        .padding(.bottom, AppSpacing.medium)
        .frame(width: SidebarPresentation.iconOnly.width)
    }

    // MARK: - Icon Button

    private func iconButton(for tab: NavigationTab) -> some View {
        IconNavButton(
            tab: tab,
            isSelected: !isSettingsPresented && selectedTab == tab,
            action: { selectedTab = tab }
        )
    }

    private var settingsButton: some View {
        let settingsTab = MainNavigation.settingsTab
        return IconNavButton(
            tab: settingsTab,
            isSelected: isSettingsPresented || selectedTab == settingsTab,
            action: {
                if let onShowSettings {
                    onShowSettings()
                } else {
                    selectedTab = settingsTab
                }
            }
        )
    }
}

// MARK: - Icon Nav Button

private struct IconNavButton: View {
    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let tab: NavigationTab
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    private var buttonShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: GlassRadius.large, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: tab.icon)
                .font(.system(size: 20))
                .foregroundStyle(iconColor)
                .frame(width: 48, height: 48)
                .contentShape(buttonShape)
        }
        .buttonStyle(.plain)
        .background(selectionBackground, in: buttonShape)
        .overlay {
            if isSelected {
                buttonShape
                    .strokeBorder(theme.subtleBorder, lineWidth: 1)
            }
        }
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isSelected)
        .help(tab.label(in: language))
        .accessibilityLabel(tab.label(in: language))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isHovered = $0 }
    }

    private var selectionBackground: Color {
        if isSelected {
            return theme.brandPrimaryMuted
        }
        if isHovered {
            return theme.hoverOverlay
        }
        return .clear
    }

    private var iconColor: Color {
        if isSelected {
            return theme.brandPrimary
        }
        return isHovered ? theme.textPrimary : theme.textSecondary
    }
}

// MARK: - Preview

#Preview("Dark") {
    IconNavigationBar(selectedTab: .constant(.translate))
        .frame(width: SidebarPresentation.iconOnly.width, height: 400)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    IconNavigationBar(selectedTab: .constant(.translate))
        .frame(width: SidebarPresentation.iconOnly.width, height: 400)
        .withTheme()
        .preferredColorScheme(.light)
}
