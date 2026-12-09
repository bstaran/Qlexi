//
//  VocabularyVerbFormsDisplayTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class VocabularyVerbFormsDisplayTests: XCTestCase {

    func testFormatsPresentPastAndPastParticiple() {
        let text = VocabularyVerbFormsDisplay.line(
            word: "went",
            baseForm: "go",
            forms: "past: went, p.p.: gone"
        )
        XCTAssertEqual(text, "pres. go / past went / p.p. gone")
    }

    func testSegmentsMatchLabeledValues() {
        let segments = VocabularyVerbFormsDisplay.segments(
            word: "went",
            baseForm: "go",
            forms: "past: went, p.p.: gone"
        )
        XCTAssertEqual(
            segments,
            [
                .init(label: "pres.", value: "go"),
                .init(label: "past", value: "went"),
                .init(label: "p.p.", value: "gone")
            ]
        )
    }

    func testUsesWordWhenBaseFormNil() {
        let text = VocabularyVerbFormsDisplay.line(
            word: "go",
            baseForm: nil,
            forms: "past: went, p.p.: gone"
        )
        XCTAssertEqual(text, "pres. go / past went / p.p. gone")
    }

    func testReturnsNilWhenFormsMissing() {
        XCTAssertNil(
            VocabularyVerbFormsDisplay.line(word: "apple", baseForm: nil, forms: nil)
        )
    }

    func testReturnsNilWhenOnlyComparativeForms() {
        XCTAssertNil(
            VocabularyVerbFormsDisplay.line(
                word: "beautiful",
                baseForm: nil,
                forms: "comparative: more beautiful, superlative: most beautiful"
            )
        )
    }

    func testAcceptsPastParticipleLabel() {
        let text = VocabularyVerbFormsDisplay.line(
            word: "go",
            baseForm: nil,
            forms: "past: went, past participle: gone"
        )
        XCTAssertEqual(text, "pres. go / past went / p.p. gone")
    }

    func testPastOnlyOmitsMissingParticiple() {
        let text = VocabularyVerbFormsDisplay.line(
            word: "walk",
            baseForm: nil,
            forms: "past: walked"
        )
        XCTAssertEqual(text, "pres. walk / past walked")
    }
}
