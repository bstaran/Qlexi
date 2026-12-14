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
        let controlsSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/AppearanceSettingsControls.swift"
        )

        XCTAssertTrue(source.contains("maxWidth: AppLayout.searchFieldWidth"))
        XCTAssertFalse(source.contains("maxWidth: 220"))
        XCTAssertTrue(controlsSource.contains("width: AppLayout.iconMedium, height: AppLayout.iconMedium"))
        XCTAssertTrue(controlsSource.contains("width: AppLayout.controlSmall, height: AppLayout.controlSmall"))
        XCTAssertFalse(controlsSource.contains("width: 24, height: 24"))
        XCTAssertFalse(controlsSource.contains("width: 18, height: 18"))
    }

    func testSettingsCalloutBannerUsesStatusTintWithoutBorderOrLineSpacing() throws {
        let theme = AnyThemeColors(SystemThemeColors())
        XCTAssertEqual(SettingsCalloutBanner.Tone.error.foregroundColor(in: theme), theme.statusError)
        XCTAssertEqual(SettingsCalloutBanner.Tone.error.backgroundColor(in: theme), theme.errorTint)
        XCTAssertEqual(SettingsCalloutBanner.Tone.warning.foregroundColor(in: theme), theme.statusWarning)
        XCTAssertEqual(SettingsCalloutBanner.Tone.warning.backgroundColor(in: theme), theme.warningTint)

        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsCalloutBanner.swift"
        )
        let bannerSection = try XCTUnwrap(source.components(separatedBy: "// MARK: - Key Tag").first)
        XCTAssertTrue(bannerSection.contains("theme.errorTint"))
        XCTAssertTrue(bannerSection.contains("theme.warningTint"))
        XCTAssertTrue(bannerSection.contains("IconButton("))
        XCTAssertTrue(bannerSection.contains("size: .small"))
        XCTAssertTrue(bannerSection.contains("AppLayout.iconSmall"))
        XCTAssertFalse(bannerSection.contains(".stroke("))
        XCTAssertFalse(bannerSection.contains("lineSpacing(2)"))
        XCTAssertFalse(bannerSection.contains("xmark.circle.fill"))

        let generalSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/GeneralSettingsView.swift"
        )
        XCTAssertFalse(generalSource.contains("0.52"))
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
