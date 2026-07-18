import SwiftUI

internal struct WorkspaceHeader<Leading: View, Trailing: View>: View {
    private let height: CGFloat
    private let leading: Leading
    private let trailing: Trailing

    internal init(
        height: CGFloat,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.height = height
        self.leading = leading()
        self.trailing = trailing()
    }

    internal var body: some View {
        HStack(spacing: 12) {
            leading
            Spacer(minLength: 12)
            trailing
        }
        .font(AppTypography.control)
        .padding(.leading, 16)
        .padding(.trailing, 16)
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .background(
            VisualEffectView(material: .headerView, blendingMode: .behindWindow)
        )
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}
