//
//  SettingsIconRailView.swift
//  ELQ
//

import SwiftUI

internal struct SettingsIconRailView: View {
    @Environment(\.theme) private var theme
    @Bindable var coordinator: MainWindowCoordinator

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                backButton

                ForEach(SettingsWorkspace.Category.allCases) { category in
                    categoryButton(for: category)
                }
            }
            .padding(.top, AppSpacing.large)

            Spacer()
        }
        .frame(width: SidebarPresentation.iconOnly.width)
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }

    // MARK: - Back

    private var backButton: some View {
        SettingsIconRailButton(
            systemImage: "chevron.backward",
            label: "Back to Translate",
            isSelected: false,
            action: { coordinator.exitSettings() }
        )
    }

    // MARK: - Category

    private func categoryButton(for category: SettingsWorkspace.Category) -> some View {
        SettingsIconRailButton(
            systemImage: category.systemImage,
            label: category.title,
            isSelected: coordinator.selectedSettingsCategory == category,
            action: { coordinator.selectedSettingsCategory = category }
        )
    }
}

// MARK: - Rail Button

private struct SettingsIconRailButton: View {
    @Environment(\.theme) private var theme
    let systemImage: String
    let label: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 20))
                .foregroundColor(iconColor)
                .frame(width: 48, height: 48)
                .contentShape(RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(
            selectionBackground,
            in: RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
        )
        .help(label)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isHovered = $0 }
        .padding(.vertical, AppSpacing.xSmall)
    }

    private var selectionBackground: Color {
        if isSelected {
            return theme.brandPrimaryMuted
        }
        if isHovered {
            return theme.hoverOverlay
        }
        return .clear
    }

    private var iconColor: Color {
        if isSelected {
            return theme.brandPrimary
        }
        return isHovered ? theme.textPrimary : theme.textTertiary
    }
}

// MARK: - Preview

#Preview("Dark") {
    SettingsIconRailView(coordinator: MainWindowCoordinator())
        .frame(width: SidebarPresentation.iconOnly.width, height: 400)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    SettingsIconRailView(coordinator: MainWindowCoordinator())
        .frame(width: SidebarPresentation.iconOnly.width, height: 400)
        .withTheme()
        .preferredColorScheme(.light)
}
