//
//  WordTokenizedView.swift
//  ELQ
//

import SwiftUI

struct WordTokenizedView: View {
    // MARK: - Properties

    @Environment(\.theme) private var theme
    let text: String
    let savedWords: Set<String>
    let selectedWord: String?
    let onWordTap: (String) -> Void

    // MARK: - State

    @State private var hoveredWord: String?

    // MARK: - Body

    var body: some View {
        FlowLayout(spacing: 4) {
            ForEach(Array(tokenize(text).enumerated()), id: \.offset) { index, token in
                wordButton(token, index: index)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: selectedWord)
    }

    // MARK: - Word Button

    private func wordButton(_ word: String, index: Int) -> some View {
        let cleanWord = word.trimmingCharacters(in: .punctuationCharacters)
        let isSaved = savedWords.contains(cleanWord.lowercased())
        let isSelected = selectedWord == cleanWord
        let isHovered = hoveredWord == "\(word)_\(index)"

        return Text(word)
            .font(.system(size: 13))
            .foregroundColor(theme.textSecondary)
            .underline(isSaved, color: theme.primaryColor.opacity(0.6))
        .padding(.vertical, 1)
        .padding(.horizontal, isSelected ? 4 : 0)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(
                    isSelected ? theme.primaryColor.opacity(0.2) :
                    isHovered ? theme.primaryColor.opacity(0.15) :
                    Color.clear
                )
        )
        .onHover { hovering in
            hoveredWord = hovering ? "\(word)_\(index)" : nil
        }
        .onTapGesture {
            onWordTap(cleanWord)
        }
    }

    // MARK: - Tokenization

    private func tokenize(_ text: String) -> [String] {
        text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
    }
}

// MARK: - Flow Layout

/// 단어들을 가로로 배치하되, 줄이 넘치면 다음 줄로 이동하는 레이아웃
struct FlowLayout: Layout {
    var spacing: CGFloat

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
                currentY += lineHeight + spacing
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

// MARK: - Preview

#Preview("Dark") {
    WordTokenizedView(
        text: "The quick brown fox jumps over the lazy dog",
        savedWords: ["quick", "lazy"],
        selectedWord: "fox",
        onWordTap: { _ in }
    )
    .frame(width: 300, height: 100)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    WordTokenizedView(
        text: "The quick brown fox jumps over the lazy dog",
        savedWords: ["quick", "lazy"],
        selectedWord: "fox",
        onWordTap: { _ in }
    )
    .frame(width: 300, height: 100)
    .withTheme()
    .preferredColorScheme(.light)
}
