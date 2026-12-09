import XCTest
@testable import QLexi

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
        let appDelegate = try sourceContents(at: "QLexi/AppDelegate.swift")
        let menu = try sourceContents(at: "QLexi/AppDelegate+Menu.swift")
        let host = try sourceContents(at: "QLexi/macOS/Services/MainWindowHost.swift")
        let hotkey = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")

        XCTAssertTrue(appDelegate.contains("NSApp.setActivationPolicy(.accessory)"))
        XCTAssertTrue(appDelegate.contains("func presentAsRegularApp()"))
        XCTAssertTrue(appDelegate.contains("func revertToAccessoryAppIfNeeded()"))
        XCTAssertTrue(appDelegate.contains("setActivationPolicy(.regular)"))
        XCTAssertTrue(appDelegate.contains("MainWindowHost("))
        XCTAssertTrue(host.contains("presentAsRegularApp()"))
        XCTAssertTrue(menu.contains("mainWindowHost.show()"))
        XCTAssertTrue(menu.contains("mainWindowHost.showSettings()"))
        XCTAssertTrue(menu.contains("revertToAccessoryAppIfNeeded()"))
        XCTAssertTrue(hotkey.contains("mainWindowHost.openTranslate"))
        XCTAssertFalse(menu.contains("showSettingsWindow:"))
        XCTAssertFalse(menu.contains("requestSwitchTab(.settings)"))
    }

    func testApplicationDidFinishLaunchingOpensMainWindow() throws {
        let appDelegate = try sourceContents(at: "QLexi/AppDelegate.swift")
        let launchMethod = try XCTUnwrap(
            Self.methodBody(named: "applicationDidFinishLaunching", in: appDelegate),
            "applicationDidFinishLaunching을 찾지 못함"
        )

        XCTAssertTrue(
            launchMethod.contains("openMainWindow()"),
            "프로세스 시작 시 메인 창을 한 번 열어야 함"
        )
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
