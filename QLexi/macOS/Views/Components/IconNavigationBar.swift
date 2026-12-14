//
//  IconNavigationBar.swift
//  QLexi
//

import SwiftUI

struct IconNavigationBar: View {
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
        SelectableRow(
            tab.label(in: language),
            systemImage: tab.icon,
            size: .square,
            isSelected: !isSettingsPresented && selectedTab == tab
        ) {
            selectedTab = tab
        }
        .padding(.vertical, AppSpacing.xSmall)
    }

    private var settingsButton: some View {
        let settingsTab = MainNavigation.settingsTab
        return SelectableRow(
            settingsTab.label(in: language),
            systemImage: settingsTab.icon,
            size: .square,
            isSelected: isSettingsPresented || selectedTab == settingsTab
        ) {
            if let onShowSettings {
                onShowSettings()
            } else {
                selectedTab = settingsTab
            }
        }
        .padding(.vertical, AppSpacing.xSmall)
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
