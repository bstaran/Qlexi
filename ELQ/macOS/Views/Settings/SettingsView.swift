//
//  SettingsView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI

// MARK: - Settings View

struct SettingsView: View {
    enum Tabs: String, CaseIterable, Hashable {
        case general
        case shortcuts
        case api

        var title: String {
            switch self {
            case .general: return "General"
            case .shortcuts: return "Shortcuts"
            case .api: return "API"
            }
        }

        var icon: String {
            switch self {
            case .general: return "gearshape"
            case .shortcuts: return "keyboard"
            case .api: return "key"
            }
        }
    }

    @State private var selectedTab: Tabs = .general

    var body: some View {
        TabView(selection: $selectedTab) {
            settingsTab(.general) {
                GeneralSettingsView {
                    selectedTab = .shortcuts
                }
            }

            settingsTab(.shortcuts) {
                ShortcutsSettingsView()
            }

            settingsTab(.api) {
                APISettingsView()
            }
        }
        .frame(width: 620, height: 600)
    }

    // MARK: - Content

    private func settingsTab<Content: View>(
        _ tab: Tabs,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
        .tabItem {
            Label(tab.title, systemImage: tab.icon)
        }
        .tag(tab)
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
