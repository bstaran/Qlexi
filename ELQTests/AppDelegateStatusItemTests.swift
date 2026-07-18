import XCTest
@testable import ELQ

final class AppDelegateStatusItemTests: XCTestCase {

    // MARK: - Status Item Image Tests

    func testStatusItemImageUsesTemplateRendering() {
        let image = AppDelegate.makeStatusItemImage()

        XCTAssertNotNil(image)
        XCTAssertEqual(image?.isTemplate, true)
    }

    func testStatusItemImageIsCompactForMenuBar() {
        let image = AppDelegate.makeStatusItemImage()

        XCTAssertNotNil(image)
        guard let size = image?.size else {
            return
        }
        // 메뉴바 아이콘은 과대 사이즈가 되면 안 됨 (대략 22pt 이하)
        XCTAssertLessThanOrEqual(size.width, 22)
        XCTAssertLessThanOrEqual(size.height, 22)
        XCTAssertGreaterThan(size.width, 0)
        XCTAssertGreaterThan(size.height, 0)
    }

    // MARK: - Activation Policy

    func testAppStartsAsAccessoryAndPromotesWhenPresentingWindows() throws {
        let appDelegate = try sourceContents(at: "ELQ/AppDelegate.swift")
        let menu = try sourceContents(at: "ELQ/AppDelegate+Menu.swift")
        let hotkey = try sourceContents(at: "ELQ/AppDelegate+Hotkey.swift")

        XCTAssertTrue(appDelegate.contains("NSApp.setActivationPolicy(.accessory)"))
        XCTAssertTrue(appDelegate.contains("func presentAsRegularApp()"))
        XCTAssertTrue(appDelegate.contains("func revertToAccessoryAppIfNeeded()"))
        XCTAssertTrue(appDelegate.contains("setActivationPolicy(.regular)"))
        XCTAssertTrue(menu.contains("presentAsRegularApp()"))
        XCTAssertTrue(menu.contains("revertToAccessoryAppIfNeeded()"))
        XCTAssertTrue(hotkey.contains("presentAsRegularApp()"))
        XCTAssertTrue(menu.contains("openSettings()") && menu.contains("presentAsRegularApp()"))
    }
}

// MARK: - Source Helpers

private extension AppDelegateStatusItemTests {
    func sourceContents(at relativePath: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent(relativePath)
        return try String(contentsOf: url, encoding: .utf8)
    }
}
