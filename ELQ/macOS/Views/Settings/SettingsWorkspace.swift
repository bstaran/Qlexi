//
//  SettingsWorkspace.swift
//  ELQ
//
//  Settings detail pane hosted inside the centered in-app Settings modal.
//

import SwiftUI

/// Settings detail pane hosted inside SettingsModalView (not a separate Settings scene).
struct SettingsWorkspace: View {
    enum Category: String, CaseIterable, Hashable, Identifiable {
        case general
        case appearance
        case shortcuts
        case api

        var id: String { rawValue }

        var title: String {
            switch self {
            case .general: return "General"
            case .appearance: return "Appearance"
            case .shortcuts: return "Shortcuts"
            case .api: return "API"
            }
        }

        var subtitle: String {
            switch self {
            case .general:
                return "App behavior, quick access, and translation languages"
            case .appearance:
                return "Customize theme, accent color, font, and text size"
            case .shortcuts:
                return "Customize global keyboard shortcuts"
            case .api:
                return "Manage AI providers, API keys, and models"
            }
        }

        var systemImage: String {
            switch self {
            case .general: return "gearshape"
            case .appearance: return "paintbrush"
            case .shortcuts: return "keyboard"
            case .api: return "key"
            }
        }
    }

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Binding var selectedCategory: Category
    var onClose: (() -> Void)?

    @State private var isCloseHovered = false

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            modalHeader

            Divider()

            detail(for: selectedCategory)
                .id(selectedCategory)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(AppMotion.opacityTransition)
                .animation(
                    AppMotion.sidebarAnimation(reduceMotion: accessibilityReduceMotion),
                    value: selectedCategory
                )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.stageBackground)
    }

    // MARK: - Header

    private var modalHeader: some View {
        HStack(alignment: .top, spacing: AppSpacing.medium) {
            VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                Text(selectedCategory.title)
                    .font(typography.workspaceTitle)
                    .foregroundStyle(theme.textPrimary)

                Text(selectedCategory.subtitle)
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let onClose {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isCloseHovered ? theme.textPrimary : theme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(
                            isCloseHovered ? theme.hoverOverlay : .clear,
                            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous))
                }
                .buttonStyle(.plain)
                .animation(AppMotion.feedbackAnimation, value: isCloseHovered)
                .onHover { isCloseHovered = $0 }
                .help("닫기 (Esc)")
                .accessibilityLabel("Close Settings")
            }
        }
        .padding(.horizontal, AppSpacing.xLarge)
        .padding(.top, AppSpacing.large + 4)
        .padding(.bottom, AppSpacing.medium + 2)
        .background(theme.stageBackground)
    }

    // MARK: - Detail

    @ViewBuilder
    private func detail(for category: Category) -> some View {
        switch category {
        case .general:
            GeneralSettingsView { selectedCategory = .shortcuts }
        case .appearance:
            AppearanceSettingsView()
        case .shortcuts:
            ShortcutsSettingsView()
        case .api:
            APISettingsView()
        }
    }

    // MARK: - Version Info

    internal static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    internal static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

/// Compatibility alias for existing call sites and design tests.
typealias SettingsView = SettingsWorkspace

// MARK: - Preview

#Preview("Dark") {
    SettingsWorkspace(selectedCategory: .constant(.general), onClose: {})
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    SettingsWorkspace(selectedCategory: .constant(.general), onClose: {})
        .withTheme()
        .preferredColorScheme(.light)
}
