//
//  TextSelectionService.swift
//  ELQ
//

import AppKit
import ApplicationServices

// MARK: - Text Selection Error

internal enum TextSelectionError: LocalizedError {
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

    private struct ClipboardSnapshot: Sendable {
        let previousContents: String?
        let previousChangeCount: Int
    }

    private enum PasteboardPollResult: Sendable {
        case pending
        case copied(String)
        case failed
    }

    // MARK: - Public Methods

    /// 현재 선택된 텍스트를 가져옵니다.
    /// Accessibility API를 먼저 시도하고, 실패하면 클립보드 fallback을 사용합니다.
    internal func getSelectedText() async throws -> String {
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
    nonisolated internal func isAccessibilityEnabled() -> Bool {
        return AXIsProcessTrusted()
    }

    /// 접근성 권한 요청 다이얼로그를 표시합니다.
    nonisolated internal func requestAccessibilityPermission() {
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

    private nonisolated func fetchSelectedTextFromFocusedApp() throws -> String {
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

        guard CFGetTypeID(element) == AXUIElementGetTypeID() else {
            throw TextSelectionError.noFocusedElement
        }
        let axElement = unsafeBitCast(element, to: AXUIElement.self)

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
        let snapshot = await MainActor.run { () -> ClipboardSnapshot in
            let pasteboard = NSPasteboard.general
            let previousContents = pasteboard.string(forType: .string)
            let previousChangeCount = pasteboard.changeCount
            self.simulateCopyCommand()
            return ClipboardSnapshot(
                previousContents: previousContents,
                previousChangeCount: previousChangeCount
            )
        }

        return try await withTaskCancellationHandler {
            let deadline = ContinuousClock.now + .milliseconds(800)

            while ContinuousClock.now < deadline {
                try Task.checkCancellation()

                let pollResult = await MainActor.run { () -> PasteboardPollResult in
                    let pasteboard = NSPasteboard.general
                    guard pasteboard.changeCount != snapshot.previousChangeCount else {
                        return .pending
                    }
                    guard let copiedText = pasteboard.string(forType: .string),
                          !copiedText.isEmpty else {
                        return .failed
                    }
                    return .copied(copiedText)
                }

                switch pollResult {
                case .pending:
                    try await Task.sleep(for: .milliseconds(50))
                case .failed:
                    throw TextSelectionError.clipboardFailed
                case .copied(let copiedText):
                    if snapshot.previousContents != nil {
                        try await Task.sleep(for: .milliseconds(50))
                        await Self.restoreClipboardIfNeeded(snapshot.previousContents)
                    }
                    return copiedText
                }
            }

            throw TextSelectionError.noSelectedText
        } onCancel: {
            Task { @MainActor [snapshot] in
                Self.restoreClipboardIfNeeded(snapshot.previousContents)
            }
        }
    }

    @MainActor
    private static func restoreClipboardIfNeeded(_ previousContents: String?) {
        guard let previousContents else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(previousContents, forType: .string)
    }

    private nonisolated func simulateCopyCommand() {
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
    internal func hasSelectedText() async -> Bool {
        guard isAccessibilityEnabled() else { return false }

        do {
            let text = try await getSelectedText()
            return !text.isEmpty
        } catch {
            return false
        }
    }

    /// 접근성 권한 상태를 확인하고 필요시 권한 요청 안내를 표시합니다.
    internal func checkAccessibilityWithAlert() -> Bool {
        if isAccessibilityEnabled() {
            return true
        }

        requestAccessibilityPermission()

        return false
    }

    /// 시스템 환경설정의 접근성 설정을 엽니다.
    internal func openAccessibilityPreferences() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
