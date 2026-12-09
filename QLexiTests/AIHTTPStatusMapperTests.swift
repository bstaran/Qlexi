//
//  AIHTTPStatusMapperTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class AIHTTPStatusMapperTests: XCTestCase {

    func testMaps401ToInvalidAPIKey() {
        let error = AIHTTPStatusMapper.map(statusCode: 401, data: Data(), errorMessage: { _, _ in nil })
        guard case .invalidAPIKey = error else {
            return XCTFail("Expected invalidAPIKey, got \(error)")
        }
    }

    func testMaps403ToInvalidAPIKey() {
        let error = AIHTTPStatusMapper.map(statusCode: 403, data: Data(), errorMessage: { _, _ in nil })
        guard case .invalidAPIKey = error else {
            return XCTFail("Expected invalidAPIKey, got \(error)")
        }
    }

    func testMaps429ToRateLimitExceeded() {
        let error = AIHTTPStatusMapper.map(statusCode: 429, data: Data(), errorMessage: { _, _ in nil })
        guard case .rateLimitExceeded = error else {
            return XCTFail("Expected rateLimitExceeded, got \(error)")
        }
    }

    func testMapsOtherStatusToServerErrorWithAdapterMessage() {
        let error = AIHTTPStatusMapper.map(
            statusCode: 500,
            data: Data("raw".utf8),
            errorMessage: { statusCode, _ in "custom-\(statusCode)" }
        )
        guard case .serverError(let statusCode, let message) = error else {
            return XCTFail("Expected serverError, got \(error)")
        }
        XCTAssertEqual(statusCode, 500)
        XCTAssertEqual(message, "custom-500")
    }
}
