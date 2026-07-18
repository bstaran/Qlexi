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

        // 히스토리 패널 토글
        hotkeyService.onShowHistory = { [weak self] in
            self?.openMainWindow()
            self?.mainWindowCoordinator.requestSwitchTab(.history)
        }

        // 소스/타겟 언어 교환
        hotkeyService.onSwapLanguages = { [weak self] in
            guard self != nil else { return }
            let primary = UserDefaults.standard.string(forKey: "directPrimaryLanguage") ?? "ko"
            let secondary = UserDefaults.standard.string(forKey: "directSecondaryLanguage") ?? "en"
            UserDefaults.standard.set(secondary, forKey: "directPrimaryLanguage")
            UserDefaults.standard.set(primary, forKey: "directSecondaryLanguage")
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
                await MainActor.run {
                    self.openMainWindow()
                }
                return
            }

            do {
                let selectedText = try await selectionService.getSelectedText()
                await MainActor.run {
                    self.showDirectTranslation(text: selectedText)
                }
            } catch {
                await MainActor.run {
                    self.openMainWindow()
                }
            }
        }
    }

    func captureScreenForOCR() {
        // 메인 윈도우 열지 않고 바로 캡처 시작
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
                await self.performOCRAndShowResult(rect: result.rect, displayID: result.displayID)
            }
        }
    }

    @MainActor
    func performOCRAndShowResult(rect: CGRect, displayID: CGDirectDisplayID) async {
        do {
            let recognizedText = try await Task.detached(priority: .userInitiated) { () async throws -> String in
                let captureService = ScreenCaptureService.shared

                let hasPermission = await captureService.checkPermission()
                if !hasPermission {
                    _ = try await captureService.requestPermission()
                }

                let cgImage = try await captureService.captureRegion(rect, displayID: displayID)
                let ocrService = OCRService.korean
                return try await ocrService.quickRecognize(from: cgImage)
            }.value

            // 결과 처리
            guard !recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                // 텍스트가 없으면 창을 열지 않음
                return
            }

            // 인식된 텍스트로 HUD 번역 표시
            showDirectTranslation(text: recognizedText)
        } catch ScreenCaptureService.ScreenCaptureError.permissionDenied {
            // 권한 오류 시 알림 표시
            showErrorAlert(
                message: "화면 캡처 권한이 필요합니다. 시스템 환경설정 > 개인 정보 보호 > 화면 기록에서 ELQ를 허용해주세요."
            )
        } catch ScreenCaptureService.ScreenCaptureError.invalidRect {
            showErrorAlert(message: "캡처 영역이 유효하지 않습니다.")
        } catch OCRError.noTextFound {
            // 텍스트를 찾지 못하면 조용히 무시
            return
        } catch {
            showErrorAlert(message: "OCR 처리 중 오류: \(error.localizedDescription)")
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

    func showDirectTranslation(text: String) {
        showDirectTranslation(text: text, dismissPolicy: .settings(DirectTranslationQuickAccessSettings()))
    }

    func showDirectTranslation(text: String, dismissPolicy: DirectTranslationDismissPolicy) {
        let settings = DirectTranslationQuickAccessSettings()

        switch settings.displayMode {
        case .floatingHUD:
            showDirectTranslationHUD(text: text, dismissPolicy: dismissPolicy)
        case .mainWindow:
            openMainWindowWithText(text)
        }
    }

    private func showDirectTranslationHUD(text: String, dismissPolicy: DirectTranslationDismissPolicy) {
        if directTranslationController == nil {
            directTranslationController = DirectTranslationController()
        }
        directTranslationController?.show(text: text, dismissPolicy: dismissPolicy) { [weak self] in
            self?.openMainWindowWithText(text)
        }
    }

    func openMainWindowWithText(_ text: String) {
        if mainWindow == nil {
            mainWindow = makeMainWindow()
        }

        mainWindowCoordinator.requestTranslate(text: text)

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
}
