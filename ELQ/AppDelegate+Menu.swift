import Cocoa

// MARK: - Menu Setup & Actions

extension AppDelegate {
    // MARK: - Menu Setup

    func setupMenu() {
        let lang = L10n.resolvedLanguage()
        menu = NSMenu()

        // Qlexi 열기 (메인 윈도우)
        let openItem = NSMenuItem(
            title: lang.text(ko: "Qlexi 열기", en: "Open Qlexi"),
            action: #selector(openMainWindow),
            keyEquivalent: "o"
        )
        openItem.target = self
        menu?.addItem(openItem)

        menu?.addItem(NSMenuItem.separator())

        // 설정 (메인 창 Settings workspace)
        let settingsItem = NSMenuItem(
            title: lang.text(ko: "설정...", en: "Settings..."),
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu?.addItem(settingsItem)

        menu?.addItem(NSMenuItem.separator())

        // 종료
        let quitItem = NSMenuItem(
            title: lang.text(ko: "Qlexi 종료", en: "Quit Qlexi"),
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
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
        _ = mainWindowHost.show()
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
            _ = mainWindowHost.show()
            return
        }

        window.orderOut(nil)
        revertToAccessoryAppIfNeeded()
    }

    @objc func openSettings() {
        mainWindowHost.showSettings()
    }

    @objc func quitApp() {
        NSApp.terminate(nil)
    }
}
