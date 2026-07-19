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

        var systemImage: String {
            switch self {
            case .general: return "gearshape"
            case .shortcuts: return "keyboard"
            case .api: return "key"
            }
        }
    }

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var selectedCategory: Category = .general

    var body: some View {
        VStack(spacing: 0) {
            WorkspaceHeader(height: MainPopoverView.Layout.workspaceHeaderHeight) {
                Text("Settings")
                    .font(AppTypography.workspaceTitle)
            } trailing: {
                Picker("Settings category", selection: $selectedCategory) {
                    ForEach(Category.allCases) { category in
                        Text(category.title).tag(category)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 280)
                .accessibilityLabel("Settings category")
            }

            detail(for: selectedCategory)
                .id(selectedCategory)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(AppMotion.opacityTransition)
                .animation(
                    AppMotion.sidebarAnimation(reduceMotion: accessibilityReduceMotion),
                    value: selectedCategory
                )

            Text("ELQ v\(appVersion) (\(buildNumber))")
                .font(AppTypography.metadata)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .accessibilityLabel("App version")
                .accessibilityValue("\(appVersion) (\(buildNumber))")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.windowBackground)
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
