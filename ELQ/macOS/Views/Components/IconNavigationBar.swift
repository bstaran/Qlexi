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
            VStack(spacing: 0) {
                ForEach([NavigationTab.translate, .history, .vocabulary], id: \.self) { tab in
                    iconButton(for: tab)
                }
            }
            .padding(.top, 16)

            Spacer()

            iconButton(for: .settings)
                .padding(.bottom, 24)
        }
        .frame(width: iconBarWidth)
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

// MARK: - Preview

#Preview("Dark") {
    IconNavigationBar(selectedTab: .constant(.translate))
        .frame(width: 72, height: 400)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    IconNavigationBar(selectedTab: .constant(.translate))
        .frame(width: 72, height: 400)
        .withTheme()
        .preferredColorScheme(.light)
}
