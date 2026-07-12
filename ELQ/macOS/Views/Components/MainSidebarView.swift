import SwiftUI

internal struct MainSidebarView: View {
    @Binding internal var selectedTab: NavigationTab
    internal let topContentPadding: CGFloat

    @Environment(\.openSettings) private var openSettings
    @Environment(\.theme) private var theme

    @State private var isSettingsHovered = false

    internal var body: some View {
        VStack(spacing: 0) {
            List(selection: $selectedTab) {
                Section("ELQ") {
                    ForEach(MainSidebarItem.primaryItems) { item in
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

            Button {
                openSettings()
            } label: {
                Label("Settings", systemImage: "gearshape")
                    .font(AppTypography.control)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 28)
                    .padding(.horizontal, 10)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(
                isSettingsHovered ? theme.hoverOverlay : Color.clear,
                in: RoundedRectangle(cornerRadius: 6)
            )
            .contentShape(Rectangle())
            .help("Open Settings")
            .accessibilityLabel("Settings")
            .accessibilityHint("Opens ELQ Settings")
            .onHover { isSettingsHovered = $0 }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
        }
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }
}
