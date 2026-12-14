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
                .font(typography.metadataStrong)
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, AppSpacing.large)
                .padding(.top, AppSpacing.large)
                .padding(.bottom, AppSpacing.small)

            VStack(spacing: AppSpacing.xxSmall) {
                ForEach(SettingsWorkspace.Category.allCases) { category in
                    SelectableRow(
                        category.title(in: language),
                        systemImage: category.systemImage,
                        size: .tall,
                        isSelected: selectedCategory == category
                    ) {
                        selectedCategory = category
                    }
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
        .background(theme.outerBackground)
    }
}
