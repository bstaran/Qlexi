@testable import QLexi
import XCTest

final class HUDMarkdownDocumentTests: XCTestCase {
    func testDocumentExposesSupportedBlocksAndInlineAttributes() throws {
        let document = HUDMarkdownDocument(markdown: """
        # Heading

        Paragraph with **bold**, *italic*, [link](https://example.com), and `code`.

        > Quote

        ```swift
        let value = 1
        ```

        ---
        """)

        XCTAssertEqual(document.blocks.map(\.kind), [
            .heading(level: 1),
            .paragraph,
            .blockquote,
            .codeBlock(language: "swift"),
            .thematicBreak
        ])

        let paragraph = try XCTUnwrap(document.blocks.first { $0.kind == .paragraph })
        XCTAssertTrue(containsInlineIntent(.stronglyEmphasized, in: paragraph.text, matching: "bold"))
        XCTAssertTrue(containsInlineIntent(.emphasized, in: paragraph.text, matching: "italic"))
        XCTAssertTrue(containsInlineIntent(.code, in: paragraph.text, matching: "code"))
        XCTAssertTrue(containsLink(URL(string: "https://example.com")!, in: paragraph.text, matching: "link"))
    }

    func testDocumentPreservesOrderedOrdinalAndNestedListDepth() {
        let document = HUDMarkdownDocument(markdown: """
        3. Third
           - Nested
        """)

        XCTAssertEqual(document.blocks.map(\.kind), [
            .orderedListItem(depth: 0, ordinal: 3),
            .unorderedListItem(depth: 1)
        ])
        XCTAssertEqual(document.blocks.map { String($0.text.characters) }, ["Third", "Nested"])
    }

    func testPlainTextKeepsReadableBlockBreaksAndOmitsThematicBreak() {
        let document = HUDMarkdownDocument(markdown: """
        # Heading

        Paragraph

        - First
          - Nested

        > Quote

        ---

        `code`
        """)

        XCTAssertEqual(document.plainText, "Heading\nParagraph\nFirst\nNested\nQuote\ncode")
    }

    func testIncompleteFencedCodeUsesRawParagraphFallback() {
        let markdown = "```swift\nlet value = 1"

        let document = HUDMarkdownDocument(markdown: markdown)

        XCTAssertEqual(document.blocks.map(\.kind), [.paragraph])
        XCTAssertEqual(String(document.blocks[0].text.characters), markdown)
        XCTAssertEqual(document.plainText, "let value = 1")
    }

    func testShorterFenceDoesNotCloseLongerOpeningFence() {
        let markdown = "````swift\nlet value = 1\n```"

        let document = HUDMarkdownDocument(markdown: markdown)

        XCTAssertEqual(document.blocks.map(\.kind), [.paragraph])
        XCTAssertEqual(String(document.blocks[0].text.characters), markdown)
        XCTAssertEqual(document.plainText, "let value = 1")
    }

    func testUnsafeLinkFallsBackToRawTextWithoutSpeakingMarkup() {
        let markdown = "[run](javascript:alert(1))"

        let document = HUDMarkdownDocument(markdown: markdown)

        XCTAssertEqual(document.blocks.map(\.kind), [.paragraph])
        XCTAssertEqual(String(document.blocks[0].text.characters), markdown)
        XCTAssertEqual(document.plainText, "run")
        XCTAssertTrue(document.blocks[0].text.runs.allSatisfy { $0.link == nil })
    }

    func testIncompleteInlineMarkdownSpeaksWithoutSyntaxMarkers() {
        let cases = [
            (markdown: "*italic", expected: "italic"),
            (markdown: "`code", expected: "code"),
            (markdown: "[link](", expected: "link")
        ]

        for testCase in cases {
            let document = HUDMarkdownDocument(markdown: testCase.markdown)

            XCTAssertEqual(document.blocks.map(\.kind), [.paragraph])
            XCTAssertEqual(document.plainText, testCase.expected)
        }
    }

    func testPlainTextPreservesLiteralMarkdownLikeCharacters() {
        let document = HUDMarkdownDocument(markdown: "file_name\n\n2 * 3\n\n[주의]")

        XCTAssertEqual(document.plainText, "file_name\n2 * 3\n[주의]")
    }

    func testDirectTranslationViewUsesStreamingThenCompletedMarkdown() {
        let suiteName = "HUDMarkdownDocumentTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return XCTFail("격리된 UserDefaults를 생성해야 합니다.")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let viewModel = DirectTranslationViewModel(userDefaults: defaults) { nil }
        let view = DirectTranslationView(viewModel: viewModel)

        viewModel.streamingText = "# Streaming"
        XCTAssertEqual(view.displayText, "# Streaming")
        XCTAssertEqual(HUDMarkdownDocument(markdown: view.displayText).blocks.map(\.kind), [
            .heading(level: 1)
        ])

        viewModel.translatedText = "**Completed**"
        XCTAssertEqual(view.displayText, "**Completed**")
        XCTAssertEqual(HUDMarkdownDocument(markdown: view.displayText).plainText, "Completed")
    }

    func testDirectTranslationHUDRoutesDisplayTextThroughMarkdownRendererAndPlainTextTTS() throws {
        let source = try String(
            contentsOf: projectRootURL.appending(path: "QLexi/macOS/Views/DirectTranslationView.swift"),
            encoding: .utf8
        )

        XCTAssertTrue(source.contains("HUDMarkdownDocumentView(markdown: displayText)"))
        XCTAssertTrue(source.contains("HUDMarkdownDocument(markdown: text).plainText"))
    }

    func testMarkdownDocumentViewAlignsHeadingListQuoteCodeAndDividerContracts() throws {
        XCTAssertEqual(HUDMarkdownDocumentView.listMarkerMinWidth, AppSpacing.medium)

        let source = try String(
            contentsOf: projectRootURL.appending(
                path: "QLexi/macOS/Views/Components/HUDMarkdownDocumentView.swift"
            ),
            encoding: .utf8
        )

        XCTAssertTrue(source.contains("return typography.control"))
        XCTAssertFalse(source.contains("typography.font(for: .supporting, weight: .semibold)"))
        XCTAssertTrue(source.contains(".font(typography.supporting)"))
        XCTAssertTrue(source.contains("minWidth: Self.listMarkerMinWidth"))
        XCTAssertTrue(source.contains("Capsule()"))
        XCTAssertTrue(source.contains(".padding(.leading, AppSpacing.xSmall)"))
        XCTAssertTrue(source.contains(".font(typography.metadataStrong)"))
        XCTAssertFalse(source.contains("typography.font(for: .metadata, weight: .medium)"))
        XCTAssertFalse(source.contains(".padding(.vertical, AppSpacing.xSmall)"))
    }

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func containsInlineIntent(
        _ intent: InlinePresentationIntent,
        in text: AttributedString,
        matching expectedText: String
    ) -> Bool {
        text.runs.contains { run in
            String(text[run.range].characters) == expectedText
                && run.inlinePresentationIntent?.contains(intent) == true
        }
    }

    private func containsLink(
        _ expectedURL: URL,
        in text: AttributedString,
        matching expectedText: String
    ) -> Bool {
        text.runs.contains { run in
            String(text[run.range].characters) == expectedText && run.link == expectedURL
        }
    }
}
