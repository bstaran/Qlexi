//
//  IconNavigationBar.swift
//  QLexi
//

import SwiftUI

struct IconNavigationBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    @Environment(\.colorScheme) private var colorScheme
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
            .padding(.top, AppSpacing.small)

            Spacer()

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
                .padding(.bottom, AppSpacing.small)
        }
        .frame(width: SidebarPresentation.iconOnly.width - AppSpacing.xSmall * 2)
        .liquidGlass(
            in: RoundedRectangle(
                cornerRadius: GlassRadius.large + AppSpacing.small,
                style: .continuous
            ),
            tintColor: capsuleFill,
            fallbackFill: capsuleFill,
            clipsContent: false
        )
        .padding(.top, MainPopoverView.Layout.workspaceHeaderHeight)
        .padding(.horizontal, AppSpacing.xSmall)
        .padding(.bottom, AppSpacing.small)
    }

    private var capsuleFill: Color {
        theme.glassPanelBackground.opacity(
            LiquidGlassStyle.insightCardFillOpacity(isDark: colorScheme == .dark)
        )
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
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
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
                .contentShape(RoundedRectangle(cornerRadius: GlassRadius.large, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(
            selectionBackground,
            in: RoundedRectangle(cornerRadius: GlassRadius.large, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: GlassRadius.large, style: .continuous)
                .stroke(isSelected ? theme.brandPrimaryMuted : .clear, lineWidth: 1)
        }
        .liquidGlassTopHighlight(
            in: RoundedRectangle(cornerRadius: GlassRadius.large, style: .continuous),
            isEnabled: isSelected
        )
        .accessibilityLabel(tab.label(in: language))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { hovering in
            withAnimation(AppMotion.feedbackAnimation) {
                isHovered = hovering
            }
        }
        .overlay(alignment: .leading) {
            if isHovered {
                Text(tab.label(in: language))
                    .font(typography.metadata)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, AppSpacing.xSmall)
                    .liquidGlassPanel(
                        cornerRadius: GlassRadius.small,
                        fallbackFill: theme.glassPanelBackground.opacity(0.82)
                    )
                    .offset(x: 48 + AppSpacing.small)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .transition(AppMotion.opacityTransition)
            }
        }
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
