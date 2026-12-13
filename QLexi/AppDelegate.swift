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

    /// 스크린: 명시 지정이 있으면 그 스크린, 없으면 마우스 커서가 있는 스크린, 없으면 메인 스크린.
    private func screenForMainWindow(targetScreen: NSScreen?) -> NSScreen? {
        if let targetScreen {
            return targetScreen
        }
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first { screen in
            screen.frame.contains(mouseLocation)
        } ?? NSScreen.main
    }

    /// 저장 프레임(autosave 문자열)을 읽어 보정된 초기 프레임을 명시 적용합니다 (이슈 #3).
    ///
    /// - 저장 프레임 없음: 기본 콘텐츠 크기를 대상 화면 visibleFrame에 clamp해 중앙 배치
    /// - 높이 == visibleFrame 높이로 저장됨: 버그로 손상된 프레임으로 보고 기본 크기로 보정
    /// - 저장 크기가 현재 화면보다 큼: 대상 화면 visibleFrame 안으로 clamp
    private func applyInitialFrame(
        to window: NSWindow,
        storedFrame: NSRect?,
        targetScreen: NSScreen?
    ) {
        guard let fallbackScreen = screenForMainWindow(targetScreen: targetScreen) else {
            window.center()
            return
        }

        let visibleFrame = MainWindowFrameResolver.targetVisibleFrame(
            storedFrame: storedFrame,
            visibleFrames: NSScreen.screens.map(\.visibleFrame),
            fallbackVisibleFrame: fallbackScreen.visibleFrame
        )
        let defaultFrameSize = window.frameRect(
            forContentRect: NSRect(origin: .zero, size: MainWindowFrameResolver.defaultContentSize)
        ).size
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: storedFrame,
            visibleFrame: visibleFrame,
            defaultFrameSize: defaultFrameSize
        )
        window.setFrame(frame, display: true)
    }

    // MARK: - Window Builders

    func makeMainWindow() -> NSWindow {
        makeMainWindow(autosaveName: "MainWindow", defaults: .standard, targetScreen: nil)
    }

    /// 테스트에서 실제 defaults를 건드리지 않도록 autosave 이름·defaults·대상 화면을 주입할 수 있게 한 빌더.
    func makeMainWindow(
        autosaveName: String,
        defaults: UserDefaults,
        targetScreen: NSScreen?
    ) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: MainWindowFrameResolver.defaultContentSize),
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
        // hostingController를 contentViewController로 직접 설치하면 레이아웃마다 높이가 늘어납니다 (이슈 #3).
        // 빈 컨테이너에 자식으로 넣고 4변 고정해 저장된 프레임이 그대로 유지되게 합니다.
        let contentController = MainWindowContentController(hostingController: hostingController)
        window.contentViewController = contentController
        window.isMovable = !mainWindowCoordinator.isSettingsPresented
        window.isMovableByWindowBackground = false

        // 윈도우 크기 제한 설정
        window.minSize = NSSize(
            width: MainPopoverView.Layout.windowMinWidth,
            height: MainPopoverView.Layout.windowMinHeight
        )

        // 위치 자동 저장/복원. 이후 보정된 초기 프레임을 명시 적용합니다 (이슈 #3).
        let storedFrame = MainWindowFrameResolver.parseStoredFrame(
            defaults.string(forKey: "NSWindow Frame \(autosaveName)")
        )
        window.setFrameAutosaveName(autosaveName)
        applyInitialFrame(to: window, storedFrame: storedFrame, targetScreen: targetScreen)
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
