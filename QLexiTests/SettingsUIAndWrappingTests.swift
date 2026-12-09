@testable import QLexi
import XCTest

final class SettingsUIAndWrappingTests: XCTestCase {
    // MARK: - Text Wrapping Tests

    func testSettingsTextWrappingLeavesPureEnglishTextUnchanged() {
        let input = "Optional. off, auto, minimal/low/medium/high or a token budget number"
        XCTAssertEqual(SettingsTextWrapping.format(input), input)
    }

    func testSettingsTextWrappingProtectsKoreanWordsAcrossSpaces() {
        let input = "화면을 캡처하여 OCR 번역합니다."
        let formatted = SettingsTextWrapping.format(input)
        let joiner = "\u{2060}"

        XCTAssertEqual(
            formatted,
            "화\(joiner)면\(joiner)을 캡\(joiner)처\(joiner)하\(joiner)여 OCR 번\(joiner)역\(joiner)합\(joiner)니\(joiner)다\(joiner)."
        )
    }

    func testSettingsTextWrappingKeepsSlashSeparatorsBreakable() {
        let input = "한국어/영어 번역"
        let formatted = SettingsTextWrapping.format(input)
        let joiner = "\u{2060}"

        XCTAssertEqual(
            formatted,
            "한\(joiner)국\(joiner)어/영\(joiner)어 번\(joiner)역"
        )
    }

    func testSettingsTextWrappingAllowsOverlyLongTokensToBreak() {
        let longToken = "아주긴단어가공백없이계속이어지는경우에는줄바꿈을허용해야합니다"
        XCTAssertEqual(SettingsTextWrapping.format(longToken), longToken)
    }

    func testSettingsTextWrappingLeavesSingleKoreanCharacterUntouched() {
        XCTAssertEqual(SettingsTextWrapping.format("한 글"), "한 글")
    }

    // MARK: - Shortcut Key Parser Tests

    func testShortcutKeyParserSplitsModifiersAndMultiCharacterKeys() {
        XCTAssertEqual(ShortcutKeyParser.components(from: "⌘⇧E"), ["⌘", "⇧", "E"])
        XCTAssertEqual(ShortcutKeyParser.components(from: "⌃⌥F12"), ["⌃", "⌥", "F12"])
        XCTAssertEqual(ShortcutKeyParser.components(from: "⌘Space"), ["⌘", "Space"])
        XCTAssertEqual(ShortcutKeyParser.components(from: ""), [])
    }

    // MARK: - Modern Layout & UX Contract Tests

    func testSettingsComponentsEnforceReadableColumnAndWrappingContracts() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsComponents.swift")

        XCTAssertTrue(source.contains("SettingsLayout.maxContentWidth"))
        XCTAssertTrue(source.contains(".contentMargins(.horizontal"))
        XCTAssertTrue(source.contains("SettingsTextWrapping.format"))
        XCTAssertTrue(source.contains(".multilineTextAlignment(.leading)"))
        XCTAssertTrue(source.contains(".lineLimit(nil)"))
        XCTAssertTrue(source.contains(".layoutPriority(1)"))
        XCTAssertTrue(source.contains(".labelsHidden()"))
        XCTAssertTrue(source.contains(".textFieldStyle(.plain)"))
        XCTAssertTrue(source.contains("struct SettingsTextField"))
        XCTAssertTrue(source.contains("struct SettingsSecretField"))
        XCTAssertTrue(source.contains("func qlexiSettingsInputField"))
    }

    func testSettingsButtonsAndSegmentedPickersPreventGroupedFormClipping() throws {
        let apiSource = try sourceContents(at: "QLexi/macOS/Views/Settings/APISettingsView.swift")
        let generalSource = try sourceContents(at: "QLexi/macOS/Views/Settings/GeneralSettingsView.swift")
        let shortcutsSource = try sourceContents(at: "QLexi/macOS/Views/Settings/ShortcutsSettingsView.swift")

        XCTAssertTrue(apiSource.contains(".labelStyle(.titleAndIcon)"))
        XCTAssertTrue(shortcutsSource.contains(".labelStyle(.titleAndIcon)"))
        XCTAssertTrue(generalSource.contains(".labelStyle(.titleAndIcon)"))
        XCTAssertFalse(apiSource.contains("segmentedControlWidth"))
        XCTAssertFalse(generalSource.contains("segmentedControlWidth"))
    }

    func testProviderSettingsUseUnifiedSettingsTextAndSecretFields() throws {
        for path in [
            "QLexi/macOS/Views/Settings/ProviderSettingsFields.swift",
            "QLexi/macOS/Views/Settings/OpenRouterSettingsFields.swift",
            "QLexi/macOS/Views/Settings/CustomProviderSettingsFields.swift",
            "QLexi/macOS/Views/Settings/AddCustomProviderSheet.swift",
            "QLexi/macOS/Views/Settings/ProviderProfileSettingsFields.swift",
            "QLexi/macOS/Views/Settings/AddProviderProfileSheet.swift"
        ] {
            let source = try sourceContents(at: path)

            XCTAssertTrue(source.contains("SettingsTextField("), path)
            XCTAssertTrue(source.contains("SettingsSecretField("), path)
            XCTAssertFalse(source.contains(".textFieldStyle(.roundedBorder)"), path)
        }
    }

    func testShortcutsRecorderCancelsOnEscapeKey() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Settings/ShortcutsSettingsView.swift")

        XCTAssertTrue(source.contains("kVK_Escape"))
        XCTAssertTrue(source.contains("ShortcutKeyParser.components"))
        XCTAssertTrue(source.contains("resetSingleShortcut"))
        XCTAssertTrue(source.contains("Capsule()"))
        XCTAssertTrue(source.contains("Image(systemName: \"xmark\")"))
        XCTAssertFalse(source.contains("KeyTag("))
    }

    func testGeneralSettingsUsesSharedShortcutKeyParser() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Settings/GeneralSettingsView.swift")

        XCTAssertTrue(source.contains("ShortcutKeyParser.components"))
        XCTAssertFalse(source.contains("shortcutDisplayText.map { String($0) }"))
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
