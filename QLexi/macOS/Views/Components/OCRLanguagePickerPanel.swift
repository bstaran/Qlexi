import AppKit
import SwiftUI

// MARK: - OCRLanguagePickerPanel

final class OCRLanguagePickerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - OCRLanguagePickerController

@MainActor
final class OCRLanguagePickerController {
    private var panel: OCRLanguagePickerPanel?
    private var escapeHotkeyToken: TransientHotkeyToken?
    private var localEventMonitor: Any?
    private var onContinue: ((OCRTranslationSessionLanguages) -> Void)?
    private var onCancel: (() -> Void)?

    // MARK: - Public Methods

    func present(
        initial: OCRTranslationSessionLanguages,
        mode: OCRLanguagePickerMode = .configure,
        onContinue: @escaping (OCRTranslationSessionLanguages) -> Void,
        onCancel: (() -> Void)? = nil
    ) {
        dismiss()

        self.onContinue = onContinue
        self.onCancel = onCancel

        let panel = createPanel(initial: initial, mode: mode)
        self.panel = panel

        escapeHotkeyToken = HotkeyService.shared.registerTransientEscape { [weak self] in
            self?.handleCancel()
        }

        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 {
                Task { @MainActor [weak self] in
                    self?.handleCancel()
                }
                return nil
            }
            return event
        }

        positionCentered(panel)
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func dismiss() {
        if let escapeHotkeyToken {
            HotkeyService.shared.unregisterTransientEscape(escapeHotkeyToken)
            self.escapeHotkeyToken = nil
        }
        if let localEventMonitor {
            NSEvent.removeMonitor(localEventMonitor)
            self.localEventMonitor = nil
        }

        panel?.orderOut(nil)
        panel = nil
        onContinue = nil
        onCancel = nil
    }

    // MARK: - Private Methods

    private func createPanel(
        initial: OCRTranslationSessionLanguages,
        mode: OCRLanguagePickerMode
    ) -> OCRLanguagePickerPanel {
        let fallbackSize = FloatingSurfaceMetrics.panelSize(
            forContentSize: CGSize(width: AppLayout.hudWidth, height: 220)
        )
        let panel = OCRLanguagePickerPanel(
            contentRect: NSRect(origin: .zero, size: fallbackSize),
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
        panel.isMovable = true
        panel.isMovableByWindowBackground = true

        let contentView = OCRLanguagePickerView(
            initial: initial,
            mode: mode,
            onContinue: { [weak self] session in
                self?.handleContinue(session)
            },
            onCancel: { [weak self] in
                self?.handleCancel()
            }
        )
        .withTheme()

        panel.contentViewController = FloatingSurfaceHostingController(rootView: contentView)
        panel.setContentSize(
            panel.contentViewController?.view.fittingSize ?? fallbackSize
        )

        return panel
    }

    private func positionCentered(_ panel: OCRLanguagePickerPanel) {
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouseLocation) } ?? NSScreen.main
        guard let visibleFrame = screen?.visibleFrame else {
            panel.center()
            return
        }

        let contentSize = FloatingSurfaceMetrics.contentFrame(forPanelFrame: panel.frame).size
        let contentFrame = CGRect(
            x: visibleFrame.midX - contentSize.width / 2,
            y: visibleFrame.midY - contentSize.height / 2,
            width: contentSize.width,
            height: contentSize.height
        )
        panel.setFrameOrigin(FloatingSurfaceMetrics.panelFrame(forContentFrame: contentFrame).origin)
    }

    private func handleContinue(_ session: OCRTranslationSessionLanguages) {
        let continueHandler = onContinue
        dismiss()
        continueHandler?(session)
    }

    private func handleCancel() {
        let cancelHandler = onCancel
        dismiss()
        cancelHandler?()
    }
}
