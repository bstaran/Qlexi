import SwiftUI

internal struct WorkspaceHeader<Leading: View, Trailing: View>: View {
    @Environment(\.theme) private var theme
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
        HStack(spacing: AppSpacing.medium) {
            leading
            Spacer(minLength: AppSpacing.medium)
            trailing
        }
        .font(AppTypography.control)
        .padding(.leading, AppSpacing.large)
        .padding(.trailing, AppSpacing.large)
        .frame(height: height)
        .frame(maxWidth: .infinity)
        // Solid fill so header reads as one piece with ContentStage (no glass-on-solid).
        .background(theme.stageBackground)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}
