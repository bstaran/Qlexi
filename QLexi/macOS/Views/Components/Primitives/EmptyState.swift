import SwiftUI

// MARK: - Empty State

internal struct EmptyState<Actions: View>: View {
    private let title: String
    private let systemImage: String
    private let description: String?
    private let actions: Actions

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal init(
        _ title: String,
        systemImage: String,
        description: String? = nil,
        @ViewBuilder actions: () -> Actions
    ) {
        self.title = title
        self.systemImage = systemImage
        self.description = description
        self.actions = actions()
    }

    internal var body: some View {
        ContentUnavailableView {
            VStack(spacing: AppSpacing.small) {
                Text(Image(systemName: systemImage))
                    .font(.system(size: AppLayout.iconXLarge, weight: .regular))
                    .foregroundStyle(theme.textSecondary)

                Text(title)
                    .font(typography.sectionTitle)
                    .foregroundStyle(theme.textPrimary)
            }
        } description: {
            if let description {
                Text(description)
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
            }
        } actions: {
            actions
        }
    }
}

internal extension EmptyState where Actions == EmptyView {
    init(
        _ title: String,
        systemImage: String,
        description: String? = nil
    ) {
        self.init(title, systemImage: systemImage, description: description) {
            EmptyView()
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    EmptyState(
        "저장된 단어 없음",
        systemImage: "character.book.closed",
        description: "번역 결과에서 단어를 클릭해 저장하세요."
    ) {
        Button("번역으로 이동") {}
            .appButtonStyle(.primary)
    }
    .frame(width: 320, height: 240)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    EmptyState(
        "저장된 단어 없음",
        systemImage: "character.book.closed",
        description: "번역 결과에서 단어를 클릭해 저장하세요."
    ) {
        Button("번역으로 이동") {}
            .appButtonStyle(.primary)
    }
    .frame(width: 320, height: 240)
    .withTheme()
    .preferredColorScheme(.dark)
}
