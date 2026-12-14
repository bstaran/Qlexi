import SwiftUI

internal struct MainSidebarView: View {
    @Binding internal var selectedTab: NavigationTab
    internal var isSettingsPresented = false
    internal let topContentPadding: CGFloat
    internal var onShowSettings: (() -> Void)?

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isSettingsHovered = false

    internal var body: some View {
        VStack(spacing: 0) {
            List(selection: primarySelection) {
                Section("Qlexi") {
                    ForEach(MainNavigation.primaryItems) { item in
                        Label(item.tab.label(in: language), systemImage: item.systemImage)
                            .font(typography.control)
                            .tag(item.tab)
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .tint(theme.brandPrimary)
            .padding(.top, topContentPadding)

            settingsFooter
        }
    }

    // MARK: - Selection

    /// List only owns primary tabs so Settings can sit pinned below.
    private var primarySelection: Binding<NavigationTab?> {
        Binding(
            get: {
                MainNavigation.primaryTabs.contains(selectedTab) ? selectedTab : nil
            },
            set: { newValue in
                if let newValue {
                    selectedTab = newValue
                }
            }
        )
    }

    // MARK: - Settings Footer

    private var settingsFooter: some View {
        let settings = MainNavigation.settingsItem
        let settingsTitle = settings.tab.label(in: language)
        let isSelected = isSettingsPresented || selectedTab == settings.tab

        return Button {
            if let onShowSettings {
                onShowSettings()
            } else {
                selectedTab = settings.tab
            }
        } label: {
            Label {
                Text(settingsTitle)
                    .foregroundStyle(theme.textPrimary)
            } icon: {
                Image(systemName: settings.systemImage)
                    .foregroundStyle(settingsFooterIconColor(isSelected: isSelected))
            }
            .font(typography.control)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 28)
            .padding(.horizontal, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            settingsFooterBackground(isSelected: isSelected),
            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
        )
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isSettingsHovered)
        .contentShape(Rectangle())
        .help(settingsTitle)
        .accessibilityLabel(settingsTitle)
        .accessibilityHint(
            language.text(
                ko: "메인 창에서 설정 모달을 엽니다",
                en: "Opens Settings modal in the main window"
            )
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isSettingsHovered = $0 }
        .padding(.horizontal, AppSpacing.xSmall + 2)
        .padding(.vertical, AppSpacing.xSmall + 2)
    }

    private func settingsFooterBackground(isSelected: Bool) -> Color {
        if isSelected {
            return theme.brandPrimaryMuted
        }
        if isSettingsHovered {
            return theme.hoverOverlay
        }
        return .clear
    }

    private func settingsFooterIconColor(isSelected: Bool) -> Color {
        if isSelected {
            return theme.brandPrimary
        }
        return isSettingsHovered ? theme.textPrimary : theme.textSecondary
    }
}
