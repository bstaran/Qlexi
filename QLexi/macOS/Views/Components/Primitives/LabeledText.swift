import SwiftUI

// MARK: - Labeled Text

internal struct LabeledText: View {
    internal enum Emphasis: CaseIterable, Equatable, Sendable {
        case standard
        case strong
        case quiet
    }

    private enum BodyContent {
        case text(String, Emphasis, Int?)
        case custom(AnyView)
    }

    private let label: String
    private let content: BodyContent

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal init(
        _ label: String,
        _ text: String,
        emphasis: Emphasis = .standard,
        lineLimit: Int? = nil
    ) {
        self.label = label
        self.content = .text(text, emphasis, lineLimit)
    }

    internal init<Content: View>(
        _ label: String,
        @ViewBuilder content: () -> Content
    ) {
        self.label = label
        self.content = .custom(AnyView(content()))
    }

    internal var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxSmall) {
            Text(label)
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .lineLimit(1)

            switch content {
            case let .text(text, emphasis, lineLimit):
                Text(text)
                    .font(typography.font(for: Self.typographyRole(for: emphasis)))
                    .foregroundStyle(Self.foregroundColor(for: emphasis, theme: theme))
                    .lineLimit(lineLimit)
                    .fixedSize(horizontal: false, vertical: lineLimit == nil)
            case let .custom(view):
                view
            }
        }
    }

    internal static func typographyRole(for emphasis: Emphasis) -> AppTypographyRole {
        switch emphasis {
        case .standard, .quiet:
            return .supporting
        case .strong:
            return .body
        }
    }

    internal static func foregroundColor(
        for emphasis: Emphasis,
        theme: AnyThemeColors
    ) -> Color {
        switch emphasis {
        case .standard, .strong:
            return theme.textPrimary
        case .quiet:
            return theme.textSecondary
        }
    }
}

// MARK: - Labeled Text Stack

internal struct LabeledTextStack<Content: View>: View {
    private let content: Content

    internal init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    internal var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            content
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    LabeledTextStack {
        LabeledText("의미", "감각을 즐겁게 하는 특성을 지닌", emphasis: .strong)
        LabeledText("용법", "형용사로 쓰이며 명사 앞에서 꾸밉니다.")
        LabeledText("원문", "It was a beautiful morning.", emphasis: .quiet)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    LabeledTextStack {
        LabeledText("의미", "감각을 즐겁게 하는 특성을 지닌", emphasis: .strong)
        LabeledText("용법", "형용사로 쓰이며 명사 앞에서 꾸밉니다.")
        LabeledText("원문", "It was a beautiful morning.", emphasis: .quiet)
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
