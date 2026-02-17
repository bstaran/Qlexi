import Foundation

final class HTTPTestURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
    private static var capturedRequests: [URLRequest] = []

    static func registerHandler(_ handler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)) {
        lock.lock()
        defer { lock.unlock() }
        self.handler = handler
    }

    static func latestRequest() -> URLRequest? {
        lock.lock()
        defer { lock.unlock() }
        return capturedRequests.last
    }

    static func reset() {
        lock.lock()
        defer { lock.unlock() }
        handler = nil
        capturedRequests.removeAll()
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard request.url != nil else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        let handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
        HTTPTestURLProtocol.lock.lock()
        HTTPTestURLProtocol.capturedRequests.append(request)
        handler = HTTPTestURLProtocol.handler
        HTTPTestURLProtocol.lock.unlock()

        guard let handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
