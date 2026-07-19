//
//  IconNavigationBar.swift
//  ELQ
//

import SwiftUI

struct IconNavigationBar: View {
    @Environment(\.theme) private var theme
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
        let isSelected = selectedTab == .settings

        return Button {
            selectedTab = .settings
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 18))
                .foregroundColor(
                    isSelected
                        ? theme.primaryColor
                        : (isSettingsHovered ? theme.textPrimary : theme.textTertiary)
                )
                .frame(width: 48, height: 48)
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(
            isSelected || isSettingsHovered ? theme.hoverOverlay : Color.clear,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .help("Settings")
        .accessibilityLabel("Settings")
        .accessibilityHint("Shows Settings in the main window")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
