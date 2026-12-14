@testable import QLexi
import SwiftUI
import XCTest

// swiftlint:disable:next type_body_length
final class TranslationWorkspaceDesignTests: XCTestCase {
    func testMainShellRemovesTabDependentTitlebarGeometry() throws {
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let content = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView+Content.swift")
        let header = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationHeaderView.swift"
        )

        XCTAssertTrue(main.contains("workspaceHeaderHeight"))
        XCTAssertFalse(main.contains("value: selectedTab"))
        XCTAssertFalse(content.contains("var windowTitleBar"))
        XCTAssertFalse(content.contains("titleBarText("))
        XCTAssertTrue(header.contains("WorkspaceHeader("))
        XCTAssertFalse(header.contains("topInset"))
    }

    func testSidebarMotionIsScopedAndRespectsReduceMotion() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let normalized = source.filter { !$0.isWhitespace }

        XCTAssertTrue(source.contains("@Environment(\\.accessibilityReduceMotion)"))
        XCTAssertTrue(
            normalized.contains(
                ".animation(AppMotion.sidebarAnimation(" +
                    "reduceMotion:accessibilityReduceMotion)," +
                    "value:coordinator.sidebarPresentation)"
            )
        )
        XCTAssertFalse(source.contains(".easeInOut(duration: 0.2)"))
        XCTAssertFalse(source.contains("value: selectedTab"))
    }

    func testShellChromeUsesAppSpacingAndAppRadiusTokens() throws {
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let header = try sourceContents(at: "QLexi/macOS/Views/Components/WorkspaceHeader.swift")
        let iconRail = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")
        let settingsModal = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsModalView.swift"
        )
        let settingsSidebar = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift"
        )
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )

        XCTAssertTrue(main.contains("AppSpacing"))
        XCTAssertTrue(header.contains("AppSpacing"))
        XCTAssertTrue(iconRail.contains("AppSpacing"))
        XCTAssertTrue(iconRail.contains("SelectableRow("))
        XCTAssertTrue(settingsModal.contains("AppRadius"))
        XCTAssertTrue(settingsSidebar.contains("AppSpacing"))
        XCTAssertTrue(settingsSidebar.contains("SelectableRow("))
        XCTAssertTrue(selectableRow.contains("AppRadius"))
    }

    func testShellChromeUsesThemePrimaryNotSystemAccentColor() throws {
        let shellPaths = [
            "QLexi/macOS/Views/MainPopoverView.swift",
            "QLexi/macOS/Views/Components/MainSidebarView.swift",
            "QLexi/macOS/Views/Components/WorkspaceHeader.swift",
            "QLexi/macOS/Views/Components/IconNavigationBar.swift",
            "QLexi/macOS/Views/Settings/SettingsModalView.swift",
            "QLexi/macOS/Views/Settings/SettingsSidebarView.swift"
        ]

        for path in shellPaths {
            let source = try sourceContents(at: path)
            XCTAssertFalse(
                source.contains("Color.accentColor"),
                "\(path) should not use Color.accentColor for shell chrome"
            )
        }

        let iconRail = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")
        let settingsSidebar = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift"
        )
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )
        XCTAssertTrue(iconRail.contains("SelectableRow("))
        XCTAssertTrue(settingsSidebar.contains("SelectableRow("))
        XCTAssertTrue(selectableRow.contains("theme.brandPrimary"))
    }

    func testWorkspaceHeadersUseEnvironmentClearanceWithoutManualTrafficLightMath() throws {
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let content = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView+Content.swift")
        let header = try sourceContents(
            at: "QLexi/macOS/Views/Components/WorkspaceHeader.swift"
        )
        let coordinator = try sourceContents(
            at: "QLexi/macOS/Services/MainWindowCoordinator.swift"
        )
        let appDelegate = try sourceContents(at: "QLexi/AppDelegate.swift")
        let combined = [main, content, header, coordinator, appDelegate].joined(separator: "\n")
        let normalizedHeader = header.filter { !$0.isWhitespace }

        XCTAssertFalse(combined.contains("workspaceHeaderLeadingInset"))
        XCTAssertFalse(combined.contains("headerLeadingInset"))
        XCTAssertFalse(combined.contains("trafficLightEndX"))
        XCTAssertFalse(combined.contains("trafficLightMidY"))
        XCTAssertFalse(header.contains("leadingInset"))
        XCTAssertTrue(
            normalizedHeader.contains(".padding(.leading,AppSpacing.large+leadingClearance)")
        )
    }

    func testMainShellExtendsUnifiedChromeIntoTitlebar() throws {
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let appDelegate = try sourceContents(at: "QLexi/AppDelegate.swift")
        let normalizedMain = main.filter { !$0.isWhitespace }

        XCTAssertFalse(main.contains("workspaceTopInset"))
        XCTAssertFalse(normalizedMain.contains("Color.clear"))
        XCTAssertFalse(main.contains("windowBorder"))
        XCTAssertTrue(normalizedMain.contains(".ignoresSafeArea(.container,edges:.top)"))
        XCTAssertTrue(appDelegate.contains("window.titlebarSeparatorStyle = .none"))
        XCTAssertTrue(appDelegate.contains("hostingController.safeAreaRegions = []"))
        XCTAssertFalse(appDelegate.contains("NSToolbar("))
    }

    func testAppTypographyDefinesSemanticRoles() throws {
        XCTAssertEqual(AppTypography.workspaceTitle, Font.system(size: 16, weight: .medium))
        XCTAssertEqual(AppTypography.sectionTitle, Font.system(size: 14, weight: .medium))
        XCTAssertEqual(AppTypography.body, Font.body)
        XCTAssertEqual(AppTypography.supporting, Font.callout)
        XCTAssertEqual(AppTypography.control, Font.callout.weight(.medium))
        XCTAssertEqual(AppTypography.metadata, Font.caption)
        XCTAssertEqual(AppTypography.metadataStrong, Font.caption.weight(.semibold))

        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/AppTypography.swift"
        )
        let normalizedSource = source.filter { !$0.isWhitespace }

        XCTAssertFalse(normalizedSource.contains(".custom("))
        XCTAssertFalse(normalizedSource.contains("fixedSize:"))
    }

    // swiftlint:disable:next function_body_length
    func testTranslationWorkspaceUsesStableOuterColumnsAndSingleNativeEditorSplit() throws {
        let mainSource = try sourceContents(
            at: "QLexi/macOS/Views/MainPopoverView.swift"
        )
        let contentSource = try sourceContents(
            at: "QLexi/macOS/Views/MainPopoverView+Content.swift"
        )
        let workspaceSource = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationWorkspaceView.swift"
        )
        let sessionSource = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationSessionWorkspace.swift"
        )
        let structureSource = try sourceSlice(
            workspaceSource,
            from: "var body: some View {",
            to: "// MARK: - Canvas"
        )
        let normalizedMainSource = mainSource.filter { !$0.isWhitespace }
        let normalizedStructureSource = structureSource.filter { !$0.isWhitespace }

        XCTAssertTrue(sessionSource.contains("var isInsightsPresented = false"))
        XCTAssertTrue(contentSource.contains("TranslationWorkspaceView("))
        XCTAssertTrue(
            normalizedMainSource.contains(
                ".frame(minWidth:Layout.windowMinWidth,minHeight:Layout.windowMinHeight)"
            )
        )
        XCTAssertFalse(mainSource.contains("workspaceMinWidth("))
        XCTAssertFalse(workspaceSource.contains(".inspector("))
        XCTAssertFalse(workspaceSource.contains(".inspectorColumnWidth("))
        XCTAssertFalse(workspaceSource.contains(".frame(width: Layout.insightsPaneWidth)"))
        XCTAssertFalse(workspaceSource.contains(".id(isInsightsPresented)"))
        XCTAssertFalse(mainSource.contains("func swapLanguages()"))
        XCTAssertFalse(normalizedStructureSource.contains("GeometryReader"))
        XCTAssertFalse(mainSource.contains("func insightsPaneWidth"))
        XCTAssertFalse(mainSource.contains("func translationWorkspaceWidth"))
        XCTAssertFalse(mainSource.contains("compactInputPaneMinWidth"))
        XCTAssertFalse(mainSource.contains("compactOutputPaneMinWidth"))
        XCTAssertFalse(mainSource.contains("compactLayoutChromeWidth"))
        XCTAssertEqual(
            workspaceSource.filter { !$0.isWhitespace }
                .components(separatedBy: "HSplitView{").count - 1,
            1
        )
        XCTAssertTrue(normalizedStructureSource.contains("HStack(spacing:0){"))
        XCTAssertTrue(
            normalizedStructureSource.contains(
                "translationCanvas.frame(" +
                    "minWidth:MainPopoverView.Layout.translationWorkspaceMinWidth," +
                    "maxWidth:.infinity)"
            )
        )
        XCTAssertTrue(
            normalizedStructureSource.contains(
                "ifworkspace.isInsightsPresented{" +
                    "Divider().frame(width:MainPopoverView.Layout.splitDividerWidth)" +
                    "InsightsPaneView(viewModel:workspace.viewModel)"
            )
        )
        XCTAssertTrue(
            normalizedStructureSource.contains(
                "InsightsPaneView(viewModel:workspace.viewModel)" +
                    ".frame(minWidth:MainPopoverView.Layout.insightsPaneMinWidth," +
                    "idealWidth:MainPopoverView.Layout.insightsPaneIdealWidth," +
                    "maxWidth:MainPopoverView.Layout.insightsPaneMaxWidth)"
            )
        )
    }

    func testSidebarColumnAlwaysPresent() throws {
        let mainSource = try sourceContents(
            at: "QLexi/macOS/Views/MainPopoverView.swift"
        )
        let sidebarSource = try sourceContents(
            at: "QLexi/macOS/Views/MainPopoverView+Sidebar.swift"
        )
        let coordinatorSource = try sourceContents(
            at: "QLexi/macOS/Services/MainWindowCoordinator.swift"
        )
        let appDelegateSource = try sourceContents(at: "QLexi/AppDelegate.swift")
        let combinedUI = [mainSource, sidebarSource].joined(separator: "\n")
        let normalizedUI = combinedUI.filter { !$0.isWhitespace }

        XCTAssertFalse(mainSource.contains("if coordinator.isSidebarVisible"))
        XCTAssertFalse(combinedUI.contains("isSidebarVisible"))
        XCTAssertFalse(coordinatorSource.contains("isSidebarVisible"))
        XCTAssertFalse(appDelegateSource.contains("isSidebarVisible"))
        XCTAssertTrue(mainSource.contains("coordinator.sidebarPresentation"))
        XCTAssertTrue(
            normalizedUI.contains(".frame(width:coordinator.sidebarPresentation.width)")
        )
        XCTAssertTrue(combinedUI.contains("sidebarColumn"))
        XCTAssertTrue(normalizedUI.contains("IconNavigationBar(selectedTab:"))
        XCTAssertFalse(normalizedUI.contains("layoutPriority"))
    }

    func testAppKitWindowUsesSharedMinimumSizeConstants() throws {
        let appDelegate = try sourceContents(at: "QLexi/AppDelegate.swift")
        let normalizedAppDelegate = appDelegate.filter { !$0.isWhitespace }

        XCTAssertTrue(
            normalizedAppDelegate.contains(
                "window.minSize=NSSize(" +
                    "width:MainPopoverView.Layout.windowMinWidth," +
                    "height:MainPopoverView.Layout.windowMinHeight)"
            )
        )
        XCTAssertFalse(appDelegate.contains("NSSize(width: 970, height: 620)"))
    }

    func testTranslationToolbarKeepsLanguageAndInspectorControlsTogether() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationHeaderView.swift"
        )

        XCTAssertTrue(source.contains("LanguageConstants.sourceOptions"))
        XCTAssertTrue(source.contains("LanguageConstants.targetOptions"))
        XCTAssertTrue(source.contains("sidebar.right"))
        XCTAssertTrue(source.contains("인사이트"))
        XCTAssertTrue(source.contains("자동 감지"))
        XCTAssertTrue(source.contains("AppRadius.small"))
        XCTAssertTrue(source.contains("theme.hoverOverlay"))
        XCTAssertFalse(source.contains("theme.brandPrimaryMuted"))
        XCTAssertTrue(source.contains("도착 언어"))
        XCTAssertTrue(source.contains("출발 언어"))
        XCTAssertTrue(source.contains(".accessibilityLabel(accessibilityLabel)"))
        XCTAssertTrue(source.contains(".accessibilityValue("))
        XCTAssertTrue(source.contains(".accessibilityHidden(true)"))
    }

    func testTranslationContentUsesSemanticTypography() throws {
        let paths = [
            "QLexi/macOS/Views/Components/InputPaneView.swift",
            "QLexi/macOS/Views/Components/TranslationResultSectionView.swift",
            "QLexi/macOS/Views/Components/OutputStatusBarView.swift",
            "QLexi/macOS/Views/Components/WordMeaningPanelView.swift",
            "QLexi/macOS/Views/Components/InsightsPaneView.swift",
            "QLexi/macOS/Views/Components/Primitives/SectionHeader.swift",
            "QLexi/macOS/Views/Components/Primitives/InlineStatus.swift"
        ]

        for path in paths {
            let source = try sourceContents(at: path)

            XCTAssertTrue(
                source.contains("@Environment(\\.typography)"),
                "Missing dynamic typography environment in \(path)"
            )
            XCTAssertTrue(source.contains("typography."), "Missing semantic typography in \(path)")
            XCTAssertFalse(source.contains(".system(size: 8"), "Found 8pt text in \(path)")
            XCTAssertFalse(source.contains(".system(size: 9"), "Found 9pt text in \(path)")
            XCTAssertFalse(source.contains(".system(size: 10"), "Found 10pt text in \(path)")
        }
    }

    func testTranslationResultUsesPrimaryTextColor() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationResultSectionView.swift"
        )

        XCTAssertTrue(source.contains("theme.textPrimary"))
    }

    func testOutputStatusBarKeepsActionsVisibleAndAccessible() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputStatusBarView.swift"
        )
        let iconButton = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/IconButton.swift"
        )

        XCTAssertFalse(source.contains("ACCURATE"))
        XCTAssertFalse(source.contains("isHoveringOutput"))
        XCTAssertTrue(source.contains("IconButton("))
        XCTAssertTrue(iconButton.contains(".accessibilityLabel("))
    }

    func testInputPaneDoesNotExposeNonfunctionalVoiceInput() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/InputPaneView.swift"
        )

        XCTAssertFalse(source.contains("Button(action: {})"))
        XCTAssertFalse(source.contains("systemName: \"mic\""))
    }

    func testInputEditorProvidesVoiceOverContext() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/InputPaneView.swift"
        )

        XCTAssertTrue(source.contains(".accessibilityLabel("))
        XCTAssertTrue(source.contains("Source text"))
        XCTAssertTrue(source.contains(".accessibilityHint("))
        XCTAssertTrue(source.contains("Enter or paste text to translate"))
        XCTAssertTrue(source.contains(".accessibilityHidden(true)"))
    }

    func testWordTokensUseAccessibleButtons() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordTokenizedView.swift"
        )

        let usesButton = source.contains("Button(action:") || source.contains("Button {")
        XCTAssertTrue(usesButton)
        XCTAssertTrue(source.contains(".accessibilityHint("))
        XCTAssertTrue(source.contains("Look up word"))
        XCTAssertTrue(source.contains(".accessibilityValue("))
        XCTAssertFalse(source.contains(".onTapGesture"))
    }

    func testWordMotionDoesNotAnimateTheWholeFlowLayout() throws {
        let tokens = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordTokenizedView.swift"
        )
        let output = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputPaneView.swift"
        )
        let meaning = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordMeaningPanelView.swift"
        )

        XCTAssertTrue(tokens.contains("tokenHorizontalPadding"))
        XCTAssertFalse(tokens.contains("isSelected ? 4 : 0"))
        XCTAssertFalse(tokens.contains("value: selectedWord"))
        XCTAssertTrue(tokens.contains("AppMotion.feedbackAnimation"))
        XCTAssertFalse(output.contains("withAnimation(.easeInOut"))
        XCTAssertTrue(output.contains("completeWordLookup"))
        XCTAssertTrue(meaning.contains("AppMotion.subtleTransition"))
        XCTAssertTrue(meaning.contains("AppMotion.opacityTransition"))
    }

    func testWordTokenizationPreservesParagraphStructure() {
        XCTAssertEqual(
            WordTokenizedView.lines(in: "First\n\nSecond"),
            ["First", "", "Second"]
        )
    }

    func testWordAccessibilityValueDescribesSavedAndSelectedState() {
        XCTAssertEqual(
            WordTokenizedView.accessibilityValue(isSaved: true, isSelected: true),
            "Saved, Selected"
        )
        XCTAssertEqual(
            WordTokenizedView.accessibilityValue(isSaved: true, isSelected: false),
            "Saved"
        )
        XCTAssertEqual(
            WordTokenizedView.accessibilityValue(isSaved: false, isSelected: true),
            "Selected"
        )
        XCTAssertEqual(
            WordTokenizedView.accessibilityValue(isSaved: false, isSelected: false),
            "Not saved"
        )
    }

    func testFeedbackDismissalOwnsAndCancelsItsTask() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputPaneView.swift"
        )

        XCTAssertTrue(source.contains("@State private var feedbackTask"))
        XCTAssertTrue(source.contains("feedbackTask?.cancel()"))
    }

    func testWordSaveFeedbackUsesKoreanAndReturningResult() throws {
        let output = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputPaneView.swift"
        )
        let panel = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordMeaningPanelView.swift"
        )

        XCTAssertTrue(output.contains("addWordReturningResult"))
        XCTAssertTrue(output.contains("저장됨"))
        XCTAssertTrue(output.contains("이미 저장됨"))
        XCTAssertTrue(output.contains(".failed") || output.contains("case .failed"))
        XCTAssertFalse(output.contains("' saved"))

        XCTAssertTrue(panel.contains("ko: \"저장\""))
        XCTAssertTrue(panel.contains("ko: \"저장됨\""))
        XCTAssertTrue(panel.contains("ko: \"단어장에서 보기\""))
        XCTAssertTrue(panel.contains("ko: \"조회 중…\""))
        XCTAssertTrue(panel.contains("en: \"Save\""))
        XCTAssertTrue(panel.contains("en: \"Saved\""))
        XCTAssertTrue(panel.contains("en: \"Looking up…\""))

        let saveButton = try sourceSlice(
            panel,
            from: "Button(action: onSave)",
            to: ".disabled(isAddingWord)"
        )
        let buttonStyle = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/AppButtonStyle.swift"
        )
        XCTAssertTrue(
            saveButton.contains(".appButtonStyle(.saveWord)"),
            "Save button should use .appButtonStyle(.saveWord)"
        )
        XCTAssertTrue(
            buttonStyle.contains("theme.brandPrimary"),
            "AppButtonStyle should tint saveWord with theme.brandPrimary"
        )
        XCTAssertFalse(panel.contains("theme.brandTintSurface"))
        XCTAssertTrue(panel.contains("SurfaceCard(.card)"))
        XCTAssertFalse(panel.contains("theme.cardBackground"))
        XCTAssertTrue(panel.contains("의미"))
        XCTAssertTrue(panel.contains("용법"))
    }

    func testOutputPaneResetsTransientWorkWhenItDisappears() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputPaneView.swift"
        )

        XCTAssertTrue(source.contains(".onDisappear(perform: cancelTransientWork)"))

        let cancellationSource = try functionSource(named: "cancelTransientWork", in: source)
        let expectedStatements = [
            "lookupTask?.cancel()",
            "lookupTask = nil",
            "feedbackTask?.cancel()",
            "feedbackTask = nil",
            "isLookingUpWord = false",
            "addedWordFeedback = nil"
        ]

        for statement in expectedStatements {
            XCTAssertTrue(
                cancellationSource.contains(statement),
                "Missing \(statement) in cancelTransientWork()"
            )
        }
    }

    func testInsightsUseNativeEmptyStateWithoutLegacyButton() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/InsightsPaneView.swift"
        )
        let emptyState = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/EmptyState.swift"
        )

        XCTAssertTrue(source.contains("EmptyState("))
        XCTAssertTrue(emptyState.contains("ContentUnavailableView"))
        XCTAssertFalse(source.contains("struct FollowUpButton"))
        XCTAssertTrue(source.contains("아직 인사이트가 없습니다"))
        XCTAssertTrue(source.contains("문법 팁"))
        XCTAssertTrue(source.contains("theme.insightsBackground"))
        XCTAssertFalse(source.contains("AI Insights"))
        XCTAssertTrue(source.contains("No Insights Yet"))
    }

    func testTranslationChromeUsesKoreanCopyAndAppSpacing() throws {
        let footer = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationFooterView.swift"
        )
        let input = try sourceContents(
            at: "QLexi/macOS/Views/Components/InputPaneView.swift"
        )
        let output = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputPaneView.swift"
        )
        let statusBar = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputStatusBarView.swift"
        )

        XCTAssertTrue(footer.contains("번역") || footer.contains("번역하기"))
        XCTAssertTrue(footer.contains("중지"))
        XCTAssertTrue(footer.contains("AppSpacing") || footer.contains("AppRadius"))
        XCTAssertFalse(footer.contains("Label(\"Translate\""))
        XCTAssertFalse(footer.contains("Label(\"Stop\""))
        XCTAssertFalse(footer.contains(".system(size:"))

        XCTAssertTrue(input.contains("AppSpacing"))
        XCTAssertTrue(input.contains("theme.inputBackground"))
        XCTAssertTrue(output.contains("AppSpacing"))
        XCTAssertTrue(output.contains("theme.outputBackground"))
        XCTAssertTrue(footer.contains("theme.footerBackground"))
        XCTAssertTrue(statusBar.contains("AppSpacing") || statusBar.contains("AppTypography"))
        XCTAssertTrue(statusBar.contains("theme.textSecondary"))
        XCTAssertFalse(statusBar.contains(".foregroundStyle(.secondary)"))
    }
}

private extension TranslationWorkspaceDesignTests {
    var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }

    func sourceSlice(_ source: String, from start: String, to end: String) throws -> Substring {
        let startIndex = try XCTUnwrap(source.range(of: start)?.lowerBound)
        let endIndex = try XCTUnwrap(
            source.range(of: end, range: startIndex..<source.endIndex)?.lowerBound
        )

        return source[startIndex..<endIndex]
    }

    func functionSource(named name: String, in source: String) throws -> Substring {
        let signatureRange = try XCTUnwrap(source.range(of: "private func \(name)()"))
        let openingBrace = try XCTUnwrap(source[signatureRange.upperBound...].firstIndex(of: "{"))
        var braceDepth = 0
        var index = openingBrace

        while index < source.endIndex {
            if source[index] == "{" {
                braceDepth += 1
            } else if source[index] == "}" {
                braceDepth -= 1
                if braceDepth == 0 {
                    return source[signatureRange.lowerBound...index]
                }
            }
            index = source.index(after: index)
        }

        XCTFail("Could not find the end of \(name)()")
        return source[signatureRange.lowerBound...]
    }
}
