import SwiftUI

// MARK: - Section Header Size

internal enum SectionHeaderSize: CaseIterable, Equatable, Sendable {
    case section
    case small
    case caption

    internal var typographyRole: AppTypographyRole {
        switch self {
        case .section:
            return .sectionTitle
        case .small:
            return .control
        case .caption:
            return .metadata
        }
    }

    internal func foregroundColor(in theme: AnyThemeColors) -> Color {
        switch self {
        case .section, .small:
            return theme.textPrimary
        case .caption:
            return theme.textSecondary
        }
    }
}

// MARK: - Section Header

internal struct SectionHeader<Accessory: View>: View {
    internal typealias Size = SectionHeaderSize

    private let title: String
    private let size: Size
    private let systemImage: String?
    private let accessory: Accessory

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal init(
        _ title: String,
        size: Size = .section,
        systemImage: String? = nil,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.title = title
        self.size = size
        self.systemImage = systemImage
        self.accessory = accessory()
    }

    internal var body: some View {
        HStack(spacing: AppSpacing.small) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: AppLayout.iconSmall, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
            }

            Text(title)
                .font(typography.font(for: size.typographyRole))
                .foregroundStyle(size.foregroundColor(in: theme))
                .lineLimit(1)

            Spacer(minLength: 0)

            accessory
        }
        .frame(minHeight: AppLayout.controlMedium)
    }
}

internal extension SectionHeader where Accessory == EmptyView {
    init(
        _ title: String,
        size: Size = .section,
        systemImage: String? = nil
    ) {
        self.init(title, size: size, systemImage: systemImage) {
            EmptyView()
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    VStack(spacing: AppSpacing.small) {
        SectionHeader("인사이트", size: .section, systemImage: "sparkles")
        SectionHeader("문법 팁", size: .small, systemImage: "lightbulb")
        SectionHeader("원문", size: .caption) {
            IconButton("speaker.wave.2", help: "원문 읽기") {}
        }
    }
    .padding(AppSpacing.large)
    .frame(width: 280)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack(spacing: AppSpacing.small) {
        SectionHeader("인사이트", size: .section, systemImage: "sparkles")
        SectionHeader("문법 팁", size: .small, systemImage: "lightbulb")
        SectionHeader("원문", size: .caption) {
            IconButton("speaker.wave.2", help: "원문 읽기") {}
        }
    }
    .padding(AppSpacing.large)
    .frame(width: 280)
    .withTheme()
    .preferredColorScheme(.dark)
}
