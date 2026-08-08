//
//  ChatViewModel+Streaming.swift
//  ELQ
//

import Foundation

// MARK: - Streaming & Async Task Execution

extension ChatViewModel {
    // MARK: - Streaming Methods

    /// 스트리밍 방식으로 번역을 수행합니다.
    internal func translateStreaming(text: String, sourceLanguage: String, targetLanguage: String) {
        performStreamingTask { [weak self] service in
            guard let self else { return }
            #if DEBUG
            print("[DEBUG] service.translateStreaming 호출 시작")
            #endif
            let stream = try await service.translateStreaming(
                text: text,
                from: sourceLanguage,
                to: targetLanguage
            )
            #if DEBUG
            print("[DEBUG] AsyncStream 수신 시작")
            var chunkCount = 0
            #endif
            for await chunk in stream {
                guard !Task.isCancelled else { break }
                self.streamingText += chunk
                #if DEBUG
                chunkCount += 1
                print("[DEBUG] chunk #\(chunkCount): \(chunk)")
                #endif
            }
            #if DEBUG
            print("[DEBUG] 스트리밍 완료, 총 \(chunkCount)개 chunk, 전체텍스트길이=\(self.streamingText.count)")
            #endif
            guard !Task.isCancelled else { return }
            self.lastTranslationText = self.streamingText
            self.addAssistantMessage(self.streamingText)
            await self.saveCurrentSession()
        }
    }

    /// 스트리밍 방식으로 채팅을 수행합니다.
    internal func chatStreaming(messages: [Message]) {
        performStreamingTask { [weak self] service in
            guard let self else { return }
            let stream = try await service.chatStreaming(messages: messages)
            for await chunk in stream {
                guard !Task.isCancelled else { break }
                self.streamingText += chunk
            }
            guard !Task.isCancelled else { return }
            self.addAssistantMessage(self.streamingText)
            await self.saveCurrentSession()
        }
    }

    // MARK: - Task Execution

    /// 진행 중인 비동기 작업을 취소합니다.
    internal func cancelCurrentTask() {
        cancelTranslationTask()
    }

    // MARK: - Word Lookup

    /// AI로 단어의 구조화된 의미 정보를 조회합니다.
    internal func lookupWordMeaning(
        word: String,
        sentence: String,
        targetLanguage: String
    ) async throws -> WordMeaningInfo {
        refreshAIService()

        guard let service = aiService else {
            throw AIServiceError.invalidAPIKey
        }

        return try await WordMeaningLookup.lookup(
            word: word,
            sentence: sentence,
            targetLanguage: targetLanguage,
            using: service
        )
    }
}
