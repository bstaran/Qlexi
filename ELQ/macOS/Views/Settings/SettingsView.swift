//
//  SettingsView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI

// MARK: - Settings View

struct SettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    enum Tabs: String, CaseIterable, Hashable {
        case general
        case shortcuts
        case api
        case appearance

        var title: String {
            switch self {
            case .general: return "General"
            case .shortcuts: return "Shortcuts"
            case .api: return "API"
            case .appearance: return "Appearance"
            }
        }

        var icon: String {
            switch self {
            case .general: return "gearshape"
            case .shortcuts: return "keyboard"
            case .api: return "key"
            case .appearance: return "paintpalette"
            }
        }
    }

    @State private var selectedTab: Tabs = .general

    var body: some View {
        ZStack {
            GlowBackgroundView()

            HStack(spacing: 0) {
                sidebarView

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(width: 1)

                contentArea
            }
        }
        .frame(width: 720, height: 520)
        .darkGlassBackground()
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .ignoresSafeArea()
    }

    // MARK: - Sidebar

    private var sidebarView: some View {
        VStack(alignment: .leading, spacing: 4) {
            // 신호등 버튼 영역 (titlebar safe area)
            Spacer()
                .frame(height: 52)

            Text("APPLICATION")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(theme.textPlaceholder)
                .tracking(1.5)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)

            ForEach(Tabs.allCases, id: \.self) { tab in
                SidebarMenuItem(
                    icon: tab.icon,
                    title: tab.title,
                    isSelected: selectedTab == tab
                ) {
                    selectedTab = tab
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 4) {
                Text("ELQ")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(theme.primaryColor)
                Text("AI-Powered Translator")
                    .font(.system(size: 12))
                    .foregroundColor(theme.textSecondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .frame(width: 200)
        .background(theme.buttonSecondaryBackground.opacity(0.2))
    }

    // MARK: - Content Area

    private var contentArea: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                contentHeader

                switch selectedTab {
                case .general:
                    GeneralSettingsView(navigateToShortcuts: {
                        selectedTab = .shortcuts
                    })
                case .shortcuts:
                    ShortcutsSettingsView()
                case .api:
                    APISettingsView()
                case .appearance:
                    AppearanceSettingsView()
                }
            }
            .padding(24)
        }
    }

    private var contentHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(selectedTab.title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(theme.textPrimary)

            Text(headerDescription)
                .font(.system(size: 13))
                .foregroundColor(theme.textPlaceholder)
        }
    }

    private var headerDescription: String {
        switch selectedTab {
        case .general: return "Configure general application settings."
        case .shortcuts: return "Configure keyboard shortcuts for quick access."
        case .api: return "Manage API providers and keys."
        case .appearance: return "Customize the look and feel."
        }
    }
}

// MARK: - Preview

#Preview("Dark") {
    SettingsView()
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    SettingsView()
        .withTheme()
        .preferredColorScheme(.light)
}
