//
//  HUDPresentationSessionTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

@MainActor
final class HUDPresentationSessionTests: XCTestCase {

    func testAutoDismissDelayUsesSettingsWhenAllowed() {
        let defaults = UserDefaults(suiteName: "HUDPresentationSessionTests.\(UUID().uuidString)")!
        defaults.set(true, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissEnabled)
        defaults.set(30.0, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissDelay)
        let settings = DirectTranslationQuickAccessSettings(userDefaults: defaults)

        var session = HUDPresentationSession()
        _ = session.begin(policy: .settings(settings))

        XCTAssertEqual(session.autoDismissDelayIfNeeded(), 30.0)
    }

    func testPinnedSessionSkipsAutoDismiss() {
        let settings = DirectTranslationQuickAccessSettings(userDefaults: UserDefaults(suiteName: UUID().uuidString)!)
        var session = HUDPresentationSession()
        let id = session.begin(policy: .settings(settings))
        session.setPinned(true)

        XCTAssertNil(session.autoDismissDelayIfNeeded())
        XCTAssertEqual(
            session.decideAutoDismissTick(presentationID: id, isTranslationInProgress: false),
            .ignore
        )
    }

    func testTickReschedulesWhileTranslationInProgress() {
        let defaults = UserDefaults(suiteName: "HUDPresentationSessionTests.reschedule.\(UUID().uuidString)")!
        defaults.set(true, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissEnabled)
        let settings = DirectTranslationQuickAccessSettings(userDefaults: defaults)

        var session = HUDPresentationSession()
        let id = session.begin(policy: .settings(settings))

        XCTAssertEqual(
            session.decideAutoDismissTick(presentationID: id, isTranslationInProgress: true),
            .reschedule
        )
        XCTAssertEqual(
            session.decideAutoDismissTick(presentationID: id, isTranslationInProgress: false),
            .dismiss
        )
    }

    func testTickReschedulesWhileWordPanelActive() {
        let defaults = UserDefaults(suiteName: "HUDPresentationSessionTests.wordPanel.\(UUID().uuidString)")!
        defaults.set(true, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissEnabled)
        let settings = DirectTranslationQuickAccessSettings(userDefaults: defaults)

        var session = HUDPresentationSession()
        let id = session.begin(policy: .settings(settings))

        XCTAssertEqual(
            session.decideAutoDismissTick(
                presentationID: id,
                isTranslationInProgress: false,
                isWordPanelActive: true
            ),
            .reschedule
        )
        XCTAssertEqual(
            session.decideAutoDismissTick(
                presentationID: id,
                isTranslationInProgress: false,
                isWordPanelActive: false
            ),
            .dismiss
        )
    }
}
