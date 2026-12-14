//
//  DirectTranslationController.swift
//  QLexi
//

import AppKit
import SwiftUI

// MARK: - DirectTranslationController

@MainActor
final class DirectTranslationController {
    private var panel: DirectTranslationPanel?
    /// MeaningWindow extension과 공유. 단어 창 중개 로직은 +MeaningWindow.swift 참조.
    internal var viewModel: DirectTranslationViewModel?
    private var globalEventMonitor: Any?
    private var localEventMonitor: Any?
    private var workspaceActivationObserver: NSObjectProtocol?
    private var autoDismissTimer: Timer?
    private var escapeHotkeyToken: TransientHotkeyToken?
    private var session = HUDPresentationSession()
    private var panelAnchorLocation: NSPoint?
    /// 단어 뜻 플로팅 창 컨트롤러 (HUD 세션과 동반 닫힘)
    internal let meaningWindowController = WordMeaningWindowController()
    internal var openVocabularyHandler: ((String) -> Void)?
    /// 저장 피드백 표시 후 창을 닫기 위한 타이머 Task
    internal var meaningAutoCloseTask: Task<Void, Never>?

    private var isTranslationInProgress: Bool {
        viewModel?.isLoading == true || viewModel?.isStreaming == true
    }

    private var isWordPanelActive: Bool {
        viewModel?.isWordPanelActive == true
    }

    // MARK: - Public Methods

    func show(
        text: String,
        dismissPolicy: DirectTranslationDismissPolicy,
        sourceLanguage: String? = nil,
        targetLanguage: String? = nil,
        purpose: AIUsagePurpose = .generalTranslation,
        ocrCaptureContext: OCRCaptureContext? = nil,
        vocabularyViewModel: VocabularyViewModel? = nil,
        expandToMain: ((TranslationSession) -> Void)?,
        openVocabulary: ((String) -> Void)? = nil
    ) {
        dismiss()
        let presentationID = session.begin(policy: dismissPolicy)
        panelAnchorLocation = NSEvent.mouseLocation
        openVocabularyHandler = openVocabulary

        let vm = DirectTranslationViewModel(
            purpose: purpose,
            vocabularyViewModel: vocabularyViewModel
        )
        // 저장된 단어 밑줄 표시를 위해 최신 단어장 목록을 로드한다.
        Task { [weak vm] in
            await vm?.vocabularyViewModel.loadWords()
        }
        if let ocrCaptureContext {
            vm.attachOCRCaptureContext(ocrCaptureContext)
            vm.ocrRegionRecognizer = Self.makeOCRRegionRecognizer()
        }
        viewModel = vm

        let panel = createPanel(
            viewModel: vm,
            dismissPolicy: dismissPolicy,
            presentationID: presentationID,
            expandToMain: expandToMain,
            openVocabulary: openVocabulary
        )
        self.panel = panel

        escapeHotkeyToken = HotkeyService.shared.registerTransientEscape { [weak self] in
            guard let self,
                  self.session.isActive(presentationID) else { return }
            self.dismiss()
        }

        positionNearCursor(panel)
        panel.orderFrontRegardless()

        setupDismissMonitors(presentationID: presentationID)

        vm.translate(
            text: text,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )
        startAutoDismissTimer(presentationID: presentationID)
    }

    func dismiss() {
        session.end()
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

        meaningAutoCloseTask?.cancel()
        meaningAutoCloseTask = nil
        meaningWindowController.dismiss()
        openVocabularyHandler = nil

        viewModel?.cancelRequest()
        viewModel = nil

        panel?.orderOut(nil)
        panel = nil
        panelAnchorLocation = nil
    }

    // MARK: - Private Methods

    nonisolated private static func makeOCRRegionRecognizer() -> (OCRCaptureContext) async -> Result<String, Error> {
        { context in
            let outcome = await OCRTranslationPipeline.shared.recognizeRegion(
                rect: context.rect,
                displayID: context.displayID,
                languages: context.visionLanguages
            )
            switch outcome {
            case .recognized(let recognizedText):
                return .success(recognizedText)
            case .ignoredEmptyOrNoText:
                return .failure(OCRError.noTextFound)
            case .permissionDenied:
                return .failure(
                    captureError(
                        code: 1,
                        message: "화면 캡처 권한이 필요합니다. 시스템 환경설정 > 개인 정보 보호 > 화면 기록에서 Qlexi를 허용해주세요."
                    )
                )
            case .invalidRect:
                return .failure(captureError(code: 2, message: "캡처 영역이 유효하지 않습니다."))
            case .failed(let message):
                return .failure(captureError(code: 3, message: message))
            }
        }
    }

    nonisolated private static func captureError(code: Int, message: String) -> NSError {
        NSError(
            domain: "QLexi.OCRCapture",
            code: code,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }

    private func createPanel(
        viewModel: DirectTranslationViewModel,
        dismissPolicy: DirectTranslationDismissPolicy,
        presentationID: Int,
        expandToMain: ((TranslationSession) -> Void)?,
        openVocabulary: ((String) -> Void)?
    ) -> DirectTranslationPanel {
        let panel = makeBasePanel()

        let contentView = makeHUDContentView(
            viewModel: viewModel,
            dismissPolicy: dismissPolicy,
            presentationID: presentationID,
            expandToMain: expandToMain,
            openVocabulary: openVocabulary,
            panel: panel
        )
        panel.contentViewController = NSHostingController(rootView: contentView)

        return panel
    }

    private func makeBasePanel() -> DirectTranslationPanel {
        let initialSize = FloatingSurfaceMetrics.panelSize(
            forContentSize: CGSize(
                width: DirectTranslationLayout.width,
                height: DirectTranslationLayout.minimumHeight
            )
        )
        let panel = DirectTranslationPanel(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: initialSize.width,
                height: initialSize.height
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

        return panel
    }

    private func makeHUDContentView(
        viewModel: DirectTranslationViewModel,
        dismissPolicy: DirectTranslationDismissPolicy,
        presentationID: Int,
        expandToMain: ((TranslationSession) -> Void)?,
        openVocabulary: ((String) -> Void)?,
        panel: DirectTranslationPanel
    ) -> some View {
        DirectTranslationView(
            viewModel: viewModel,
            allowsPin: dismissPolicy.allowsPin,
            onDismiss: { [weak self] in
                guard let self, self.session.isActive(presentationID) else { return }
                self.dismiss()
            },
            onPinChange: { [weak self] isPinned in
                guard let self,
                      self.session.isActive(presentationID) else { return }
                self.setPinned(isPinned, presentationID: presentationID)
            },
            onExpand: { [weak self] in
                guard let self,
                      self.session.isActive(presentationID),
                      let completedSession = viewModel.completedSession else { return }
                self.dismiss()
                expandToMain?(completedSession)
            },
            onOpenVocabulary: { [weak self] word in
                guard let self,
                      self.session.isActive(presentationID) else { return }
                self.dismiss()
                openVocabulary?(word)
            },
            onWordTap: { [weak self] word in
                guard let self,
                      self.session.isActive(presentationID) else { return }
                self.handleWordTap(word)
            },
            onOriginalTextVisibilityChange: { [weak self] isExpanded in
                guard let self,
                      self.session.isActive(presentationID) else { return }
                self.handleOriginalTextVisibilityChange(isExpanded, presentationID: presentationID)
            },
            onContentSizeChange: { [weak self, weak panel] size in
                guard let self,
                      self.session.isActive(presentationID),
                      let panel else { return }
                self.updatePanelFrame(
                    panel,
                    measuredPanelHeight: size.height
                )
            }
        )
        .withTheme()
    }

    // MARK: - Word Meaning Floating Window
    /// 단어 클릭 중개 로직은 DirectTranslationController+MeaningWindow.swift 참조.

    private func positionNearCursor(_ panel: DirectTranslationPanel) {
        if panelAnchorLocation == nil {
            panelAnchorLocation = NSEvent.mouseLocation
        }
        let contentHeight = FloatingSurfaceMetrics.contentFrame(forPanelFrame: panel.frame).height
        updatePanelFrame(
            panel,
            measuredPanelHeight: contentHeight
        )
    }

    private func updatePanelFrame(
        _ panel: DirectTranslationPanel,
        measuredPanelHeight: CGFloat
    ) {
        guard let anchorLocation = panelAnchorLocation else { return }

        let currentScreen = if session.preservesPanelPosition {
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
                FloatingSurfaceMetrics.panelSize(
                    forContentSize: CGSize(width: DirectTranslationLayout.width, height: height)
                )
            )
            return
        }

        let contentFrame = if session.preservesPanelPosition {
            DirectTranslationPanelLayout.pinnedFrame(
                currentFrame: FloatingSurfaceMetrics.contentFrame(forPanelFrame: panel.frame),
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
        let frame = FloatingSurfaceMetrics.panelFrame(forContentFrame: contentFrame)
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
                guard let self, self.session.isActive(presentationID) else { return }
                guard self.session.allowsContextDismissal else { return }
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
                          self.session.isActive(presentationID) else { return }
                    self.dismiss()
                }
                return nil
            }
            if event.type == .leftMouseDown || event.type == .rightMouseDown {
                let screenPoint = event.window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation
                Task { @MainActor [weak self] in
                    guard let self,
                          self.session.isActive(presentationID),
                          self.session.allowsContextDismissal,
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
                      self.session.isActive(presentationID),
                      self.session.allowsContextDismissal else { return }
                self.dismiss()
            }
        }
    }

    private func isScreenPointOutsidePanel(_ screenPoint: NSPoint) -> Bool {
        guard let panel else { return false }
        // 뜻 플로팅 창 위 클릭은 HUD 내부 취급으로, HUD가 닫히지 않게 한다.
        let insideMeaningWindow = meaningWindowController.contains(screenPoint: screenPoint)
        return !panel.frame.contains(screenPoint) && !insideMeaningWindow
    }

    private func handleOriginalTextVisibilityChange(_ isExpanded: Bool, presentationID: Int) {
        guard session.isActive(presentationID) else { return }

        if isExpanded {
            startAutoDismissTimer(presentationID: presentationID)
        } else {
            dismissMeaningWindow()
        }
    }

    private func setPinned(_ isPinned: Bool, presentationID: Int) {
        guard session.isActive(presentationID) else { return }
        session.setPinned(isPinned)
        panel?.isMovableByWindowBackground = session.isMovableByWindowBackground

        autoDismissTimer?.invalidate()
        autoDismissTimer = nil

        guard session.allowsContextDismissal else { return }
        startAutoDismissTimer(presentationID: presentationID)
    }

    private func startAutoDismissTimer(presentationID: Int) {
        guard session.isActive(presentationID) else { return }
        autoDismissTimer?.invalidate()
        autoDismissTimer = nil

        guard let delay = session.autoDismissDelayIfNeeded() else { return }

        autoDismissTimer = Timer.scheduledTimer(
            withTimeInterval: delay,
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch self.session.decideAutoDismissTick(
                    presentationID: presentationID,
                    isTranslationInProgress: self.isTranslationInProgress,
                    isWordPanelActive: self.isWordPanelActive
                ) {
                case .dismiss:
                    self.dismiss()
                case .reschedule:
                    self.startAutoDismissTimer(presentationID: presentationID)
                case .ignore:
                    return
                }
            }
        }
    }
}
