@testable import ELQ
import XCTest

final class ClipboardTranslationSettingsTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "ClipboardTranslationSettingsTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
        userDefaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        userDefaults.removePersistentDomain(forName: suiteName)
        userDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testIsEnabledDefaultsToTrueWhenSettingIsMissing() {
        XCTAssertTrue(ClipboardTranslationSettings.isEnabled(in: userDefaults))
    }

    func testIsEnabledPreservesExplicitFalse() {
        userDefaults.set(false, forKey: ClipboardTranslationSettings.key)

        XCTAssertFalse(ClipboardTranslationSettings.isEnabled(in: userDefaults))
    }

    func testIsEnabledPreservesExplicitTrue() {
        userDefaults.set(true, forKey: ClipboardTranslationSettings.key)

        XCTAssertTrue(ClipboardTranslationSettings.isEnabled(in: userDefaults))
    }

    func testIsEnabledUsesUserDefaultsBooleanConversionWhenValueIsNotBoolean() {
        userDefaults.set("invalid", forKey: ClipboardTranslationSettings.key)

        XCTAssertFalse(ClipboardTranslationSettings.isEnabled(in: userDefaults))
    }
}
