//
//  SettingsSidebarView.swift
//  ELQ
//

import SwiftUI

internal struct SettingsSidebarView: View {
    @Bindable var coordinator: MainWindowCoordinator
    internal let topContentPadding: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            Button {
                coordinator.exitSettings()
            } label: {
                Label("Back", systemImage: "chevron.backward")
                    .font(AppTypography.control)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, AppSpacing.large)
            .padding(.top, topContentPadding)
            .padding(.bottom, AppSpacing.small)
            .help("Back to Translate")
            .accessibilityLabel("Back")

            List(selection: $coordinator.selectedSettingsCategory) {
                Section("Settings") {
                    ForEach(SettingsWorkspace.Category.allCases) { category in
                        Label(category.title, systemImage: category.systemImage)
                            .font(AppTypography.control)
                            .tag(category)
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
        }
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }
}
