//
//  IconNavigationBar.swift
//  ELQ
//

import SwiftUI

struct IconNavigationBar: View {
    @Environment(\.theme) private var theme
    @Binding var selectedTab: NavigationTab

    private let iconBarWidth: CGFloat = 72

    var body: some View {
        VStack(spacing: 0) {
            appLogo
                .padding(.top, 24)
                .padding(.bottom, 32)

            VStack(spacing: 0) {
                ForEach([NavigationTab.translate, .history, .vocabulary], id: \.self) { tab in
                    iconButton(for: tab)
                }
            }

            Spacer()

            iconButton(for: .settings)
                .padding(.bottom, 24)
        }
        .frame(width: iconBarWidth)
    }

    // MARK: - App Logo

    private var appLogo: some View {
        Image(systemName: "character.bubble")
            .font(.system(size: 24, weight: .medium))
            .foregroundColor(theme.primaryColor)
            .frame(width: 40, height: 40)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(theme.primaryColor.opacity(0.2))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(theme.primaryColor.opacity(0.3), lineWidth: 1)
                    )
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
            HStack(spacing: 0) {
                Spacer()

                Image(systemName: tab.icon)
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
                    .frame(width: 48, height: 48)

                Spacer()
            }
            .overlay(alignment: .trailing) {
                if isSelected {
                    Circle()
                        .fill(theme.primaryColor)
                        .frame(width: 6, height: 6)
                        .shadow(color: theme.primaryColor.opacity(0.6), radius: 4)
                        .padding(.trailing, 4)
                }
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 10)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    private var iconColor: Color {
        if isSelected {
            return theme.primaryColor
        }
        return isHovered ? theme.textPrimary : theme.textTertiary
    }
}
