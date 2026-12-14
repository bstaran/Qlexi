@testable import QLexi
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

    func testCaptureScreenForOCRStartsCaptureWithoutPicker() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
        XCTAssertTrue(source.contains("func captureScreenForOCR"))
        XCTAssertTrue(source.contains("startScreenCaptureForOCR"))
        XCTAssertTrue(source.contains("OCRTranslationSessionLanguages.fromPreferences"))

        let defaultCaptureBody = try functionBody(named: "captureScreenForOCR", in: source)
        XCTAssertTrue(
            defaultCaptureBody.contains("startScreenCaptureForOCR"),
            "captureScreenForOCR should call startScreenCaptureForOCR directly"
        )
        XCTAssertFalse(
            defaultCaptureBody.contains(".present(") || defaultCaptureBody.contains("present("),
            "default captureScreenForOCR must not present the language picker"
        )
        XCTAssertFalse(
            defaultCaptureBody.contains("OCRLanguagePickerController"),
            "default captureScreenForOCR must not touch OCRLanguagePickerController"
        )
    }

    func testLanguagePickerPathPersistsThenCaptures() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
        XCTAssertTrue(
            source.contains("onCaptureScreenWithLanguagePicker")
                || source.contains("captureScreenForOCRWithLanguagePicker")
        )
        XCTAssertTrue(source.contains("persist(to:") || source.contains(".persist("))
        XCTAssertTrue(source.contains("OCRLanguagePickerController"))

        let pickerBody = try functionBody(named: "captureScreenForOCRWithLanguagePicker", in: source)
        XCTAssertTrue(
            pickerBody.contains(".present(") || pickerBody.contains("present("),
            "language picker path should present OCRLanguagePickerController"
        )
        XCTAssertTrue(
            pickerBody.contains("OCRLanguagePickerController")
                || pickerBody.contains("ocrLanguagePickerController"),
            "language picker path should use OCRLanguagePickerController"
        )
        XCTAssertTrue(
            pickerBody.contains("persist(to:") || pickerBody.contains(".persist("),
            "Continue should persist session languages before capture"
        )
        XCTAssertTrue(
            pickerBody.contains("startScreenCaptureForOCR"),
            "Continue should start capture after persist"
        )
    }

    func testDirectTranslationControllerAcceptsAIUsagePurpose() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/DirectTranslationController.swift"
        )
        XCTAssertTrue(source.contains("purpose: AIUsagePurpose"))
        XCTAssertTrue(
            source.contains("DirectTranslationViewModel(")
                && source.contains("purpose: purpose,")
                && source.contains("vocabularyViewModel: vocabularyViewModel"),
            "controller should build the HUD view model with purpose and the shared vocabulary view model"
        )
    }

    func testPerformOCRAndShowResultPassesSessionLanguages() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")

        XCTAssertTrue(
            source.contains("performOCRAndShowResult"),
            "OCR result path should accept session languages"
        )
        XCTAssertTrue(
            source.contains("captureAndRecognize")
                || source.contains("recognizeImage")
                || source.contains("recognizeRegion"),
            "OCR path must call capture/recognize pipeline"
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
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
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

    func testOCRSuccessPassesCaptureContextToHUD() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
        let successPath = try ocrRecognizedSuccessPath(in: source)

        XCTAssertTrue(
            successPath.contains("OCRCaptureContext("),
            "OCR success path must build OCRCaptureContext"
        )
        XCTAssertTrue(
            successPath.contains("rect: rect") || successPath.contains("rect:rect"),
            "OCRCaptureContext must include capture rect"
        )
        XCTAssertTrue(
            successPath.contains("displayID: displayID") || successPath.contains("displayID:displayID"),
            "OCRCaptureContext must include displayID"
        )
        XCTAssertTrue(
            successPath.contains("recognitionPreset: session.recognitionPreset")
                || successPath.contains("recognitionPreset:session.recognitionPreset"),
            "OCRCaptureContext must include session.recognitionPreset"
        )
        XCTAssertTrue(
            successPath.contains("ocrCaptureContext:") || successPath.contains("ocrCaptureContext :"),
            "OCR success path must pass ocrCaptureContext into HUD presentation"
        )
        XCTAssertTrue(
            source.contains("ocrCaptureContext: OCRCaptureContext?"),
            "showDirectTranslationHUD must accept optional OCRCaptureContext"
        )
    }

    func testDirectTranslationControllerWiresOCRCaptureContext() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/DirectTranslationController.swift"
        )

        XCTAssertTrue(
            source.contains("ocrCaptureContext: OCRCaptureContext?"),
            "DirectTranslationController present/show must accept optional OCRCaptureContext"
        )
        XCTAssertTrue(
            source.contains("attachOCRCaptureContext"),
            "Controller must attach OCRCaptureContext to the ViewModel"
        )
        XCTAssertTrue(
            source.contains("ocrRegionRecognizer"),
            "Controller must wire ocrRegionRecognizer for reOCR"
        )
        XCTAssertTrue(
            source.contains("OCRTranslationPipeline.shared.recognizeRegion")
                || source.contains("recognizeRegion("),
            "ocrRegionRecognizer must call OCRTranslationPipeline.recognizeRegion"
        )
        XCTAssertTrue(
            source.contains(".recognized") && source.contains(".success"),
            "recognized outcome must map to Result.success"
        )
        XCTAssertTrue(
            source.contains(".failure"),
            "empty/no-text and other failures must map to Result.failure"
        )
    }

    // MARK: - HUD Language Controls Contracts

    func testDirectTranslationViewExposesRecognitionPresetControls() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")

        XCTAssertTrue(
            source.contains("updateOCRRecognitionPreset"),
            "HUD should wire recognition changes through updateOCRRecognitionPreset"
        )
        XCTAssertTrue(
            source.contains("OCRRecognitionPreset"),
            "HUD should use OCRRecognitionPreset for recognition selection"
        )
        XCTAssertTrue(
            source.contains("Recognition Language") || source.contains("Recognition"),
            "HUD should expose recognition language control"
        )
        XCTAssertTrue(
            source.contains("Translation Target") || source.contains("Target"),
            "HUD should keep translation target control"
        )
        XCTAssertTrue(
            source.contains("updateOCRTargetLanguage"),
            "HUD should keep updateOCRTargetLanguage for target changes"
        )
        XCTAssertEqual(source.components(separatedBy: "MenuPicker(").count - 1, 2)
        XCTAssertFalse(source.contains(".pickerStyle(.menu)"))
    }

    func testEmptyOCRPresentsRetryPickerInsteadOfDeadEndAlert() throws {
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
        let emptyPath = try ocrOutcomePath(in: source, caseName: "ignoredEmptyOrNoText")

        XCTAssertTrue(
            emptyPath.contains("presentOCRLanguageRetry")
                || emptyPath.contains("retryEmptyOCR"),
            "Empty OCR must open retry language picker"
        )
        XCTAssertTrue(
            source.contains("recognizeImage"),
            "Retry path must re-run OCR on the same image via recognizeImage"
        )
        XCTAssertTrue(
            source.contains("persist(to:"),
            "Retry Continue should persist session languages to Preferences"
        )
    }

    func testRetryPickerModeCopy() {
        XCTAssertEqual(OCRLanguagePickerMode.retryEmptyOCR.title(in: .korean), "텍스트를 찾을 수 없습니다")
        XCTAssertEqual(OCRLanguagePickerMode.retryEmptyOCR.title(in: .english), "No Text Found")
        XCTAssertNotNil(OCRLanguagePickerMode.retryEmptyOCR.subtitle(in: .korean))
        XCTAssertNotNil(OCRLanguagePickerMode.retryEmptyOCR.subtitle(in: .english))
        XCTAssertEqual(OCRLanguagePickerMode.retryEmptyOCR.continueTitle(in: .korean), "다시 시도")
        XCTAssertEqual(OCRLanguagePickerMode.retryEmptyOCR.continueTitle(in: .english), "Retry")
        XCTAssertEqual(OCRLanguagePickerMode.configure.continueTitle(in: .korean), "계속")
        XCTAssertEqual(OCRLanguagePickerMode.configure.continueTitle(in: .english), "Continue")
        XCTAssertNil(OCRLanguagePickerMode.configure.subtitle(in: .korean))
        XCTAssertNil(OCRLanguagePickerMode.configure.subtitle(in: .english))
    }

    // MARK: - Picker UI Contracts

    func testPickerViewContainsRecognitionTargetAndContinue() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/OCRLanguagePickerView.swift")

        XCTAssertTrue(
            source.contains("Recognition") || source.contains("Recognition Language"),
            "picker should expose recognition language control"
        )
        XCTAssertTrue(
            source.contains("Target") || source.contains("Translation Target"),
            "picker should expose translation target control"
        )
        XCTAssertTrue(
            source.contains("Continue")
                || source.contains("계속")
                || source.contains("continueTitle")
                || source.contains("다시 시도"),
            "picker should have a Continue / retry action"
        )
        XCTAssertTrue(
            source.contains("OCRLanguagePickerMode") || source.contains("mode:"),
            "picker should support configure / retry modes"
        )
        XCTAssertTrue(
            source.contains("Cancel") || source.contains("취소"),
            "picker should have a Cancel action"
        )
        XCTAssertTrue(source.contains("OCRRecognitionPreset.allCases"))
        XCTAssertTrue(source.contains("LanguageConstants.targetOptions"))
        XCTAssertEqual(source.components(separatedBy: "MenuPicker(").count - 1, 2)
        XCTAssertFalse(source.contains(".pickerStyle(.menu)"))
        XCTAssertTrue(source.contains(".appButtonStyle(.secondaryLarge)"))
        XCTAssertTrue(source.contains(".appButtonStyle(.primary)"))
        XCTAssertTrue(source.contains(".keyboardShortcut(.cancelAction)"))
        XCTAssertTrue(source.contains(".keyboardShortcut(.defaultAction)"))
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
            at: "QLexi/macOS/Views/Components/OCRLanguagePickerPanel.swift"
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
        let source = try sourceContents(at: "QLexi/AppDelegate.swift")

        XCTAssertTrue(
            source.contains("OCRLanguagePickerController")
                || source.contains("ocrLanguagePickerController"),
            "AppDelegate should retain the picker controller"
        )
    }

    // MARK: - Hotkey Alternate Contracts

    func testHotkeyServiceRegistersLanguagePickerAlternate() throws {
        let source = try sourceContents(at: "QLexi/macOS/Services/HotkeyService.swift")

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
        let source = try sourceContents(at: "QLexi/AppDelegate+Hotkey.swift")
        let setupHotkeyBody = try functionBody(named: "setupHotkey", in: source)

        XCTAssertTrue(
            setupHotkeyBody.contains("onCaptureScreenWithLanguagePicker"),
            "setupHotkey should wire onCaptureScreenWithLanguagePicker"
        )
        XCTAssertTrue(
            setupHotkeyBody.contains("captureScreenForOCRWithLanguagePicker"),
            "Option alternate should call captureScreenForOCRWithLanguagePicker"
        )
        XCTAssertTrue(
            setupHotkeyBody.contains("onCaptureScreen"),
            "setupHotkey should wire onCaptureScreen"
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
        try ocrOutcomePath(in: source, caseName: "recognized")
    }

    private func ocrOutcomePath(in source: String, caseName: String) throws -> String {
        let marker = "case .\(caseName)"
        guard let start = source.range(of: marker) else {
            struct MissingPath: Error {}
            XCTFail("OCR path (\(marker)) missing in AppDelegate+Hotkey.swift")
            throw MissingPath()
        }
        let searchStart = start.upperBound
        guard let end = source.range(of: "case .", range: searchStart..<source.endIndex) else {
            struct MissingPath: Error {}
            XCTFail("Could not isolate OCR \(marker) path")
            throw MissingPath()
        }
        return String(source[start.lowerBound..<end.lowerBound])
    }

    /// Extracts the body of `func <name>(...)` by brace matching from the first `{`.
    /// Matches `func <name>(` so shorter names are not prefixes of longer ones
    /// (e.g. `captureScreenForOCR` vs `captureScreenForOCRWithLanguagePicker`).
    private func functionBody(named name: String, in source: String) throws -> String {
        struct MissingFunction: Error {}
        let pattern = "func \(name)("
        guard let nameRange = source.range(of: pattern) else {
            XCTFail("Function \(name) missing in source")
            throw MissingFunction()
        }
        guard let openBrace = source[nameRange.upperBound...].firstIndex(of: "{") else {
            XCTFail("Opening brace missing for function \(name)")
            throw MissingFunction()
        }

        var depth = 0
        var index = openBrace
        while index < source.endIndex {
            let character = source[index]
            if character == "{" {
                depth += 1
            } else if character == "}" {
                depth -= 1
                if depth == 0 {
                    let bodyStart = source.index(after: openBrace)
                    return String(source[bodyStart..<index])
                }
            }
            index = source.index(after: index)
        }

        XCTFail("Could not find closing brace for function \(name)")
        throw MissingFunction()
    }
}
