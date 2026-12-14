import AppKit
@testable import QLexi
import SwiftUI
import XCTest

final class ThemeSettingsTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "QLexi.ThemeSettingsTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        if let suiteName {
            userDefaults?.removePersistentDomain(forName: suiteName)
        }
        userDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    // MARK: - ThemeSettings Defaults & Persistence

    func testThemeSettingsUsesExpectedDefaultsWhenEmpty() {
        let settings = ThemeSettings(userDefaults: userDefaults)

        XCTAssertEqual(settings.appearanceMode, .system)
        XCTAssertEqual(settings.accentColor, .teal)
        XCTAssertEqual(settings.fontChoice, .system)
        XCTAssertEqual(settings.fontSize, 13.0)
        XCTAssertFalse(settings.compactMode)
        XCTAssertTrue(settings.isDefault)
    }

    func testThemeSettingsLoadsPersistedValues() {
        userDefaults.set(AppAppearanceMode.dark.rawValue, forKey: ThemeSettings.Keys.appearanceMode)
        userDefaults.set(AppAccentColor.indigo.rawValue, forKey: ThemeSettings.Keys.accentColor)
        userDefaults.set(AppFontChoice.serif.rawValue, forKey: ThemeSettings.Keys.fontFamily)
        userDefaults.set(16.0, forKey: ThemeSettings.Keys.fontSize)
        userDefaults.set(true, forKey: ThemeSettings.Keys.compactMode)

        let settings = ThemeSettings(userDefaults: userDefaults)

        XCTAssertEqual(settings.appearanceMode, .dark)
        XCTAssertEqual(settings.accentColor, .indigo)
        XCTAssertEqual(settings.fontChoice, .serif)
        XCTAssertEqual(settings.fontSize, 16.0)
        XCTAssertTrue(settings.compactMode)
        XCTAssertFalse(settings.isDefault)
    }

    func testThemeSettingsFallsBackAndClampsInvalidValues() {
        userDefaults.set("invalid_mode", forKey: ThemeSettings.Keys.appearanceMode)
        userDefaults.set("invalid_accent", forKey: ThemeSettings.Keys.accentColor)
        userDefaults.set("unknown_font", forKey: ThemeSettings.Keys.fontFamily)
        userDefaults.set(99.0, forKey: ThemeSettings.Keys.fontSize)

        let clampedHigh = ThemeSettings(userDefaults: userDefaults)
        XCTAssertEqual(clampedHigh.appearanceMode, .system)
        XCTAssertEqual(clampedHigh.accentColor, .teal)
        XCTAssertEqual(clampedHigh.fontChoice, .system)
        XCTAssertEqual(clampedHigh.fontSize, ThemeSettings.maxFontSize)

        userDefaults.set(4.0, forKey: ThemeSettings.Keys.fontSize)
        let clampedLow = ThemeSettings(userDefaults: userDefaults)
        XCTAssertEqual(clampedLow.fontSize, ThemeSettings.minFontSize)

        XCTAssertEqual(ThemeSettings.clampedFontSize(0), ThemeSettings.defaultFontSize)
        XCTAssertEqual(ThemeSettings.clampedFontSize(-5), ThemeSettings.defaultFontSize)
        XCTAssertEqual(ThemeSettings.clampedFontSize(.nan), ThemeSettings.defaultFontSize)
        XCTAssertEqual(ThemeSettings.clampedFontSize(.infinity), ThemeSettings.defaultFontSize)
    }

    func testThemeSettingsResetRestoresDefaults() {
        userDefaults.set(AppAppearanceMode.light.rawValue, forKey: ThemeSettings.Keys.appearanceMode)
        userDefaults.set(AppAccentColor.rose.rawValue, forKey: ThemeSettings.Keys.accentColor)
        userDefaults.set(AppFontChoice.custom("Helvetica Neue").rawValue, forKey: ThemeSettings.Keys.fontFamily)
        userDefaults.set(18.0, forKey: ThemeSettings.Keys.fontSize)
        userDefaults.set(true, forKey: ThemeSettings.Keys.compactMode)

        ThemeSettings.reset(in: userDefaults)
        let restored = ThemeSettings(userDefaults: userDefaults)

        XCTAssertEqual(restored, .default)
        XCTAssertTrue(restored.isDefault)
    }

    // MARK: - Appearance Mode & Accent Color

    func testAppearanceModeMapsColorSchemeAndNSAppearance() {
        XCTAssertNil(AppAppearanceMode.system.colorScheme)
        XCTAssertEqual(AppAppearanceMode.light.colorScheme, .light)
        XCTAssertEqual(AppAppearanceMode.dark.colorScheme, .dark)

        XCTAssertNil(AppAppearanceMode.system.nsAppearanceName)
        XCTAssertEqual(AppAppearanceMode.light.nsAppearanceName, .aqua)
        XCTAssertEqual(AppAppearanceMode.dark.nsAppearanceName, .darkAqua)
    }

    @MainActor
    func testAppAppearanceSynchronizerRestoresSystemAppearanceAfterOverrides() {
        let application = NSApplication.shared
        let previousAppearance = application.appearance
        let hostedWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 120),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        hostedWindow.contentViewController = NSHostingController(rootView: Text("Test"))
        hostedWindow.appearance = NSAppearance(named: .darkAqua)
        hostedWindow.orderBack(nil)

        defer {
            hostedWindow.orderOut(nil)
            application.appearance = previousAppearance
        }

        AppAppearanceSynchronizer.apply(.light, to: application)
        XCTAssertEqual(application.appearance?.name, .aqua)
        XCTAssertNil(hostedWindow.appearance)

        AppAppearanceSynchronizer.apply(.dark, to: application)
        XCTAssertEqual(application.appearance?.name, .darkAqua)
        XCTAssertNil(hostedWindow.appearance)

        hostedWindow.appearance = NSAppearance(named: .aqua)
        AppAppearanceSynchronizer.apply(.system, to: application)
        XCTAssertNil(application.appearance)
        XCTAssertNil(hostedWindow.appearance)
    }

    @MainActor
    func testAppAppearanceSynchronizerTargetsHostedWindowsOnly() {
        let hostedWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        hostedWindow.contentViewController = NSViewController()

        let bareWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        XCTAssertTrue(AppAppearanceSynchronizer.shouldSyncAppearance(for: hostedWindow))
        XCTAssertFalse(AppAppearanceSynchronizer.shouldSyncAppearance(for: bareWindow))
    }

    func testAccentColorsProvideNonEmptyTitles() {
        XCTAssertGreaterThanOrEqual(AppAccentColor.allCases.count, 6)
        for accent in AppAccentColor.allCases {
            XCTAssertFalse(accent.title.isEmpty)
        }
    }

    // MARK: - AppFontChoice

    func testFontChoiceRoundTripsPresetsAndCustomFamilies() {
        for preset in AppFontChoice.presetCases {
            let decoded = AppFontChoice(rawValue: preset.rawValue)
            XCTAssertEqual(decoded, preset)
            XCTAssertNotNil(preset.systemDesign)
            XCTAssertFalse(preset.displayName.isEmpty)
        }

        let custom = AppFontChoice.custom("Helvetica Neue")
        XCTAssertEqual(custom.rawValue, "custom:Helvetica Neue")
        XCTAssertEqual(AppFontChoice(rawValue: custom.rawValue), custom)
        XCTAssertEqual(custom.displayName, "Helvetica Neue")
        XCTAssertNil(custom.systemDesign)

        XCTAssertEqual(AppFontChoice(rawValue: "custom:   "), .system)
        XCTAssertEqual(AppFontChoice(rawValue: "custom:"), .system)
        XCTAssertEqual(AppFontChoice(rawValue: "garbage"), .system)
    }

    // MARK: - ThemeTypography

    func testDefaultTypographyUsesSemanticAppTypographyFonts() {
        let typography = ThemeTypography.default

        XCTAssertTrue(typography.usesDefaultSystemFonts)
        XCTAssertEqual(typography.scaleFactor, 1.0, accuracy: 0.0001)
        XCTAssertEqual(typography.workspaceTitle, AppTypography.workspaceTitle)
        XCTAssertEqual(typography.sectionTitle, AppTypography.sectionTitle)
        XCTAssertEqual(typography.body, AppTypography.body)
        XCTAssertEqual(typography.supporting, AppTypography.supporting)
        XCTAssertEqual(typography.control, AppTypography.control)
        XCTAssertEqual(typography.metadata, AppTypography.metadata)
        XCTAssertEqual(typography.metadataStrong, AppTypography.metadataStrong)
    }

    func testTypographyPointSizesAndWeightsMatchDesignSpec() {
        let baseline = ThemeTypography.default
        XCTAssertEqual(baseline.pointSize(for: .workspaceTitle), 16.0)
        XCTAssertEqual(baseline.pointSize(for: .sectionTitle), 14.0)
        XCTAssertEqual(baseline.pointSize(for: .body), 13.0)
        XCTAssertEqual(baseline.pointSize(for: .supporting), 12.0)
        XCTAssertEqual(baseline.pointSize(for: .control), 12.0)
        XCTAssertEqual(baseline.pointSize(for: .metadata), 10.0)
        XCTAssertEqual(baseline.pointSize(for: .metadataStrong), 10.0)
        XCTAssertEqual(baseline.pointSize(for: .code), 12.0)

        XCTAssertEqual(baseline.defaultWeight(for: .workspaceTitle), .medium)
        XCTAssertEqual(baseline.defaultWeight(for: .sectionTitle), .medium)
        XCTAssertEqual(baseline.defaultWeight(for: .control), .medium)
        XCTAssertEqual(baseline.defaultWeight(for: .metadataStrong), .semibold)
        XCTAssertEqual(baseline.defaultWeight(for: .body), .regular)
        XCTAssertEqual(baseline.defaultWeight(for: .supporting), .regular)
        XCTAssertEqual(baseline.defaultWeight(for: .metadata), .regular)
        XCTAssertEqual(baseline.defaultWeight(for: .code), .regular)

        let minimum = ThemeTypography(fontChoice: .system, baseFontSize: 11.0)
        XCTAssertEqual(minimum.pointSize(for: .workspaceTitle), 13.5)
        XCTAssertEqual(minimum.pointSize(for: .sectionTitle), 12.0)
        XCTAssertEqual(minimum.pointSize(for: .metadataStrong), 9.0)

        let maximum = ThemeTypography(fontChoice: .system, baseFontSize: 20.0)
        XCTAssertEqual(maximum.pointSize(for: .workspaceTitle), 24.5)
        XCTAssertEqual(maximum.pointSize(for: .sectionTitle), 21.5)
        XCTAssertEqual(maximum.pointSize(for: .metadataStrong), 15.5)
    }

    func testTypographyScalesPointSizesProportionallyAndRespectsFloors() {
        let large = ThemeTypography(fontChoice: .system, baseFontSize: 18.0)
        let small = ThemeTypography(fontChoice: .system, baseFontSize: 11.0)
        let baseline = ThemeTypography.default

        XCTAssertFalse(large.usesDefaultSystemFonts)
        XCTAssertGreaterThan(large.pointSize(for: .body), baseline.pointSize(for: .body))
        XCTAssertGreaterThan(large.pointSize(for: .workspaceTitle), baseline.pointSize(for: .workspaceTitle))
        XCTAssertGreaterThan(large.pointSize(for: .metadata), baseline.pointSize(for: .metadata))
        XCTAssertGreaterThan(large.pointSize(for: .code), baseline.pointSize(for: .code))

        XCTAssertEqual(small.pointSize(for: .body), 11.0)
        XCTAssertGreaterThanOrEqual(small.pointSize(for: .metadata), 9.0)
        XCTAssertGreaterThanOrEqual(small.pointSize(for: .supporting), 10.5)
    }

    func testTypographyBodyLineSpacingScalesWithBodyPointSize() {
        XCTAssertEqual(ThemeTypography.default.bodyLineSpacing, 4.0)
        XCTAssertEqual(ThemeTypography(fontChoice: .system, baseFontSize: 11.0).bodyLineSpacing, 3.0)
        XCTAssertEqual(ThemeTypography(fontChoice: .system, baseFontSize: 20.0).bodyLineSpacing, 6.0)
    }

    func testTypographyResolvesInstalledAndMissingCustomFontsSafely() {
        let families = ThemeTypography.availableSystemFontFamilies()
        XCTAssertFalse(families.isEmpty)
        XCTAssertTrue(families.allSatisfy { !$0.hasPrefix(".") })

        if let firstFamily = families.first {
            let custom = ThemeTypography(fontChoice: .custom(firstFamily), baseFontSize: 15.0)
            XCTAssertFalse(custom.usesDefaultSystemFonts)
            _ = custom.font(for: .body)
            _ = custom.font(for: .workspaceTitle, weight: .bold)
        }

        let missing = ThemeTypography(
            fontChoice: .custom("NonExistentFontFamily_QLexi_Test"),
            baseFontSize: 15.0
        )
        let expectedFallback = Font.system(size: missing.pointSize(for: .body), weight: .regular, design: .default)
        XCTAssertEqual(missing.body, expectedFallback)
    }

    // MARK: - Appearance Settings UI Contracts

    func testAppearanceSettingsViewFollowsThemeAndAccessibilityContracts() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "QLexi/macOS/Views/Settings/AppearanceSettingsView.swift")
        let source = try String(contentsOf: url, encoding: .utf8)

        XCTAssertTrue(source.contains("@AppStorage(ThemeSettings.Keys.appearanceMode)"))
        XCTAssertTrue(source.contains("@AppStorage(ThemeSettings.Keys.accentColor)"))
        XCTAssertTrue(source.contains("@AppStorage(ThemeSettings.Keys.fontFamily)"))
        XCTAssertTrue(source.contains("@AppStorage(ThemeSettings.Keys.fontSize)"))
        XCTAssertTrue(source.contains("@AppStorage(ThemeSettings.Keys.compactMode)"))
        XCTAssertTrue(source.contains("Reset to Defaults"))
        XCTAssertTrue(source.contains("기본값 복원"))
        XCTAssertTrue(source.contains("en: \"Preview\""))
        XCTAssertTrue(source.contains("FontSizeStepButton"))
        XCTAssertTrue(source.contains(".frame(maxWidth: .infinity)"))
        XCTAssertFalse(source.contains(".frame(width: 120)"))
        XCTAssertFalse(source.contains("Color.accentColor"))
        XCTAssertFalse(source.contains("Color.secondary"))
        XCTAssertFalse(source.contains("theme.brandPrimaryMuted"))
    }
}
