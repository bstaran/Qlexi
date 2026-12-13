import SwiftUI

// MARK: - Workspace Header Leading Clearance

private struct WorkspaceHeaderLeadingClearanceKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var workspaceHeaderLeadingClearance: CGFloat {
        get { self[WorkspaceHeaderLeadingClearanceKey.self] }
        set { self[WorkspaceHeaderLeadingClearanceKey.self] = newValue }
    }
}

// MARK: - Workspace Header

internal struct WorkspaceHeader<Leading: View, Trailing: View>: View {
    @Environment(\.typography) private var typography
    @Environment(\.workspaceHeaderLeadingClearance) private var leadingClearance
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
                .liquidGlassToolbarCapsule()
        }
        .font(typography.control)
        .padding(.leading, AppSpacing.large + leadingClearance)
        .padding(.trailing, AppSpacing.large)
        .frame(height: height)
        .frame(maxWidth: .infinity)
    }
}
