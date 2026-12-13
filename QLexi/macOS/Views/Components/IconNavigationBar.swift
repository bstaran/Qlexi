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
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach(MainNavigation.primaryTabs, id: \.self) { tab in
                    iconButton(for: tab)
                }
            }
            .padding(.top, MainPopoverView.Layout.workspaceHeaderHeight + AppSpacing.small)

            Spacer()

            settingsButton
                .accessibilityHint(
                    language.text(
                        ko: "메인 창에서 설정 모달을 엽니다",
                        en: "Opens Settings modal in the main window"
                    )
                )
                .padding(.bottom, AppSpacing.medium)
        }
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

    var body: some View {
        Button(action: action) {
            Image(systemName: tab.icon)
                .font(.system(size: 20))
                .foregroundColor(iconColor)
                .frame(width: 48, height: 48)
                .contentShape(RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(
            selectionBackground,
            in: RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
        )
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isSelected)
        .help(tab.label(in: language))
        .accessibilityLabel(tab.label(in: language))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isHovered = $0 }
        .padding(.vertical, AppSpacing.xSmall)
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
