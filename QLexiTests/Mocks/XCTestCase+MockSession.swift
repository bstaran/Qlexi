//
//  XCTestCase+MockSession.swift
//  QLexiTests
//

import XCTest

extension XCTestCase {

    func makeMockSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
    }

    func makeCapturingSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [RequestCapturingProtocol.self]
        return URLSession(configuration: config)
    }
}
