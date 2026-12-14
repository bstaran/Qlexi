import SwiftUI

internal struct MainSidebarView: View {
    @Binding internal var selectedTab: NavigationTab
    internal var isSettingsPresented = false
    internal let topContentPadding: CGFloat
    internal var onShowSettings: (() -> Void)?

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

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

        return SelectableRow(
            settingsTitle,
            systemImage: settings.systemImage,
            size: .row,
            isSelected: isSelected
        ) {
            if let onShowSettings {
                onShowSettings()
            } else {
                selectedTab = settings.tab
            }
        }
        .accessibilityHint(
            language.text(
                ko: "메인 창에서 설정 모달을 엽니다",
                en: "Opens Settings modal in the main window"
            )
        )
        .padding(.horizontal, AppSpacing.small)
        .padding(.vertical, AppSpacing.small)
    }
}
