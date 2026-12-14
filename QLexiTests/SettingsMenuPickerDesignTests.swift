@testable import QLexi
import XCTest

final class SettingsMenuPickerDesignTests: XCTestCase {
    func testAllSettingsOptionPickersUseMenuPickerWithoutNativeMenuStyle() throws {
        let settingsTargets: [(path: String, expectedCount: Int)] = [
            ("QLexi/macOS/Views/Settings/GeneralSettingsView.swift", 6),
            ("QLexi/macOS/Views/Settings/AppearanceSettingsView.swift", 1),
            ("QLexi/macOS/Views/Settings/APISettingsView.swift", 1),
            ("QLexi/macOS/Views/Settings/OpenRouterSettingsFields.swift", 1),
            ("QLexi/macOS/Views/Settings/ProviderProfileSettingsFields.swift", 1),
            ("QLexi/macOS/Views/Settings/AddProviderProfileSheet.swift", 2)
        ]

        for target in settingsTargets {
            let source = try sourceContents(at: target.path)
            let count = source.components(separatedBy: "MenuPicker(").count - 1
            XCTAssertEqual(
                count,
                target.expectedCount,
                "\(target.path) should use MenuPicker \(target.expectedCount) times"
            )
            XCTAssertFalse(
                source.contains(".pickerStyle(.menu)"),
                "\(target.path) should not retain native .pickerStyle(.menu)"
            )
        }
    }

    func testAppearanceSettingsUsesTokenizedSwatchAndFontPickerWidth() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/AppearanceSettingsView.swift"
        )

        XCTAssertTrue(source.contains("maxWidth: AppLayout.searchFieldWidth"))
        XCTAssertFalse(source.contains("maxWidth: 220"))
        XCTAssertTrue(source.contains("width: AppLayout.iconMedium, height: AppLayout.iconMedium"))
        XCTAssertTrue(source.contains("width: AppLayout.controlSmall, height: AppLayout.controlSmall"))
        XCTAssertFalse(source.contains("width: 24, height: 24"))
        XCTAssertFalse(source.contains("width: 18, height: 18"))
    }

    // MARK: - Helpers

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }
}
