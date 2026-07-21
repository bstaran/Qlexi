import AppKit

/// AppKit adapter that owns create / show / activate / deminiaturize for the main window.
@MainActor
final class MainWindowHost {
    // MARK: - Properties

    private(set) var window: NSWindow?
    let coordinator: MainWindowCoordinator

    private let makeWindow: () -> NSWindow
    private let presentAsRegularApp: () -> Void

    // MARK: - Initialization

    init(
        coordinator: MainWindowCoordinator,
        makeWindow: @escaping () -> NSWindow,
        presentAsRegularApp: @escaping () -> Void
    ) {
        self.coordinator = coordinator
        self.makeWindow = makeWindow
        self.presentAsRegularApp = presentAsRegularApp
    }

    // MARK: - Presentation

    @discardableResult
    func show() -> NSWindow {
        let window = ensureWindow()
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        presentAsRegularApp()
        window.level = .floating
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return window
    }

    func showSettings() {
        show()
        coordinator.showSettings()
    }

    func openTranslate(text: String) {
        show()
        coordinator.openTranslate(text: text)
    }

    func openCompletedSession(_ session: TranslationSession) {
        show()
        coordinator.openCompletedSession(session)
    }

    func toggleSidebar() {
        coordinator.toggleSidebar()
    }

    func clearWindowIfMatching(_ closing: NSWindow) {
        if window === closing {
            window = nil
        }
    }

    // MARK: - Private

    private func ensureWindow() -> NSWindow {
        if let window {
            return window
        }
        let created = makeWindow()
        window = created
        return created
    }
}
