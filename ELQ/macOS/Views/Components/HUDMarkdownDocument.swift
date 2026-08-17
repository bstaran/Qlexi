import Foundation

// MARK: - HUD Markdown Document

internal struct HUDMarkdownDocument {
    internal let blocks: [HUDMarkdownBlock]
    internal let plainText: String

    internal init(markdown: String) {
        let result = Self.parse(markdown: markdown)
        self.blocks = result.blocks
        self.plainText = result.plainText
    }
}

// MARK: - HUD Markdown Block

internal struct HUDMarkdownBlock: Identifiable {
    internal enum Kind: Equatable {
        case heading(level: Int)
        case paragraph
        case unorderedListItem(depth: Int)
        case orderedListItem(depth: Int, ordinal: Int)
        case blockquote
        case codeBlock(language: String?)
        case thematicBreak
    }

    internal let id: String
    internal let kind: Kind
    internal let text: AttributedString
}

// MARK: - Parsing

private extension HUDMarkdownDocument {
    static func parse(markdown: String) -> MarkdownParseResult {
        guard !markdown.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return MarkdownParseResult(blocks: [], plainText: "")
        }

        do {
            let attributed = try AttributedString(
                markdown: markdown,
                options: .init(
                    interpretedSyntax: .full,
                    failurePolicy: .returnPartiallyParsedIfPossible
                )
            )
            let blocks = makeBlocks(from: attributed)
            let parsedPlainText = speechText(from: blocks)
            let hasUnclosedFence = hasUnclosedFence(in: markdown)
            let hasIncompleteInlineMarkup = hasIncompleteInlineMarkup(in: markdown)
            let plainText = hasUnclosedFence || hasIncompleteInlineMarkup
                ? sanitizedSpeechText(parsedPlainText)
                : parsedPlainText

            if blocks.isEmpty
                || hasUnsafeEmptyResult(blocks, source: markdown)
                || hasUnclosedFence
                || hasUnsafeLink(in: attributed) {
                return MarkdownParseResult(
                    blocks: [rawParagraph(markdown)],
                    plainText: sanitizedSpeechText(plainText)
                )
            }
            return MarkdownParseResult(blocks: blocks, plainText: plainText)
        } catch {
            return MarkdownParseResult(
                blocks: [rawParagraph(markdown)],
                plainText: sanitizedSpeechText(markdown)
            )
        }
    }

    static func makeBlocks(from attributed: AttributedString) -> [HUDMarkdownBlock] {
        var blocks: [HUDMarkdownBlock] = []

        for run in attributed.runs {
            let text = AttributedString(attributed[run.range])
            guard !text.characters.isEmpty else { continue }

            let descriptor = blockDescriptor(for: run.presentationIntent)
            let identity = "\(descriptor.identity)-\(descriptor.kind)"

            if let lastIndex = blocks.indices.last,
               blocks[lastIndex].id == identity {
                blocks[lastIndex] = HUDMarkdownBlock(
                    id: identity,
                    kind: descriptor.kind,
                    text: blocks[lastIndex].text + text
                )
            } else {
                blocks.append(HUDMarkdownBlock(id: identity, kind: descriptor.kind, text: text))
            }
        }

        return blocks
    }

    static func blockDescriptor(for intent: PresentationIntent?) -> BlockDescriptor {
        let components = intent?.components ?? []

        if let descriptor = codeBlockDescriptor(in: components) { return descriptor }
        if let descriptor = thematicBreakDescriptor(in: components) { return descriptor }
        if let descriptor = headingDescriptor(in: components) { return descriptor }
        if let descriptor = listItemDescriptor(in: components) { return descriptor }
        if let descriptor = blockquoteDescriptor(in: components) { return descriptor }
        if let descriptor = paragraphDescriptor(in: components) { return descriptor }

        return BlockDescriptor(kind: .paragraph, identity: "fallback")
    }

    static func codeBlockDescriptor(
        in components: [PresentationIntent.IntentType]
    ) -> BlockDescriptor? {
        guard let component = components.first(where: { component in
            if case .codeBlock = component.kind { return true }
            return false
        }), case let .codeBlock(language) = component.kind else {
            return nil
        }
        return BlockDescriptor(kind: .codeBlock(language: language), identity: component.identity)
    }

    static func thematicBreakDescriptor(
        in components: [PresentationIntent.IntentType]
    ) -> BlockDescriptor? {
        guard let component = components.first(where: { component in
            if case .thematicBreak = component.kind { return true }
            return false
        }) else {
            return nil
        }
        return BlockDescriptor(kind: .thematicBreak, identity: component.identity)
    }

    static func headingDescriptor(
        in components: [PresentationIntent.IntentType]
    ) -> BlockDescriptor? {
        guard let component = components.first(where: { component in
            if case .header = component.kind { return true }
            return false
        }), case let .header(level) = component.kind else {
            return nil
        }
        return BlockDescriptor(kind: .heading(level: level), identity: component.identity)
    }

    static func listItemDescriptor(
        in components: [PresentationIntent.IntentType]
    ) -> BlockDescriptor? {
        guard let listItemIndex = components.firstIndex(where: { component in
            if case .listItem = component.kind { return true }
            return false
        }), case let .listItem(ordinal) = components[listItemIndex].kind else {
            return nil
        }

        let listDepth = components.filter(\.kind.isList).count
        let nextIndex = components.index(after: listItemIndex)
        let isOrdered = nextIndex < components.endIndex && components[nextIndex].kind.isOrderedList
        let depth = max(0, listDepth - 1)
        let kind: HUDMarkdownBlock.Kind = isOrdered
            ? .orderedListItem(depth: depth, ordinal: ordinal)
            : .unorderedListItem(depth: depth)

        return BlockDescriptor(kind: kind, identity: components[listItemIndex].identity)
    }

    static func blockquoteDescriptor(
        in components: [PresentationIntent.IntentType]
    ) -> BlockDescriptor? {
        guard let component = components.first(where: { component in
            if case .blockQuote = component.kind { return true }
            return false
        }) else {
            return nil
        }
        return BlockDescriptor(kind: .blockquote, identity: component.identity)
    }

    static func paragraphDescriptor(
        in components: [PresentationIntent.IntentType]
    ) -> BlockDescriptor? {
        guard let component = components.first(where: { component in
            if case .paragraph = component.kind { return true }
            return false
        }) else {
            return nil
        }
        return BlockDescriptor(kind: .paragraph, identity: component.identity)
    }

    static func hasUnclosedFence(in markdown: String) -> Bool {
        var openFence: MarkdownFence?

        for line in markdown.split(
            omittingEmptySubsequences: false,
            whereSeparator: isNewline
        ) {
            guard let candidate = MarkdownFence(line: line) else { continue }

            if let currentFence = openFence {
                if candidate.closes(currentFence) {
                    openFence = nil
                }
            } else if candidate.canOpen {
                openFence = candidate
            }
        }

        return openFence != nil
    }

    static func hasIncompleteInlineMarkup(in markdown: String) -> Bool {
        hasUnmatchedBacktickRun(in: markdown)
            || hasUnmatchedEmphasisMarker("*", in: markdown)
            || hasUnmatchedEmphasisMarker("_", in: markdown)
            || hasDanglingLinkDestination(in: markdown)
    }

    static func hasUnmatchedBacktickRun(in markdown: String) -> Bool {
        let characters = Array(markdown)
        var runCounts: [Int: Int] = [:]
        var index = 0

        while index < characters.count {
            guard characters[index] == "`", index == 0 || characters[index - 1] != "\\" else {
                index += 1
                continue
            }

            var runLength = 1
            while index + runLength < characters.count, characters[index + runLength] == "`" {
                runLength += 1
            }
            runCounts[runLength, default: 0] += 1
            index += runLength
        }

        return runCounts.values.contains { !$0.isMultiple(of: 2) }
    }

    static func hasUnmatchedEmphasisMarker(_ marker: Character, in markdown: String) -> Bool {
        let characters = Array(markdown)
        let candidateCount = characters.indices.reduce(into: 0) { count, index in
            guard characters[index] == marker, index == 0 || characters[index - 1] != "\\" else {
                return
            }

            let hasTextBefore = index > 0 && !characters[index - 1].isWhitespace
            let hasTextAfter = index + 1 < characters.count && !characters[index + 1].isWhitespace
            let isIntrawordUnderscore = marker == "_" && hasTextBefore && hasTextAfter
            if !isIntrawordUnderscore && (hasTextBefore || hasTextAfter) {
                count += 1
            }
        }
        return !candidateCount.isMultiple(of: 2)
    }

    static func hasDanglingLinkDestination(in markdown: String) -> Bool {
        var searchRange = markdown.startIndex..<markdown.endIndex

        while let destinationStart = markdown.range(of: "](", range: searchRange) {
            let remaining = destinationStart.upperBound..<markdown.endIndex
            guard let closingParenthesis = markdown.range(of: ")", range: remaining) else {
                return true
            }
            searchRange = closingParenthesis.upperBound..<markdown.endIndex
        }

        return false
    }

    static func hasUnsafeLink(in attributed: AttributedString) -> Bool {
        let allowedSchemes = Set(["http", "https", "mailto"])

        return attributed.runs.contains { run in
            guard let scheme = run.link?.scheme?.lowercased() else {
                return run.link != nil
            }
            return !allowedSchemes.contains(scheme)
        }
    }

    static func hasUnsafeEmptyResult(_ blocks: [HUDMarkdownBlock], source: String) -> Bool {
        let hasSourceText = !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasRenderedText = blocks.contains { !$0.text.characters.isEmpty }
        return hasSourceText && !hasRenderedText
    }

    static func rawParagraph(_ markdown: String) -> HUDMarkdownBlock {
        HUDMarkdownBlock(id: "raw", kind: .paragraph, text: AttributedString(markdown))
    }

    static func speechText(from blocks: [HUDMarkdownBlock]) -> String {
        blocks
            .filter { $0.kind != .thematicBreak }
            .map { String($0.text.characters).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    static func sanitizedSpeechText(_ text: String) -> String {
        text
            .split(omittingEmptySubsequences: false, whereSeparator: isNewline)
            .filter { MarkdownFence(line: $0) == nil }
            .joined(separator: "\n")
            .replacingOccurrences(of: "](", with: "")
            .replacingOccurrences(of: "[", with: "")
            .replacingOccurrences(of: "]", with: "")
            .replacingOccurrences(of: "```", with: "")
            .replacingOccurrences(of: "~~~", with: "")
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "`", with: "")
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    nonisolated static func isNewline(_ character: Character) -> Bool {
        character.isNewline
    }
}

// MARK: - Block Descriptor

private struct BlockDescriptor {
    let kind: HUDMarkdownBlock.Kind
    let identity: AnyHashable
}

private struct MarkdownParseResult {
    let blocks: [HUDMarkdownBlock]
    let plainText: String
}

private struct MarkdownFence {
    let marker: Character
    let length: Int
    let remainder: Substring

    init?(line: Substring) {
        let content = line.drop { $0 == " " }
        let indentation = line.distance(from: line.startIndex, to: content.startIndex)
        guard indentation <= 3, let marker = content.first, marker == "`" || marker == "~" else {
            return nil
        }

        let markerRun = content.prefix { $0 == marker }
        guard markerRun.count >= 3 else { return nil }

        self.marker = marker
        self.length = markerRun.count
        self.remainder = content.dropFirst(markerRun.count)
    }

    var canOpen: Bool {
        marker != "`" || !remainder.contains("`")
    }

    func closes(_ openFence: MarkdownFence) -> Bool {
        marker == openFence.marker
            && length >= openFence.length
            && remainder.allSatisfy { $0 == " " || $0 == "\t" }
    }
}

private extension PresentationIntent.Kind {
    var isList: Bool {
        switch self {
        case .orderedList, .unorderedList:
            return true
        default:
            return false
        }
    }

    var isOrderedList: Bool {
        if case .orderedList = self {
            return true
        }
        return false
    }
}
