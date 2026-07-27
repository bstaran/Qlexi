import Cocoa
import SwiftUI

// MARK: - Hotkey Setup & Global Hotkey Actions

extension AppDelegate {
    // MARK: - Hotkey Setup

    func setupHotkey() {
        let hotkeyService = HotkeyService.shared

        // ELQ 활성화 (메인 윈도우 토글)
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
                selectionService.requestAccessibilityPermission()
                return
            }

            do {
                let selectedText = try await selectionService.getSelectedText()
                await MainActor.run {
                    self.showDirectTranslation(text: selectedText)
                }
            } catch {
                // 선택 실패 시 메인 창을 열지 않는다. Quick Access는 showDirectTranslation 경로만 쓴다.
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
        let outcome = await OCRTranslationPipeline.shared.recognizeRegion(
            rect: rect,
            displayID: displayID,
            languages: session.visionLanguages
        )
        switch outcome {
        case .recognized(let text):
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
            return
        case .permissionDenied:
            showErrorAlert(
                message: "화면 캡처 권한이 필요합니다. 시스템 환경설정 > 개인 정보 보호 > 화면 기록에서 ELQ를 허용해주세요."
            )
        case .invalidRect:
            showErrorAlert(message: "캡처 영역이 유효하지 않습니다.")
        case .failed(let message):
            showErrorAlert(message: "OCR 처리 중 오류: \(message)")
        }
    }

    func showErrorAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "OCR 오류"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "확인")
        alert.runModal()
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
            ocrCaptureContext: ocrCaptureContext
        ) { [weak self] session in
            self?.openMainWindowWithSession(session)
        }
    }

    func openMainWindowWithText(_ text: String) {
        mainWindowHost.openTranslate(text: text)
    }

    func openMainWindowWithSession(_ session: TranslationSession) {
        mainWindowHost.openCompletedSession(session)
    }
}
