import SwiftUI

// MARK: - DirectTranslationPanel

class DirectTranslationPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - DirectTranslationController

@MainActor
final class DirectTranslationController {
    private var panel: DirectTranslationPanel?
    private var viewModel: DirectTranslationViewModel?
    private var globalEventMonitor: Any?
    private var localEventMonitor: Any?
    private var autoDismissTimer: Timer?

    // MARK: - Public Methods

    func show(text: String, expandToMain: (() -> Void)?) {
        dismiss()

        let vm = DirectTranslationViewModel()
        viewModel = vm

        let panel = createPanel(viewModel: vm, expandToMain: expandToMain)
        self.panel = panel

        positionNearCursor(panel)
        panel.orderFrontRegardless()

        setupDismissMonitors()
        startAutoDismissTimer()

        vm.translate(text: text)
    }

    func dismiss() {
        autoDismissTimer?.invalidate()
        autoDismissTimer = nil

        if let monitor = globalEventMonitor {
            NSEvent.removeMonitor(monitor)
            globalEventMonitor = nil
        }
        if let monitor = localEventMonitor {
            NSEvent.removeMonitor(monitor)
            localEventMonitor = nil
        }

        viewModel?.cancelRequest()
        viewModel = nil

        panel?.orderOut(nil)
        panel = nil
    }

    // MARK: - Private Methods

    private func createPanel(
        viewModel: DirectTranslationViewModel,
        expandToMain: (() -> Void)?
    ) -> DirectTranslationPanel {
        let panel = DirectTranslationPanel(
            contentRect: NSRect(x: 0, y: 0, width: 280, height: 80),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let contentView = DirectTranslationView(
            viewModel: viewModel,
            onDismiss: { [weak self] in
                self?.dismiss()
            },
            onExpand: { [weak self] in
                self?.dismiss()
                expandToMain?()
            }
        )
        .withTheme()

        panel.contentViewController = NSHostingController(rootView: contentView)

        return panel
    }

    private func positionNearCursor(_ panel: DirectTranslationPanel) {
        let mouseLocation = NSEvent.mouseLocation
        let offset: CGFloat = 16

        // 기본: 커서 오른쪽 아래
        var x = mouseLocation.x + offset
        var y = mouseLocation.y - offset - 80

        // 커서가 있는 스크린 찾기
        let currentScreen = NSScreen.screens.first { screen in
            screen.frame.contains(mouseLocation)
        } ?? NSScreen.main

        guard let screen = currentScreen else {
            panel.setFrameOrigin(NSPoint(x: x, y: y))
            return
        }

        let visibleFrame = screen.visibleFrame

        // 오른쪽 경계 초과 시 왼쪽 배치
        if x + 280 > visibleFrame.maxX {
            x = mouseLocation.x - offset - 280
        }

        // 하단 경계 초과 시 위쪽 배치
        if y < visibleFrame.minY {
            y = mouseLocation.y + offset
        }

        // 왼쪽 경계 보정
        if x < visibleFrame.minX {
            x = visibleFrame.minX + 4
        }

        // 상단 경계 보정
        if y + 300 > visibleFrame.maxY {
            y = visibleFrame.maxY - 300 - 4
        }

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func setupDismissMonitors() {
        // 바깥 클릭으로 닫기
        globalEventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            Task { @MainActor in
                self?.dismiss()
            }
        }

        // ESC 키로 닫기
        localEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: .keyDown
        ) { [weak self] event in
            if event.keyCode == 53 {
                Task { @MainActor in
                    self?.dismiss()
                }
                return nil
            }
            return event
        }
    }

    private func startAutoDismissTimer() {
        autoDismissTimer = Timer.scheduledTimer(
            withTimeInterval: 10.0,
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor in
                self?.dismiss()
            }
        }
    }
}
