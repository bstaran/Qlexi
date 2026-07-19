//
//  SettingsWorkspace.swift
//  ELQ
//
//  Settings content for the main window slot (not a separate Settings scene).
//

import SwiftUI

/// Settings workspace hosted inside the main window content slot.
struct SettingsWorkspace: View {
    enum Category: String, CaseIterable, Hashable, Identifiable {
        case general
        case shortcuts
        case api

        var id: String { rawValue }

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

    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var selectedCategory: Category? = .general

    var body: some View {
        NavigationSplitView {
            List(Category.allCases, selection: $selectedCategory) { category in
                Label(category.title, systemImage: category.icon)
                    .tag(category)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 200)
            .safeAreaInset(edge: .bottom) {
                Text("ELQ v\(appVersion) (\(buildNumber))")
                    .font(AppTypography.metadata)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 12)
            }
        } detail: {
            detail(for: selectedCategory ?? .general)
                .navigationTitle((selectedCategory ?? .general).title)
                .id(selectedCategory)
                .transition(AppMotion.opacityTransition)
                .animation(
                    AppMotion.sidebarAnimation(reduceMotion: accessibilityReduceMotion),
                    value: selectedCategory
                )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Detail

    @ViewBuilder
    private func detail(for category: Category) -> some View {
        switch category {
        case .general:
            GeneralSettingsView { selectedCategory = .shortcuts }
        case .shortcuts:
            ShortcutsSettingsView()
        case .api:
            APISettingsView()
        }
    }

    // MARK: - Version Info

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

/// Compatibility alias for existing call sites and design tests.
typealias SettingsView = SettingsWorkspace

// MARK: - Preview

#Preview("Dark") {
    SettingsWorkspace()
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    SettingsWorkspace()
        .withTheme()
        .preferredColorScheme(.light)
}
