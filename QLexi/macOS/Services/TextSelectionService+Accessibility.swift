//
//  TextSelectionService+Accessibility.swift
//  QLexi
//

import AppKit
import ApplicationServices
import Carbon.HIToolbox

// MARK: - Copy Menu Matching & Accessibility Helpers

extension TextSelectionService {
    /// 메뉴 항목이 표준 복사(`Cmd+C`) 명령인지 판별합니다.
    internal nonisolated static func isStandardCopyMenuItem(
        title: String?,
        commandChar: String?,
        commandModifiers: UInt32?,
        isEnabled: Bool
    ) -> Bool {
        guard isEnabled else { return false }

        if let commandChar, !commandChar.isEmpty {
            let modifiers = commandModifiers ?? 0
            return commandChar.uppercased() == "C" && modifiers == 0
        }

        guard let normalizedTitle = title?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased() else {
            return false
        }
        return normalizedTitle == "copy" || normalizedTitle == "복사"
    }

    /// PID 직접 전송용 최소 `Cmd+C` 이벤트 시퀀스를 반환합니다.
    /// 가상 Command keyDown/keyUp에 민감한 커스텀 터미널 렌더러 호환용입니다.
    internal nonisolated static func directCopyCommandEvents() -> [SimulatedKeyEvent] {
        [
            SimulatedKeyEvent(keyCode: CGKeyCode(kVK_ANSI_C), keyDown: true, flags: .maskCommand),
            SimulatedKeyEvent(keyCode: CGKeyCode(kVK_ANSI_C), keyDown: false, flags: .maskCommand)
        ]
    }

    /// 포커스된 요소에서 `AXSelectedText` 또는 `AXSelectedTextRange` 기반 선택 텍스트를 읽습니다.
    internal nonisolated func fetchSelectedTextFromFocusedApp() throws -> String {
        guard let frontApp = NSWorkspace.shared.frontmostApplication else {
            throw TextSelectionError.noFocusedElement
        }

        let appElement = AXUIElementCreateApplication(frontApp.processIdentifier)
        let focusedElement = copyFocusedElement(from: appElement)
            ?? copyFocusedElement(from: AXUIElementCreateSystemWide())

        guard let axElement = focusedElement else {
            throw TextSelectionError.noFocusedElement
        }

        if let text = copyDirectSelectedText(from: axElement), !text.isEmpty {
            return text
        }

        if let rangeText = copyRangeSelectedText(from: axElement), !rangeText.isEmpty {
            return rangeText
        }

        throw TextSelectionError.noSelectedText
    }

    /// 전면 앱의 메뉴바에서 활성화된 `Copy` (`Cmd+C`) 항목을 찾아 `AXPress`로 실행합니다.
    /// 물리 키보드 보조 키 상태나 터미널 키 이벤트 차단 영향을 피할 수 있습니다.
    @MainActor
    internal static func triggerCopyMenuAction(for pid: pid_t) -> Bool {
        let appElement = AXUIElementCreateApplication(pid)
        var menuBarRef: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(
            appElement,
            kAXMenuBarAttribute as CFString,
            &menuBarRef
        )
        guard status == .success,
              let menuBarElement = axElement(from: menuBarRef),
              let topLevelItems = copyChildren(of: menuBarElement) else {
            return false
        }

        // Apple 메뉴(첫 번째 항목)는 제외하고 Edit/편집 메뉴를 우선 탐색
        let candidateMenus = prioritizedMenuBarItems(Array(topLevelItems.dropFirst()))
        for menuBarItem in candidateMenus {
            if let copyItem = findCopyMenuItem(in: menuBarItem, depth: 0) {
                let pressStatus = AXUIElementPerformAction(copyItem, kAXPressAction as CFString)
                if pressStatus == .success {
                    return true
                }
            }
        }
        return false
    }

    /// 타겟 앱 PID로 순수 `Cmd+C` 키 이벤트를 직접 전송합니다.
    internal nonisolated func simulateDirectCopyKeystroke(to pid: pid_t) {
        let source = CGEventSource(stateID: .privateState)
        for step in Self.directCopyCommandEvents() {
            guard let event = CGEvent(
                keyboardEventSource: source,
                virtualKey: step.keyCode,
                keyDown: step.keyDown
            ) else {
                continue
            }
            event.flags = step.flags
            event.postToPid(pid)
        }
    }

    // MARK: - Private AX Utilities

    private nonisolated func copyFocusedElement(from root: AXUIElement) -> AXUIElement? {
        var focusedRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            root,
            kAXFocusedUIElementAttribute as CFString,
            &focusedRef
        )
        guard result == .success else { return nil }
        return Self.axElement(from: focusedRef)
    }

    private nonisolated func copyDirectSelectedText(from element: AXUIElement) -> String? {
        var selectedTextRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextAttribute as CFString,
            &selectedTextRef
        )
        guard result == .success else { return nil }
        return selectedTextRef as? String
    }

    private nonisolated func copyRangeSelectedText(from element: AXUIElement) -> String? {
        var rangeRef: CFTypeRef?
        let rangeStatus = AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextRangeAttribute as CFString,
            &rangeRef
        )
        guard rangeStatus == .success, let rangeValue = rangeRef else { return nil }

        var stringRef: CFTypeRef?
        let stringStatus = AXUIElementCopyParameterizedAttributeValue(
            element,
            kAXStringForRangeParameterizedAttribute as CFString,
            rangeValue,
            &stringRef
        )
        guard stringStatus == .success else { return nil }
        return stringRef as? String
    }

    private nonisolated static func axElement(from ref: CFTypeRef?) -> AXUIElement? {
        guard let ref, CFGetTypeID(ref) == AXUIElementGetTypeID() else {
            return nil
        }
        return unsafeBitCast(ref, to: AXUIElement.self)
    }

    private nonisolated static func copyChildren(of element: AXUIElement) -> [AXUIElement]? {
        var childrenRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            element,
            kAXChildrenAttribute as CFString,
            &childrenRef
        )
        guard result == .success, let array = childrenRef as? [AnyObject] else {
            return nil
        }
        return array.compactMap { axElement(from: $0) }
    }

    private nonisolated static func copyStringAttribute(
        _ attribute: String,
        from element: AXUIElement
    ) -> String? {
        var valueRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &valueRef)
        guard result == .success else { return nil }
        return valueRef as? String
    }

    private nonisolated static func copyUInt32Attribute(
        _ attribute: String,
        from element: AXUIElement
    ) -> UInt32? {
        var valueRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &valueRef)
        guard result == .success, let number = valueRef as? NSNumber else { return nil }
        return number.uint32Value
    }

    private nonisolated static func copyBoolAttribute(
        _ attribute: String,
        from element: AXUIElement
    ) -> Bool? {
        var valueRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &valueRef)
        guard result == .success, let number = valueRef as? NSNumber else { return nil }
        return number.boolValue
    }

    private nonisolated static func prioritizedMenuBarItems(_ items: [AXUIElement]) -> [AXUIElement] {
        var editMenus: [AXUIElement] = []
        var otherMenus: [AXUIElement] = []

        for item in items {
            let title = copyStringAttribute(kAXTitleAttribute, from: item)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            if title == "edit" || title == "편집" {
                editMenus.append(item)
            } else {
                otherMenus.append(item)
            }
        }
        return editMenus + otherMenus
    }

    private nonisolated static func findCopyMenuItem(
        in element: AXUIElement,
        depth: Int
    ) -> AXUIElement? {
        guard depth <= 3 else { return nil }

        let role = copyStringAttribute(kAXRoleAttribute, from: element)
        if role == kAXMenuItemRole {
            let title = copyStringAttribute(kAXTitleAttribute, from: element)
            let cmdChar = copyStringAttribute(kAXMenuItemCmdCharAttribute, from: element)
            let cmdModifiers = copyUInt32Attribute(kAXMenuItemCmdModifiersAttribute, from: element)
            let isEnabled = copyBoolAttribute(kAXEnabledAttribute, from: element) ?? false

            if isStandardCopyMenuItem(
                title: title,
                commandChar: cmdChar,
                commandModifiers: cmdModifiers,
                isEnabled: isEnabled
            ) {
                return element
            }
        }

        guard let children = copyChildren(of: element) else { return nil }
        for child in children {
            if let found = findCopyMenuItem(in: child, depth: depth + 1) {
                return found
            }
        }
        return nil
    }
}
