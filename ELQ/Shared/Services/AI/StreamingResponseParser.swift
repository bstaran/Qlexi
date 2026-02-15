//
//  StreamingResponseParser.swift
//  ELQ
//

import Foundation

// MARK: - Streaming Response Parser

/// SSE(Server-Sent Events) 스트리밍 응답을 파싱하는 공통 유틸리티
enum StreamingResponseParser {

    /// SSE 스트림에서 텍스트 청크를 추출하여 AsyncStream으로 변환합니다.
    /// - Parameters:
    ///   - bytes: URLSession.bytes의 비동기 바이트 스트림
    ///   - providerName: 디버그 로깅을 위한 프로바이더 이름
    ///   - extractText: SSE 데이터 JSON에서 텍스트를 추출하는 클로저
    /// - Returns: 텍스트 청크를 순차적으로 전달하는 AsyncStream
    nonisolated static func parseSSEStream(
        bytes: URLSession.AsyncBytes,
        providerName: String,
        extractText: @escaping @Sendable ([String: Any]) -> String?
    ) -> AsyncStream<String> {
        return AsyncStream<String> { continuation in
            let task = Task {
                do {
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }

                        guard line.hasPrefix("data: ") else { continue }
                        let jsonString = String(line.dropFirst(6))

                        if jsonString == "[DONE]" { break }

                        guard let data = jsonString.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                            continue
                        }

                        if let text = extractText(json) {
                            continuation.yield(text)
                        }
                    }
                } catch {
                    #if DEBUG
                    print("[DEBUG] \(providerName) streaming error: \(error.localizedDescription)")
                    #endif
                }
                continuation.finish()
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }

    /// 스트리밍 요청의 HTTP 응답 상태를 검증하고, 오류 시 적절한 에러를 throw합니다.
    /// - Parameters:
    ///   - httpResponse: HTTP 응답
    ///   - bytes: 에러 데이터를 읽기 위한 비동기 바이트 스트림
    ///   - parseErrorMessage: 에러 데이터에서 메시지를 추출하는 옵셔널 클로저
    nonisolated static func validateStreamingResponse(
        _ httpResponse: HTTPURLResponse,
        bytes: URLSession.AsyncBytes,
        parseErrorMessage: ((_ data: Data) -> String?)? = nil
    ) async throws {
        guard httpResponse.statusCode != 200 else { return }

        var errorData = Data()
        for try await byte in bytes {
            errorData.append(byte)
        }

        switch httpResponse.statusCode {
        case 401, 403:
            throw AIServiceError.invalidAPIKey
        case 429:
            throw AIServiceError.rateLimitExceeded
        default:
            let message = parseErrorMessage?(errorData) ?? String(data: errorData, encoding: .utf8)
            throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: message)
        }
    }
}
