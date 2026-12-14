@testable import QLexi
import XCTest

final class CollectionWorkspaceDesignTests: XCTestCase {
    func testCollectionPanelsUseStableInlineHeadersAndNativeLists() throws {
        let emptyState = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/EmptyState.swift"
        )
        XCTAssertTrue(emptyState.contains("ContentUnavailableView"))

        for path in collectionPanelPaths {
            let source = try sourceContents(at: path)

            XCTAssertTrue(source.contains("WorkspaceHeader"), path)
            XCTAssertTrue(source.contains("TextField"), path)
            XCTAssertTrue(source.contains("List"), path)
            XCTAssertTrue(source.contains("EmptyState("), path)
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
            at: "QLexi/macOS/Views/MainPopoverView+Content.swift"
        )
        XCTAssertFalse(contentSource.contains("workspaceHeaderLeadingInset"))
        XCTAssertFalse(contentSource.contains("headerLeadingInset:"))
    }

    func testCollectionRowsExposeActionsViaAccessibilityAndContextMenu() throws {
        let historyPanel = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        let historyRow = try sourceContents(at: "QLexi/macOS/Views/Components/HistorySessionRow.swift")
        let vocabularyPanel = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")
        let vocabularyRow = try sourceContents(at: "QLexi/macOS/Views/Components/VocabularyWordRow.swift")

        XCTAssertTrue(historyPanel.contains(".contextMenu"))
        XCTAssertTrue(historyRow.contains(".accessibilityAction(named:"))
        XCTAssertTrue(historyRow.contains(".focused($isFavoriteFocused)"))
        XCTAssertTrue(historyRow.contains("isSelected"))
        XCTAssertTrue(historyRow.contains("formatTime(session.createdAt, in: language)"))

        XCTAssertTrue(vocabularyPanel.contains(".contextMenu"))
        XCTAssertTrue(vocabularyRow.contains("Button(action: onToggleExpand)"))
        XCTAssertFalse(vocabularyRow.contains(".onTapGesture"))
        XCTAssertTrue(vocabularyRow.contains(".accessibilityAction(named:"))
        XCTAssertTrue(vocabularyRow.contains(".accessibilityLabel(rowAccessibilityLabel)"))
        XCTAssertTrue(vocabularyRow.contains(".focused($isRowFocused)"))
        XCTAssertTrue(vocabularyRow.contains(".focused($isActionFocused)"))
        XCTAssertTrue(vocabularyRow.contains("isExpanded"))

        // Expanded details must remain a sibling outside the expand Button for VoiceOver access.
        let buttonStart = try XCTUnwrap(vocabularyRow.range(of: "Button(action: onToggleExpand)")?.lowerBound)
        let focusMarker = try XCTUnwrap(vocabularyRow.range(of: ".focused($isRowFocused)")?.lowerBound)
        let expandedCall = try XCTUnwrap(
            vocabularyRow.range(of: "if isExpanded {", range: buttonStart..<vocabularyRow.endIndex)?.lowerBound
        )
        XCTAssertLessThan(buttonStart, focusMarker)
        XCTAssertLessThan(focusMarker, expandedCall)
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
        let source = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")

        XCTAssertTrue(source.contains("sortedSessions"))
        XCTAssertTrue(source.contains("toggleFavorite"))
        XCTAssertTrue(source.contains("deleteSession"))
        XCTAssertTrue(source.contains("deleteAllSessions"))
        XCTAssertTrue(source.contains("historySortOrderBinding"))
        XCTAssertTrue(source.contains(".alert("))
    }

    func testVocabularyPreservesFilteringProgressAndDeletionActions() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")
        let rowSource = try sourceContents(at: "QLexi/macOS/Views/Components/VocabularyWordRow.swift")
        let viewModelSource = try sourceContents(at: "QLexi/Shared/ViewModels/VocabularyViewModel.swift")

        XCTAssertTrue(source.contains("groupedWords"))
        XCTAssertTrue(source.contains("filterStatus"))
        XCTAssertTrue(viewModelSource.contains("newCount"))
        XCTAssertTrue(viewModelSource.contains("learningCount"))
        XCTAssertTrue(viewModelSource.contains("memorizedCount"))
        XCTAssertTrue(source.contains("toggleStatus"))
        XCTAssertTrue(source.contains("deleteWord"))
        XCTAssertTrue(source.contains("deleteAllWords"))
        XCTAssertTrue(source.contains(".alert("))
        XCTAssertFalse(source.contains("chevron.right"))
        XCTAssertFalse(rowSource.contains("chevron.right"))
        XCTAssertFalse(source.contains("statusMenu"))
        XCTAssertFalse(rowSource.contains("statusMenu"))
        XCTAssertTrue(rowSource.contains("theme.surfaceMuted"))
        XCTAssertTrue(rowSource.contains("Tag("))
        XCTAssertTrue(rowSource.contains("IconButton("))
    }

    func testHistoryUsesListSelectionWithoutPrimaryButtonDependency() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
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
        let history = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        let vocabulary = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")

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
            try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        )
        let vocabulary = normalized(
            try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")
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
        let rowSource = try sourceContents(at: "QLexi/macOS/Views/Components/HistorySessionRow.swift")
        let normalizedRowSource = normalized(rowSource)

        XCTAssertTrue(normalizedRowSource.contains(".accessibilityElement(children:.ignore)"))
        XCTAssertTrue(normalizedRowSource.contains(".accessibilityLabel("))
        XCTAssertTrue(
            normalizedRowSource.contains(
                #"en:"Original:\(userMessage).Translation:\(assistantMessage)""#
            )
        )
        XCTAssertTrue(rowSource.contains("typography.body"))
        XCTAssertTrue(rowSource.contains("Tag("))
        XCTAssertTrue(rowSource.contains("IconButton("))
    }

    func testVocabularyEmptyStateUsesKoreanCopyAndTranslateAction() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")
        let emptyOverlay = try emptyStateOverlaySource(in: source)

        XCTAssertTrue(emptyOverlay.contains("번역 결과에서 단어를 클릭해 저장"))
        XCTAssertTrue(normalized(source).contains("letonGoToTranslate:(()->Void)?"))
        XCTAssertTrue(emptyOverlay.contains("번역으로 이동"))
        XCTAssertTrue(normalized(emptyOverlay).contains("onGoToTranslate?()"))

        let history = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        XCTAssertTrue(history.contains("en: \"No Matching Results\""))
        XCTAssertTrue(source.contains("en: \"No Matching Results\""))
        XCTAssertFalse(source.contains("en: \"No Matching Words\""))
    }

    func testVocabularyRetranslateReusesOpenTranslateSeam() throws {
        let vocabulary = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")
        let content = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView+Content.swift")
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let contextMenu = try closureSource(after: ".contextMenu", in: vocabulary)

        XCTAssertTrue(normalized(vocabulary).contains("letonRetranslate:((String)->Void)?"))
        XCTAssertTrue(normalized(contextMenu).contains("onRetranslate?(word.originalSentence)"))
        XCTAssertTrue(contextMenu.contains("문장 다시 번역"))
        XCTAssertTrue(contextMenu.contains("Retranslate Sentence"))
        XCTAssertTrue(normalized(content).contains("onGoToTranslate:"))
        XCTAssertTrue(normalized(content).contains("onRetranslate:"))
        XCTAssertTrue(main.contains("coordinator.openTranslate(text:"))
        XCTAssertTrue(main.contains("coordinator.selectTab(.translate)"))
    }

    func testCollectionListRhythmUsesAppSpacingWithoutGlassRadius() throws {
        for path in collectionPanelPaths {
            let source = try sourceContents(at: path)

            XCTAssertTrue(source.contains("AppSpacing"), path)
            let expectedInsets = "EdgeInsets(top:AppSpacing.xxSmall,"
                + "leading:AppSpacing.large,bottom:AppSpacing.xxSmall,"
                + "trailing:AppSpacing.large)"
            XCTAssertTrue(normalized(source).contains(expectedInsets), path)
            XCTAssertTrue(source.contains(".listRowSeparator(.hidden)"), path)
            XCTAssertFalse(source.contains("GlassRadius"), path)
            XCTAssertTrue(source.contains("theme.brandPrimary") || source.contains(".tint(theme.brandPrimary)"), path)
            XCTAssertFalse(source.contains("theme.brandTintSurface"), path)
        }
    }

    func testHistoryRestoreProvidesShortFeedback() throws {
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let workspace = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationSessionWorkspace.swift"
        )
        let translationWorkspace = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationWorkspaceView.swift"
        )
        let function = try functionSource(named: "selectSessionAction", in: main)

        XCTAssertTrue(workspace.contains("var sessionRestoreFeedback: String?"))
        XCTAssertTrue(function.contains("loadSession(session)"))
        XCTAssertTrue(function.contains("coordinator.selectTab(.translate)"))
        XCTAssertTrue(function.contains("기록을 불러왔습니다"))
        XCTAssertTrue(function.contains("sessionRestoreFeedback"))
        XCTAssertFalse(function.contains("addedWordFeedback"))
        XCTAssertTrue(translationWorkspace.contains("workspace.sessionRestoreFeedback"))
        XCTAssertFalse(translationWorkspace.contains("checkmark.circle.fill"))
    }

    // MARK: - Helpers

    private let collectionPanelPaths = [
        "QLexi/macOS/Views/HistoryPanelView.swift",
        "QLexi/macOS/Views/VocabularyPanelView.swift"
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
        let privateSignature = "private func \(name)("
        let internalSignature = "func \(name)("
        let signatureRange = source.range(of: privateSignature) ?? source.range(of: internalSignature)
        let resolvedRange = try XCTUnwrap(signatureRange)
        let openingBrace = try XCTUnwrap(source[resolvedRange.upperBound...].firstIndex(of: "{"))
        let closingBrace = try closingBraceIndex(from: openingBrace, in: source)
        return source[resolvedRange.lowerBound...closingBrace]
    }

    private func emptyStateOverlaySource(in source: String) throws -> Substring {
        let emptyRange = try XCTUnwrap(source.range(of: "case .empty:"))
        let noResultsRange = try XCTUnwrap(source.range(of: "case .noResults:"))
        return source[emptyRange.lowerBound..<noResultsRange.lowerBound]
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
