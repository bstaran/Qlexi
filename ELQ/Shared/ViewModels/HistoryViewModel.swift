//
//  HistoryViewModel.swift
//  ELQ
//
//  Created on 2026-01-21.
//

import Foundation
import SwiftUI

/// 번역 히스토리를 관리하는 ViewModel
/// 세션 저장, 로드, 검색, 삭제 등의 기능을 제공합니다.
@MainActor
@Observable
final class HistoryViewModel {
    // MARK: - Properties

    /// 저장된 모든 번역 세션 목록
    private(set) var sessions: [TranslationSession] = []

    /// 검색어
    var searchText: String = ""

    /// 로딩 상태
    var isLoading: Bool = false

    /// 에러 메시지
    var errorMessage: String?

    // MARK: - Private Properties

    private let historyService: HistoryService
    private weak var chatViewModel: ChatViewModel?

    // MARK: - Computed Properties

    /// 검색어로 필터링된 세션 목록
    var filteredSessions: [TranslationSession] {
        guard !searchText.isEmpty else {
            return sessions
        }

        let lowercasedSearch = searchText.lowercased()
        return sessions.filter { session in
            // 제목으로 검색
            if session.title.lowercased().contains(lowercasedSearch) {
                return true
            }

            // 미리보기 텍스트로 검색
            if session.preview.lowercased().contains(lowercasedSearch) {
                return true
            }

            // 메시지 내용으로 검색
            return session.messages.contains { message in
                message.content.lowercased().contains(lowercasedSearch)
            }
        }
    }

    /// 날짜별로 그룹화된 세션 목록 (시간순 정렬: Today -> Yesterday -> This Week -> Older)
    var groupedSessions: [(key: String, sessions: [TranslationSession])] {
        let calendar = Calendar.current
        let now = Date()

        var today: [TranslationSession] = []
        var yesterday: [TranslationSession] = []
        var thisWeek: [TranslationSession] = []
        var older: [TranslationSession] = []

        for session in filteredSessions {
            if calendar.isDateInToday(session.createdAt) {
                today.append(session)
            } else if calendar.isDateInYesterday(session.createdAt) {
                yesterday.append(session)
            } else if isInThisWeek(session.createdAt, relativeTo: now, using: calendar) {
                thisWeek.append(session)
            } else {
                older.append(session)
            }
        }

        return [
            ("Today", today),
            ("Yesterday", yesterday),
            ("This Week", thisWeek),
            ("Older", older)
        ].filter { !$0.sessions.isEmpty }
    }

    // MARK: - Initialization

    /// HistoryViewModel 초기화
    /// - Parameter historyService: 히스토리 서비스 (기본값: shared 싱글톤)
    init(historyService: HistoryService = .shared) {
        self.historyService = historyService
        // Actor이므로 초기화 시점에는 빈 배열로 시작하고 loadSessions()로 로드
        self.sessions = []
    }

    // MARK: - Public Methods

    /// ChatViewModel을 연결합니다 (세션 선택 시 사용)
    /// - Parameter chatViewModel: 연결할 ChatViewModel
    func connect(chatViewModel: ChatViewModel) {
        self.chatViewModel = chatViewModel
    }

    /// 세션 목록을 로드합니다
    func loadSessions() async {
        isLoading = true
        errorMessage = nil

        do {
            let loadedSessions = try await historyService.loadSessions()
            self.sessions = loadedSessions
        } catch {
            self.errorMessage = "세션 로드 실패: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// 세션을 삭제합니다
    /// - Parameter id: 삭제할 세션 ID
    func deleteSession(id: UUID) async {
        isLoading = true
        errorMessage = nil

        do {
            try await historyService.deleteSession(id: id)
            self.sessions.removeAll { $0.id == id }
        } catch {
            errorMessage = "세션 삭제 실패: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// 여러 세션을 한 번에 삭제합니다
    /// - Parameter ids: 삭제할 세션 ID 배열
    func deleteSessions(ids: Set<UUID>) async {
        isLoading = true
        errorMessage = nil

        do {
            for id in ids {
                try await historyService.deleteSession(id: id)
            }
            self.sessions.removeAll { ids.contains($0.id) }
        } catch {
            errorMessage = "세션 삭제 실패: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// 모든 세션을 삭제합니다
    func deleteAllSessions() async {
        isLoading = true
        errorMessage = nil

        do {
            try await historyService.clearAllSessions()
            self.sessions.removeAll()
        } catch {
            errorMessage = "세션 삭제 실패: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// 선택한 세션을 ChatViewModel에 로드합니다
    /// - Parameter session: 로드할 세션
    func selectSession(_ session: TranslationSession) {
        guard let chatViewModel = chatViewModel else {
            errorMessage = "ChatViewModel이 연결되지 않았습니다."
            return
        }

        // 기존 대화 내용 초기화
        chatViewModel.clearHistory()

        // 세션의 메시지들을 ChatViewModel에 복원
        for message in session.messages {
            chatViewModel.messages.append(message)
        }

        errorMessage = nil
    }

    /// 에러 메시지를 지웁니다
    func clearError() {
        errorMessage = nil
    }

    /// 세션의 즐겨찾기 상태를 토글합니다
    /// - Parameter id: 토글할 세션 ID
    func toggleFavorite(id: UUID) async {
        guard let index = sessions.firstIndex(where: { $0.id == id }) else { return }

        sessions[index].isFavorite.toggle()

        do {
            try await historyService.updateSession(sessions[index])
        } catch {
            // 실패 시 롤백
            sessions[index].isFavorite.toggle()
            errorMessage = "즐겨찾기 변경 실패: \(error.localizedDescription)"
        }
    }

    // MARK: - Private Helper Methods

    /// 주어진 날짜가 이번 주에 속하는지 확인합니다
    /// - Parameters:
    ///   - date: 확인할 날짜
    ///   - now: 현재 시간
    ///   - calendar: 캘린더 인스턴스
    /// - Returns: 이번 주에 속하면 true
    private func isInThisWeek(_ date: Date, relativeTo now: Date, using calendar: Calendar) -> Bool {
        guard let weekOfDate = calendar.dateInterval(of: .weekOfYear, for: date),
              let weekOfNow = calendar.dateInterval(of: .weekOfYear, for: now) else {
            return false
        }
        return weekOfDate == weekOfNow
    }
}
