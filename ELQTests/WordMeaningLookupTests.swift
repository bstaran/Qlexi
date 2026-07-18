//
//  WordMeaningLookupTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

final class WordMeaningLookupTests: XCTestCase {

    func testParseExtractsJSONObject() {
        let response = """
        Here you go:
        {
          "meaning": "달리다",
          "usage": "빠르게 이동하다",
          "forms": "past: ran, p.p.: run",
          "baseForm": "run"
        }
        """

        let info = WordMeaningLookup.parse(response)

        XCTAssertEqual(info.meaning, "달리다")
        XCTAssertEqual(info.usage, "빠르게 이동하다")
        XCTAssertEqual(info.forms, "past: ran, p.p.: run")
        XCTAssertEqual(info.baseForm, "run")
    }

    func testParseTreatsNullStringsAsNil() {
        let response = """
        {"meaning":"사과","usage":"과일","forms":"null","baseForm":"null"}
        """

        let info = WordMeaningLookup.parse(response)

        XCTAssertEqual(info.meaning, "사과")
        XCTAssertNil(info.forms)
        XCTAssertNil(info.baseForm)
    }

    func testParseFallsBackWhenJSONMissing() {
        let info = WordMeaningLookup.parse("plain text meaning")

        XCTAssertEqual(info.meaning, "plain text meaning")
        XCTAssertEqual(info.usage, "")
        XCTAssertNil(info.forms)
    }

    func testDisplaySegmentsDelegatesToVerbFormsDisplay() {
        let info = WordMeaningInfo(
            meaning: "가다",
            usage: "",
            forms: "past: went, p.p.: gone",
            baseForm: "go"
        )

        let segments = WordMeaningLookup.displaySegments(word: "went", info: info)

        XCTAssertEqual(segments?.map(\.label), ["pres.", "past", "p.p."])
        XCTAssertEqual(segments?.map(\.value), ["go", "went", "gone"])
    }
}
