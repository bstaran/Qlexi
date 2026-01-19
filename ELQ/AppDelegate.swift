import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem?
    private var menu: NSMenu?
    private var mainWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private let mainWindowCoordinator = MainWindowCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Dock 아이콘 숨기기 (메뉴바 전용 앱)
        NSApp.setActivationPolicy(.accessory)

        setupStatusItem()
        setupMenu()
        setupHotkey()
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
                    self.openMainWindowWithText(selectedText, action: .translate)
                }
            } catch {
                await MainActor.run {
                    self.openMainWindow()
                }
            }
        }
    }

    private func captureScreenForOCR() {
        // 화면 캡처 모드로 진입
        openMainWindowWithText("", action: .capture)
    }

    private enum TextAction {
        case translate
        case capture
    }

    private func openMainWindowWithText(_ text: String, action: TextAction) {
        if mainWindow == nil {
            mainWindow = makeMainWindow()
        }

        switch action {
        case .translate:
            mainWindowCoordinator.requestTranslate(text: text)
        case .capture:
            mainWindowCoordinator.requestCapture()
        }

        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    // MARK: - Menu Actions

    @objc private func openMainWindow() {
        if mainWindow == nil {
            mainWindow = makeMainWindow()
        }
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func openSettings() {
        if settingsWindow == nil {
            settingsWindow = makeSettingsWindow()
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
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

    // MARK: - Window Builders

    private func makeMainWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 600),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "ELQ"
        window.contentViewController = NSHostingController(
            rootView: MainPopoverView(coordinator: mainWindowCoordinator)
        )
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self
        return window
    }

    private func makeSettingsWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 450, height: 300),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "ELQ 설정"
        window.contentViewController = NSHostingController(rootView: SettingsView())
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self
        return window
    }
}
