//
//  SettingsSidebarView.swift
//  QLexi
//

import SwiftUI

internal struct SettingsSidebarView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Binding internal var selectedCategory: SettingsWorkspace.Category

    internal var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(language.text(ko: "설정", en: "Settings"))
                .font(typography.font(for: .metadata, weight: .semibold))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, AppSpacing.large)
                .padding(.top, AppSpacing.large + 2)
                .padding(.bottom, AppSpacing.small)

            VStack(spacing: AppSpacing.xSmall / 2) {
                ForEach(SettingsWorkspace.Category.allCases) { category in
                    SettingsModalCategoryRow(
                        category: category,
                        isSelected: selectedCategory == category,
                        action: {
                            selectedCategory = category
                        }
                    )
                }
            }
            .padding(.horizontal, AppSpacing.small)

            Spacer(minLength: 0)

            Text("Qlexi v\(SettingsWorkspace.appVersion) (\(SettingsWorkspace.buildNumber))")
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, AppSpacing.large)
                .padding(.vertical, AppSpacing.medium)
                .accessibilityLabel("App version")
                .accessibilityValue("\(SettingsWorkspace.appVersion) (\(SettingsWorkspace.buildNumber))")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .liquidGlassPane(fallbackFill: theme.outerBackground)
    }
}

// MARK: - Category Row

private struct SettingsModalCategoryRow: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    let category: SettingsWorkspace.Category
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        let title = category.title(in: language)

        Button(action: action) {
            HStack(spacing: AppSpacing.small + 2) {
                Image(systemName: category.systemImage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(iconColor)
                    .frame(width: 18, alignment: .center)

                Text(title)
                    .font(typography.control)
                    .foregroundStyle(titleColor)
                    .lineLimit(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(
            rowBackground,
            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                .stroke(isSelected ? theme.brandPrimaryMuted : .clear, lineWidth: 1)
        }
        .liquidGlassTopHighlight(
            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous),
            isEnabled: isSelected
        )
        .animation(AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var rowBackground: Color {
        if isSelected {
            return theme.brandPrimaryMuted
        }
        if isHovered {
            return theme.hoverOverlay
        }
        return .clear
    }

    private var titleColor: Color {
        theme.textPrimary
    }

    private var iconColor: Color {
        if isSelected {
            return theme.brandPrimary
        }
        return isHovered ? theme.textPrimary : theme.textSecondary
    }
}
