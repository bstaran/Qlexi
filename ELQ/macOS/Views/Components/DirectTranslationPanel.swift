import AppKit
import SwiftUI

// MARK: - DirectTranslationPanel

class DirectTranslationPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - DirectTranslationPresentationState

internal struct DirectTranslationPresentationState {
    private var generation = 0
    internal private(set) var activeID: Int?

    internal mutating func begin() -> Int {
        generation &+= 1
        activeID = generation
        return generation
    }

    internal mutating func end() {
        activeID = nil
    }

    internal func isActive(_ presentationID: Int) -> Bool {
        activeID == presentationID
    }
}

// MARK: - DirectTranslationPinState

internal struct DirectTranslationPinState {
    internal private(set) var isPinned = false
    internal private(set) var preservesPanelPosition = false

    internal var allowsContextDismissal: Bool {
        !isPinned
    }

    internal var isMovableByWindowBackground: Bool {
        isPinned
    }

    internal mutating func setPinned(_ isPinned: Bool) {
        self.isPinned = isPinned
        if isPinned {
            preservesPanelPosition = true
        }
    }

    internal mutating func reset() {
        isPinned = false
        preservesPanelPosition = false
    }
}

// MARK: - DirectTranslationDismissPolicy

internal enum DirectTranslationDismissPolicy {
    case settings(DirectTranslationQuickAccessSettings)
    case manualUntilFocusChanges

    internal var allowsPin: Bool {
        switch self {
        case .settings:
            return true
        case .manualUntilFocusChanges:
            return true
        }
    }

    internal var autoDismissSettings: DirectTranslationQuickAccessSettings? {
        switch self {
        case let .settings(settings):
            return settings
        case .manualUntilFocusChanges:
            return nil
        }
    }
}

// MARK: - DirectTranslationController

@MainActor
final class DirectTranslationController {
    private var panel: DirectTranslationPanel?
    private var viewModel: DirectTranslationViewModel?
    private var globalEventMonitor: Any?
    private var localEventMonitor: Any?
    private var workspaceActivationObserver: NSObjectProtocol?
    private var autoDismissTimer: Timer?
    private var escapeHotkeyToken: TransientHotkeyToken?
    private var presentationState = DirectTranslationPresentationState()
    private var pinState = DirectTranslationPinState()
    private var activeDismissPolicy: DirectTranslationDismissPolicy?
    private var panelAnchorLocation: NSPoint?

    private var isTranslationInProgress: Bool {
        viewModel?.isLoading == true || viewModel?.isStreaming == true
    }

    // MARK: - Public Methods

    func show(
        text: String,
        dismissPolicy: DirectTranslationDismissPolicy,
        expandToMain: (() -> Void)?
    ) {
        dismiss()
        let presentationID = presentationState.begin()
        pinState.reset()
        activeDismissPolicy = dismissPolicy
        panelAnchorLocation = NSEvent.mouseLocation

        let vm = DirectTranslationViewModel()
        viewModel = vm

        let panel = createPanel(
            viewModel: vm,
            dismissPolicy: dismissPolicy,
            presentationID: presentationID,
            expandToMain: expandToMain
        )
        self.panel = panel

        escapeHotkeyToken = HotkeyService.shared.registerTransientEscape { [weak self] in
            guard let self,
                  self.presentationState.isActive(presentationID) else { return }
            self.dismiss()
        }

        positionNearCursor(panel)
        panel.orderFrontRegardless()

        setupDismissMonitors(presentationID: presentationID)

        vm.translate(text: text)
        startAutoDismissTimer(
            dismissPolicy: dismissPolicy,
            presentationID: presentationID
        )
    }

    func dismiss() {
        presentationState.end()
        if let escapeHotkeyToken {
            HotkeyService.shared.unregisterTransientEscape(escapeHotkeyToken)
            self.escapeHotkeyToken = nil
        }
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
        if let observer = workspaceActivationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            workspaceActivationObserver = nil
        }

        viewModel?.cancelRequest()
        viewModel = nil

        panel?.orderOut(nil)
        panel = nil
        panelAnchorLocation = nil
        pinState.reset()
        activeDismissPolicy = nil
    }

    // MARK: - Private Methods

    private func createPanel(
        viewModel: DirectTranslationViewModel,
        dismissPolicy: DirectTranslationDismissPolicy,
        presentationID: Int,
        expandToMain: (() -> Void)?
    ) -> DirectTranslationPanel {
        let panel = DirectTranslationPanel(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: DirectTranslationLayout.width,
                height: DirectTranslationLayout.minimumHeight
            ),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovable = true
        panel.isMovableByWindowBackground = false

        let contentView = DirectTranslationView(
            viewModel: viewModel,
            allowsPin: dismissPolicy.allowsPin,
            onDismiss: { [weak self] in
                guard let self, self.presentationState.isActive(presentationID) else { return }
                self.dismiss()
            },
            onPinChange: { [weak self] isPinned in
                guard let self,
                      self.presentationState.isActive(presentationID) else { return }
                self.setPinned(isPinned, presentationID: presentationID)
            },
            onExpand: { [weak self] in
                guard let self,
                      self.presentationState.isActive(presentationID) else { return }
                self.dismiss()
                expandToMain?()
            },
            onContentSizeChange: { [weak self, weak panel] size in
                guard let self,
                      self.presentationState.isActive(presentationID),
                      let panel else { return }
                self.updatePanelFrame(
                    panel,
                    measuredPanelHeight: size.height
                )
            }
        )
        .withTheme()

        panel.contentViewController = NSHostingController(rootView: contentView)

        return panel
    }

    private func positionNearCursor(_ panel: DirectTranslationPanel) {
        if panelAnchorLocation == nil {
            panelAnchorLocation = NSEvent.mouseLocation
        }
        updatePanelFrame(
            panel,
            measuredPanelHeight: panel.frame.height
        )
    }

    private func updatePanelFrame(
        _ panel: DirectTranslationPanel,
        measuredPanelHeight: CGFloat
    ) {
        guard let anchorLocation = panelAnchorLocation else { return }

        let currentScreen = if pinState.preservesPanelPosition {
            positionedScreen(for: panel)
        } else {
            NSScreen.screens.first { screen in
                screen.frame.contains(anchorLocation)
            } ?? NSScreen.main
        }

        guard let visibleFrame = currentScreen?.visibleFrame else {
            let height = DirectTranslationPanelLayout.resolvedPanelHeight(
                for: measuredPanelHeight
            )
            panel.setContentSize(
                CGSize(width: DirectTranslationLayout.width, height: height)
            )
            return
        }

        let frame = if pinState.preservesPanelPosition {
            DirectTranslationPanelLayout.pinnedFrame(
                currentFrame: panel.frame,
                measuredPanelHeight: measuredPanelHeight,
                visibleFrame: visibleFrame
            )
        } else {
            DirectTranslationPanelLayout.frame(
                cursorLocation: anchorLocation,
                measuredPanelHeight: measuredPanelHeight,
                visibleFrame: visibleFrame
            )
        }
        guard panel.frame != frame else { return }
        panel.setFrame(frame, display: true)
    }

    private func positionedScreen(for panel: DirectTranslationPanel) -> NSScreen? {
        if let screen = panel.screen {
            return screen
        }

        let intersectingScreen = NSScreen.screens
            .map { screen -> (screen: NSScreen, area: CGFloat) in
                let intersection = screen.frame.intersection(panel.frame)
                return (
                    screen: screen,
                    area: intersection.width * intersection.height
                )
            }
            .filter { $0.area > 0 }
            .max { $0.area < $1.area }?.screen

        return intersectingScreen ?? NSScreen.main
    }

    private func setupDismissMonitors(presentationID: Int) {
        // 다른 앱 사용 중 발생한 바깥 클릭 처리
        globalEventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.presentationState.isActive(presentationID) else { return }
                guard self.pinState.allowsContextDismissal else { return }
                self.dismiss()
            }
        }

        // 같은 앱 안에서 발생한 바깥 클릭과 ESC 처리
        localEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .keyDown]
        ) { [weak self] event in
            if event.type == .keyDown && event.keyCode == 53 {
                Task { @MainActor [weak self] in
                    guard let self,
                          self.presentationState.isActive(presentationID) else { return }
                    self.dismiss()
                }
                return nil
            }
            if event.type == .leftMouseDown || event.type == .rightMouseDown {
                let screenPoint = event.window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation
                Task { @MainActor [weak self] in
                    guard let self,
                          self.presentationState.isActive(presentationID),
                          self.pinState.allowsContextDismissal,
                          self.isScreenPointOutsidePanel(screenPoint) else { return }
                    self.dismiss()
                }
            }
            return event
        }

        workspaceActivationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self,
                      self.presentationState.isActive(presentationID),
                      self.pinState.allowsContextDismissal else { return }
                self.dismiss()
            }
        }
    }

    private func isScreenPointOutsidePanel(_ screenPoint: NSPoint) -> Bool {
        guard let panel else { return false }
        return !panel.frame.contains(screenPoint)
    }

    private func setPinned(_ isPinned: Bool, presentationID: Int) {
        guard presentationState.isActive(presentationID) else { return }
        pinState.setPinned(isPinned)
        panel?.isMovableByWindowBackground = pinState.isMovableByWindowBackground

        autoDismissTimer?.invalidate()
        autoDismissTimer = nil

        guard pinState.allowsContextDismissal else { return }
        guard let activeDismissPolicy else { return }
        startAutoDismissTimer(
            dismissPolicy: activeDismissPolicy,
            presentationID: presentationID
        )
    }

    private func startAutoDismissTimer(
        dismissPolicy: DirectTranslationDismissPolicy,
        presentationID: Int
    ) {
        guard presentationState.isActive(presentationID) else { return }
        autoDismissTimer?.invalidate()
        autoDismissTimer = nil

        guard pinState.allowsContextDismissal else { return }
        guard let settings = dismissPolicy.autoDismissSettings else { return }
        guard settings.autoDismissEnabled else { return }

        autoDismissTimer = Timer.scheduledTimer(
            withTimeInterval: settings.autoDismissDelay,
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self,
                      self.presentationState.isActive(presentationID),
                      self.pinState.allowsContextDismissal else { return }
                guard !self.isTranslationInProgress else {
                    guard self.presentationState.isActive(presentationID) else { return }
                    self.startAutoDismissTimer(
                        dismissPolicy: dismissPolicy,
                        presentationID: presentationID
                    )
                    return
                }
                guard self.presentationState.isActive(presentationID) else { return }
                self.dismiss()
            }
        }
    }
}
