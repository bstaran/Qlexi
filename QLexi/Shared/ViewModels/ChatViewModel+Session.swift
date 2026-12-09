//
//  ChatViewModel+Session.swift
//  QLexi
//

import Foundation

// MARK: - Session Management

extension ChatViewModel {
    // MARK: - Session Methods

    /// 새로운 번역 세션을 생성합니다.
    /// - Parameters:
    ///   - sourceLanguage: 원본 언어 코드
    ///   - targetLanguage: 대상 언어 코드
    func createNewSession(sourceLanguage: String = "auto", targetLanguage: String = "en") {
        currentSession = TranslationSession(
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )
    }

    /// 현재 세션을 HistoryService에 저장합니다.
    func saveCurrentSession() async {
        guard var session = currentSession else { return }

        // 현재 메시지들을 세션에 동기화
        session.messages = messages

        // 세션이 비어있지 않은 경우에만 저장
        guard !session.isEmpty else { return }

        // 히스토리 서비스에 저장 (actor 호출)
        do {
            if isCurrentSessionSaved {
                // 기존 세션 업데이트
                try await historyService.updateSession(session)
            } else {
                // 새 세션 추가
                try await historyService.addSession(session)
                isCurrentSessionSaved = true
            }
            currentSession = session
        } catch {
            #if DEBUG
            print("[DEBUG] Failed to save session: \(error)")
            #endif
        }
    }

    /// 기존 세션을 로드합니다.
    /// - Parameter session: 로드할 번역 세션
    func loadSession(_ session: TranslationSession) {
        // 현재 진행 중인 작업 취소
        cancelCurrentTask()

        // 세션 설정
        currentSession = session
        messages = session.messages
        inputText = ""
        errorMessage = nil
        isLoading = false
        isCurrentSessionSaved = true  // 기존 세션이므로 이미 저장됨
        restoreSessionState(from: session.messages)
    }

    // MARK: - Session State Restoration

    /// 세션 메시지로부터 상태를 복원합니다.
    internal func restoreSessionState(from messages: [Message]) {
        let latestOriginalIndex = messages.lastIndex(where: { message in
            message.role == .user && !isFollowUpPrompt(message.content)
        })

        lastOriginalText = latestOriginalIndex.map { messages[$0].content }
        lastTranslationText = nil
        resetFollowUpState()

        guard let latestOriginalIndex else { return }

        if latestOriginalIndex + 1 < messages.count,
           let translationMessage = messages[(latestOriginalIndex + 1)...].first(where: { $0.role == .assistant }) {
            lastTranslationText = translationMessage.content
        }

        guard latestOriginalIndex < messages.count - 1 else { return }

        for index in latestOriginalIndex..<(messages.count - 1) {
            let message = messages[index]
            let nextMessage = messages[index + 1]
            guard message.role == .user, nextMessage.role == .assistant else { continue }

            if message.content.hasPrefix(FollowUpPromptPrefix.grammar) {
                lastGrammarExplanation = nextMessage.content
            } else if message.content.hasPrefix(FollowUpPromptPrefix.alternatives) {
                lastAlternativeSuggestions = nextMessage.content
            } else if message.content.hasPrefix(FollowUpPromptPrefix.vocabulary) {
                lastVocabularyExplanation = nextMessage.content
            }
        }

        let followUpPromptExists: Bool
        if latestOriginalIndex + 1 < messages.count {
            followUpPromptExists = messages[(latestOriginalIndex + 1)...].contains { message in
                message.role == .user && isFollowUpPrompt(message.content)
            }
        } else {
            followUpPromptExists = false
        }

        hasRequestedFollowUp = followUpPromptExists || hasFollowUpResults
    }

    /// 주어진 텍스트가 후속 질문 프롬프트인지 확인합니다.
    internal func isFollowUpPrompt(_ content: String) -> Bool {
        content.hasPrefix(FollowUpPromptPrefix.grammar)
            || content.hasPrefix(FollowUpPromptPrefix.alternatives)
            || content.hasPrefix(FollowUpPromptPrefix.vocabulary)
    }
}
