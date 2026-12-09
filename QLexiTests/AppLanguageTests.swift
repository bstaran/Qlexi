@testable import QLexi
import Foundation
import XCTest

final class AppLanguageTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "QLexi.AppLanguageTests.\(UUID().uuidString)"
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

    // MARK: - AppLanguage Resolution

    func testAppLanguageDefaultsToSystemAndResolvesPreferredLanguages() {
        XCTAssertEqual(AppLanguage.current(userDefaults: userDefaults), .system)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["ko-KR", "en-US"]), .korean)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["ko"]), .korean)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["en-US"]), .english)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["ja-JP"]), .english)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: []), .english)
    }

    func testAppLanguageExplicitSelectionOverridesSystemLocale() {
        XCTAssertEqual(AppLanguage.korean.resolved(preferredLanguages: ["en-US"]), .korean)
        XCTAssertEqual(AppLanguage.english.resolved(preferredLanguages: ["ko-KR"]), .english)

        userDefaults.set(AppLanguage.english.rawValue, forKey: AppLanguage.storageKey)
        XCTAssertEqual(
            L10n.resolvedLanguage(userDefaults: userDefaults, preferredLanguages: ["ko-KR"]),
            .english
        )

        userDefaults.set(AppLanguage.korean.rawValue, forKey: AppLanguage.storageKey)
        XCTAssertEqual(
            L10n.resolvedLanguage(userDefaults: userDefaults, preferredLanguages: ["en-US"]),
            .korean
        )

        userDefaults.set("invalid_lang", forKey: AppLanguage.storageKey)
        XCTAssertEqual(AppLanguage.current(userDefaults: userDefaults), .system)
    }

    func testLocalizedModelsReturnDistinctConsistentCopyForKoreanAndEnglish() {
        XCTAssertEqual(NavigationTab.translate.label(in: .korean), "번역")
        XCTAssertEqual(NavigationTab.translate.label(in: .english), "Translate")
        XCTAssertEqual(NavigationTab.history.label(in: .korean), "기록")
        XCTAssertEqual(NavigationTab.history.label(in: .english), "History")
        XCTAssertEqual(NavigationTab.vocabulary.label(in: .korean), "단어장")
        XCTAssertEqual(NavigationTab.vocabulary.label(in: .english), "Vocabulary")

        XCTAssertEqual(SettingsWorkspace.Category.general.title(in: .korean), "일반")
        XCTAssertEqual(SettingsWorkspace.Category.general.title(in: .english), "General")
        XCTAssertEqual(SettingsWorkspace.Category.appearance.title(in: .korean), "외관")
        XCTAssertEqual(SettingsWorkspace.Category.appearance.title(in: .english), "Appearance")
        XCTAssertEqual(SettingsWorkspace.Category.shortcuts.title(in: .korean), "단축키")
        XCTAssertEqual(SettingsWorkspace.Category.shortcuts.title(in: .english), "Shortcuts")

        XCTAssertEqual(DirectTranslationDisplayMode.floatingHUD.title(in: .korean), "플로팅 창")
        XCTAssertEqual(DirectTranslationDisplayMode.floatingHUD.title(in: .english), "Floating Window")
        XCTAssertEqual(AppAppearanceMode.dark.title(in: .korean), "다크")
        XCTAssertEqual(AppAppearanceMode.dark.title(in: .english), "Dark")
        XCTAssertEqual(AppFontChoice.system.displayName(in: .korean), "시스템 기본")
        XCTAssertEqual(AppFontChoice.system.displayName(in: .english), "System Default")
        XCTAssertEqual(HistorySortOrder.newest.displayName(in: .korean), "최신순")
        XCTAssertEqual(HistorySortOrder.newest.displayName(in: .english), "Newest")
        XCTAssertEqual(MemorizationStatus.memorized.displayName(in: .korean), "암기 완료")
        XCTAssertEqual(MemorizationStatus.memorized.displayName(in: .english), "Memorized")
        XCTAssertEqual(OCRRecognitionPreset.koreanEnglish.displayName(in: .korean), "한국어 + 영어")
        XCTAssertEqual(OCRRecognitionPreset.koreanEnglish.displayName(in: .english), "Korean + English")
        XCTAssertEqual(AIUsagePurpose.generalTranslation.displayName(in: .korean), "일반 번역")
        XCTAssertEqual(AIUsagePurpose.generalTranslation.displayName(in: .english), "General Translation")
        XCTAssertEqual(OpenRouterRoutingMode.balanced.displayName(in: .korean), "균형")
        XCTAssertEqual(OpenRouterRoutingMode.balanced.displayName(in: .english), "Balanced")
    }

    func testUserFacingBrandCopyUsesQlexiConsistently() throws {
        XCTAssertEqual(HotkeyType.activateApp.displayName(in: .korean), "Qlexi 활성화")
        XCTAssertEqual(HotkeyType.activateApp.displayName(in: .english), "Activate Qlexi")
        XCTAssertTrue(HotkeyType.activateApp.description(in: .english).contains("Qlexi"))
        XCTAssertTrue(DirectTranslationDisplayMode.mainWindow.description(in: .korean).contains("Qlexi"))
        XCTAssertTrue(DirectTranslationDisplayMode.mainWindow.description(in: .english).contains("Qlexi"))

        let menu = try sourceContents(at: "QLexi/AppDelegate+Menu.swift")
        XCTAssertTrue(menu.contains("Qlexi 열기"))
        XCTAssertTrue(menu.contains("Open Qlexi"))
        XCTAssertTrue(menu.contains("Qlexi 종료"))
        XCTAssertTrue(menu.contains("Quit Qlexi"))

        let mainSidebar = try sourceContents(at: "QLexi/macOS/Views/Components/MainSidebarView.swift")
        XCTAssertTrue(mainSidebar.contains("Section(\"Qlexi\")"))

        let appDelegate = try sourceContents(at: "QLexi/AppDelegate.swift")
        XCTAssertTrue(appDelegate.contains("window.title = \"Qlexi\""))

        let infoPlist = try sourceContents(at: "QLexi/Info.plist")
        XCTAssertTrue(infoPlist.contains("Qlexi needs Accessibility"))
        XCTAssertTrue(infoPlist.contains("Qlexi needs Screen Recording"))
        XCTAssertFalse(infoPlist.contains("ELQ"))
    }

    // MARK: - Accent Color Restraint Contracts

    func testAccentColorIsNotOverusedOnLargeSurfacesHoverStatesOrDecorativeIcons() throws {
        let themeColors = try sourceContents(at: "QLexi/macOS/Views/Components/Theme/ThemeColors.swift")
        XCTAssertFalse(
            themeColors.contains("var insightsBackground: Color { brandTintSurface }"),
            "Insights pane background should stay neutral instead of accent tinted"
        )

        for path in [
            "QLexi/macOS/Views/HistoryPanelView.swift",
            "QLexi/macOS/Views/VocabularyPanelView.swift",
            "QLexi/macOS/Views/Components/WordMeaningPanelView.swift",
            "QLexi/macOS/Views/Components/HUDMarkdownDocumentView.swift"
        ] {
            let source = try sourceContents(at: path)
            XCTAssertFalse(
                source.contains("theme.brandTintSurface"),
                "\(path) should avoid accent-tinted background washes"
            )
        }

        let header = try sourceContents(at: "QLexi/macOS/Views/Components/TranslationHeaderView.swift")
        XCTAssertFalse(header.contains("theme.brandPrimaryMuted"))
        XCTAssertFalse(header.contains("theme.primaryColor"))

        let api = try sourceContents(at: "QLexi/macOS/Views/Settings/APISettingsView.swift")
        XCTAssertFalse(api.contains("theme.brandPrimaryMuted"))

        let addSheet = try sourceContents(at: "QLexi/macOS/Views/Settings/AddCustomProviderSheet.swift")
        XCTAssertFalse(addSheet.contains("theme.brandPrimaryMuted"))

        let workspace = try sourceContents(at: "QLexi/macOS/Views/Components/TranslationWorkspaceView.swift")
        XCTAssertFalse(workspace.contains("theme.brandPrimaryMuted"))

        let insights = try sourceContents(at: "QLexi/macOS/Views/Components/InsightsPaneView.swift")
        XCTAssertFalse(insights.contains("theme.primaryColor"))

        let themeModifiers = try sourceContents(at: "QLexi/macOS/Views/Components/Theme/ThemeModifiers.swift")
        XCTAssertFalse(
            themeModifiers.contains(".tint("),
            "Root ThemeModifiers must not apply container-wide .tint() that dyes borderless buttons and pickers"
        )

        let settingsComponents = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsComponents.swift")
        XCTAssertFalse(
            settingsComponents.contains(".tint("),
            "Settings form style must not apply container-wide .tint() that dyes menu pickers and secondary buttons"
        )

        let settingsSidebar = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift")
        XCTAssertFalse(
            settingsSidebar.contains("isSelected ? theme.brandPrimary : theme.textPrimary"),
            "Selected sidebar row text must stay neutral textPrimary instead of accent color"
        )

        let mainSidebar = try sourceContents(at: "QLexi/macOS/Views/Components/MainSidebarView.swift")
        XCTAssertFalse(
            mainSidebar.contains("isSelected ? theme.brandPrimary : theme.textPrimary"),
            "Main sidebar footer text must stay neutral textPrimary instead of accent color"
        )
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
