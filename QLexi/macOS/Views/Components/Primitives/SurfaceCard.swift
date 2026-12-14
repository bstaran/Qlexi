import SwiftUI

// MARK: - Surface Card Variant

internal enum SurfaceCardVariant: CaseIterable, Equatable, Sendable {
    case card
    case inset
    case flat

    internal var cornerRadius: CGFloat {
        switch self {
        case .card:
            return AppRadius.medium
        case .inset:
            return AppRadius.small
        case .flat:
            return 0
        }
    }

    internal var contentSpacing: CGFloat {
        switch self {
        case .card, .inset:
            return AppSpacing.medium
        case .flat:
            return AppSpacing.small
        }
    }

    internal var padding: EdgeInsets {
        switch self {
        case .card:
            return EdgeInsets(
                top: AppSpacing.large,
                leading: AppSpacing.large,
                bottom: AppSpacing.large,
                trailing: AppSpacing.large
            )
        case .inset:
            return EdgeInsets(
                top: AppSpacing.medium,
                leading: AppSpacing.medium,
                bottom: AppSpacing.medium,
                trailing: AppSpacing.medium
            )
        case .flat:
            return EdgeInsets(
                top: AppSpacing.small,
                leading: 0,
                bottom: AppSpacing.small,
                trailing: 0
            )
        }
    }

    internal var hasBorder: Bool {
        self == .inset
    }
}

// MARK: - Surface Card

internal struct SurfaceCard<Content: View>: View {
    internal typealias Variant = SurfaceCardVariant

    private let variant: Variant
    private let content: Content

    @Environment(\.theme) private var theme

    internal init(
        _ variant: Variant = .card,
        @ViewBuilder content: () -> Content
    ) {
        self.variant = variant
        self.content = content()
    }

    internal var body: some View {
        let contentView = VStack(alignment: .leading, spacing: variant.contentSpacing) {
            content
        }
        .padding(variant.padding)
        .frame(maxWidth: .infinity, alignment: .leading)

        switch variant {
        case .card:
            contentView
                .background(
                    theme.surfaceMuted,
                    in: AppRadius.shape(variant.cornerRadius)
                )
        case .inset:
            let shape = AppRadius.shape(variant.cornerRadius)
            contentView
                .background(theme.inputBackground, in: shape)
                .overlay {
                    shape.stroke(theme.subtleBorder, lineWidth: AppStroke.hairline)
                }
        case .flat:
            contentView
        }
    }
}

// MARK: - Preview

#Preview("Light") {
    VStack(spacing: AppSpacing.medium) {
        SurfaceCard(.card) {
            Text("Card variant")
        }
        SurfaceCard(.inset) {
            Text("Inset variant")
        }
        SurfaceCard(.flat) {
            Text("Flat variant")
        }
    }
    .padding(AppSpacing.large)
    .frame(width: 320)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack(spacing: AppSpacing.medium) {
        SurfaceCard(.card) {
            Text("Card variant")
        }
        SurfaceCard(.inset) {
            Text("Inset variant")
        }
        SurfaceCard(.flat) {
            Text("Flat variant")
        }
    }
    .padding(AppSpacing.large)
    .frame(width: 320)
    .withTheme()
    .preferredColorScheme(.dark)
}
