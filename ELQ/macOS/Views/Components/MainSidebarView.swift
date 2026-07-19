import SwiftUI

internal struct MainSidebarView: View {
    @Binding internal var selectedTab: NavigationTab
    internal let topContentPadding: CGFloat

    @Environment(\.theme) private var theme

    @State private var isSettingsHovered = false

    internal var body: some View {
        VStack(spacing: 0) {
            List(selection: primarySelection) {
                Section("ELQ") {
                    ForEach(MainNavigation.primaryItems) { item in
                        Label(item.title, systemImage: item.systemImage)
                            .font(AppTypography.control)
                            .tag(item.tab)
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .padding(.top, topContentPadding)

            Divider()

            settingsFooter
        }
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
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
        let isSelected = selectedTab == settings.tab

        return Button {
            selectedTab = settings.tab
        } label: {
            Label(settings.title, systemImage: settings.systemImage)
                .font(AppTypography.control)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: 28)
                .padding(.horizontal, 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            isSelected || isSettingsHovered ? theme.hoverOverlay : Color.clear,
            in: RoundedRectangle(cornerRadius: 6)
        )
        .contentShape(Rectangle())
        .help(settings.title)
        .accessibilityLabel(settings.title)
        .accessibilityHint("Shows Settings in the main window")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isSettingsHovered = $0 }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
    }
}
