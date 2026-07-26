import SwiftUI

/// Shared flat canvas for main-window workspaces (translate / history / vocabulary / settings).
internal struct ContentStage<Content: View>: View {
    @Environment(\.theme) private var theme
    @ViewBuilder private let content: () -> Content

    internal init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    internal var body: some View {
        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.stageBackground)
    }
}

#Preview("Dark") {
    ContentStage {
        Text("Stage")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .frame(width: 480, height: 320)
    .background(Color(nsColor: .windowBackgroundColor))
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    ContentStage {
        Text("Stage")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .frame(width: 480, height: 320)
    .background(Color(nsColor: .windowBackgroundColor))
    .withTheme()
    .preferredColorScheme(.light)
}
