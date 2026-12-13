import SwiftUI

// MARK: - HUD Markdown Document View

internal struct HUDMarkdownDocumentView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    private let document: HUDMarkdownDocument
    private let bodyRole: AppTypographyRole

    internal init(markdown: String, bodyRole: AppTypographyRole = .body) {
        self.document = HUDMarkdownDocument(markdown: markdown)
        self.bodyRole = bodyRole
    }

    internal var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            ForEach(document.blocks) { block in
                blockView(for: block)
            }
        }
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Block Rendering

private extension HUDMarkdownDocumentView {
    @ViewBuilder
    func blockView(for block: HUDMarkdownBlock) -> some View {
        switch block.kind {
        case let .heading(level):
            Text(block.text)
                .font(headingFont(for: level))
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .paragraph:
            textView(block.text, font: typography.font(for: bodyRole))
        case let .unorderedListItem(depth):
            listItemView(marker: "•", depth: depth, text: block.text)
        case let .orderedListItem(depth, ordinal):
            listItemView(marker: "\(ordinal).", depth: depth, text: block.text)
        case .blockquote:
            HStack(alignment: .top, spacing: AppSpacing.small) {
                RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                    .fill(theme.borderColorHover)
                    .frame(width: AppSpacing.xSmall)
                textView(block.text, font: typography.supporting)
            }
            .padding(.leading, AppSpacing.xSmall)
        case let .codeBlock(language):
            codeBlockView(text: block.text, language: language)
        case .thematicBreak:
            Divider()
                .overlay(theme.dividerColor)
                .padding(.vertical, AppSpacing.xSmall)
        }
    }

    func textView(_ text: AttributedString, font: Font) -> some View {
        Text(text)
            .font(font)
            .foregroundStyle(theme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    func listItemView(marker: String, depth: Int, text: AttributedString) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.small) {
            Text(marker)
                .font(typography.font(for: .supporting, weight: .semibold))
                .foregroundStyle(theme.textSecondary)
                .frame(minWidth: AppSpacing.medium, alignment: .trailing)
            textView(text, font: typography.font(for: bodyRole))
        }
        .padding(.leading, CGFloat(depth) * AppSpacing.large)
    }

    func codeBlockView(text: AttributedString, language: String?) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
            if let language, !language.isEmpty {
                Text(language.uppercased())
                    .font(typography.font(for: .metadata, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
            }
            Text(text)
                .font(typography.code)
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppSpacing.small)
        .background(
            theme.hoverOverlay,
            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
        )
    }

    func headingFont(for level: Int) -> Font {
        switch level {
        case 1:
            return typography.workspaceTitle
        case 2:
            return typography.sectionTitle
        default:
            return typography.font(for: .supporting, weight: .semibold)
        }
    }
}
