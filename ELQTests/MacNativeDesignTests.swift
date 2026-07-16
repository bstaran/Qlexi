@testable import ELQ
import XCTest

final class MacNativeDesignTests: XCTestCase {
    // MARK: - Navigation Tests

    func testMainNavigationUsesPrimaryWorkspacesOnly() {
        XCTAssertEqual(
            NavigationTab.allCases.map(\.rawValue),
            ["translate", "history", "vocabulary"]
        )
    }

    func testSettingsTabsUseSystemOnlySections() {
        XCTAssertEqual(
            SettingsView.Tabs.allCases.map(\.rawValue),
            ["general", "shortcuts", "api"]
        )
    }

    // MARK: - Scene Tests

    func testAppDeclaresDedicatedSettingsScene() throws {
        let source = try sourceContents(at: "ELQ/ELQApp.swift")

        XCTAssertTrue(source.contains("Settings {"))
        XCTAssertTrue(source.contains("SettingsView()"))
    }

    func testMainPopoverDoesNotRenderSettingsContent() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/MainPopoverView+Content.swift")

        XCTAssertFalse(source.contains("case .settings"))
        XCTAssertFalse(source.contains("settingsContent"))
        XCTAssertFalse(source.contains("SettingsView.Tabs"))
    }

    func testCustomAppearancePanelIsRemoved() {
        let url = projectRootURL.appending(path: "ELQ/macOS/Views/Settings/AppearanceSettingsView.swift")

        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path()))
    }

    // MARK: - Theme Tests

    func testThemeProviderDoesNotReadCustomAppearanceDefaults() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/Theme/ThemeModifiers.swift")

        XCTAssertFalse(source.contains("accentColorHex"))
        XCTAssertFalse(source.contains("panelTransparency"))
        XCTAssertFalse(source.contains("blurIntensity"))
        XCTAssertFalse(source.contains("@AppStorage(\"compactMode\")"))
    }

    func testPerplexitySidebarImplementationIsRemoved() {
        let perplexityURL = projectRootURL.appending(path: "ELQ/macOS/Views/Components/PerplexitySidebarView.swift")
        let nativeURL = projectRootURL.appending(path: "ELQ/macOS/Views/Components/MainSidebarView.swift")

        XCTAssertFalse(FileManager.default.fileExists(atPath: perplexityURL.path()))
        XCTAssertTrue(FileManager.default.fileExists(atPath: nativeURL.path()))
    }

    // MARK: - Surface Style Tests

    func testTranslationFooterUsesNativeProminentButton() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/TranslationFooterView.swift")

        XCTAssertTrue(source.contains(".buttonStyle(.borderedProminent)"))
        XCTAssertFalse(source.contains("GlassPrimaryButtonStyle"))
    }

    func testDirectTranslationHUDUsesPopoverMaterial() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/DirectTranslationView.swift")

        XCTAssertTrue(source.contains("material: .popover"))
        XCTAssertFalse(source.contains("material: .hudWindow"))
    }

    func testQuickAccessRoutingUsesDisplayModeSetting() throws {
        let source = try sourceContents(at: "ELQ/AppDelegate+Hotkey.swift")

        XCTAssertTrue(source.contains("DirectTranslationQuickAccessSettings()"))
        XCTAssertTrue(source.contains("case .floatingHUD"))
        XCTAssertTrue(source.contains("case .mainWindow"))
    }

    func testDirectTranslationPanelSupportsConfigurableDismissAndPin() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")

        XCTAssertTrue(source.contains("DirectTranslationQuickAccessSettings"))
        XCTAssertTrue(source.contains("setPinned"))
        XCTAssertTrue(source.contains("autoDismissEnabled"))
        XCTAssertTrue(source.contains("isTranslationInProgress"))
        XCTAssertFalse(source.contains("withTimeInterval: 10.0"))
    }

    func testDirectTranslationPanelSynchronizesPinStateAndWindowMovement() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")
        let show = try sourceSlice(source, from: "func show(", to: "func dismiss()")
        let dismiss = try sourceSlice(source, from: "func dismiss()", to: "// MARK: - Private Methods")
        let createPanel = try sourceSlice(
            source,
            from: "private func createPanel(",
            to: "private func positionNearCursor"
        )
        let updatePanel = try sourceSlice(
            source,
            from: "private func updatePanelFrame(",
            to: "private func setupDismissMonitors"
        )

        XCTAssertTrue(source.contains("private var pinState = DirectTranslationPinState()"))
        XCTAssertTrue(source.contains("private var activeQuickAccessSettings: DirectTranslationQuickAccessSettings?"))
        XCTAssertFalse(source.contains("private var isPinned = false"))
        XCTAssertFalse(source.contains("DirectTranslationDismissPolicy"))
        XCTAssertTrue(show.contains("pinState.reset()"))
        XCTAssertTrue(show.contains("activeQuickAccessSettings = settings"))
        XCTAssertTrue(dismiss.contains("pinState.reset()"))
        XCTAssertTrue(dismiss.contains("activeQuickAccessSettings = nil"))

        XCTAssertTrue(createPanel.contains("panel.isMovable = true"))
        XCTAssertTrue(createPanel.contains("panel.isMovableByWindowBackground = false"))
        XCTAssertTrue(createPanel.contains("onPinChange:"))
        XCTAssertTrue(createPanel.contains("setPinned(isPinned,"))

        XCTAssertTrue(updatePanel.contains("pinState.preservesPanelPosition"))
        XCTAssertFalse(updatePanel.contains("pinState.isPinned"))
        XCTAssertTrue(updatePanel.contains("DirectTranslationPanelLayout.pinnedFrame("))
    }

    func testDirectTranslationPanelUsesPositionedScreenBeforeIntersectionFallback() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")
        let updatePanel = try sourceSlice(
            source,
            from: "private func updatePanelFrame(",
            to: "private func setupDismissMonitors"
        )

        XCTAssertTrue(updatePanel.contains("positionedScreen(for: panel)"))
        XCTAssertTrue(updatePanel.contains("private func positionedScreen"))
        XCTAssertTrue(updatePanel.contains("if let screen = panel.screen"))
        XCTAssertTrue(updatePanel.contains("NSScreen.screens"))
        XCTAssertTrue(updatePanel.contains("screen.frame.intersection(panel.frame)"))
        XCTAssertTrue(updatePanel.contains("intersection.width * intersection.height"))
        XCTAssertTrue(updatePanel.contains(".filter { $0.area > 0 }"))
        XCTAssertTrue(updatePanel.contains(".max { $0.area < $1.area }"))
        XCTAssertTrue(updatePanel.contains("return intersectingScreen ?? NSScreen.main"))
        XCTAssertFalse(updatePanel.contains("panel.frame.midX"))
    }

    func testDirectTranslationPanelKeepsDismissInfrastructureAndRestartsTimerOnUnpin() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")
        let dismissMonitors = try sourceSlice(
            source,
            from: "private func setupDismissMonitors",
            to: "private func isScreenPointOutsidePanel"
        )
        let setPinned = try sourceSlice(
            source,
            from: "private func setPinned",
            to: "private func startAutoDismissTimer"
        )
        let timer = try sourceSlice(
            source,
            from: "private func startAutoDismissTimer",
            to: "\n    }\n}"
        )

        XCTAssertGreaterThanOrEqual(
            dismissMonitors.components(separatedBy: "pinState.allowsContextDismissal").count - 1,
            3
        )

        XCTAssertTrue(setPinned.contains("pinState.setPinned(isPinned)"))
        XCTAssertTrue(
            setPinned.contains(
                "panel?.isMovableByWindowBackground = pinState.isMovableByWindowBackground"
            )
        )
        XCTAssertTrue(setPinned.contains("autoDismissTimer?.invalidate()"))
        XCTAssertTrue(setPinned.contains("guard pinState.allowsContextDismissal"))
        XCTAssertTrue(setPinned.contains("activeQuickAccessSettings"))
        XCTAssertTrue(setPinned.contains("startAutoDismissTimer"))
        XCTAssertFalse(setPinned.contains("NSEvent.removeMonitor"))
        XCTAssertFalse(setPinned.contains("removeObserver"))

        XCTAssertTrue(timer.contains("autoDismissTimer?.invalidate()"))
        XCTAssertTrue(timer.contains("autoDismissTimer = nil"))
        XCTAssertTrue(timer.contains("pinState.allowsContextDismissal"))
        XCTAssertTrue(timer.contains("settings.autoDismissEnabled"))
        XCTAssertTrue(timer.contains("settings.autoDismissDelay"))
    }

    func testDirectTranslationPresentationIdentityGuardsLifecycleAndViewCallbacks() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")
        let show = try sourceSlice(source, from: "func show(", to: "func dismiss()")
        let dismiss = try sourceSlice(source, from: "func dismiss()", to: "// MARK: - Private Methods")
        let createPanel = try sourceSlice(
            source,
            from: "private func createPanel(",
            to: "private func positionNearCursor"
        )

        XCTAssertTrue(source.contains("private var presentationState = DirectTranslationPresentationState()"))
        XCTAssertTrue(show.contains("let presentationID = presentationState.begin()"))
        XCTAssertTrue(show.contains("presentationID: presentationID"))
        XCTAssertTrue(show.contains("setupDismissMonitors(presentationID: presentationID)"))
        XCTAssertTrue(show.contains("startAutoDismissTimer("))

        let dismissIndex = try XCTUnwrap(show.range(of: "dismiss()")?.lowerBound)
        if let beginIndex = show.range(of: "presentationState.begin()")?.lowerBound {
            XCTAssertLessThan(dismissIndex, beginIndex)
        }

        XCTAssertTrue(dismiss.contains("presentationState.end()"))
        let endIndex = dismiss.range(of: "presentationState.end()")?.lowerBound
        let timerIndex = dismiss.range(of: "autoDismissTimer?.invalidate()")?.lowerBound
        if let endIndex, let timerIndex {
            XCTAssertLessThan(endIndex, timerIndex)
        }

        XCTAssertTrue(createPanel.contains("presentationID: Int"))
        XCTAssertGreaterThanOrEqual(
            createPanel.components(separatedBy: "presentationState.isActive(presentationID)").count - 1,
            4
        )
    }

    func testDirectTranslationTransientEscapeAndMonitorCallbacksUsePresentationIdentity() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")
        let show = try sourceSlice(source, from: "func show(", to: "func dismiss()")
        let dismiss = try sourceSlice(source, from: "func dismiss()", to: "// MARK: - Private Methods")
        let monitors = try sourceSlice(
            source,
            from: "private func setupDismissMonitors",
            to: "private func isScreenPointOutsidePanel"
        )
        let globalMonitor = try sourceSlice(
            String(monitors),
            from: "globalEventMonitor = NSEvent.addGlobalMonitorForEvents",
            to: "localEventMonitor = NSEvent.addLocalMonitorForEvents"
        )

        XCTAssertTrue(monitors.contains("private func setupDismissMonitors(presentationID: Int)"))
        XCTAssertTrue(show.contains("registerTransientEscape"))
        XCTAssertTrue(show.contains("presentationState.isActive(presentationID)"))
        XCTAssertTrue(dismiss.contains("unregisterTransientEscape"))
        XCTAssertTrue(globalMonitor.contains("matching: [.leftMouseDown, .rightMouseDown]"))
        XCTAssertFalse(globalMonitor.contains(".keyDown"))
        XCTAssertTrue(globalMonitor.contains("pinState.allowsContextDismissal"))
        XCTAssertGreaterThanOrEqual(
            monitors.components(separatedBy: "presentationState.isActive(presentationID)").count - 1,
            3
        )
        XCTAssertTrue(monitors.contains("event.type == .keyDown && event.keyCode == 53"))

        let endIndex = try XCTUnwrap(dismiss.range(of: "presentationState.end()")?.lowerBound)
        let unregisterIndex = try XCTUnwrap(dismiss.range(of: "unregisterTransientEscape")?.lowerBound)
        let timerIndex = try XCTUnwrap(dismiss.range(of: "autoDismissTimer?.invalidate()")?.lowerBound)
        XCTAssertLessThan(endIndex, unregisterIndex)
        XCTAssertLessThan(unregisterIndex, timerIndex)
    }

    func testDirectTranslationTimerRejectsStalePresentationBeforeInvalidatingCurrentTimer() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")
        let setPinned = try sourceSlice(
            source,
            from: "private func setPinned",
            to: "private func startAutoDismissTimer"
        )
        let timer = try sourceSlice(
            source,
            from: "private func startAutoDismissTimer",
            to: "\n    }\n}"
        )

        XCTAssertTrue(setPinned.contains("presentationID: Int"))
        XCTAssertTrue(setPinned.contains("presentationState.isActive(presentationID)"))
        XCTAssertTrue(setPinned.contains("presentationID: presentationID"))
        XCTAssertTrue(timer.contains("presentationID: Int"))

        let identityIndex = timer.range(
            of: "guard presentationState.isActive(presentationID) else { return }"
        )?.lowerBound
        let invalidateIndex = timer.range(of: "autoDismissTimer?.invalidate()")?.lowerBound
        if let identityIndex, let invalidateIndex {
            XCTAssertLessThan(identityIndex, invalidateIndex)
        }
        XCTAssertGreaterThanOrEqual(
            timer.components(separatedBy: "presentationState.isActive(presentationID)").count - 1,
            4
        )
    }

    func testDirectTranslationPanelDismissesForLocalOutsideClicks() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")

        XCTAssertTrue(source.contains("matching: [.leftMouseDown, .rightMouseDown, .keyDown]"))
        XCTAssertTrue(source.contains("isScreenPointOutsidePanel"))
        XCTAssertTrue(source.contains("panel.frame.contains(screenPoint)"))
    }

    func testDirectTranslationPanelUsesTopmostWindowLevel() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")

        XCTAssertTrue(source.contains("panel.level = .screenSaver"))
        XCTAssertFalse(source.contains("panel.level = .floating"))
    }

    func testDirectTranslationPanelDismissesWhenAnotherAppBecomesActive() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift")

        XCTAssertTrue(source.contains("NSWorkspace.didActivateApplicationNotification"))
    }

    func testDoubleCopyTranslationUsesSharedShowDirectTranslationPath() throws {
        let source = try sourceContents(at: "ELQ/AppDelegate.swift")

        XCTAssertTrue(source.contains("showDirectTranslation(text: text)"))
        XCTAssertFalse(source.contains("dismissPolicy"))
        XCTAssertFalse(source.contains("manualUntilFocusChanges"))
    }

    func testDirectTranslationHUDExposesDeepLStyleQuickActions() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/DirectTranslationView.swift")

        XCTAssertTrue(source.contains("pin"))
        XCTAssertTrue(source.contains("xmark"))
        XCTAssertTrue(source.contains("viewModel.cancelRequest()"))
        XCTAssertTrue(source.contains("lastResolvedTargetLanguage"))
        XCTAssertTrue(source.contains(".help("))
    }

    func testGeneralSettingsExposeQuickAccessDisplayOptions() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Settings/GeneralSettingsView.swift")

        XCTAssertTrue(source.contains("Quick Access Display"))
        XCTAssertTrue(source.contains("directTranslationDisplayMode"))
        XCTAssertTrue(source.contains("directTranslationAutoDismissEnabled"))
        XCTAssertTrue(source.contains("directTranslationAutoDismissDelay"))
        XCTAssertTrue(source.contains("isFloatingHUDMode"))
    }

    func testScreenCaptureOverlayUsesSystemAccentColor() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/ScreenCaptureView.swift")

        XCTAssertTrue(source.contains("NSColor.controlAccentColor"))
        XCTAssertFalse(source.contains("NSColor.systemBlue"))
    }

    func testScreenCaptureOverlayDoesNotDimFullScreen() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/ScreenCaptureView.swift")

        // 전체 화면 딤(반투명 검정 fill)과 전역 십자선 선 그리기는 사용하지 않는다.
        XCTAssertFalse(source.contains("withAlphaComponent(0.3)"))
        XCTAssertFalse(source.contains("withAlphaComponent(0.4)"))
        XCTAssertFalse(source.contains("drawCrosshair"))
        XCTAssertFalse(source.contains("context.fill(bounds)"))
        XCTAssertTrue(source.contains("override var isOpaque: Bool { false }"))
        XCTAssertTrue(source.contains("context.clear(bounds)"))
        XCTAssertTrue(source.contains("wantsLayer = false"))
        XCTAssertTrue(source.contains("NSRect(origin: .zero, size: screen.frame.size)"))
        XCTAssertTrue(source.contains("calibratedWhite: 0, alpha: 0"))
        XCTAssertTrue(source.contains("NSCursor.crosshair.set()"))
        XCTAssertTrue(source.contains("applySelectionCursor()"))
        XCTAssertTrue(source.contains("panel.disableCursorRects()"))
    }

    func testScreenCaptureControllerEnablesImmediateDragSelection() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/ScreenCaptureView.swift")

        XCTAssertTrue(source.contains("NSApp.activate(ignoringOtherApps: true)"))
        XCTAssertTrue(source.contains("NSEvent.addLocalMonitorForEvents"))
        XCTAssertTrue(source.contains("focusPanelUnderMouse"))
        XCTAssertTrue(source.contains("beginSelection(at:"))
    }

    func testHistoryAndVocabularyAvoidLargeGlassCards() throws {
        let historySource = try sourceContents(at: "ELQ/macOS/Views/HistoryPanelView.swift")
        let vocabularySource = try sourceContents(at: "ELQ/macOS/Views/VocabularyPanelView.swift")

        XCTAssertFalse(historySource.contains("GlassRadius.large"))
        XCTAssertFalse(vocabularySource.contains("GlassRadius.large"))
    }

    // MARK: - Helpers

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }

    private func sourceSlice(_ source: String, from start: String, to end: String) throws -> Substring {
        let startIndex = try XCTUnwrap(source.range(of: start)?.lowerBound)
        let endIndex = try XCTUnwrap(
            source.range(of: end, range: startIndex..<source.endIndex)?.lowerBound
        )
        return source[startIndex..<endIndex]
    }
}
