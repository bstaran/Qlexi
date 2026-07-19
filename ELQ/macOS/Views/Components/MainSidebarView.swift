import SwiftUI

internal struct MainSidebarView: View {
    @Binding internal var selectedTab: NavigationTab
    internal let topContentPadding: CGFloat

    @Environment(\.theme) private var theme

    internal var body: some View {
        List(selection: $selectedTab) {
            Section("ELQ") {
                ForEach(MainNavigation.primaryItems) { item in
                    Label(item.title, systemImage: item.systemImage)
                        .font(AppTypography.control)
                        .tag(item.tab)
                }
            }

            Section {
                let settings = MainNavigation.settingsItem
                Label(settings.title, systemImage: settings.systemImage)
                    .font(AppTypography.control)
                    .tag(settings.tab)
                    .accessibilityHint("Shows Settings in the main window")
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .padding(.top, topContentPadding)
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }
}
