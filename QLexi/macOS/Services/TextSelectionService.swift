//
//  TextSelectionService.swift
//  QLexi
//

import AppKit
import ApplicationServices
import Carbon.HIToolbox
import OSLog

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

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.AB.QLexi",
        category: "TextSelection"
    )

    private init() {}

    internal struct SimulatedKeyEvent: Equatable, Sendable {
        internal let keyCode: CGKeyCode
        internal let keyDown: Bool
        internal let flags: CGEventFlags
    }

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
            Self.logger.warning("Accessibility permission is not enabled")
            requestAccessibilityPermission()
            throw TextSelectionError.accessibilityNotEnabled
        }

        // Accessibility API로 시도
        do {
            return try await getSelectedTextViaAccessibility()
        } catch {
            Self.logger.debug(
                "Accessibility lookup failed (\(error.localizedDescription, privacy: .public)); trying clipboard"
            )
        }

        // Fallback: 클립보드 방식
        do {
            return try await getSelectedTextViaClipboard()
        } catch {
            Self.logger.warning(
                "Clipboard fallback text lookup failed: \(error.localizedDescription, privacy: .public)"
            )
            throw error
        }
    }

    /// 복사 시뮬레이션(`Cmd+C`)과 충돌하는 보조 키(Shift/Option/Control)가 눌려 있는지 확인합니다.
    internal nonisolated static func hasConflictingCopyModifiers(_ flags: CGEventFlags) -> Bool {
        let conflicting: CGEventFlags = [.maskShift, .maskAlternate, .maskControl]
        return !flags.intersection(conflicting).isEmpty
    }

    /// 복사 시뮬레이션(`Cmd+C`)에 전송할 키 이벤트 시퀀스를 반환합니다.
    /// Command keyDown/keyUp을 함께 포함해 Electron, 브라우저, 터미널 등과의 호환성을 높입니다.
    internal nonisolated static func copyCommandEvents() -> [SimulatedKeyEvent] {
        [
            SimulatedKeyEvent(keyCode: CGKeyCode(kVK_Command), keyDown: true, flags: .maskCommand),
            SimulatedKeyEvent(keyCode: CGKeyCode(kVK_ANSI_C), keyDown: true, flags: .maskCommand),
            SimulatedKeyEvent(keyCode: CGKeyCode(kVK_ANSI_C), keyDown: false, flags: .maskCommand),
            SimulatedKeyEvent(keyCode: CGKeyCode(kVK_Command), keyDown: false, flags: [])
        ]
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

    // MARK: - Clipboard Fallback Method

    private func getSelectedTextViaClipboard() async throws -> String {
        let initialContext = await MainActor.run { () -> (snapshot: ClipboardSnapshot, frontmostPID: pid_t?) in
            let pasteboard = NSPasteboard.general
            let snapshot = ClipboardSnapshot(
                previousContents: pasteboard.string(forType: .string),
                previousChangeCount: pasteboard.changeCount
            )
            let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
            return (snapshot, pid)
        }

        let snapshot = initialContext.snapshot
        let frontmostPID = initialContext.frontmostPID

        return try await withTaskCancellationHandler {
            // 1순위: 전면 앱 메뉴바의 Copy(Cmd+C) 항목을 AXPress로 실행 (보조 키 충돌 및 터미널 키 차단 회피)
            if let pid = frontmostPID {
                let menuTriggered = await MainActor.run {
                    Self.triggerCopyMenuAction(for: pid)
                }
                if menuTriggered {
                    if let copiedText = try await pollCopiedText(
                        since: snapshot.previousChangeCount,
                        timeout: .milliseconds(250),
                        previousContents: snapshot.previousContents
                    ) {
                        return copiedText
                    }
                }
            }

            // 2순위: 충돌 보조 키 해제 대기 후 세션 레벨 Cmd+C 키 시퀀스 전송
            try await waitForConflictingModifiersToRelease()
            let sessionChangeCount = await MainActor.run { () -> Int in
                let count = NSPasteboard.general.changeCount
                self.simulateCopyCommand()
                return count
            }
            if let copiedText = try await pollCopiedText(
                since: sessionChangeCount,
                timeout: .milliseconds(350),
                previousContents: snapshot.previousContents
            ) {
                return copiedText
            }

            // 3순위: 커스텀 터미널 렌더러 호환용 타겟 PID 직접 Cmd+C 키스트로크 전송
            if let pid = frontmostPID {
                let directChangeCount = await MainActor.run { () -> Int in
                    let count = NSPasteboard.general.changeCount
                    self.simulateDirectCopyKeystroke(to: pid)
                    return count
                }
                if let copiedText = try await pollCopiedText(
                    since: directChangeCount,
                    timeout: .milliseconds(450),
                    previousContents: snapshot.previousContents
                ) {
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

    private func pollCopiedText(
        since previousChangeCount: Int,
        timeout: Duration,
        previousContents: String?
    ) async throws -> String? {
        let deadline = ContinuousClock.now + timeout

        while ContinuousClock.now < deadline {
            try Task.checkCancellation()

            let pollResult = await MainActor.run { () -> PasteboardPollResult in
                let pasteboard = NSPasteboard.general
                guard pasteboard.changeCount != previousChangeCount else {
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
                try await Task.sleep(for: .milliseconds(40))
            case .failed:
                throw TextSelectionError.clipboardFailed
            case .copied(let copiedText):
                if previousContents != nil {
                    try await Task.sleep(for: .milliseconds(50))
                    await Self.restoreClipboardIfNeeded(previousContents)
                }
                return copiedText
            }
        }

        return nil
    }

    private func waitForConflictingModifiersToRelease() async throws {
        let deadline = ContinuousClock.now + .milliseconds(500)
        while ContinuousClock.now < deadline {
            try Task.checkCancellation()
            let currentFlags = CGEventSource.flagsState(.hidSystemState)
            guard Self.hasConflictingCopyModifiers(currentFlags) else {
                return
            }
            try await Task.sleep(for: .milliseconds(15))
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
        let source = CGEventSource(stateID: .privateState)
        let location = CGEventTapLocation.cgSessionEventTap

        // 물리 키보드 modifier 상태를 상속하지 않고 독립된 Cmd+C 전체 키 시퀀스 전송
        for step in Self.copyCommandEvents() {
            guard let event = CGEvent(
                keyboardEventSource: source,
                virtualKey: step.keyCode,
                keyDown: step.keyDown
            ) else {
                continue
            }
            event.flags = step.flags
            event.post(tap: location)
        }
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
