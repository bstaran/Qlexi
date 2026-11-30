//
//  SettingsSidebarView.swift
//  ELQ
//

import SwiftUI

internal struct SettingsSidebarView: View {
    @Environment(\.theme) private var theme
    @Bindable var coordinator: MainWindowCoordinator
    internal let topContentPadding: CGFloat

    @State private var isBackHovered = false

    internal var body: some View {
        VStack(spacing: 0) {
            Button {
                coordinator.exitSettings()
            } label: {
                Label("뒤로", systemImage: "chevron.backward")
                    .font(AppTypography.control)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 28)
                    .padding(.horizontal, 10)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(theme.brandPrimary)
            .background(
                isBackHovered ? theme.hoverOverlay : .clear,
                in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
            )
            .animation(AppMotion.feedbackAnimation, value: isBackHovered)
            .onHover { isBackHovered = $0 }
            .padding(.horizontal, AppSpacing.small)
            .padding(.top, topContentPadding)
            .padding(.bottom, AppSpacing.xSmall)
            .help("번역으로 돌아가기")
            .accessibilityLabel("뒤로")

            List(selection: $coordinator.selectedSettingsCategory) {
                Section("설정") {
                    ForEach(SettingsWorkspace.Category.allCases) { category in
                        Label(category.title, systemImage: category.systemImage)
                            .font(AppTypography.control)
                            .tag(category)
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .tint(theme.brandPrimary)
        }
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }
}
