import ApplicationServices
import Carbon
import CoreGraphics
@testable import QLexi
import XCTest

final class TextSelectionAndHotkeyTests: XCTestCase {
    func testAnsiAHotkeyWithModifierIsValid() {
        let hotkey = HotkeyData(
            keyCode: UInt32(kVK_ANSI_A),
            modifiers: UInt32(cmdKey | shiftKey)
        )

        XCTAssertEqual(hotkey.keyCode, 0)
        XCTAssertTrue(hotkey.isValid)
        XCTAssertEqual(hotkey.displayString, "⇧⌘A")
    }

    func testHotkeyWithoutModifierIsInvalid() {
        let hotkey = HotkeyData(
            keyCode: UInt32(kVK_ANSI_A),
            modifiers: 0
        )

        XCTAssertFalse(hotkey.isValid)
    }

    func testUnsupportedKeyCodeHotkeyIsInvalid() {
        let hotkey = HotkeyData(
            keyCode: 9_999,
            modifiers: UInt32(cmdKey)
        )

        XCTAssertFalse(hotkey.isValid)
    }

    func testHasConflictingCopyModifiersDetectsShiftOptionControlOnly() {
        XCTAssertTrue(TextSelectionService.hasConflictingCopyModifiers(.maskShift))
        XCTAssertTrue(TextSelectionService.hasConflictingCopyModifiers(.maskAlternate))
        XCTAssertTrue(TextSelectionService.hasConflictingCopyModifiers(.maskControl))
        XCTAssertTrue(TextSelectionService.hasConflictingCopyModifiers([.maskCommand, .maskShift]))

        XCTAssertFalse(TextSelectionService.hasConflictingCopyModifiers(.maskCommand))
        XCTAssertFalse(TextSelectionService.hasConflictingCopyModifiers([]))
    }

    func testCopyCommandEventsIncludeCommandKeyDownAndUpWithExpectedFlags() {
        let events = TextSelectionService.copyCommandEvents()

        XCTAssertEqual(
            events,
            [
                TextSelectionService.SimulatedKeyEvent(
                    keyCode: CGKeyCode(kVK_Command),
                    keyDown: true,
                    flags: .maskCommand
                ),
                TextSelectionService.SimulatedKeyEvent(
                    keyCode: CGKeyCode(kVK_ANSI_C),
                    keyDown: true,
                    flags: .maskCommand
                ),
                TextSelectionService.SimulatedKeyEvent(
                    keyCode: CGKeyCode(kVK_ANSI_C),
                    keyDown: false,
                    flags: .maskCommand
                ),
                TextSelectionService.SimulatedKeyEvent(
                    keyCode: CGKeyCode(kVK_Command),
                    keyDown: false,
                    flags: []
                )
            ]
        )
    }

    func testDirectCopyCommandEventsUseCommandFlagOnCKeyOnly() {
        let events = TextSelectionService.directCopyCommandEvents()

        XCTAssertEqual(
            events,
            [
                TextSelectionService.SimulatedKeyEvent(
                    keyCode: CGKeyCode(kVK_ANSI_C),
                    keyDown: true,
                    flags: .maskCommand
                ),
                TextSelectionService.SimulatedKeyEvent(
                    keyCode: CGKeyCode(kVK_ANSI_C),
                    keyDown: false,
                    flags: .maskCommand
                )
            ]
        )
    }

    func testStandardCopyMenuItemMatchingHandlesLocalizedAndModifiedShortcuts() {
        XCTAssertTrue(
            TextSelectionService.isStandardCopyMenuItem(
                title: "Copy",
                commandChar: "C",
                commandModifiers: 0,
                isEnabled: true
            )
        )
        XCTAssertTrue(
            TextSelectionService.isStandardCopyMenuItem(
                title: "복사",
                commandChar: "c",
                commandModifiers: nil,
                isEnabled: true
            )
        )
        XCTAssertTrue(
            TextSelectionService.isStandardCopyMenuItem(
                title: "복사",
                commandChar: nil,
                commandModifiers: nil,
                isEnabled: true
            )
        )
        XCTAssertFalse(
            TextSelectionService.isStandardCopyMenuItem(
                title: "Copy",
                commandChar: "C",
                commandModifiers: 0,
                isEnabled: false
            )
        )
        XCTAssertFalse(
            TextSelectionService.isStandardCopyMenuItem(
                title: "Copy Special",
                commandChar: "C",
                commandModifiers: AXMenuItemModifiers.shift.rawValue,
                isEnabled: true
            )
        )
        XCTAssertFalse(
            TextSelectionService.isStandardCopyMenuItem(
                title: "Copy Style",
                commandChar: "C",
                commandModifiers: AXMenuItemModifiers.option.rawValue,
                isEnabled: true
            )
        )
        XCTAssertFalse(
            TextSelectionService.isStandardCopyMenuItem(
                title: "Copy",
                commandChar: "C",
                commandModifiers: AXMenuItemModifiers.noCommand.rawValue,
                isEnabled: true
            )
        )
        XCTAssertFalse(
            TextSelectionService.isStandardCopyMenuItem(
                title: "Cut",
                commandChar: "X",
                commandModifiers: 0,
                isEnabled: true
            )
        )
    }

    func testHotkeyEventMatcherIgnoresNonShortcutFlagsAndMatchesExactBindings() {
        let bindings = [
            HotkeyBinding(
                id: HotkeyType.translateSelection.hotkeyID,
                keyCode: UInt32(kVK_ANSI_T),
                modifiers: UInt32(cmdKey | shiftKey)
            ),
            HotkeyBinding(
                id: HotkeyType.showHistory.hotkeyID,
                keyCode: UInt32(kVK_ANSI_H),
                modifiers: UInt32(optionKey)
            ),
            HotkeyBinding(
                id: 103,
                keyCode: UInt32(kVK_ANSI_O),
                modifiers: UInt32(cmdKey | shiftKey | optionKey)
            ),
            HotkeyBinding(
                id: HotkeyType.captureScreen.hotkeyID,
                keyCode: UInt32(kVK_ANSI_O),
                modifiers: UInt32(cmdKey | shiftKey)
            )
        ]

        XCTAssertEqual(
            HotkeyEventMatcher.carbonModifiers(
                from: [.maskCommand, .maskShift, .maskAlphaShift, .maskNumericPad, .maskSecondaryFn]
            ),
            UInt32(cmdKey | shiftKey)
        )
        XCTAssertEqual(
            HotkeyEventMatcher.matchedHotkeyID(
                keyCode: UInt32(kVK_ANSI_T),
                flags: [.maskCommand, .maskShift, .maskAlphaShift],
                bindings: bindings
            ),
            HotkeyType.translateSelection.hotkeyID
        )
        XCTAssertEqual(
            HotkeyEventMatcher.matchedHotkeyID(
                keyCode: UInt32(kVK_ANSI_H),
                flags: [.maskAlternate],
                bindings: bindings
            ),
            HotkeyType.showHistory.hotkeyID
        )
        XCTAssertEqual(
            HotkeyEventMatcher.matchedHotkeyID(
                keyCode: UInt32(kVK_ANSI_O),
                flags: [.maskCommand, .maskShift, .maskAlternate],
                bindings: bindings
            ),
            103
        )
        XCTAssertNil(
            HotkeyEventMatcher.matchedHotkeyID(
                keyCode: UInt32(kVK_ANSI_T),
                flags: [.maskCommand],
                bindings: bindings
            )
        )
    }

    func testHotkeyDispatchDeduplicatorSuppressesDuplicateTriggersWithinWindow() {
        var deduplicator = HotkeyDispatchDeduplicator(window: .milliseconds(120))
        let start = ContinuousClock.now

        XCTAssertTrue(deduplicator.shouldDispatch(id: 2, now: start))
        XCTAssertFalse(deduplicator.shouldDispatch(id: 2, now: start + .milliseconds(50)))
        XCTAssertTrue(deduplicator.shouldDispatch(id: 3, now: start + .milliseconds(50)))
        XCTAssertTrue(deduplicator.shouldDispatch(id: 2, now: start + .milliseconds(120)))
    }

    func testUsesEventTapInterceptionTargetsTranslationHotkeysOnly() {
        XCTAssertTrue(HotkeyType.translateSelection.usesEventTapInterception)
        XCTAssertTrue(HotkeyType.captureScreen.usesEventTapInterception)

        XCTAssertFalse(HotkeyType.activateApp.usesEventTapInterception)
        XCTAssertFalse(HotkeyType.showHistory.usesEventTapInterception)
        XCTAssertFalse(HotkeyType.swapLanguages.usesEventTapInterception)
    }

    func testMakeEventTapBindingsIncludesTranslationHotkeysOnly() {
        var hotkeys: [HotkeyType: HotkeyData] = [:]
        for type in HotkeyType.allCases {
            hotkeys[type] = type.defaultHotkey
        }

        let bindings = HotkeyService.makeEventTapBindings(
            hotkeys: hotkeys,
            registeredHotkeys: Set(HotkeyType.allCases),
            ocrLanguagePickerVariant: HotkeyType.captureScreen.defaultHotkey.languagePickerVariant(),
            ocrLanguagePickerHotkeyID: 103
        )

        XCTAssertEqual(
            bindings,
            [
                HotkeyBinding(
                    id: 103,
                    keyCode: UInt32(kVK_ANSI_O),
                    modifiers: UInt32(cmdKey | shiftKey | optionKey)
                ),
                HotkeyBinding(
                    id: HotkeyType.translateSelection.hotkeyID,
                    keyCode: UInt32(kVK_ANSI_T),
                    modifiers: UInt32(cmdKey | shiftKey)
                ),
                HotkeyBinding(
                    id: HotkeyType.captureScreen.hotkeyID,
                    keyCode: UInt32(kVK_ANSI_O),
                    modifiers: UInt32(cmdKey | shiftKey)
                )
            ]
        )
    }

    func testAccessibilityPermissionAlertActivatesAppWithoutDuplicateSystemPrompt() throws {
        let hotkeySource = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
        let translateMethod = try XCTUnwrap(
            Self.methodBody(named: "translateSelectedText", in: hotkeySource),
            "translateSelectedText 메서드를 찾지 못했습니다."
        )
        let alertMethod = try XCTUnwrap(
            Self.methodBody(named: "showAccessibilityPermissionAlert", in: hotkeySource),
            "showAccessibilityPermissionAlert 메서드를 찾지 못했습니다."
        )

        XCTAssertFalse(
            translateMethod.contains("requestAccessibilityPermission()"),
            "커스텀 접근성 알림과 macOS 시스템 팝업이 동시에 겹치지 않아야 합니다."
        )
        XCTAssertTrue(
            translateMethod.contains("showAccessibilityPermissionAlert()"),
            "접근성 권한 누락 시 커스텀 알림을 표시해야 합니다."
        )

        let activateRange = try XCTUnwrap(
            alertMethod.range(of: "NSApp.activate(ignoringOtherApps: true)"),
            "비활성 메뉴바 앱에서도 모달 알림이 전면으로 표시되도록 앱 활성화가 필요합니다."
        )
        let modalRange = try XCTUnwrap(
            alertMethod.range(of: "alert.runModal()"),
            "showAccessibilityPermissionAlert는 모달 알림을 표시해야 합니다."
        )
        XCTAssertLessThan(
            activateRange.lowerBound,
            modalRange.lowerBound,
            "NSApp.activate(ignoringOtherApps: true)는 alert.runModal()보다 먼저 호출되어야 합니다."
        )
    }

    // 직접 배포 앱에서 글로벌 CGEvent 전송과 타 앱 Accessibility API를 사용하려면 App Sandbox 비활성화가 필요합니다.
    // 이 테스트는 QLexi/QLexi.entitlements 및 Xcode 프로젝트의 Sandbox 비활성화 정책 변경과 반드시 함께 커밋/관리되어야 합니다.
    func testAppSandboxIsDisabledInEntitlements() throws {
        let testsFileURL = URL(fileURLWithPath: #filePath)
        let repoRootURL = testsFileURL.deletingLastPathComponent().deletingLastPathComponent()
        let entitlementsURL = repoRootURL.appendingPathComponent("QLexi/QLexi.entitlements")
        let data = try Data(contentsOf: entitlementsURL)
        let plist = try PropertyListSerialization.propertyList(
            from: data,
            options: [],
            format: nil
        ) as? [String: Any]

        let isSandboxed = plist?["com.apple.security.app-sandbox"] as? Bool
        XCTAssertEqual(
            isSandboxed,
            false,
            "글로벌 복사 시뮬레이션과 타 앱 접근성 API는 QLexi/QLexi.entitlements에서 App Sandbox 비활성화가 필요합니다."
        )
    }
}

// MARK: - Source Helpers

private extension TextSelectionAndHotkeyTests {
    func sourceContents(at relativePath: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent(relativePath)
        return try String(contentsOf: url, encoding: .utf8)
    }

    static func methodBody(named name: String, in source: String) -> String? {
        guard let start = source.range(of: "func \(name)") else { return nil }
        let afterStart = source[start.lowerBound...]
        guard let openBrace = afterStart.firstIndex(of: "{") else { return nil }

        var depth = 0
        var index = openBrace
        while index < afterStart.endIndex {
            let character = afterStart[index]
            if character == "{" {
                depth += 1
            } else if character == "}" {
                depth -= 1
                if depth == 0 {
                    return String(afterStart[openBrace...index])
                }
            }
            index = afterStart.index(after: index)
        }
        return nil
    }
}
