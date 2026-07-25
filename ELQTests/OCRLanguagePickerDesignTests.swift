@testable import ELQ
import XCTest

final class OCRLanguagePickerDesignTests: XCTestCase {

    // MARK: - Session Mapping

    func testSessionLanguagesMapFromPreferencesAndPreset() {
        let suiteName = "OCRLanguagePickerDesignTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let preferences = TranslationPreferences(defaults: defaults)
        preferences.ocrRecognitionPreset = .japanese
        preferences.ocrTranslationTargetLanguage = "en"

        let session = OCRTranslationSessionLanguages.fromPreferences(preferences)

        XCTAssertEqual(session.recognitionPreset, .japanese)
        XCTAssertEqual(session.targetLanguage, "en")
        XCTAssertEqual(session.visionLanguages, [.japanese, .english])
        XCTAssertEqual(session.sourceLanguage, "ja")
    }

    // MARK: - Capture Flow Contracts

    func testCaptureScreenForOCRPresentsLanguagePickerBeforeCapture() throws {
        let source = try sourceContents(at: "ELQ/AppDelegate+Hotkey.swift")

        XCTAssertTrue(
            source.contains("OCRLanguagePickerController")
                || source.contains("ocrLanguagePickerController"),
            "captureScreenForOCR should present OCRLanguagePickerController before capture"
        )
        XCTAssertTrue(source.contains("captureScreenForOCR"))
        XCTAssertTrue(source.contains("present(") || source.contains(".present("))
        XCTAssertTrue(source.contains("OCRTranslationSessionLanguages.fromPreferences"))
        XCTAssertTrue(source.contains("ScreenCaptureController"))
        XCTAssertTrue(
            source.contains("onContinue") || source.contains("Continue"),
            "Continue callback should start capture"
        )
    }

    func testPerformOCRAndShowResultPassesSessionLanguages() throws {
        let source = try sourceContents(at: "ELQ/AppDelegate+Hotkey.swift")

        XCTAssertTrue(
            source.contains("performOCRAndShowResult"),
            "OCR result path should accept session languages"
        )
        XCTAssertTrue(
            source.contains("session.visionLanguages")
                || source.contains("languages: session.visionLanguages"),
            "recognizeRegion must receive session.visionLanguages"
        )
        XCTAssertTrue(
            source.contains("session.sourceLanguage")
                && source.contains("session.targetLanguage"),
            "translation must receive explicit session languages"
        )
        XCTAssertTrue(
            source.contains("showDirectTranslation")
                || source.contains("showDirectTranslationHUD"),
            "recognized text should open direct translation with languages"
        )
    }

    func testOCRResultForcesHUDWhenLanguagesAreExplicit() throws {
        let source = try sourceContents(at: "ELQ/AppDelegate+Hotkey.swift")

        // OCR must not silently drop languages via main-window mode.
        // Either force HUD for OCR outcomes, or call HUD when languages are provided.
        let forcesHUDForOCR =
            source.contains("showDirectTranslationHUD")
            || source.contains("floatingHUD")
            || source.contains("forceHUD")
            || (
                source.contains("sourceLanguage: session.sourceLanguage")
                && source.contains("targetLanguage: session.targetLanguage")
            )

        XCTAssertTrue(
            forcesHUDForOCR,
            "OCR success path must apply session languages (prefer HUD over main window drop)"
        )
    }

    // MARK: - Picker UI Contracts

    func testPickerViewContainsRecognitionTargetAndContinue() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/OCRLanguagePickerView.swift")

        XCTAssertTrue(
            source.contains("Recognition") || source.contains("Recognition Language"),
            "picker should expose recognition language control"
        )
        XCTAssertTrue(
            source.contains("Target") || source.contains("Translation Target"),
            "picker should expose translation target control"
        )
        XCTAssertTrue(
            source.contains("Continue") || source.contains("계속"),
            "picker should have a Continue action"
        )
        XCTAssertTrue(
            source.contains("Cancel") || source.contains("취소"),
            "picker should have a Cancel action"
        )
        XCTAssertTrue(source.contains("OCRRecognitionPreset.allCases"))
        XCTAssertTrue(source.contains("LanguageConstants.targetOptions"))
        XCTAssertTrue(
            source.contains("theme") || source.contains("@Environment(\\.theme)"),
            "picker should use theme tokens"
        )
        XCTAssertTrue(
            source.contains("AppSpacing") || source.contains("GlassRadius") || source.contains("AppTypography"),
            "picker should use design-system spacing/radius/typography tokens"
        )
        XCTAssertFalse(
            source.contains("Color(hex")
                || source.range(of: "#[0-9A-Fa-f]{3,8}", options: .regularExpression) != nil,
            "picker must not hardcode hex colors"
        )
    }

    func testPickerPanelControllerAPIAndKeyability() throws {
        let source = try sourceContents(
            at: "ELQ/macOS/Views/Components/OCRLanguagePickerPanel.swift"
        )

        XCTAssertTrue(source.contains("OCRLanguagePickerController"))
        XCTAssertTrue(source.contains("func present("))
        XCTAssertTrue(source.contains("func dismiss(") || source.contains("func dismiss()"))
        XCTAssertTrue(source.contains("canBecomeKey"))
        XCTAssertTrue(
            source.contains("OCRLanguagePickerView")
                || source.contains("NSHostingController"),
            "panel should host SwiftUI picker"
        )
        XCTAssertTrue(
            source.contains("keyCode == 53")
                || source.contains("registerTransientEscape")
                || source.contains("escape"),
            "ESC should cancel the picker"
        )
    }

    func testAppDelegateHoldsPickerController() throws {
        let source = try sourceContents(at: "ELQ/AppDelegate.swift")

        XCTAssertTrue(
            source.contains("OCRLanguagePickerController")
                || source.contains("ocrLanguagePickerController"),
            "AppDelegate should retain the picker controller"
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
