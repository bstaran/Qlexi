import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {

    // MARK: - Properties

    var statusItem: NSStatusItem?
    var menu: NSMenu?
    var mainWindow: NSWindow?
    let mainWindowCoordinator = MainWindowCoordinator()
    var captureController: ScreenCaptureController?
    var directTranslationController: DirectTranslationController?
    private var settingsObservers: [NSObjectProtocol] = []
    private var isHandlingSettingsChange = false
    private var lastMenuBarVisible: Bool?
    private var lastClipboardEnabled: Bool?

    // MARK: - App Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Dock 아이콘 숨기기 (메뉴바 전용 앱)
        NSApp.setActivationPolicy(.accessory)

        setupStatusItem()
        setupMenu()
        setupHotkey()
        setupSettingsObservers()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // 메뉴바 전용 앱이므로 창이 닫혀도 앱이 종료되지 않도록 함
        return false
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

    static func makeStatusItemImage() -> NSImage? {
        let image = NSImage(systemSymbolName: "text.bubble", accessibilityDescription: "ELQ")
        image?.isTemplate = true
        return image
    }

    // MARK: - Settings Observers

    private func setupSettingsObservers() {
        // 초기값 적용 + 추적값 초기화
        let showInMenuBar = UserDefaults.standard.object(forKey: "showInMenuBar") as? Bool ?? true
        statusItem?.isVisible = showInMenuBar
        lastMenuBarVisible = showInMenuBar

        let autoTranslate = UserDefaults.standard.bool(forKey: "autoTranslateClipboard")
        updateClipboardMonitoring(enabled: autoTranslate)
        lastClipboardEnabled = autoTranslate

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

            let clipboardEnabled = UserDefaults.standard.bool(forKey: "autoTranslateClipboard")
            if self.lastClipboardEnabled != clipboardEnabled {
                self.lastClipboardEnabled = clipboardEnabled
                self.updateClipboardMonitoring(enabled: clipboardEnabled)
            }
        }
        settingsObservers.append(observer)
    }

    private func updateClipboardMonitoring(enabled: Bool) {
        let monitor = ClipboardMonitorService.shared
        if enabled {
            monitor.onClipboardChange = { [weak self] text in
                self?.showDirectTranslation(text: text)
            }
            monitor.startMonitoring()
        } else {
            monitor.stopMonitoring()
            monitor.onClipboardChange = nil
        }
    }

    // MARK: - Window Lifecycle

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === mainWindow {
            mainWindow = nil
        }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        if notification.object as? NSWindow === mainWindow {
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
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 720),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "ELQ"

        // 글래스모피즘 효과를 위한 투명 배경 설정
        window.isOpaque = false
        window.backgroundColor = .clear
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden

        // NSToolbar 추가로 타이틀바 높이 확장 (신호등 버튼 영역 여유 확보)
        let toolbar = NSToolbar(identifier: "MainToolbar")
        toolbar.showsBaselineSeparator = false
        window.toolbar = toolbar
        window.toolbarStyle = .unified

        // 타이틀바를 콘텐츠 영역에 통합
        window.styleMask.insert(.fullSizeContentView)

        window.contentViewController = NSHostingController(
            rootView: MainPopoverView(coordinator: mainWindowCoordinator)
                .withTheme()
        )

        // 윈도우 크기 제한 설정
        window.minSize = NSSize(width: 1072, height: 500)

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

        // 다른 앱보다 최상위에 표시
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        // 트래픽 라이트 좌표 측정 (수평 + 수직)
        if let zoomButton = window.standardWindowButton(.zoomButton),
           let contentView = window.contentView {
            let frame = zoomButton.convert(zoomButton.bounds, to: contentView)
            mainWindowCoordinator.trafficLightEndX = frame.maxX
            // NSHostingView는 isFlipped=true이므로 y=0이 상단 (SwiftUI와 동일)
            mainWindowCoordinator.trafficLightMidY = frame.midY
        }

        return window
    }
}
