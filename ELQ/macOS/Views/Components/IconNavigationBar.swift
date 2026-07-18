//
//  IconNavigationBar.swift
//  ELQ
//

import SwiftUI

struct IconNavigationBar: View {
    @Environment(\.theme) private var theme
    @Environment(\.openSettings) private var openSettings
    @Binding var selectedTab: NavigationTab

    @State private var isSettingsHovered = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach([NavigationTab.translate, .history, .vocabulary], id: \.self) { tab in
                    iconButton(for: tab)
                }
            }
            .padding(.top, 16)

            Spacer()

            settingsButton
                .padding(.bottom, 12)
        }
        .frame(width: SidebarPresentation.iconOnly.width)
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }

    // MARK: - Icon Button

    private func iconButton(for tab: NavigationTab) -> some View {
        IconNavButton(
            tab: tab,
            isSelected: selectedTab == tab,
            action: { selectedTab = tab }
        )
    }

    // MARK: - Settings

    private var settingsButton: some View {
        Button {
            openSettings()
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 18))
                .foregroundColor(isSettingsHovered ? theme.textPrimary : theme.textTertiary)
                .frame(width: 48, height: 48)
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(
            isSettingsHovered ? theme.hoverOverlay : Color.clear,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .help("Open Settings")
        .accessibilityLabel("Settings")
        .accessibilityHint("Opens ELQ Settings")
        .onHover { isSettingsHovered = $0 }
    }
}

// MARK: - Icon Nav Button

private struct IconNavButton: View {
    @Environment(\.theme) private var theme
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
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(
            isSelected || isHovered ? theme.hoverOverlay : Color.clear,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .accessibilityLabel(tab.label)
        .onHover { isHovered = $0 }
        .padding(.vertical, 4)
    }

    private var iconColor: Color {
        if isSelected {
            return theme.primaryColor
        }
        return isHovered ? theme.textPrimary : theme.textTertiary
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
