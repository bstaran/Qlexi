import Foundation

// MARK: - History Date Group

internal struct HistoryDateGroup: Identifiable {
    internal let dayStart: Date
    internal let sessions: [TranslationSession]

    internal var id: Date { dayStart }

    internal func title(
        in language: ResolvedAppLanguage,
        calendar: Calendar = .current,
        now: Date = Date()
    ) -> String {
        let todayStart = calendar.startOfDay(for: now)
        if calendar.isDate(dayStart, inSameDayAs: todayStart) {
            return language.text(ko: "오늘", en: "Today")
        }

        if let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: todayStart),
           calendar.isDate(dayStart, inSameDayAs: yesterdayStart) {
            return language.text(ko: "어제", en: "Yesterday")
        }

        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: language == .korean ? "ko_KR" : "en_US")
        let sameYear = calendar.component(.year, from: dayStart) == calendar.component(.year, from: now)
        formatter.setLocalizedDateFormatFromTemplate(sameYear ? "MMMd" : "yMMMd")
        return formatter.string(from: dayStart)
    }
}

// MARK: - History Date Grouping

internal enum HistoryDateGrouping {
    internal static func group(
        _ sessions: [TranslationSession],
        order: HistorySortOrder,
        calendar: Calendar = .current
    ) -> [HistoryDateGroup] {
        guard !sessions.isEmpty else { return [] }

        let sorted: [TranslationSession] = switch order {
        case .newest:
            sessions.sorted { $0.createdAt > $1.createdAt }
        case .oldest:
            sessions.sorted { $0.createdAt < $1.createdAt }
        }

        var groups: [HistoryDateGroup] = []
        var currentDay: Date?
        var currentSessions: [TranslationSession] = []

        for session in sorted {
            let day = calendar.startOfDay(for: session.createdAt)
            if day == currentDay {
                currentSessions.append(session)
            } else {
                if let existingDay = currentDay {
                    groups.append(HistoryDateGroup(dayStart: existingDay, sessions: currentSessions))
                }
                currentDay = day
                currentSessions = [session]
            }
        }

        if let existingDay = currentDay {
            groups.append(HistoryDateGroup(dayStart: existingDay, sessions: currentSessions))
        }

        return groups
    }
}
