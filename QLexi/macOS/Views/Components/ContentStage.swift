import SwiftUI

/// Shared framed canvas for main-window workspaces nested inside the unified sidebar + top bar chrome.
internal struct ContentStage<Content: View>: View {
    @Environment(\.theme) private var theme
    @ViewBuilder private let content: () -> Content

    internal init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    private var stageShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: GlassRadius.medium,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 0,
            style: .continuous
        )
    }

    internal var body: some View {
        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.stageBackground)
            .clipShape(stageShape)
            .overlay {
                stageShape
                    .stroke(theme.borderColor, lineWidth: AppStroke.hairline)
                    .padding(.trailing, -1)
                    .padding(.bottom, -1)
            }
            .clipped()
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
