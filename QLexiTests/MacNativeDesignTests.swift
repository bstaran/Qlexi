import AppKit
@testable import QLexi
import SwiftUI
import XCTest

final class MacNativeDesignTests: XCTestCase {
    // MARK: - Navigation Tests

    func testMainNavigationUsesPrimaryWorkspacesOnly() {
        XCTAssertEqual(
            MainSidebarItem.primaryItems.map(\.tab.rawValue),
            ["translate", "history", "vocabulary"]
        )
        XCTAssertTrue(NavigationTab.allCases.contains(.settings))
    }

    func testSettingsTabsUseSystemOnlySections() {
        XCTAssertEqual(
            SettingsWorkspace.Category.allCases.map(\.rawValue),
            ["general", "appearance", "shortcuts", "api"]
        )
    }

    func testSettingsCategoriesExposeSidebarIcons() {
        XCTAssertEqual(SettingsWorkspace.Category.general.systemImage, "gearshape")
        XCTAssertEqual(SettingsWorkspace.Category.appearance.systemImage, "paintbrush")
        XCTAssertEqual(SettingsWorkspace.Category.shortcuts.systemImage, "keyboard")
        XCTAssertEqual(SettingsWorkspace.Category.api.systemImage, "key")
    }

    func testSettingsWorkspaceUsesBoundCategoryWithoutSegmentedPicker() throws {
        let workspace = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsWorkspace.swift")
        let modal = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsModalView.swift")
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")

        XCTAssertTrue(workspace.contains("Binding<Category>") || workspace.contains("@Binding"))
        XCTAssertFalse(workspace.contains(".pickerStyle(.segmented)"))
        XCTAssertTrue(modal.contains("SettingsWorkspace("))
        XCTAssertTrue(
            main.contains("selectedSettingsCategory")
                || main.contains("$coordinator.selectedSettingsCategory")
        )
    }

    // MARK: - Scene Tests

    func testAppDoesNotDeclareDedicatedSettingsScene() throws {
        let source = try sourceContents(at: "QLexi/QLexiApp.swift")

        XCTAssertFalse(source.contains("Settings {"))
        XCTAssertFalse(source.contains("SettingsWorkspace()"))
        XCTAssertFalse(source.contains("SettingsView()"))
    }

    func testAppMenuCommandCommaOpensMainWindowSettings() throws {
        let source = try sourceContents(at: "QLexi/QLexiApp.swift")

        XCTAssertTrue(source.contains("CommandGroup(replacing: .appSettings)"))
        XCTAssertTrue(source.contains(".keyboardShortcut(\",\", modifiers: .command)"))
        XCTAssertTrue(
            source.contains("appDelegate.openSettings()")
                || source.contains("openSettings()"),
            "Cmd+, must route to AppDelegate.openSettings for main-window Settings"
        )
    }

    func testMainPopoverRendersSettingsAsCenteredModal() throws {
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let modal = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsModalView.swift")

        XCTAssertTrue(main.contains("coordinator.isSettingsPresented"))
        XCTAssertTrue(main.contains("SettingsModalView("))
        XCTAssertTrue(main.contains("selectedSettingsCategory"))
        XCTAssertTrue(modal.contains("SettingsWorkspace("))
        XCTAssertTrue(modal.contains("SettingsSidebarView("))
        XCTAssertTrue(modal.contains("alignment: .center"))
    }

    func testAppearanceSettingsPanelUsesNativeForm() throws {
        let url = projectRootURL.appending(path: "QLexi/macOS/Views/Settings/AppearanceSettingsView.swift")

        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path()))
        let source = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(source.contains("Form {"))
        XCTAssertTrue(source.contains(".qlexiSettingsFormStyle()"))
        XCTAssertFalse(source.contains("SettingsCard"))
    }

    // MARK: - Theme Tests

    func testThemeProviderReadsThemeSettingsWithoutLegacyGlassOverrides() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/Theme/ThemeModifiers.swift")

        XCTAssertFalse(source.contains("accentColorHex"))
        XCTAssertFalse(source.contains("panelTransparency"))
        XCTAssertFalse(source.contains("blurIntensity"))
        XCTAssertTrue(source.contains("ThemeSettings.Keys.appearanceMode"))
        XCTAssertTrue(source.contains("ThemeSettings.Keys.accentColor"))
        XCTAssertTrue(source.contains("ThemeSettings.Keys.fontFamily"))
        XCTAssertTrue(source.contains("ThemeSettings.Keys.fontSize"))
        XCTAssertTrue(source.contains("ThemeSettings.Keys.compactMode"))
        XCTAssertTrue(source.contains(".environment(\\.typography, typography)"))
        XCTAssertTrue(source.contains("AppAppearanceSynchronizer.apply(appearanceMode)"))
        XCTAssertFalse(
            source.contains(".preferredColorScheme("),
            "Avoid preferredColorScheme on macOS root views because nil does not restore system appearance"
        )
    }

    func testPerplexitySidebarImplementationIsRemoved() {
        let perplexityURL = projectRootURL.appending(path: "QLexi/macOS/Views/Components/PerplexitySidebarView.swift")
        let nativeURL = projectRootURL.appending(path: "QLexi/macOS/Views/Components/MainSidebarView.swift")

        XCTAssertFalse(FileManager.default.fileExists(atPath: perplexityURL.path()))
        XCTAssertTrue(FileManager.default.fileExists(atPath: nativeURL.path()))
    }

    // MARK: - Material Hierarchy

    func testUnifiedShellChromeUsesSingleSystemSidebarMaterial() throws {
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let sidebar = try sourceContents(at: "QLexi/macOS/Views/Components/MainSidebarView.swift")
        let iconRail = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")

        XCTAssertTrue(main.contains("material: .sidebar"))
        XCTAssertFalse(
            sidebar.contains("VisualEffectView"),
            "Sidebar should inherit the unified shell chrome without double-blurring"
        )
        XCTAssertFalse(
            iconRail.contains("VisualEffectView"),
            "Icon rail should inherit the unified shell chrome without double-blurring"
        )
    }

    func testWorkspaceHeaderSharesUnifiedShellChrome() throws {
        let header = try sourceContents(at: "QLexi/macOS/Views/Components/WorkspaceHeader.swift")

        XCTAssertFalse(header.contains("material: .sidebar"))
        XCTAssertFalse(header.contains("VisualEffectView"))
        XCTAssertFalse(header.contains("theme.stageBackground"))
        XCTAssertFalse(header.contains("Divider()"))
    }

    func testTranslationCanvasUsesSolidOrContentBackgroundNotSidebar() throws {
        let workspace = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationWorkspaceView.swift"
        )
        let content = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView+Content.swift")
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let stage = try sourceContents(at: "QLexi/macOS/Views/Components/ContentStage.swift")
        let translation = try sourceSlice(
            workspace,
            from: "private var translationCanvas",
            to: "// MARK: - Helpers"
        )

        XCTAssertFalse(translation.contains("material: .sidebar"))
        XCTAssertFalse(translation.contains("material: .headerView"))
        XCTAssertTrue(main.contains("material: .sidebar"))
        XCTAssertTrue(workspace.contains("ContentStage"))
        XCTAssertTrue(stage.contains("theme.stageBackground"))
        XCTAssertFalse(
            content.contains(".background(theme.windowBackground)"),
            "Workspaces should rely on ContentStage fill, not per-panel windowBackground"
        )
    }

    // MARK: - Surface Style Tests

    func testTranslationFooterUsesNativeProminentButton() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/TranslationFooterView.swift")
        let buttonStyle = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/AppButtonStyle.swift"
        )

        XCTAssertTrue(source.contains(".appButtonStyle(.primary)"))
        XCTAssertTrue(source.contains(".appButtonStyle(.stop)"))
        XCTAssertTrue(buttonStyle.contains(".buttonStyle(.borderedProminent)"))
        XCTAssertFalse(source.contains("GlassPrimaryButtonStyle"))
    }

    func testDirectTranslationHUDUsesFloatingSurface() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")

        XCTAssertTrue(source.contains(".floatingSurface()"))
        XCTAssertFalse(source.contains(".liquidGlassSurface("))
        XCTAssertFalse(source.contains(".glassEffect("))
        XCTAssertFalse(source.contains("material: .hudWindow"))
    }

    func testQuickAccessRoutingUsesDisplayModeSetting() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")

        XCTAssertTrue(source.contains("DirectTranslationQuickAccessSettings()"))
        XCTAssertTrue(source.contains("case .floatingHUD"))
        XCTAssertTrue(source.contains("case .mainWindow"))
    }

    func testDirectTranslationPanelSupportsConfigurableDismissAndPin() throws {
        let panelSource = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationPanel.swift")
        let controllerSource = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
        let sessionSource = try sourceContents(at: "QLexi/macOS/Views/Components/HUDPresentationSession.swift")

        XCTAssertTrue(panelSource.contains("DirectTranslationQuickAccessSettings"))
        XCTAssertTrue(panelSource.contains("setPinned"))
        XCTAssertTrue(controllerSource.contains("isTranslationInProgress"))
        XCTAssertTrue(sessionSource.contains("autoDismissEnabled"))
        XCTAssertFalse(controllerSource.contains("withTimeInterval: 10.0"))
    }

    func testDirectTranslationPanelSynchronizesPinStateAndWindowMovement() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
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

        XCTAssertTrue(source.contains("private var session = HUDPresentationSession()"))
        XCTAssertTrue(source.contains("DirectTranslationDismissPolicy"))
        XCTAssertFalse(source.contains("private var isPinned = false"))
        XCTAssertTrue(show.contains("session.begin(policy: dismissPolicy)"))
        XCTAssertTrue(dismiss.contains("session.end()"))

        XCTAssertTrue(createPanel.contains("panel.isMovable = true"))
        XCTAssertTrue(createPanel.contains("panel.isMovableByWindowBackground = false"))
        XCTAssertTrue(createPanel.contains("onPinChange:"))
        XCTAssertTrue(createPanel.contains("setPinned(isPinned,"))

        XCTAssertTrue(updatePanel.contains("session.preservesPanelPosition"))
        XCTAssertFalse(updatePanel.contains("pinState.isPinned"))
        XCTAssertTrue(updatePanel.contains("DirectTranslationPanelLayout.pinnedFrame("))
    }

    func testDirectTranslationPanelUsesPositionedScreenBeforeIntersectionFallback() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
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
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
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
            dismissMonitors.components(separatedBy: "session.allowsContextDismissal").count - 1,
            3
        )

        XCTAssertTrue(setPinned.contains("session.setPinned(isPinned)"))
        XCTAssertTrue(
            setPinned.contains(
                "panel?.isMovableByWindowBackground = session.isMovableByWindowBackground"
            )
        )
        XCTAssertTrue(setPinned.contains("autoDismissTimer?.invalidate()"))
        XCTAssertTrue(setPinned.contains("guard session.allowsContextDismissal"))
        XCTAssertTrue(setPinned.contains("startAutoDismissTimer"))
        XCTAssertFalse(setPinned.contains("NSEvent.removeMonitor"))
        XCTAssertFalse(setPinned.contains("removeObserver"))

        XCTAssertTrue(timer.contains("autoDismissTimer?.invalidate()"))
        XCTAssertTrue(timer.contains("autoDismissTimer = nil"))
        XCTAssertTrue(timer.contains("session.autoDismissDelayIfNeeded()"))
        XCTAssertTrue(timer.contains("decideAutoDismissTick"))
    }

    func testDirectTranslationPresentationIdentityGuardsLifecycleAndViewCallbacks() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
        let show = try sourceSlice(source, from: "func show(", to: "func dismiss()")
        let dismiss = try sourceSlice(source, from: "func dismiss()", to: "// MARK: - Private Methods")
        let createPanel = try sourceSlice(
            source,
            from: "private func createPanel(",
            to: "private func positionNearCursor"
        )

        XCTAssertTrue(source.contains("private var session = HUDPresentationSession()"))
        XCTAssertTrue(show.contains("let presentationID = session.begin(policy: dismissPolicy)"))
        XCTAssertTrue(show.contains("presentationID: presentationID"))
        XCTAssertTrue(show.contains("setupDismissMonitors(presentationID: presentationID)"))
        XCTAssertTrue(show.contains("startAutoDismissTimer("))

        let dismissIndex = try XCTUnwrap(show.range(of: "dismiss()")?.lowerBound)
        if let beginIndex = show.range(of: "session.begin(policy: dismissPolicy)")?.lowerBound {
            XCTAssertLessThan(dismissIndex, beginIndex)
        }

        XCTAssertTrue(dismiss.contains("session.end()"))
        let endIndex = dismiss.range(of: "session.end()")?.lowerBound
        let timerIndex = dismiss.range(of: "autoDismissTimer?.invalidate()")?.lowerBound
        if let endIndex, let timerIndex {
            XCTAssertLessThan(endIndex, timerIndex)
        }

        XCTAssertTrue(createPanel.contains("presentationID: Int"))
        XCTAssertGreaterThanOrEqual(
            createPanel.components(separatedBy: "session.isActive(presentationID)").count - 1,
            4
        )
    }

    func testDirectTranslationTransientEscapeAndMonitorCallbacksUsePresentationIdentity() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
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
        XCTAssertTrue(show.contains("session.isActive(presentationID)"))
        XCTAssertTrue(dismiss.contains("unregisterTransientEscape"))
        XCTAssertTrue(globalMonitor.contains("matching: [.leftMouseDown, .rightMouseDown]"))
        XCTAssertFalse(globalMonitor.contains(".keyDown"))
        XCTAssertTrue(globalMonitor.contains("session.allowsContextDismissal"))
        XCTAssertGreaterThanOrEqual(
            monitors.components(separatedBy: "session.isActive(presentationID)").count - 1,
            3
        )
        XCTAssertTrue(monitors.contains("event.type == .keyDown && event.keyCode == 53"))

        let endIndex = try XCTUnwrap(dismiss.range(of: "session.end()")?.lowerBound)
        let unregisterIndex = try XCTUnwrap(dismiss.range(of: "unregisterTransientEscape")?.lowerBound)
        let timerIndex = try XCTUnwrap(dismiss.range(of: "autoDismissTimer?.invalidate()")?.lowerBound)
        XCTAssertLessThan(endIndex, unregisterIndex)
        XCTAssertLessThan(unregisterIndex, timerIndex)
    }

    func testDirectTranslationTimerRejectsStalePresentationBeforeInvalidatingCurrentTimer() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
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
        XCTAssertTrue(setPinned.contains("session.isActive(presentationID)"))
        XCTAssertTrue(setPinned.contains("presentationID: presentationID"))
        XCTAssertTrue(timer.contains("presentationID: Int"))

        let identityIndex = timer.range(
            of: "guard session.isActive(presentationID) else { return }"
        )?.lowerBound
        let invalidateIndex = timer.range(of: "autoDismissTimer?.invalidate()")?.lowerBound
        if let identityIndex, let invalidateIndex {
            XCTAssertLessThan(identityIndex, invalidateIndex)
        }
        XCTAssertTrue(timer.contains("decideAutoDismissTick"))
    }

    func testDirectTranslationPanelDismissesForLocalOutsideClicks() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")

        XCTAssertTrue(source.contains("matching: [.leftMouseDown, .rightMouseDown, .keyDown]"))
        XCTAssertTrue(source.contains("isScreenPointOutsidePanel"))
        XCTAssertTrue(
            source.contains("FloatingSurfaceMetrics.contentFrame(forPanelFrame: panel.frame).contains(screenPoint)")
        )
    }

    func testDirectTranslationPanelUsesTopmostWindowLevel() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")

        XCTAssertTrue(source.contains("panel.level = .screenSaver"))
        XCTAssertFalse(source.contains("panel.level = .floating"))
    }

    func testDirectTranslationPanelDismissesWhenAnotherAppBecomesActive() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")

        XCTAssertTrue(source.contains("NSWorkspace.didActivateApplicationNotification"))
    }

    /// 선택 텍스트 번역 단축키는 실패해도 메인 창을 열지 않는다.
    /// (전체화면 등에서 AX 선택이 실패하면 예전엔 openMainWindow로 떨어져 HUD처럼 안 보였다.)
    func testTranslateSelectionHotkeyDoesNotFallBackToMainWindow() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
        let translateSelectedText = try sourceSlice(
            source,
            from: "func translateSelectedText() {",
            to: "func captureScreenForOCR() {"
        )

        XCTAssertTrue(translateSelectedText.contains("showDirectTranslation(text: selectedText)"))
        XCTAssertFalse(translateSelectedText.contains("openMainWindow"))
        XCTAssertFalse(translateSelectedText.contains("openMainWindowWithText"))
    }

    /// 메인 Translation Session 창은 다른 앱 전체화면에 합류하면 안 된다.
    /// HUD(Direct Translation / OCR)만 Space 합류·전체화면 보조 collectionBehavior를 쓴다.
    func testMainWindowDoesNotJoinFullscreenSpaces() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate.swift")
        let makeMainWindow = try sourceSlice(
            source,
            from: "func makeMainWindow() -> NSWindow {",
            to: "private func installSidebarToggleButton"
        )

        XCTAssertFalse(makeMainWindow.contains("canJoinAllSpaces"))
        XCTAssertFalse(makeMainWindow.contains("fullScreenAuxiliary"))
        XCTAssertFalse(makeMainWindow.contains("collectionBehavior"))
    }

    func testDirectTranslationHUDExposesDeepLStyleQuickActions() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let iconButton = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/IconButton.swift"
        )

        XCTAssertTrue(source.contains("pin"))
        XCTAssertTrue(source.contains("xmark"))
        XCTAssertTrue(source.contains("viewModel.cancelRequest()"))
        XCTAssertTrue(source.contains("lastResolvedTargetLanguage"))
        XCTAssertTrue(source.contains("help:"))
        XCTAssertTrue(iconButton.contains(".help(helpText)"))
    }

    func testGeneralSettingsExposeQuickAccessDisplayOptions() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Settings/GeneralSettingsView.swift")

        XCTAssertTrue(source.contains("Quick Access Display"))
        XCTAssertTrue(source.contains("directTranslationDisplayMode"))
        XCTAssertTrue(source.contains("directTranslationAutoDismissEnabled"))
        XCTAssertTrue(source.contains("directTranslationAutoDismissDelay"))
        XCTAssertTrue(source.contains("isFloatingHUDMode"))
    }

    func testScreenCaptureOverlayUsesBrandPrimaryBorder() throws {
        let viewSource = try sourceContents(at: "QLexi/macOS/Views/ScreenCaptureView.swift")
        let styleSource = try sourceContents(at: "QLexi/macOS/Views/ScreenCaptureSelectionStyle.swift")

        XCTAssertTrue(viewSource.contains("ScreenCaptureSelectionStyle.drawSelection("))
        XCTAssertTrue(styleSource.contains("AppAccentColor.teal.color"))
        XCTAssertTrue(styleSource.contains("SystemThemeColors().captureFill"))

        let stroke = try XCTUnwrap(ScreenCaptureSelectionStyle.strokeColor.usingColorSpace(.sRGB))
        let teal = try XCTUnwrap(NSColor(AppAccentColor.teal.color).usingColorSpace(.sRGB))
        XCTAssertEqual(stroke.redComponent, teal.redComponent, accuracy: 0.01)
        XCTAssertEqual(stroke.greenComponent, teal.greenComponent, accuracy: 0.01)
        XCTAssertEqual(stroke.blueComponent, teal.blueComponent, accuracy: 0.01)

        XCTAssertFalse(viewSource.contains("NSColor.white"))
        XCTAssertFalse(viewSource.contains("NSColor.controlAccentColor"))
        XCTAssertFalse(viewSource.contains("NSColor.systemBlue"))
        XCTAssertFalse(styleSource.contains("setLineDash"))
        XCTAssertFalse(viewSource.contains("setLineDash"))
    }

    func testScreenCaptureOverlayDoesNotDimFullScreen() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/ScreenCaptureView.swift")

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
        let source = try sourceContents(at: "QLexi/macOS/Views/ScreenCaptureView.swift")

        XCTAssertTrue(source.contains("NSApp.activate(ignoringOtherApps: true)"))
        XCTAssertTrue(source.contains("NSEvent.addLocalMonitorForEvents"))
        XCTAssertTrue(source.contains("focusPanelUnderMouse"))
        XCTAssertTrue(source.contains("beginSelection(at:"))
    }

    func testHistoryAndVocabularyAvoidLargeGlassCards() throws {
        let historySource = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        let vocabularySource = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")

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
