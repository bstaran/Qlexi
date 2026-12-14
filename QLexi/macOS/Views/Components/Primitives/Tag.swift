import SwiftUI

// MARK: - Tag

internal struct Tag: View {
    private let label: String
    private let value: String?

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal init(_ label: String, value: String? = nil) {
        self.label = label
        self.value = value
    }

    internal var body: some View {
        HStack(spacing: AppSpacing.xSmall) {
            Text(label)
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, AppSpacing.xSmall)
                .padding(.vertical, AppSpacing.xxSmall)
                .background(
                    theme.hoverOverlay,
                    in: AppRadius.shape(AppRadius.xSmall)
                )
                .lineLimit(1)

            if let value, !value.isEmpty {
                Text(value)
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
        }
        .fixedSize()
    }
}

// MARK: - Tag Flow

internal struct TagFlow<Data: RandomAccessCollection, ID: Hashable, Content: View>: View {
    private let data: Data
    private let id: KeyPath<Data.Element, ID>
    private let content: (Data.Element) -> Content

    internal init(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        @ViewBuilder content: @escaping (Data.Element) -> Content
    ) {
        self.data = data
        self.id = id
        self.content = content
    }

    internal var body: some View {
        FlowLayout(spacing: AppSpacing.xSmall) {
            ForEach(data, id: id) { element in
                content(element)
            }
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    TagFlow(
        [("과거", "ran"), ("과거분사", "run"), ("현재분사", "running")],
        id: \.0
    ) { item in
        Tag(item.0, value: item.1)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    TagFlow(
        [("과거", "ran"), ("과거분사", "run"), ("현재분사", "running")],
        id: \.0
    ) { item in
        Tag(item.0, value: item.1)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
