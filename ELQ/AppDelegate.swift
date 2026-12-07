import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    // MARK: - Properties

    var statusItem: NSStatusItem?
    var menu: NSMenu?
    let mainWindowCoordinator = MainWindowCoordinator()
    /// 메인 창과 HUD(Quick Access)가 함께 쓰는 공유 단어장 ViewModel
    let sharedVocabularyViewModel = VocabularyViewModel()
    lazy var mainWindowHost = MainWindowHost(
        coordinator: mainWindowCoordinator,
        makeWindow: { [unowned self] in self.makeMainWindow() },
        presentAsRegularApp: { [unowned self] in self.presentAsRegularApp() }
    )
    var mainWindow: NSWindow? { mainWindowHost.window }
    var captureController: ScreenCaptureController?
    var directTranslationController: DirectTranslationController?
    var ocrLanguagePickerController: OCRLanguagePickerController?
    /// 빈 OCR 재시도용으로 보관하는 마지막 캡처 이미지/영역.
    var pendingOCRRetryImage: CGImage?
    var pendingOCRRetryRect: CGRect?
    var pendingOCRRetryDisplayID: CGDirectDisplayID?
    private var sidebarToggleButton: NSButton?
    private var settingsObservers: [NSObjectProtocol] = []
    private var isHandlingSettingsChange = false
    private var lastMenuBarVisible: Bool?
    private var lastResolvedAppLanguage: ResolvedAppLanguage?
    private var lastAppearanceMode: AppAppearanceMode?

    // MARK: - App Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Dock 아이콘 숨기기 (메뉴바 전용 앱)
        NSApp.setActivationPolicy(.accessory)
        AppAppearanceSynchronizer.apply(ThemeSettings().appearanceMode)

        setupStatusItem()
        setupMenu()
        setupHotkey()
        setupSettingsObservers()
        setupWindowCloseObserver()

        // 프로세스 시작 시 메인 창을 한 번 연다
        openMainWindow()
    }

    private func setupWindowCloseObserver() {
        // delegate가 아닌 titled 창이 닫힐 때도 accessory로 복귀
        let observer = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.async {
                self?.revertToAccessoryAppIfNeeded()
            }
        }
        settingsObservers.append(observer)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // 메뉴바 전용 앱이므로 창이 닫혀도 앱이 종료되지 않도록 함
        false
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = Self.makeStatusItemImage()
            button.action = #selector(handleStatusItemClick)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    /// 메뉴바용 단색 템플릿 아이콘.
    /// Asset Catalog `MenuBarIcon` (Qlexi 심볼)을 template로 렌더링한다.
    static func makeStatusItemImage() -> NSImage? {
        guard let image = NSImage(named: "MenuBarIcon") else {
            return nil
        }
        // status item 슬롯에 맞게 논리 크기 고정
        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = true
        return image
    }

    // MARK: - Settings Observers

    private func setupSettingsObservers() {
        // 초기값 적용 + 추적값 초기화
        let showInMenuBar = UserDefaults.standard.object(forKey: "showInMenuBar") as? Bool ?? true
        statusItem?.isVisible = showInMenuBar
        lastMenuBarVisible = showInMenuBar
        lastResolvedAppLanguage = L10n.resolvedLanguage()
        lastAppearanceMode = ThemeSettings().appearanceMode

        // UserDefaults 변경 감시 (단일 옵저버)
        let observer = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }

            // 방어 1: re-entrancy 차단
            guard !self.isHandlingSettingsChange else { return }
            self.isHandlingSettingsChange = true
            defer { self.isHandlingSettingsChange = false }

            // 방어 2+3: 자체 추적값으로 비교, 변경 시에만 처리
            let menuBarVisible = UserDefaults.standard.object(forKey: "showInMenuBar") as? Bool ?? true
            if self.lastMenuBarVisible != menuBarVisible {
                self.lastMenuBarVisible = menuBarVisible
                self.statusItem?.isVisible = menuBarVisible
            }

            let resolvedLanguage = L10n.resolvedLanguage()
            if self.lastResolvedAppLanguage != resolvedLanguage {
                self.lastResolvedAppLanguage = resolvedLanguage
                self.setupMenu()
            }

            let appearanceMode = ThemeSettings().appearanceMode
            if self.lastAppearanceMode != appearanceMode {
                self.lastAppearanceMode = appearanceMode
                MainActor.assumeIsolated {
                    AppAppearanceSynchronizer.apply(appearanceMode)
                }
            }
        }
        settingsObservers.append(observer)
    }

    // MARK: - Activation Policy

    /// 메인 창을 쓸 때는 일반 앱처럼 메뉴바·Dock을 노출한다.
    func presentAsRegularApp() {
        guard NSApp.activationPolicy() != .regular else { return }
        NSApp.setActivationPolicy(.regular)
    }

    /// 전면 UI가 없으면 메뉴바 전용(accessory)으로 되돌린다.
    func revertToAccessoryAppIfNeeded() {
        guard !shouldRemainRegularApp else { return }
        guard NSApp.activationPolicy() != .accessory else { return }
        NSApp.setActivationPolicy(.accessory)
    }

    private var shouldRemainRegularApp: Bool {
        if let mainWindow, mainWindow.isVisible || mainWindow.isMiniaturized {
            return true
        }

        return NSApp.windows.contains { window in
            guard window !== statusItem?.button?.window else { return false }
            guard !(window is NSPanel) else { return false }
            guard window.styleMask.contains(.titled) else { return false }
            return window.isVisible || window.isMiniaturized
        }
    }

    // MARK: - Window Lifecycle

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        mainWindowHost.clearWindowIfMatching(window)
        DispatchQueue.main.async { [weak self] in
            self?.revertToAccessoryAppIfNeeded()
        }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        if notification.object as? NSWindow === mainWindow {
            presentAsRegularApp()
            mainWindow?.level = .floating
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        if notification.object as? NSWindow === mainWindow {
            mainWindow?.level = .normal
        }
    }

    // MARK: - Window Positioning

    private func centerWindowOnCurrentScreen(_ window: NSWindow) {
        // 마우스 커서가 있는 스크린 찾기
        let mouseLocation = NSEvent.mouseLocation
        let currentScreen = NSScreen.screens.first { screen in
            screen.frame.contains(mouseLocation)
        } ?? NSScreen.main

        guard let screen = currentScreen else {
            window.center()
            return
        }

        // 스크린의 visible 영역 중앙에 윈도우 배치
        let visibleFrame = screen.visibleFrame
        let windowSize = window.frame.size
        let x = visibleFrame.midX - windowSize.width / 2
        let y = visibleFrame.midY - windowSize.height / 2

        window.setFrameOrigin(NSPoint(x: x, y: y))
    }

    // MARK: - Window Builders

    func makeMainWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1180, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Qlexi"

        window.isOpaque = true
        window.backgroundColor = .windowBackgroundColor
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.titlebarSeparatorStyle = .none

        // 타이틀바를 콘텐츠 영역에 통합
        window.styleMask.insert(.fullSizeContentView)

        let hostingController = NSHostingController(
            rootView: MainPopoverView(
                coordinator: mainWindowCoordinator,
                vocabularyViewModel: sharedVocabularyViewModel,
                onSettingsPresentationChange: { [weak self] isPresented in
                    self?.handleSettingsPresentationChange(isPresented)
                }
            )
            .withTheme()
        )
        hostingController.safeAreaRegions = []
        window.contentViewController = hostingController
        window.isMovable = !mainWindowCoordinator.isSettingsPresented
        window.isMovableByWindowBackground = false

        // 윈도우 크기 제한 설정
        window.minSize = NSSize(
            width: MainPopoverView.Layout.windowMinWidth,
            height: MainPopoverView.Layout.windowMinHeight
        )

        // 위치 자동 저장/복원 (최초 실행 시 현재 모니터 중앙 배치)
        let hasStoredMainFrame = UserDefaults.standard.string(forKey: "NSWindow Frame MainWindow") != nil
        window.setFrameAutosaveName("MainWindow")
        if !hasStoredMainFrame {
            // SwiftUI 레이아웃 완료 후 중앙 배치
            DispatchQueue.main.async { [weak self] in
                self?.centerWindowOnCurrentScreen(window)
            }
        }
        window.isReleasedWhenClosed = false
        window.delegate = self

        // 메인 창은 현재 Space에만 둔다. Space 합류·전체화면 보조는 HUD 전용.
        window.level = .floating

        installSidebarToggleButton(in: window)

        return window
    }

    private func installSidebarToggleButton(in window: NSWindow) {
        guard let zoomButton = window.standardWindowButton(.zoomButton),
              let titlebarView = zoomButton.superview else {
            return
        }

        let button = sidebarToggleButton ?? NSButton()
        if sidebarToggleButton == nil {
            let image = NSImage(systemSymbolName: "sidebar.left", accessibilityDescription: "Toggle Sidebar")
            image?.isTemplate = true

            button.image = image
            button.imagePosition = .imageOnly
            button.isBordered = false
            button.bezelStyle = .regularSquare
            button.contentTintColor = .secondaryLabelColor
            button.target = self
            button.action = #selector(toggleMainWindowSidebar)
            button.setAccessibilityIdentifier("sidebar.left")
            button.setAccessibilityLabel("Toggle Sidebar")
            sidebarToggleButton = button
        }

        let buttonSize = MainPopoverView.Layout.sidebarToggleButtonSize
        let spacing = MainPopoverView.Layout.sidebarToggleTrafficLightSpacing
        button.frame = NSRect(
            x: zoomButton.frame.maxX + spacing,
            y: zoomButton.frame.midY - buttonSize / 2,
            width: buttonSize,
            height: buttonSize
        )
        button.autoresizingMask = zoomButton.autoresizingMask
        updateSidebarToggleButtonHelp()
        updateSidebarToggleButtonAvailability()

        if button.superview !== titlebarView {
            button.removeFromSuperview()
            titlebarView.addSubview(button)
        }
    }

    func handleSettingsPresentationChange(_ isPresented: Bool) {
        mainWindowHost.syncWindowMovability()
        updateSidebarToggleButtonAvailability(isSettingsPresented: isPresented)
    }

    @objc private func toggleMainWindowSidebar() {
        mainWindowHost.toggleSidebar()
        updateSidebarToggleButtonHelp()
    }

    private func updateSidebarToggleButtonAvailability(isSettingsPresented: Bool? = nil) {
        let isModalOpen = isSettingsPresented ?? mainWindowCoordinator.isSettingsPresented
        sidebarToggleButton?.isEnabled = !isModalOpen
        sidebarToggleButton?.alphaValue = isModalOpen ? 0.35 : 1.0
    }

    private func updateSidebarToggleButtonHelp() {
        let help = mainWindowCoordinator.sidebarPresentation == .expanded
            ? "Collapse Sidebar"
            : "Expand Sidebar"
        sidebarToggleButton?.toolTip = help
        sidebarToggleButton?.setAccessibilityHelp(help)
    }
}
