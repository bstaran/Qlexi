import Foundation

final class SSEStreamingTestURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static var statusCode: Int = 200
    private static var headerFields: [String: String] = [:]
    private static var chunks: [Data] = []
    private static var chunkDelayNanoseconds: UInt64 = 0
    private static var capturedRequests: [URLRequest] = []

    static func configure(
        statusCode: Int = 200,
        headerFields: [String: String] = [:],
        chunks: [Data],
        chunkDelayNanoseconds: UInt64 = 0
    ) {
        lock.lock()
        defer { lock.unlock() }
        self.statusCode = statusCode
        self.headerFields = headerFields
        self.chunks = chunks
        self.chunkDelayNanoseconds = chunkDelayNanoseconds
    }

    static func latestRequest() -> URLRequest? {
        lock.lock()
        defer { lock.unlock() }
        return capturedRequests.last
    }

    static func reset() {
        lock.lock()
        defer { lock.unlock() }
        statusCode = 200
        headerFields = [:]
        chunks = []
        chunkDelayNanoseconds = 0
        capturedRequests.removeAll()
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        let snapshot: (statusCode: Int, headerFields: [String: String], chunks: [Data], chunkDelayNanoseconds: UInt64)
        SSEStreamingTestURLProtocol.lock.lock()
        SSEStreamingTestURLProtocol.capturedRequests.append(request)
        snapshot = (
            statusCode: SSEStreamingTestURLProtocol.statusCode,
            headerFields: SSEStreamingTestURLProtocol.headerFields,
            chunks: SSEStreamingTestURLProtocol.chunks,
            chunkDelayNanoseconds: SSEStreamingTestURLProtocol.chunkDelayNanoseconds
        )
        SSEStreamingTestURLProtocol.lock.unlock()

        guard let response = HTTPURLResponse(
            url: url,
            statusCode: snapshot.statusCode,
            httpVersion: nil,
            headerFields: snapshot.headerFields
        ) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)

        for chunk in snapshot.chunks {
            if snapshot.chunkDelayNanoseconds > 0 {
                let delaySeconds = Double(snapshot.chunkDelayNanoseconds) / 1_000_000_000
                Thread.sleep(forTimeInterval: delaySeconds)
            }
            client?.urlProtocol(self, didLoad: chunk)
        }

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
