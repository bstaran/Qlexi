import Cocoa

// MARK: - Menu Setup & Actions

extension AppDelegate {
    // MARK: - Menu Setup

    func setupMenu() {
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

    // MARK: - Status Item Click

    @objc func handleStatusItemClick() {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            showMenu()
        } else {
            toggleMainWindow()
        }
    }

    func showMenu() {
        guard let button = statusItem?.button, let menu = menu else { return }
        statusItem?.menu = menu
        button.performClick(nil)
        statusItem?.menu = nil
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

        presentAsRegularApp()

        // 최상위 레벨 설정 및 표시
        mainWindow?.level = .floating
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func toggleMainWindow() {
        guard let window = mainWindow, window.isVisible else {
            openMainWindow()
            return
        }

        if window.isMiniaturized {
            openMainWindow()
            return
        }

        if !NSApp.isActive || !window.isKeyWindow {
            presentAsRegularApp()
            window.level = .floating
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        window.orderOut(nil)
        revertToAccessoryAppIfNeeded()
    }

    @objc func openSettings() {
        presentAsRegularApp()
        NSApp.activate(ignoringOtherApps: true)
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    @objc func quitApp() {
        NSApp.terminate(nil)
    }
}
