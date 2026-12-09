//
//  TranslationTaskHost.swift
//  QLexi
//

import Foundation

// MARK: - Cancellation Display

enum TranslationTaskCancellationDisplay: Sendable {
    case silent
    case message(String)
}

// MARK: - Task Host

/// Chat / Direct Translation이 공유하는 번역 작업 실행 seam.
/// task 생명주기·loading/streaming·error만 담당하고, 도메인 상태는 host에 남긴다.
@MainActor
protocol TranslationTaskHost: AnyObject {
    var aiService: (any AIService)? { get set }
    var isLoading: Bool { get set }
    var isStreaming: Bool { get set }
    var errorMessage: String? { get set }
    var streamingText: String { get set }
    var currentTask: Task<Void, Never>? { get set }
    var activeTaskID: UUID? { get set }

    func refreshAIService()
}

// MARK: - Shared Task Runner

extension TranslationTaskHost {
    /// 스트리밍 비동기 작업을 실행합니다.
    func performStreamingTask(
        cancellationDisplay: TranslationTaskCancellationDisplay = .silent,
        _ operation: @escaping (any AIService) async throws -> Void
    ) {
        refreshAIService()
        cancelTranslationTask()

        guard let service = aiService else {
            errorMessage = "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
            return
        }

        streamingText = ""
        isStreaming = true
        isLoading = true
        errorMessage = nil

        let taskID = UUID()
        activeTaskID = taskID

        currentTask = Task { @MainActor [weak self] in
            defer {
                if self?.activeTaskID == taskID {
                    self?.isStreaming = false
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
                if case .message(let text) = cancellationDisplay {
                    self?.errorMessage = text
                }
            } catch let error as AIServiceError {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = error.localizedDescription
            } catch {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
        }
    }

    /// 비스트리밍 비동기 작업을 실행합니다.
    func performAsyncTask(
        cancellationDisplay: TranslationTaskCancellationDisplay = .silent,
        _ operation: @escaping (any AIService) async throws -> Void
    ) {
        refreshAIService()
        cancelTranslationTask()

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
                if case .message(let text) = cancellationDisplay {
                    self?.errorMessage = text
                }
            } catch let error as AIServiceError {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = error.localizedDescription
            } catch {
                guard self?.activeTaskID == taskID else { return }
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
        }
    }

    /// 진행 중인 번역 작업을 취소합니다.
    /// `activeTaskID`는 유지해 CancellationError 처리와 defer 정리가 끝나게 둡니다.
    func cancelTranslationTask() {
        currentTask?.cancel()
        currentTask = nil
    }
}
