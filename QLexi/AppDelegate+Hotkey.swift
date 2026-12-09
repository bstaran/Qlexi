import Cocoa
import OSLog
import SwiftUI

private let hotkeyLogger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "com.AB.QLexi",
    category: "Hotkey"
)

// MARK: - Hotkey Setup & Global Hotkey Actions

extension AppDelegate {
    // MARK: - Hotkey Setup

    func setupHotkey() {
        let hotkeyService = HotkeyService.shared

        // QLexi 활성화 (메인 윈도우 토글)
        hotkeyService.onActivateApp = { [weak self] in
            self?.toggleMainWindow()
        }

        // 선택 텍스트 번역
        hotkeyService.onTranslateSelection = { [weak self] in
            self?.translateSelectedText()
        }

        // 화면 캡처 + OCR
        hotkeyService.onCaptureScreen = { [weak self] in
            self?.captureScreenForOCR()
        }

        // 화면 캡처 + OCR (Option 변형: 언어 픽커)
        hotkeyService.onCaptureScreenWithLanguagePicker = { [weak self] in
            self?.captureScreenForOCRWithLanguagePicker()
        }

        // 히스토리 패널 토글
        hotkeyService.onShowHistory = { [weak self] in
            guard let self else { return }
            _ = self.mainWindowHost.show()
            self.mainWindowCoordinator.selectTab(.history)
        }

        // 소스/타겟 언어 교환
        hotkeyService.onSwapLanguages = { [weak self] in
            guard self != nil else { return }
            TranslationPreferences().swapDirectLanguages()
        }

        // 모든 글로벌 단축키 등록
        hotkeyService.registerAllHotkeys()
    }

    // MARK: - Global Hotkey Actions

    func translateSelectedText() {
        Task { [weak self] in
            guard let self else { return }
            let selectionService = TextSelectionService.shared

            if !selectionService.isAccessibilityEnabled() {
                hotkeyLogger.warning("Accessibility permission is missing for translateSelectedText")
                await MainActor.run {
                    self.showAccessibilityPermissionAlert()
                }
                return
            }

            do {
                let selectedText = try await selectionService.getSelectedText()
                await MainActor.run {
                    self.showDirectTranslation(text: selectedText)
                }
            } catch {
                // 선택 실패 시 메인 창을 열지 않는다. Quick Access는 showDirectTranslation 경로만 쓴다.
                hotkeyLogger.warning(
                    "translateSelectedText failed: \(error.localizedDescription, privacy: .public)"
                )
                return
            }
        }
    }

    func captureScreenForOCR() {
        let session = OCRTranslationSessionLanguages.fromPreferences()
        startScreenCaptureForOCR(session: session)
    }

    func captureScreenForOCRWithLanguagePicker() {
        if ocrLanguagePickerController == nil {
            ocrLanguagePickerController = OCRLanguagePickerController()
        }
        let initial = OCRTranslationSessionLanguages.fromPreferences()
        ocrLanguagePickerController?.present(
            initial: initial,
            onContinue: { [weak self] session in
                session.persist(to: TranslationPreferences())
                self?.startScreenCaptureForOCR(session: session)
            },
            onCancel: nil
        )
    }

    private func startScreenCaptureForOCR(session: OCRTranslationSessionLanguages) {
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
                await self.performOCRAndShowResult(
                    rect: result.rect,
                    displayID: result.displayID,
                    session: session
                )
            }
        }
    }

    @MainActor
    func performOCRAndShowResult(
        rect: CGRect,
        displayID: CGDirectDisplayID,
        session: OCRTranslationSessionLanguages
    ) async {
        let result = await OCRTranslationPipeline.shared.captureAndRecognize(
            rect: rect,
            displayID: displayID,
            languages: session.visionLanguages
        )
        handleOCRCaptureResult(
            result,
            session: session,
            rect: rect,
            displayID: displayID
        )
    }

    @MainActor
    private func handleOCRCaptureResult(
        _ result: OCRCaptureResult,
        session: OCRTranslationSessionLanguages,
        rect: CGRect,
        displayID: CGDirectDisplayID
    ) {
        switch result.outcome {
        case .recognized(let text):
            clearPendingOCRRetry()
            // OCR은 세션 source/target을 반드시 전달해야 하므로 HUD로 강제한다.
            // (메인 창 경로는 언어 인자를 유실한다. 선택 텍스트는 showDirectTranslation의 displayMode를 따른다.)
            let context = OCRCaptureContext(
                rect: rect,
                displayID: displayID,
                recognitionPreset: session.recognitionPreset
            )
            showDirectTranslationHUD(
                text: text,
                dismissPolicy: .settings(DirectTranslationQuickAccessSettings()),
                sourceLanguage: session.sourceLanguage,
                targetLanguage: session.targetLanguage,
                purpose: .ocrTranslation,
                ocrCaptureContext: context
            )
        case .ignoredEmptyOrNoText:
            guard let image = result.image else {
                showErrorAlert(
                    message: "텍스트를 찾을 수 없습니다. 인식 언어가 화면 텍스트와 맞는지 확인해 주세요."
                )
                return
            }
            presentOCRLanguageRetry(
                image: image,
                session: session,
                rect: rect,
                displayID: displayID
            )
        case .permissionDenied:
            clearPendingOCRRetry()
            showErrorAlert(
                message: "화면 캡처 권한이 필요합니다. 시스템 환경설정 > 개인 정보 보호 > 화면 기록에서 Qlexi를 허용해주세요."
            )
        case .invalidRect:
            clearPendingOCRRetry()
            showErrorAlert(message: "캡처 영역이 유효하지 않습니다.")
        case .failed(let message):
            clearPendingOCRRetry()
            showErrorAlert(message: "OCR 처리 중 오류: \(message)")
        }
    }

    @MainActor
    private func presentOCRLanguageRetry(
        image: CGImage,
        session: OCRTranslationSessionLanguages,
        rect: CGRect,
        displayID: CGDirectDisplayID
    ) {
        pendingOCRRetryImage = image
        pendingOCRRetryRect = rect
        pendingOCRRetryDisplayID = displayID

        if ocrLanguagePickerController == nil {
            ocrLanguagePickerController = OCRLanguagePickerController()
        }

        ocrLanguagePickerController?.present(
            initial: session,
            mode: .retryEmptyOCR,
            onContinue: { [weak self] updatedSession in
                guard let self else { return }
                updatedSession.persist(to: TranslationPreferences())
                Task { @MainActor in
                    await self.retryOCRRecognition(session: updatedSession)
                }
            },
            onCancel: { [weak self] in
                self?.clearPendingOCRRetry()
            }
        )
    }

    @MainActor
    private func retryOCRRecognition(session: OCRTranslationSessionLanguages) async {
        guard let image = pendingOCRRetryImage,
              let rect = pendingOCRRetryRect,
              let displayID = pendingOCRRetryDisplayID else { return }

        let outcome = await OCRTranslationPipeline.shared.recognizeImage(
            image,
            languages: session.visionLanguages
        )
        handleOCRCaptureResult(
            OCRCaptureResult(outcome: outcome, image: image),
            session: session,
            rect: rect,
            displayID: displayID
        )
    }

    @MainActor
    private func clearPendingOCRRetry() {
        pendingOCRRetryImage = nil
        pendingOCRRetryRect = nil
        pendingOCRRetryDisplayID = nil
    }

    func showErrorAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "OCR 오류"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "확인")
        alert.runModal()
    }

    @MainActor
    func showAccessibilityPermissionAlert() {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = "접근성 권한 필요"
        alert.informativeText =
            "선택한 텍스트를 플로팅 창으로 번역하려면 시스템 설정 > 개인정보 보호 및 보안 > 접근성에서 Qlexi를 허용해주세요. " +
            "이미 허용되어 있다면 목록에서 Qlexi를 제거한 뒤 다시 추가해주세요."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "시스템 설정 열기")
        alert.addButton(withTitle: "닫기")

        if alert.runModal() == .alertFirstButtonReturn {
            Task {
                await TextSelectionService.shared.openAccessibilityPreferences()
            }
        }
    }

    // MARK: - Direct Translation HUD

    func showDirectTranslation(
        text: String,
        sourceLanguage: String? = nil,
        targetLanguage: String? = nil
    ) {
        showDirectTranslation(
            text: text,
            dismissPolicy: .settings(DirectTranslationQuickAccessSettings()),
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )
    }

    func showDirectTranslation(
        text: String,
        dismissPolicy: DirectTranslationDismissPolicy,
        sourceLanguage: String? = nil,
        targetLanguage: String? = nil
    ) {
        let settings = DirectTranslationQuickAccessSettings()

        switch settings.displayMode {
        case .floatingHUD:
            showDirectTranslationHUD(
                text: text,
                dismissPolicy: dismissPolicy,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage
            )
        case .mainWindow:
            openMainWindowWithText(text)
        }
    }

    func showDirectTranslationHUD(
        text: String,
        dismissPolicy: DirectTranslationDismissPolicy,
        sourceLanguage: String? = nil,
        targetLanguage: String? = nil,
        purpose: AIUsagePurpose = .generalTranslation,
        ocrCaptureContext: OCRCaptureContext? = nil
    ) {
        if directTranslationController == nil {
            directTranslationController = DirectTranslationController()
        }
        directTranslationController?.show(
            text: text,
            dismissPolicy: dismissPolicy,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            purpose: purpose,
            ocrCaptureContext: ocrCaptureContext,
            vocabularyViewModel: sharedVocabularyViewModel
        ) { [weak self] session in
            self?.openMainWindowWithSession(session)
        } openVocabulary: { [weak self] word in
            self?.openMainWindowWithVocabulary(word)
        }
    }

    func openMainWindowWithText(_ text: String) {
        mainWindowHost.openTranslate(text: text)
    }

    func openMainWindowWithSession(_ session: TranslationSession) {
        mainWindowHost.openCompletedSession(session)
    }

    /// 메인 창의 단어장 탭을 열고 해당 단어로 검색 상태를 진입합니다.
    func openMainWindowWithVocabulary(_ searchText: String) {
        sharedVocabularyViewModel.searchText = searchText
        _ = mainWindowHost.show()
        mainWindowCoordinator.selectTab(.vocabulary)
    }
}
