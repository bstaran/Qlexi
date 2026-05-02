//
//  RequestCapturingProtocol.swift
//  ELQTests
//

import Foundation

final class RequestCapturingProtocol: URLProtocol {

    // MARK: - Properties

    static var capturedRequest: URLRequest?
    static var responseData: Data = Data()

    // MARK: - Public Methods

    static func reset() {
        capturedRequest = nil
        responseData = Data()
    }

    // MARK: - URLProtocol

    override class func canInit(with request: URLRequest) -> Bool {
        capturedRequest = request
        return true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.responseData)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
