import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem?
    private var menu: NSMenu?
    private var mainWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private let mainWindowCoordinator = MainWindowCoordinator()
    private var captureController: ScreenCaptureController?
    private var directTranslationController: DirectTranslationController?
    private var settingsObservers: [NSObjectProtocol] = []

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

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "text.bubble", accessibilityDescription: "ELQ")
            button.action = #selector(handleStatusItemClick)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    private func setupMenu() {
        menu = NSMenu()

        // ELQ 열기 (메인 윈도우)
        let openItem = NSMenuItem(title: "ELQ 열기", action: #selector(openMainWindow), keyEquivalent: "o")
        openItem.target = self
        menu?.addItem(openItem)

        menu?.addItem(NSMenuItem.separator())

        // 설정
        let settingsItem = NSMenuItem(title: "설정...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu?.addItem(settingsItem)

        menu?.addItem(NSMenuItem.separator())

        // 종료
        let quitItem = NSMenuItem(title: "ELQ 종료", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu?.addItem(quitItem)
    }

    @objc private func handleStatusItemClick() {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            showMenu()
        } else {
            openMainWindow()
        }
    }

    private func showMenu() {
        guard let button = statusItem?.button, let menu = menu else { return }
        statusItem?.menu = menu
        button.performClick(nil)
        statusItem?.menu = nil
    }


    // MARK: - Settings Observers

    private func setupSettingsObservers() {
        // 초기값 적용
        let showInMenuBar = UserDefaults.standard.object(forKey: "showInMenuBar") as? Bool ?? true
        statusItem?.isVisible = showInMenuBar

        let autoTranslate = UserDefaults.standard.bool(forKey: "autoTranslateClipboard")
        updateClipboardMonitoring(enabled: autoTranslate)

        // UserDefaults 변경 감시 (단일 옵저버)
        let observer = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            // Show in Menu Bar
            let menuBarVisible = UserDefaults.standard.object(forKey: "showInMenuBar") as? Bool ?? true
            self.statusItem?.isVisible = menuBarVisible

            // Auto-translate Clipboard
            let clipboardEnabled = UserDefaults.standard.bool(forKey: "autoTranslateClipboard")
            self.updateClipboardMonitoring(enabled: clipboardEnabled)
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

    // MARK: - Hotkey Setup

    private func setupHotkey() {
        let hotkeyService = HotkeyService.shared

        // ELQ 활성화 (메인 윈도우 열기)
        hotkeyService.onActivateApp = { [weak self] in
            self?.openMainWindow()
        }

        // 선택 텍스트 번역
        hotkeyService.onTranslateSelection = { [weak self] in
            self?.translateSelectedText()
        }

        // 화면 캡처 + OCR
        hotkeyService.onCaptureScreen = { [weak self] in
            self?.captureScreenForOCR()
        }

        // 히스토리 패널 토글
        hotkeyService.onShowHistory = { [weak self] in
            self?.openMainWindow()
            // TODO: 히스토리 패널 토글 연결
        }

        // 소스/타겟 언어 교환
        hotkeyService.onSwapLanguages = { [weak self] in
            guard self != nil else { return }
            let primary = UserDefaults.standard.string(forKey: "directPrimaryLanguage") ?? "ko"
            let secondary = UserDefaults.standard.string(forKey: "directSecondaryLanguage") ?? "en"
            UserDefaults.standard.set(secondary, forKey: "directPrimaryLanguage")
            UserDefaults.standard.set(primary, forKey: "directSecondaryLanguage")
        }

        // 모든 글로벌 단축키 등록
        hotkeyService.registerAllHotkeys()
    }


    // MARK: - Global Hotkey Actions

    private func translateSelectedText() {
        Task { [weak self] in
            guard let self else { return }
            let selectionService = TextSelectionService.shared

            if !selectionService.isAccessibilityEnabled() {
                selectionService.requestAccessibilityPermission()
                await MainActor.run {
                    self.openMainWindow()
                }
                return
            }

            do {
                let selectedText = try await selectionService.getSelectedText()
                await MainActor.run {
                    self.showDirectTranslation(text: selectedText)
                }
            } catch {
                await MainActor.run {
                    self.openMainWindow()
                }
            }
        }
    }

    private func captureScreenForOCR() {
        // 메인 윈도우 열지 않고 바로 캡처 시작
        let controller = ScreenCaptureController()
        captureController = controller

        controller.startCapture { [weak self] result in
            guard let self = self else { return }

            // 캡처 컨트롤러 해제
            self.captureController = nil

            // 사용자가 취소한 경우 (ESC)
            guard let result = result else { return }

            // OCR 처리
            Task { @MainActor in
                await self.performOCRAndShowResult(rect: result.rect, displayID: result.displayID)
            }
        }
    }

    @MainActor
    private func performOCRAndShowResult(rect: CGRect, displayID: CGDirectDisplayID) async {
        do {
            // 권한 확인
            let hasPermission = await ScreenCaptureService.shared.checkPermission()
            if !hasPermission {
                _ = try await ScreenCaptureService.shared.requestPermission()
            }

            // 영역 캡처 (displayID 전달)
            let cgImage = try await ScreenCaptureService.shared.captureRegion(rect, displayID: displayID)

            // OCR 수행
            let ocrService = OCRService.korean
            let recognizedText = try await ocrService.quickRecognize(from: cgImage)

            // 결과 처리
            guard !recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                // 텍스트가 없으면 창을 열지 않음
                return
            }

            // 인식된 텍스트로 HUD 번역 표시
            showDirectTranslation(text: recognizedText)

        } catch ScreenCaptureService.ScreenCaptureError.permissionDenied {
            // 권한 오류 시 알림 표시
            showErrorAlert(message: "화면 캡처 권한이 필요합니다. 시스템 환경설정 > 개인 정보 보호 > 화면 기록에서 ELQ를 허용해주세요.")
        } catch ScreenCaptureService.ScreenCaptureError.invalidRect {
            showErrorAlert(message: "캡처 영역이 유효하지 않습니다.")
        } catch OCRError.noTextFound {
            // 텍스트를 찾지 못하면 조용히 무시
            return
        } catch {
            showErrorAlert(message: "OCR 처리 중 오류: \(error.localizedDescription)")
        }
    }

    private func showErrorAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "OCR 오류"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "확인")
        alert.runModal()
    }

    // MARK: - Direct Translation HUD

    private func showDirectTranslation(text: String) {
        if directTranslationController == nil {
            directTranslationController = DirectTranslationController()
        }
        directTranslationController?.show(text: text) { [weak self] in
            self?.openMainWindowWithText(text)
        }
    }

    private func openMainWindowWithText(_ text: String) {
        if mainWindow == nil {
            mainWindow = makeMainWindow()
        }

        mainWindowCoordinator.requestTranslate(text: text)

        // 최소화 상태면 복원
        if mainWindow?.isMiniaturized == true {
            mainWindow?.deminiaturize(nil)
        }

        // 최상위 레벨 설정 및 표시
        mainWindow?.level = .floating
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    // MARK: - Menu Actions

    @objc func openMainWindow() {
        if mainWindow == nil {
            mainWindow = makeMainWindow()
        }

        // 최소화 상태면 복원
        if mainWindow?.isMiniaturized == true {
            mainWindow?.deminiaturize(nil)
        }

        // 최상위 레벨 설정 및 표시
        mainWindow?.level = .floating
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func openSettings() {
        let isNewWindow = settingsWindow == nil

        if isNewWindow {
            settingsWindow = makeSettingsWindow()
        }

        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        // 새 윈도우인 경우 위치 설정
        if isNewWindow, let window = settingsWindow {
            DispatchQueue.main.async { [weak self] in
                // 저장된 프레임이 있으면 복원, 없으면 중앙 배치
                if !window.setFrameUsingName("SettingsWindow") {
                    self?.centerWindowOnCurrentScreen(window)
                }
            }
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    // MARK: - Window Lifecycle

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === mainWindow {
            mainWindow = nil
        } else if window === settingsWindow {
            settingsWindow = nil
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

    private func makeMainWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 600),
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
        window.minSize = NSSize(width: 1201, height: 500)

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

    private func makeSettingsWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 520),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "ELQ 설정"

        // 투명 타이틀바 설정 (배경색은 View에서 처리)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isOpaque = false
        window.backgroundColor = .clear

        window.contentViewController = NSHostingController(rootView: SettingsView().withTheme())

        // 윈도우 크기 고정
        window.minSize = NSSize(width: 720, height: 520)
        window.maxSize = NSSize(width: 720, height: 520)

        // 위치 자동 저장/복원
        window.setFrameAutosaveName("SettingsWindow")
        window.isReleasedWhenClosed = false
        window.delegate = self
        return window
    }

}
