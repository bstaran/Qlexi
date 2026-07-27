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
        preferences.ocrTranslationTargetLanguage = "ko"

        let session = OCRTranslationSessionLanguages.fromPreferences(preferences)

        XCTAssertEqual(session.recognitionPreset, .japanese)
        XCTAssertEqual(session.targetLanguage, "ko")
        XCTAssertEqual(session.visionLanguages, [.japanese, .english])
        XCTAssertEqual(session.sourceLanguage, "ja")
    }

    func testPersistWritesRecognitionAndTargetToPreferences() {
        let suiteName = "OCRSessionPersist.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let preferences = TranslationPreferences(defaults: defaults)
        preferences.ocrRecognitionPreset = .koreanEnglish
        preferences.ocrTranslationTargetLanguage = "ko"

        let session = OCRTranslationSessionLanguages(
            recognitionPreset: .japanese,
            targetLanguage: "en"
        )
        session.persist(to: preferences)

        XCTAssertEqual(preferences.ocrRecognitionPreset, .japanese)
        XCTAssertEqual(preferences.ocrTranslationTargetLanguage, "en")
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

    func testDirectTranslationControllerAcceptsAIUsagePurpose() throws {
        let source = try sourceContents(
            at: "ELQ/macOS/Views/Components/DirectTranslationPanel.swift"
        )
        XCTAssertTrue(source.contains("purpose: AIUsagePurpose"))
        XCTAssertTrue(source.contains("DirectTranslationViewModel(purpose: purpose)"))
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
        let successPath = try ocrRecognizedSuccessPath(in: source)

        // OCR must not silently drop languages via main-window mode.
        // Require BOTH a forced-HUD call and explicit session languages on the OCR success path.
        XCTAssertTrue(
            successPath.contains("showDirectTranslationHUD"),
            "OCR success path must call showDirectTranslationHUD (force HUD)"
        )
        XCTAssertTrue(
            successPath.contains("sourceLanguage: session.sourceLanguage")
                || successPath.contains("sourceLanguage:session.sourceLanguage"),
            "OCR success path must pass explicit sourceLanguage near the HUD call"
        )
        XCTAssertTrue(
            successPath.contains("targetLanguage: session.targetLanguage")
                || successPath.contains("targetLanguage:session.targetLanguage"),
            "OCR success path must pass explicit targetLanguage near the HUD call"
        )
        XCTAssertTrue(
            successPath.contains("purpose: .ocrTranslation")
                || successPath.contains("purpose:.ocrTranslation"),
            "OCR success path must use OCR translation AI purpose"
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

    // MARK: - Hotkey Alternate Contracts

    func testHotkeyServiceRegistersLanguagePickerAlternate() throws {
        let source = try sourceContents(at: "ELQ/macOS/Services/HotkeyService.swift")

        XCTAssertTrue(
            source.contains("onCaptureScreenWithLanguagePicker"),
            "HotkeyService should expose onCaptureScreenWithLanguagePicker callback"
        )
        XCTAssertTrue(
            source.contains("ocrLanguagePickerHotkeyID") || source.contains("103"),
            "HotkeyService should use dedicated hotkey id 103 for language picker alternate"
        )
        XCTAssertTrue(
            source.contains("languagePickerVariant"),
            "HotkeyService should register alternate via languagePickerVariant()"
        )
    }

    func testAppDelegateWiresLanguagePickerHotkeyCallback() throws {
        let source = try sourceContents(at: "ELQ/AppDelegate+Hotkey.swift")

        XCTAssertTrue(
            source.contains("onCaptureScreenWithLanguagePicker"),
            "setupHotkey should wire onCaptureScreenWithLanguagePicker"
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

    /// OCR `.recognized` arm only — avoids matching HUD/language tokens elsewhere in the file.
    private func ocrRecognizedSuccessPath(in source: String) throws -> String {
        guard let start = source.range(of: "case .recognized") else {
            struct MissingPath: Error {}
            XCTFail("OCR success path (case .recognized) missing in AppDelegate+Hotkey.swift")
            throw MissingPath()
        }
        let searchStart = start.upperBound
        guard let end = source.range(of: "case .", range: searchStart..<source.endIndex) else {
            struct MissingPath: Error {}
            XCTFail("Could not isolate OCR .recognized success path")
            throw MissingPath()
        }
        return String(source[start.lowerBound..<end.lowerBound])
    }
}
