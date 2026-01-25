//
//  HistoryPanelView.swift
//  ELQ
//
//  Created on 2026-01-21.
//

import SwiftUI

/// 번역 히스토리를 표시하는 사이드 패널 뷰
/// Stitch 프로젝트 'History Side Panel View' 디자인을 적용했습니다.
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
            // 타이틀바 영역 확보
            Color.clear
                .frame(height: 28)
            
            // 헤더
            headerView

            // 검색 바
            searchBar

            // 세션 목록
            sessionList
            
            // 하단 액션 (Clear All)
            bottomActionView
        }
        .background(
            ZStack {
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                GlassTheme.glassPanelBackground
            }
        )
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
            HStack(spacing: 12) {
                // 아이콘 배경
                ZStack {
                    RoundedRectangle(cornerRadius: GlassRadius.small)
                        .fill(GlassTheme.primaryColor.opacity(0.2))
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: "clock.arrow.circlepath") // history icon equivalent
                        .font(.system(size: 16))
                        .foregroundColor(GlassTheme.primaryColor)
                }
                
                Text("History")
                    .font(.system(size: 20, weight: .bold)) // Stitch: text-xl font-bold
                    .foregroundColor(GlassTheme.textPrimary)
                    .tracking(-0.5) // Stitch: tracking-tight
            }

            Spacer()

            // 닫기 버튼
            Button(action: {
                isPresented = false
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(GlassTheme.textSecondary) // Stitch: text-zinc-400
                    .frame(width: 32, height: 32)
                    .background(Color.white.opacity(0.1)) // Stitch: hover:bg-white/10
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24) // Stitch: p-6
        .padding(.bottom, 8)      // Stitch: pb-2
        .padding(.top, 24)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16)) // Stitch: text-[20px]
                .foregroundColor(Color.white.opacity(0.4)) // Stitch: text-zinc-400

            TextField("Search past translations...", text: $historyViewModel.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 14)) // Stitch: text-sm
                .foregroundColor(GlassTheme.textPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12) // Stitch: h-11 (approx 44px total)
        .background(Color.white.opacity(0.05)) // Stitch: bg-white/5
        .cornerRadius(GlassRadius.medium) // Stitch: rounded-xl
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .stroke(Color.white.opacity(0.1), lineWidth: 1) // Stitch: border-white/10
        )
        .padding(.horizontal, 24) // Match header padding
        .padding(.bottom, 16)     // Stitch: mb-4
    }

    // MARK: - Session List

    private var sessionList: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                ForEach(Array(historyViewModel.groupedSessions.keys.sorted()), id: \.self) { key in
                    if let sessions = historyViewModel.groupedSessions[key], !sessions.isEmpty {
                        Section {
                            ForEach(sessions) { session in
                                sessionItemCard(session)
                                    .padding(.bottom, 8)
                            }
                        } header: {
                            sectionHeader(key)
                        }
                    }
                }
            }
            .padding(.horizontal, 16) // Stitch: px-4
            .padding(.bottom, 24)     // Stitch: pb-6
        }
    }

    // MARK: - Section Header

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color.white.opacity(0.5)) // Stitch: text-zinc-500
                .textCase(.uppercase)
                .tracking(1.5) // Stitch: tracking-widest
            
            Spacer()
        }
        .padding(.horizontal, 12) // Stitch: px-3
        .padding(.vertical, 16)   // Stitch: py-4
        .background(GlassTheme.windowBackgroundTranslucent) // Background for pinned header
    }

    // MARK: - Session Item Card

    private func sessionItemCard(_ session: TranslationSession) -> some View {
        let isHovered = hoveredSessionId == session.id
        
        // Extract content
        let userMessage = session.messages.first(where: { $0.role == .user })?.content ?? ""
        let assistantMessage = session.messages.first(where: { $0.role == .assistant })?.content ?? ""

        return Button(action: {
            onSelectSession(session)
            isPresented = false
        }) {
            VStack(alignment: .leading, spacing: 8) {
                // Header: Languages & Actions
                HStack {
                    HStack(spacing: 8) {
                        Text(session.sourceLanguage)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10))
                        Text(session.targetLanguage)
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(GlassTheme.primaryColor)
                    .textCase(.uppercase)
                    .tracking(0.5)
                    
                    Spacer()
                    
                    // Hover Actions (Star, Copy)
                    if isHovered {
                        HStack(spacing: 4) {
                            actionButton(icon: "star")
                            actionButton(icon: "doc.on.doc")
                        }
                        .transition(.opacity)
                    }
                }
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(userMessage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.9))
                        .lineLimit(1)
                    
                    Text(assistantMessage)
                        .font(.system(size: 14))
                        .foregroundColor(Color.white.opacity(0.4)) // Stitch: text-zinc-400
                        .lineLimit(1)
                }
                
                // Footer: Time
                HStack {
                    Spacer()
                    Text(formatDate(session.createdAt))
                        .font(.system(size: 10))
                        .foregroundColor(Color.white.opacity(0.3)) // Stitch: text-zinc-600
                }
            }
            .padding(16) // Stitch: p-4
            .background(
                RoundedRectangle(cornerRadius: GlassRadius.medium) // Stitch: rounded-xl
                    .fill(isHovered ? Color.white.opacity(0.1) : Color.white.opacity(0.05)) // Stitch: bg-white/5 -> hover:bg-white/10
            )
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.medium)
                    .stroke(isHovered ? Color.white.opacity(0.2) : Color.white.opacity(0.05), lineWidth: 1) // Stitch: border-white/5 -> hover:border-white/20
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                hoveredSessionId = hovering ? session.id : nil
            }
        }
    }
    
    private func actionButton(icon: String) -> some View {
        Button(action: {}) { // Action implementation placeholder
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(Color.white.opacity(0.7))
                .frame(width: 28, height: 28)
                .background(GlassTheme.windowBackground.opacity(0.8))
                .cornerRadius(GlassRadius.small)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bottom Action

    private var bottomActionView: some View {
        VStack {
            Button(action: {
                Task {
                    await historyViewModel.deleteAllSessions()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                        .font(.system(size: 16))
                    Text("Clear all history")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(Color.white.opacity(0.4)) // Stitch: text-zinc-400
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: GlassRadius.small)
                        .stroke(Color.clear, lineWidth: 0) // Placeholder for hover state if needed
                )
                // Hover effect logic could be added here similar to items
            }
            .buttonStyle(PlainButtonStyle())
            .onHover { isHovered in
                // Simple hover effect using cursor could be enough, or state based
            }
        }
        .padding(16)
        .background(Color.black.opacity(0.2)) // Stitch: bg-black/20
        .overlay(
            Rectangle()
                .fill(Color.white.opacity(0.1)) // Stitch: border-white/10
                .frame(height: 1),
            alignment: .top
        )
    }

    // MARK: - Helper Methods

    private func formatDate(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return formatter.string(from: date)
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d" // Simplified for list
            return formatter.string(from: date)
        }
    }
}
