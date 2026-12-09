@testable import QLexi
import XCTest

final class DirectTranslationQuickAccessSettingsTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "DirectTranslationQuickAccessSettingsTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
        userDefaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        userDefaults.removePersistentDomain(forName: suiteName)
        userDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsUseFloatingHUDWithTenSecondAutoDismiss() {
        let settings = DirectTranslationQuickAccessSettings(userDefaults: userDefaults)

        XCTAssertEqual(settings.displayMode, .floatingHUD)
        XCTAssertTrue(settings.autoDismissEnabled)
        XCTAssertEqual(settings.autoDismissDelay, 10.0)
    }

    func testMainWindowDisplayModeCanBeLoadedFromUserDefaults() {
        userDefaults.set("mainWindow", forKey: DirectTranslationQuickAccessSettings.Keys.displayMode)

        let settings = DirectTranslationQuickAccessSettings(userDefaults: userDefaults)

        XCTAssertEqual(settings.displayMode, .mainWindow)
    }

    func testUnknownDisplayModeFallsBackToFloatingHUD() {
        userDefaults.set("unknown", forKey: DirectTranslationQuickAccessSettings.Keys.displayMode)

        let settings = DirectTranslationQuickAccessSettings(userDefaults: userDefaults)

        XCTAssertEqual(settings.displayMode, .floatingHUD)
    }

    func testInvalidAutoDismissDelayFallsBackToDefault() {
        userDefaults.set(1.0, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissDelay)

        let settings = DirectTranslationQuickAccessSettings(userDefaults: userDefaults)

        XCTAssertEqual(settings.autoDismissDelay, 10.0)
    }

    func testAutoDismissCanBeDisabled() {
        userDefaults.set(false, forKey: DirectTranslationQuickAccessSettings.Keys.autoDismissEnabled)

        let settings = DirectTranslationQuickAccessSettings(userDefaults: userDefaults)

        XCTAssertFalse(settings.autoDismissEnabled)
    }
}
