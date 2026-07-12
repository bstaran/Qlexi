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

    /// 스트리밍 비동기 작업을 실행합니다.
    internal func performStreamingTask(_ operation: @escaping (any AIService) async throws -> Void) {
        refreshAIService()
        cancelCurrentTask()

        guard let service = aiService else {
            errorMessage = "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
            return
        }

        streamingText = ""
        isStreaming = true
        isLoading = true
        errorMessage = nil

        #if DEBUG
        print("[DEBUG] performStreamingTask 시작, isStreaming=\(isStreaming)")
        #endif

        let taskID = UUID()
        activeTaskID = taskID

        currentTask = Task { @MainActor [weak self] in
            defer {
                if self?.activeTaskID == taskID {
                    self?.isStreaming = false
                    self?.isLoading = false
                    self?.currentTask = nil
                    self?.activeTaskID = nil
                    #if DEBUG
                    print("[DEBUG] performStreamingTask 완료, streamingText길이=\(self?.streamingText.count ?? 0)")
                    #endif
                }
            }

            do {
                try await operation(service)
                try Task.checkCancellation()
            } catch is CancellationError {
                #if DEBUG
                print("[DEBUG] 스트리밍 취소됨")
                #endif
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "요청이 취소되었습니다."
            } catch let error as AIServiceError {
                #if DEBUG
                print("[DEBUG] 스트리밍 AIServiceError: \(error.localizedDescription)")
                #endif
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = error.localizedDescription
            } catch {
                #if DEBUG
                print("[DEBUG] 스트리밍 알 수 없는 오류: \(error.localizedDescription)")
                #endif
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
        }
    }

    /// 진행 중인 비동기 작업을 취소합니다.
    internal func cancelCurrentTask() {
        currentTask?.cancel()
        currentTask = nil
        activeTaskID = nil
    }

    /// 비스트리밍 비동기 작업을 실행합니다.
    internal func performAsyncTask(_ operation: @escaping (any AIService) async throws -> Void) {
        refreshAIService()
        cancelCurrentTask()

        guard let service = aiService else {
            errorMessage = "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
            return
        }

        isLoading = true
        errorMessage = nil

        let taskID = UUID()
        activeTaskID = taskID

        currentTask = Task { @MainActor [weak self] in
            defer {
                if self?.activeTaskID == taskID {
                    self?.isLoading = false
                    self?.currentTask = nil
                    self?.activeTaskID = nil
                }
            }

            do {
                try await operation(service)
                try Task.checkCancellation()
            } catch is CancellationError {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "요청이 취소되었습니다."
            } catch let error as AIServiceError {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = error.localizedDescription
            } catch {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Word Lookup

    /// AI로 단어의 구조화된 의미 정보를 조회합니다.
    /// - Parameters:
    ///   - word: 조회할 단어
    ///   - sentence: 단어가 포함된 원문
    /// - Returns: 구조화된 단어 정보 (뜻, 문맥 사용, 활용형)
    func lookupWordMeaning(word: String, sentence: String) async throws -> WordMeaningInfo {
        refreshAIService()

        guard let service = aiService else {
            throw AIServiceError.invalidAPIKey
        }

        let prompt = """
        다음 문장에서 '\(word)'에 대해 JSON으로 답해주세요.
        문장: "\(sentence)"

        반드시 아래 JSON 형식만 출력하세요 (다른 텍스트 없이 JSON만):
        {
          "meaning": "단어의 기본 뜻 (간결하게)",
          "usage": "이 단어가 문장에서 어떤 의미로 사용되었는지 간결하게 설명 (1-2문장)",
          "forms": "영어 동사/형용사의 활용형만. 반드시 'past: went, p.p.: gone' 형태로 라벨을 포함. 원형 자체는 포함하지 마세요. 해당 없으면 null",
          "baseForm": "활용형인 경우 원형 단어. 원형 그대로면 null"
        }
        """
        let lookupMessages = [
            Message(role: .user, content: prompt)
        ]

        let response = try await service.chat(messages: lookupMessages)
        return parseWordMeaningResponse(response)
    }

    /// AI 응답을 WordMeaningInfo로 파싱합니다.
    private func parseWordMeaningResponse(_ response: String) -> WordMeaningInfo {
        let trimmed = response.trimmingCharacters(in: .whitespacesAndNewlines)

        // JSON 블록 추출 (```json ... ``` 또는 { ... })
        let jsonString: String
        if let startIndex = trimmed.firstIndex(of: "{"),
           let endIndex = trimmed.lastIndex(of: "}") {
            jsonString = String(trimmed[startIndex...endIndex])
        } else {
            return WordMeaningInfo(meaning: trimmed, usage: "", forms: nil, baseForm: nil)
        }

        guard let data = jsonString.data(using: .utf8) else {
            return WordMeaningInfo(meaning: trimmed, usage: "", forms: nil, baseForm: nil)
        }

        do {
            let decoded = try JSONDecoder().decode(WordMeaningInfo.self, from: data)
            return WordMeaningInfo(
                meaning: decoded.meaning,
                usage: decoded.usage,
                forms: decoded.forms == "null" ? nil : decoded.forms,
                baseForm: decoded.baseForm == "null" ? nil : decoded.baseForm
            )
        } catch {
            return WordMeaningInfo(meaning: trimmed, usage: "", forms: nil, baseForm: nil)
        }
    }
}
