//
//  TranslationPreferencesTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class TranslationPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "TranslationPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsWhenKeysMissing() {
        let preferences = TranslationPreferences(defaults: defaults)

        XCTAssertEqual(preferences.sourceLanguage, "auto")
        XCTAssertEqual(preferences.targetLanguage, "en")
        XCTAssertTrue(preferences.enableStreaming)
        XCTAssertEqual(preferences.directPrimaryLanguage, "ko")
        XCTAssertEqual(preferences.directSecondaryLanguage, "en")
        XCTAssertEqual(preferences.apiProviderSelection, .builtIn(.claude))
        XCTAssertEqual(preferences.apiProvider, .claude)
        XCTAssertEqual(preferences.ocrRecognitionPreset, .koreanEnglish)
        XCTAssertEqual(preferences.ocrTranslationTargetLanguage, "ko")
    }

    func testOCRPreferencesDefaultValues() {
        let preferences = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(preferences.ocrRecognitionPreset, .koreanEnglish)
        XCTAssertEqual(preferences.ocrTranslationTargetLanguage, "ko")
    }

    func testOCRPreferencesRoundTrip() {
        let preferences = TranslationPreferences(defaults: defaults)
        preferences.ocrRecognitionPreset = .japanese
        preferences.ocrTranslationTargetLanguage = "en"

        let reread = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(reread.ocrRecognitionPreset, .japanese)
        XCTAssertEqual(reread.ocrTranslationTargetLanguage, "en")
    }

    func testOCRPreferencesInvalidValuesFallBack() {
        defaults.set("bogus", forKey: TranslationPreferences.Keys.ocrRecognitionPreset)
        defaults.set("   ", forKey: TranslationPreferences.Keys.ocrTranslationTargetLanguage)
        let preferences = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(preferences.ocrRecognitionPreset, .koreanEnglish)
        XCTAssertEqual(preferences.ocrTranslationTargetLanguage, "ko")
    }

    func testSwapDirectLanguages() {
        let preferences = TranslationPreferences(defaults: defaults)
        preferences.directPrimaryLanguage = "en"
        preferences.directSecondaryLanguage = "ja"

        preferences.swapDirectLanguages()

        XCTAssertEqual(preferences.directPrimaryLanguage, "ja")
        XCTAssertEqual(preferences.directSecondaryLanguage, "en")
    }

    func testEmptySourceLanguageFallsBackToAuto() {
        defaults.set("   ", forKey: TranslationPreferences.Keys.sourceLanguage)
        let preferences = TranslationPreferences(defaults: defaults)

        XCTAssertEqual(preferences.sourceLanguage, "auto")
    }

    func testApiProviderSelectionPersistsCustomID() {
        let id = UUID()
        let preferences = TranslationPreferences(defaults: defaults)

        preferences.apiProviderSelection = .custom(id)

        XCTAssertEqual(
            defaults.string(forKey: TranslationPreferences.Keys.apiProvider),
            "custom:\(id.uuidString.lowercased())"
        )
        let reread = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(reread.apiProviderSelection, .custom(id))
    }

    func testApiProviderSetterStoresBuiltInSelection() {
        let preferences = TranslationPreferences(defaults: defaults)

        preferences.apiProvider = .openai

        XCTAssertEqual(preferences.apiProviderSelection, .builtIn(.openai))
        XCTAssertEqual(defaults.string(forKey: TranslationPreferences.Keys.apiProvider), AIProvider.openai.rawValue)
    }

    func testOCRApiProviderFallsBackToGeneralWhenUnset() {
        let preferences = TranslationPreferences(defaults: defaults)
        preferences.apiProviderSelection = .builtIn(.gemini)

        XCTAssertNil(defaults.string(forKey: TranslationPreferences.Keys.ocrApiProvider))
        XCTAssertEqual(
            preferences.apiProviderSelection(for: .ocrTranslation),
            .builtIn(.gemini)
        )
    }

    func testOCRApiProviderRoundTripIsIndependentOfGeneral() {
        let preferences = TranslationPreferences(defaults: defaults)
        preferences.setApiProviderSelection(.builtIn(.claude), for: .generalTranslation)
        preferences.setApiProviderSelection(.builtIn(.openai), for: .ocrTranslation)

        let reread = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(reread.apiProviderSelection(for: .generalTranslation), .builtIn(.claude))
        XCTAssertEqual(reread.apiProviderSelection(for: .ocrTranslation), .builtIn(.openai))
        XCTAssertEqual(
            defaults.string(forKey: TranslationPreferences.Keys.ocrApiProvider),
            AIProvider.openai.rawValue
        )
    }
}
