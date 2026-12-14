//
//  WordTokenizedView.swift
//  QLexi
//

import SwiftUI

struct WordTokenizedView: View {
    // MARK: - Properties

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    let text: String
    let savedWords: Set<String>
    let selectedWord: String?
    var alignsLeadingTextEdge = false
    let onWordTap: (String) -> Void

    // MARK: - State

    @State private var hoveredWord: String?

    internal static let tokenHorizontalPadding: CGFloat = AppSpacing.xxSmall
    internal static let tokenLineSpacing: CGFloat = AppSpacing.xSmall

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: Self.tokenLineSpacing) {
            ForEach(Array(Self.lines(in: text).enumerated()), id: \.offset) { lineIndex, line in
                let lineTokens = Self.tokens(in: line)
                FlowLayout(spacing: 0, lineSpacing: Self.tokenLineSpacing) {
                    if lineTokens.isEmpty {
                        Text(" ")
                            .font(typography.supporting)
                            .accessibilityHidden(true)
                    } else {
                        ForEach(Array(lineTokens.enumerated()), id: \.offset) { tokenIndex, token in
                            tokenView(token, id: "\(lineIndex)_\(tokenIndex)")
                        }
                    }
                }
            }
        }
        .padding(.leading, alignsLeadingTextEdge ? -Self.tokenHorizontalPadding : 0)
    }

    // MARK: - Token Views

    @ViewBuilder
    private func tokenView(_ word: String, id: String) -> some View {
        let cleanWord = word.trimmingCharacters(in: .punctuationCharacters)

        if cleanWord.isEmpty {
            Text(word)
                .font(typography.supporting)
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, Self.tokenHorizontalPadding)
        } else {
            wordButton(word, cleanWord: cleanWord, id: id)
        }
    }

    private func wordButton(_ word: String, cleanWord: String, id: String) -> some View {
        let isSaved = savedWords.contains(cleanWord.lowercased())
        let isSelected = selectedWord == cleanWord
        let isHovered = hoveredWord == id

        return Button {
            onWordTap(cleanWord)
        } label: {
            Text(word)
                .font(typography.supporting)
                .foregroundStyle(theme.textSecondary)
                .underline(isSaved, color: theme.primaryColor.opacity(0.6))
                .padding(.horizontal, Self.tokenHorizontalPadding)
                .background(
                    AppRadius.shape(AppRadius.xSmall)
                        .fill(
                            isSelected ? theme.brandPrimaryMuted :
                            isHovered ? theme.hoverOverlay :
                            Color.clear
                        )
                        .animation(AppMotion.feedbackAnimation, value: isSelected)
                )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredWord = hovering ? id : nil
        }
        .accessibilityLabel(cleanWord)
        .accessibilityValue(Self.accessibilityValue(isSaved: isSaved, isSelected: isSelected))
        .accessibilityHint(language.text(ko: "단어 뜻 조회", en: "Look up word"))
    }

    // MARK: - Accessibility

    internal static func accessibilityValue(isSaved: Bool, isSelected: Bool) -> String {
        switch (isSaved, isSelected) {
        case (true, true):
            "Saved, Selected"
        case (true, false):
            "Saved"
        case (false, true):
            "Selected"
        case (false, false):
            "Not saved"
        }
    }

    // MARK: - Tokenization

    internal static func lines(in text: String) -> [String] {
        text.components(separatedBy: .newlines)
    }

    internal static func tokens(in line: String) -> [String] {
        line.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
    }
}

// MARK: - Flow Layout

/// 단어들을 가로로 배치하되, 줄이 넘치면 다음 줄로 이동하는 레이아웃
struct FlowLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    init(spacing: CGFloat, lineSpacing: CGFloat? = nil) {
        self.spacing = spacing
        self.lineSpacing = lineSpacing ?? spacing
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        let maxWidth = bounds.width

        for (index, offset) in result.offsets.enumerated() {
            let availableWidth = maxWidth - offset.x
            subviews[index].place(
                at: CGPoint(x: bounds.minX + offset.x, y: bounds.minY + offset.y),
                proposal: ProposedViewSize(width: availableWidth, height: nil)
            )
        }
    }

    private struct LayoutResult {
        var size: CGSize
        var offsets: [CGPoint]
    }

    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> LayoutResult {
        let maxWidth = proposal.width ?? .infinity
        var offsets: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            var size = subview.sizeThatFits(.unspecified)

            if size.width > maxWidth {
                size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            }

            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }

            offsets.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            totalWidth = max(totalWidth, currentX - spacing)
        }

        let totalHeight = currentY + lineHeight
        return LayoutResult(
            size: CGSize(width: min(totalWidth, maxWidth), height: totalHeight),
            offsets: offsets
        )
    }
}

// MARK: - Token-Aligned Scroll Container

/// Provides horizontal bleed allowance for scroll views containing an edge-aligned
/// `WordTokenizedView` so the first token's hover or selection highlight is never clipped.
internal struct TokenAlignedScrollView<Content: View>: View {
    private let content: Content

    internal init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    internal var body: some View {
        ScrollView {
            content
                .padding(.horizontal, WordTokenizedView.tokenHorizontalPadding)
        }
        .padding(.horizontal, -WordTokenizedView.tokenHorizontalPadding)
    }
}

// MARK: - Preview

#Preview("Dark") {
    WordTokenizedView(
        text: "The quick brown fox jumps over the lazy dog",
        savedWords: ["quick", "lazy"],
        selectedWord: "fox"
    ) { _ in }
    .frame(width: 300, height: 100)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    WordTokenizedView(
        text: "The quick brown fox jumps over the lazy dog",
        savedWords: ["quick", "lazy"],
        selectedWord: "fox"
    ) { _ in }
    .frame(width: 300, height: 100)
    .withTheme()
    .preferredColorScheme(.light)
}
