//
//  MockURLProtocol.swift
//  QLexiTests
//

import Foundation

final class MockURLProtocol: URLProtocol {

    // MARK: - Types

    private enum MockResponse {
        case success(statusCode: Int, data: Data)
        case failure(Error)
    }

    // MARK: - Properties

    private static let lock = NSLock()
    private static var responses: [String: MockResponse] = [:]

    // MARK: - Public Methods

    static func registerSuccess(statusCode: Int = 200, data: Data, for url: URL) {
        lock.lock()
        responses[url.absoluteString] = .success(statusCode: statusCode, data: data)
        lock.unlock()
    }

    static func registerFailure(_ error: Error, for url: URL) {
        lock.lock()
        responses[url.absoluteString] = .failure(error)
        lock.unlock()
    }

    static func reset() {
        lock.lock()
        responses.removeAll()
        lock.unlock()
    }

    // MARK: - Private Methods

    private static func takeResponse(for url: URL) -> MockResponse? {
        lock.lock()
        defer { lock.unlock() }
        return responses.removeValue(forKey: url.absoluteString)
    }

    // MARK: - URLProtocol

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url,
              let mockResponse = MockURLProtocol.takeResponse(for: url) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        switch mockResponse {
        case .success(let statusCode, let data):
            guard let response = HTTPURLResponse(
                url: url,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            ) else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let error):
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
