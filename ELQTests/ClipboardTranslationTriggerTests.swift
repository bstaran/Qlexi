//
//  ClipboardTranslationTriggerTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

@MainActor
final class ClipboardTranslationTriggerTests: XCTestCase {

    func testSetEnabledStartsAndStopsMonitoring() {
        let monitor = ClipboardMonitorService.shared
        monitor.stopMonitoring()

        let trigger = ClipboardTranslationTrigger(monitor: monitor)
        XCTAssertFalse(trigger.isEnabled)

        trigger.setEnabled(true)
        XCTAssertTrue(trigger.isEnabled)
        XCTAssertTrue(monitor.isMonitoring)

        trigger.setEnabled(false)
        XCTAssertFalse(trigger.isEnabled)
        XCTAssertFalse(monitor.isMonitoring)
    }

    func testOnTriggeredForwardsClipboardText() {
        let monitor = ClipboardMonitorService.shared
        monitor.stopMonitoring()

        let trigger = ClipboardTranslationTrigger(monitor: monitor)
        var received: String?
        trigger.onTriggered = { received = $0 }
        trigger.setEnabled(true)

        monitor.onClipboardChange?("hello")

        XCTAssertEqual(received, "hello")
        trigger.setEnabled(false)
    }
}
