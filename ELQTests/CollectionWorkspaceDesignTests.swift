@testable import ELQ
import XCTest

final class CollectionWorkspaceDesignTests: XCTestCase {
    func testCollectionPanelsUseStableInlineHeadersAndNativeLists() throws {
        for path in collectionPanelPaths {
            let source = try sourceContents(at: path)

            XCTAssertTrue(source.contains("WorkspaceHeader"), path)
            XCTAssertTrue(source.contains("TextField"), path)
            XCTAssertTrue(source.contains("List"), path)
            XCTAssertTrue(source.contains("ContentUnavailableView"), path)
            XCTAssertTrue(source.contains(".contextMenu"), path)
            XCTAssertFalse(source.contains(".toolbar {"), path)
            XCTAssertFalse(source.contains(".searchable("), path)
            XCTAssertFalse(source.contains("ScrollView"), path)
            XCTAssertFalse(source.contains("GlassRadius"), path)
        }
    }

    func testCollectionHeadersUseSystemSafeAreaWithoutManualInsets() throws {
        for path in collectionPanelPaths {
            let source = try sourceContents(at: path)

            XCTAssertFalse(source.contains("headerLeadingInset"), path)
            XCTAssertFalse(source.contains("leadingInset:"), path)
            XCTAssertFalse(source.contains("trafficLightEndX"), path)
        }

        let contentSource = try sourceContents(
            at: "ELQ/macOS/Views/MainPopoverView+Content.swift"
        )
        XCTAssertFalse(contentSource.contains("workspaceHeaderLeadingInset"))
        XCTAssertFalse(contentSource.contains("headerLeadingInset:"))
    }

    func testCollectionRowsExposeActionsWithoutHoverDependency() throws {
        let source = try collectionPanelPaths
            .map(sourceContents(at:))
            .joined(separator: "\n")

        XCTAssertFalse(source.contains("hoveredSessionId"))
        XCTAssertFalse(source.contains("hoveredDeleteId"))
        XCTAssertFalse(source.contains("hoveredWordId"))
    }

    func testCollectionStateMotionStaysOffNativeLists() throws {
        for path in collectionPanelPaths {
            let source = try sourceContents(at: path)

            XCTAssertTrue(source.contains("@Environment(\\.accessibilityReduceMotion)"))
            XCTAssertTrue(source.contains("AppMotion.opacityTransition"))
            XCTAssertTrue(source.contains("AppMotion.subtleTransition"))
            XCTAssertFalse(source.contains(".animation(AppMotion"))
        }
    }

    func testHistoryPreservesSearchSortSelectionAndDeletionActions() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/HistoryPanelView.swift")

        XCTAssertTrue(source.contains("sortedSessions"))
        XCTAssertTrue(source.contains("toggleFavorite"))
        XCTAssertTrue(source.contains("deleteSession"))
        XCTAssertTrue(source.contains("deleteAllSessions"))
        XCTAssertTrue(source.contains("historySortOrderBinding"))
        XCTAssertTrue(source.contains(".alert("))
    }

    func testVocabularyPreservesFilteringProgressAndDeletionActions() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/VocabularyPanelView.swift")

        XCTAssertTrue(source.contains("filteredWords"))
        XCTAssertTrue(source.contains("filterStatus"))
        XCTAssertTrue(source.contains("newCount"))
        XCTAssertTrue(source.contains("learningCount"))
        XCTAssertTrue(source.contains("memorizedCount"))
        XCTAssertTrue(source.contains("toggleStatus"))
        XCTAssertTrue(source.contains("deleteWord"))
        XCTAssertTrue(source.contains("deleteAllWords"))
        XCTAssertTrue(source.contains(".alert("))
    }

    func testHistoryUsesListSelectionWithoutPrimaryButtonDependency() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/HistoryPanelView.swift")
        let normalizedSource = normalized(source)
        let rowSource = try functionSource(named: "sessionRow", in: source)
        let normalizedRowSource = normalized(rowSource)

        XCTAssertTrue(normalizedSource.contains("@StateprivatevarselectedSessionID:UUID?"))
        XCTAssertTrue(normalizedSource.contains("List(selection:$selectedSessionID)"))
        XCTAssertTrue(normalizedSource.contains(".tag(session.id)"))
        XCTAssertTrue(normalizedSource.contains(".onChange(of:selectedSessionID)"))
        XCTAssertTrue(source.contains("onSelectSession(session)"))
        XCTAssertFalse(normalizedRowSource.contains("Button{onSelectSession(session)}"))
    }

    func testContextDeletionRequiresItemConfirmation() throws {
        let history = try sourceContents(at: "ELQ/macOS/Views/HistoryPanelView.swift")
        let vocabulary = try sourceContents(at: "ELQ/macOS/Views/VocabularyPanelView.swift")

        XCTAssertTrue(normalized(history).contains("@StateprivatevarsessionPendingDeletion:TranslationSession?"))
        XCTAssertTrue(normalized(vocabulary).contains("@StateprivatevarwordPendingDeletion:VocabularyWord?"))
        XCTAssertTrue(history.contains(".confirmationDialog("))
        XCTAssertTrue(vocabulary.contains(".confirmationDialog("))

        let historyContextMenu = try closureSource(after: ".contextMenu", in: history)
        let vocabularyContextMenu = try closureSource(after: ".contextMenu", in: vocabulary)

        XCTAssertTrue(normalized(historyContextMenu).contains("sessionPendingDeletion=session"))
        XCTAssertFalse(normalized(historyContextMenu).contains("deleteSession(id:session.id)"))
        XCTAssertTrue(normalized(vocabularyContextMenu).contains("wordPendingDeletion=word"))
        XCTAssertFalse(normalized(vocabularyContextMenu).contains("deleteWord(id:word.id)"))

        if history.contains(".confirmationDialog(") {
            let historyConfirmation = try closureSource(after: ".confirmationDialog(", in: history)
            XCTAssertTrue(normalized(historyConfirmation).contains("deleteSession(id:session.id)"))
        }

        if vocabulary.contains(".confirmationDialog(") {
            let vocabularyConfirmation = try closureSource(after: ".confirmationDialog(", in: vocabulary)
            XCTAssertTrue(normalized(vocabularyConfirmation).contains("deleteWord(id:word.id)"))
        }
    }

    func testErrorsOnlyBlockEmptyCollectionsAndUseRecoverableBannersOtherwise() throws {
        let history = normalized(
            try sourceContents(at: "ELQ/macOS/Views/HistoryPanelView.swift")
        )
        let vocabulary = normalized(
            try sourceContents(at: "ELQ/macOS/Views/VocabularyPanelView.swift")
        )

        XCTAssertTrue(
            history.contains(
                "ifhasError&&!hasItems{return.error}"
            )
        )
        XCTAssertTrue(history.contains("hasItems:!historyViewModel.sessions.isEmpty"))
        XCTAssertTrue(history.contains("hasError:historyViewModel.errorMessage!=nil"))
        XCTAssertTrue(
            vocabulary.contains(
                "ifhasError&&!hasItems{return.error}"
            )
        )
        XCTAssertTrue(vocabulary.contains("hasItems:!vocabularyViewModel.words.isEmpty"))
        XCTAssertTrue(vocabulary.contains("hasError:vocabularyViewModel.errorMessage!=nil"))

        for source in [history, vocabulary] {
            XCTAssertTrue(
                source.contains(".safeAreaInset(edge:.top,spacing:0){recoverableErrorBanner}")
            )
            XCTAssertTrue(source.contains("clearError()"))
        }
    }

    func testHistoryRowAccessibilityDescribesOriginalAndTranslation() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/HistoryPanelView.swift")
        let rowSource = try functionSource(named: "sessionRow", in: source)
        let normalizedRowSource = normalized(rowSource)

        XCTAssertTrue(normalizedRowSource.contains(".accessibilityElement(children:.ignore)"))
        XCTAssertTrue(
            normalizedRowSource.contains(
                #".accessibilityLabel("Original:\(userMessage).Translation:\(assistantMessage)")"#
            )
        )
    }

    // MARK: - Helpers

    private let collectionPanelPaths = [
        "ELQ/macOS/Views/HistoryPanelView.swift",
        "ELQ/macOS/Views/VocabularyPanelView.swift"
    ]

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }

    private func normalized<Source: StringProtocol>(_ source: Source) -> String {
        String(source.filter { !$0.isWhitespace })
    }

    private func functionSource(named name: String, in source: String) throws -> Substring {
        let signatureRange = try XCTUnwrap(source.range(of: "private func \(name)("))
        let openingBrace = try XCTUnwrap(source[signatureRange.upperBound...].firstIndex(of: "{"))
        let closingBrace = try closingBraceIndex(from: openingBrace, in: source)
        return source[signatureRange.lowerBound...closingBrace]
    }

    private func closureSource(after marker: String, in source: String) throws -> Substring {
        let markerRange = try XCTUnwrap(source.range(of: marker))
        let openingBrace = try XCTUnwrap(source[markerRange.upperBound...].firstIndex(of: "{"))
        let closingBrace = try closingBraceIndex(from: openingBrace, in: source)
        return source[markerRange.lowerBound...closingBrace]
    }

    private func closingBraceIndex(from openingBrace: String.Index, in source: String) throws -> String.Index {
        var braceDepth = 0
        var index = openingBrace

        while index < source.endIndex {
            if source[index] == "{" {
                braceDepth += 1
            } else if source[index] == "}" {
                braceDepth -= 1
                if braceDepth == 0 {
                    return index
                }
            }
            index = source.index(after: index)
        }

        throw SourceParsingError.unbalancedBraces
    }
}

private enum SourceParsingError: Error {
    case unbalancedBraces
}
