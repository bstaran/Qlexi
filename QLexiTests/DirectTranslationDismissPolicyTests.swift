@testable import QLexi
import XCTest

final class DirectTranslationDismissPolicyTests: XCTestCase {
    func testManualUntilFocusChangesDisablesAutoDismissAndAllowsPin() {
        let policy = DirectTranslationDismissPolicy.manualUntilFocusChanges

        XCTAssertTrue(policy.allowsPin)
        XCTAssertNil(policy.autoDismissSettings)
    }

    func testSettingsPolicyKeepsConfiguredAutoDismissAndPin() throws {
        let suiteName = "DirectTranslationDismissPolicyTests.\(UUID().uuidString)"
        let userDefaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        userDefaults.removePersistentDomain(forName: suiteName)
        defer {
            userDefaults.removePersistentDomain(forName: suiteName)
        }

        userDefaults.set(true, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissEnabled)
        userDefaults.set(30.0, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissDelay)

        let settings = DirectTranslationQuickAccessSettings(userDefaults: userDefaults)
        let policy = DirectTranslationDismissPolicy.settings(settings)

        XCTAssertTrue(policy.allowsPin)
        XCTAssertEqual(policy.autoDismissSettings?.autoDismissDelay, 30.0)
    }
}
