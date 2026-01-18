//
//  TextSelectionService.swift
//  ELQ
//

import AppKit
import ApplicationServices

// MARK: - Text Selection Error

enum TextSelectionError: LocalizedError {
    case accessibilityNotEnabled
    case noFocusedElement
    case noSelectedText
    case clipboardFailed
    case timeout
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .accessibilityNotEnabled:
            return "접근성 권한이 필요합니다. 시스템 환경설정 > 개인정보 보호 및 보안 > 접근성에서 이 앱을 허용해주세요."
        case .noFocusedElement:
            return "포커스된 요소를 찾을 수 없습니다."
        case .noSelectedText:
            return "선택된 텍스트가 없습니다."
        case .clipboardFailed:
            return "클립보드에서 텍스트를 가져오는데 실패했습니다."
        case .timeout:
            return "작업 시간이 초과되었습니다."
        case .unknown(let error):
            return "알 수 없는 오류: \(error.localizedDescription)"
        }
    }
}

// MARK: - Text Selection Service

actor TextSelectionService {

    static let shared = TextSelectionService()

    private init() {}

    // MARK: - Public Methods

    /// 현재 선택된 텍스트를 가져옵니다.
    /// Accessibility API를 먼저 시도하고, 실패하면 클립보드 fallback을 사용합니다.
    func getSelectedText() async throws -> String {
        // 접근성 권한 확인
        guard isAccessibilityEnabled() else {
            requestAccessibilityPermission()
            throw TextSelectionError.accessibilityNotEnabled
        }

        // Accessibility API로 시도
        if let text = try? await getSelectedTextViaAccessibility() {
            return text
        }

        // Fallback: 클립보드 방식
        return try await getSelectedTextViaClipboard()
    }

    /// 접근성 권한이 활성화되어 있는지 확인합니다.
    func isAccessibilityEnabled() -> Bool {
        return AXIsProcessTrusted()
    }

    /// 접근성 권한 요청 다이얼로그를 표시합니다.
    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    // MARK: - Accessibility API Method

    private func getSelectedTextViaAccessibility() async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                do {
                    let text = try self.fetchSelectedTextFromFocusedApp()
                    continuation.resume(returning: text)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func fetchSelectedTextFromFocusedApp() throws -> String {
        // 현재 포커스된 앱 가져오기
        guard let frontApp = NSWorkspace.shared.frontmostApplication,
              let pid = frontApp.processIdentifier as pid_t? else {
            throw TextSelectionError.noFocusedElement
        }

        let appElement = AXUIElementCreateApplication(pid)

        // 포커스된 UI 요소 가져오기
        var focusedElement: CFTypeRef?
        let focusResult = AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedUIElementAttribute as CFString,
            &focusedElement
        )

        guard focusResult == .success,
              let element = focusedElement else {
            throw TextSelectionError.noFocusedElement
        }

        let axElement = element as! AXUIElement

        // 선택된 텍스트 가져오기
        var selectedText: CFTypeRef?
        let textResult = AXUIElementCopyAttributeValue(
            axElement,
            kAXSelectedTextAttribute as CFString,
            &selectedText
        )

        guard textResult == .success,
              let text = selectedText as? String,
              !text.isEmpty else {
            throw TextSelectionError.noSelectedText
        }

        return text
    }

    // MARK: - Clipboard Fallback Method

    private func getSelectedTextViaClipboard() async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                // 기존 클립보드 내용 백업
                let pasteboard = NSPasteboard.general
                let previousContents = pasteboard.string(forType: .string)
                let previousChangeCount = pasteboard.changeCount

                // 클립보드 초기화
                pasteboard.clearContents()

                // Command+C 시뮬레이션
                self.simulateCopyCommand()

                // 클립보드 변경 대기 (최대 500ms)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    let newChangeCount = pasteboard.changeCount

                    defer {
                        // 클립보드 복원 (선택된 텍스트가 없었던 경우)
                        if newChangeCount == previousChangeCount, let previous = previousContents {
                            pasteboard.clearContents()
                            pasteboard.setString(previous, forType: .string)
                        }
                    }

                    guard newChangeCount != previousChangeCount else {
                        continuation.resume(throwing: TextSelectionError.noSelectedText)
                        return
                    }

                    guard let copiedText = pasteboard.string(forType: .string),
                          !copiedText.isEmpty else {
                        continuation.resume(throwing: TextSelectionError.clipboardFailed)
                        return
                    }

                    // 원래 클립보드 내용 복원
                    if let previous = previousContents {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            pasteboard.clearContents()
                            pasteboard.setString(previous, forType: .string)
                        }
                    }

                    continuation.resume(returning: copiedText)
                }
            }
        }
    }

    private func simulateCopyCommand() {
        let source = CGEventSource(stateID: .hidSystemState)

        // Command 키 다운
        let cmdDown = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: true)
        cmdDown?.flags = .maskCommand

        // C 키 다운
        let cDown = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: true)
        cDown?.flags = .maskCommand

        // C 키 업
        let cUp = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: false)
        cUp?.flags = .maskCommand

        // Command 키 업
        let cmdUp = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: false)

        // 이벤트 전송
        let location = CGEventTapLocation.cghidEventTap
        cmdDown?.post(tap: location)
        cDown?.post(tap: location)
        cUp?.post(tap: location)
        cmdUp?.post(tap: location)
    }
}

// MARK: - Convenience Extension

extension TextSelectionService {

    /// 선택된 텍스트가 있는지 빠르게 확인합니다.
    func hasSelectedText() async -> Bool {
        guard isAccessibilityEnabled() else { return false }

        do {
            let text = try await getSelectedText()
            return !text.isEmpty
        } catch {
            return false
        }
    }

    /// 접근성 권한 상태를 확인하고 필요시 권한 요청 안내를 표시합니다.
    func checkAccessibilityWithAlert() -> Bool {
        if isAccessibilityEnabled() {
            return true
        }

        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "접근성 권한 필요"
            alert.informativeText = """
            선택된 텍스트를 가져오려면 접근성 권한이 필요합니다.

            시스템 환경설정 > 개인정보 보호 및 보안 > 접근성에서 ELQ를 허용해주세요.
            """
            alert.alertStyle = .warning
            alert.addButton(withTitle: "시스템 환경설정 열기")
            alert.addButton(withTitle: "취소")

            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                self.openAccessibilityPreferences()
            }
        }

        return false
    }

    /// 시스템 환경설정의 접근성 설정을 엽니다.
    func openAccessibilityPreferences() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
