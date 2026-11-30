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

        var subtitle: String {
            switch self {
            case .general:
                return "App behavior, quick access, and translation languages"
            case .shortcuts:
                return "Customize global keyboard shortcuts"
            case .api:
                return "Manage AI providers, API keys, and models"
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
    @Binding var selectedCategory: Category

    var body: some View {
        VStack(spacing: 0) {
            WorkspaceHeader(height: MainPopoverView.Layout.workspaceHeaderHeight) {
                HStack(spacing: AppSpacing.small + 2) {
                    Image(systemName: selectedCategory.systemImage)
                        .font(AppTypography.control)
                        .foregroundStyle(theme.brandPrimary)
                        .frame(width: 26, height: 26)
                        .background(
                            theme.brandPrimaryMuted,
                            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                        )

                    Text(selectedCategory.title)
                        .font(AppTypography.workspaceTitle)
                        .foregroundStyle(theme.textPrimary)
                        .fixedSize()
                }
            } trailing: {
                Text(selectedCategory.subtitle)
                    .font(AppTypography.metadata)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            detail(for: selectedCategory)
                .id(selectedCategory)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(AppMotion.opacityTransition)
                .animation(
                    AppMotion.sidebarAnimation(reduceMotion: accessibilityReduceMotion),
                    value: selectedCategory
                )

            Divider()

            Text("ELQ v\(appVersion) (\(buildNumber))")
                .font(AppTypography.metadata)
                .foregroundStyle(theme.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.small + 2)
                .accessibilityLabel("App version")
                .accessibilityValue("\(appVersion) (\(buildNumber))")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.stageBackground)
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
    SettingsWorkspace(selectedCategory: .constant(.general))
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    SettingsWorkspace(selectedCategory: .constant(.general))
        .withTheme()
        .preferredColorScheme(.light)
}
