//
//  HistoryPanelView.swift
//  ELQ
//
//  Created on 2026-01-21.
//

import SwiftUI

/// 번역 히스토리를 표시하는 사이드 패널 뷰
/// 글래스모피즘 테마를 적용한 세련된 UI로 검색 및 세션 관리 기능을 제공합니다.
struct HistoryPanelView: View {
    // MARK: - Properties

    /// 패널 표시 여부
    @Binding var isPresented: Bool

    /// 히스토리 뷰모델
    @Bindable var historyViewModel: HistoryViewModel

    /// 세션 선택 시 호출되는 클로저
    let onSelectSession: (TranslationSession) -> Void

    // MARK: - State

    @State private var hoveredSessionId: UUID?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // 타이틀바 영역 확보 (신호등 버튼 보호)
            Color.clear
                .frame(height: 28)
            
            // 헤더
            headerView

            // 검색 바
            searchBar

            // 세션 목록
            sessionList

            Spacer()
        }
        .frame(width: 300)
        .background(GlassTheme.windowBackgroundTranslucent)
        .overlay(
            Rectangle()
                .fill(GlassTheme.borderColor)
                .frame(width: 1),
            alignment: .trailing
        )
        .onAppear {
            Task {
                await historyViewModel.loadSessions()
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            Text("History")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(GlassTheme.textPrimary)

            Spacer()

            // 닫기 버튼
            Button(action: {
                isPresented = false
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(GlassTheme.textSecondary)
                    .frame(width: 24, height: 24)
                    .background(GlassTheme.buttonSecondaryBackground)
                    .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(GlassTheme.windowBackground)
        .overlay(
            Rectangle()
                .fill(GlassTheme.dividerColor)
                .frame(height: 1),
            alignment: .bottom
        )
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12))
                .foregroundColor(GlassTheme.textTertiary)

            TextField("Search history...", text: $historyViewModel.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .foregroundColor(GlassTheme.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(GlassTheme.inputBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(GlassTheme.borderColor, lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Session List

    private var sessionList: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                ForEach(Array(historyViewModel.groupedSessions.keys.sorted()), id: \.self) { key in
                    if let sessions = historyViewModel.groupedSessions[key], !sessions.isEmpty {
                        Section {
                            ForEach(sessions) { session in
                                sessionItemView(session)
                            }
                        } header: {
                            sectionHeader(key)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Section Header

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(GlassTheme.textTertiary)
                .textCase(.uppercase)
                .tracking(0.5)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(GlassTheme.windowBackground.opacity(0.95))
    }

    // MARK: - Session Item View

    private func sessionItemView(_ session: TranslationSession) -> some View {
        let isHovered = hoveredSessionId == session.id

        return Button(action: {
            onSelectSession(session)
            isPresented = false
        }) {
            HStack(spacing: 12) {
                // 아이콘
                Image(systemName: "doc.text")
                    .font(.system(size: 14))
                    .foregroundColor(GlassTheme.textSecondary)
                    .frame(width: 20)

                // 텍스트 정보
                VStack(alignment: .leading, spacing: 4) {
                    // 미리보기 텍스트
                    Text(session.preview)
                        .font(.system(size: 13))
                        .foregroundColor(GlassTheme.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    // 시간 정보
                    Text(formatDate(session.createdAt))
                        .font(.system(size: 11))
                        .foregroundColor(GlassTheme.textTertiary)
                }

                Spacer()

                // 삭제 버튼 (hover 시에만 표시)
                if isHovered {
                    Button(action: {
                        Task {
                            await historyViewModel.deleteSession(id: session.id)
                        }
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundColor(GlassTheme.textTertiary)
                            .frame(width: 24, height: 24)
                            .background(GlassTheme.buttonSecondaryBackground)
                            .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                isHovered ? GlassTheme.buttonSecondaryBackground : Color.clear
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                hoveredSessionId = hovering ? session.id : nil
            }
        }
        .overlay(
            Rectangle()
                .fill(GlassTheme.dividerColor)
                .frame(height: 1),
            alignment: .bottom
        )
    }

    // MARK: - Helper Methods

    /// 날짜를 사용자 친화적인 형식으로 변환합니다.
    /// - Parameter date: 변환할 날짜
    /// - Returns: 형식화된 날짜 문자열 (예: "2:30 PM", "Yesterday 3:15 PM", "Jan 15, 2:00 PM")
    private func formatDate(_ date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()

        if calendar.isDateInToday(date) {
            // 오늘인 경우 시간만 표시
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return formatter.string(from: date)
        } else if calendar.isDateInYesterday(date) {
            // 어제인 경우
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return "Yesterday " + formatter.string(from: date)
        } else {
            // 그 외의 경우 월/일 + 시간 표시
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d, h:mm a"
            return formatter.string(from: date)
        }
    }
}

// MARK: - Preview

#Preview {
    struct PreviewWrapper: View {
        @State private var isPresented = true
        @State private var historyViewModel = HistoryViewModel()

        var body: some View {
            HistoryPanelView(
                isPresented: $isPresented,
                historyViewModel: historyViewModel,
                onSelectSession: { session in
                    print("Selected session: \(session.id)")
                }
            )
            .frame(height: 600)
        }
    }

    return PreviewWrapper()
}
