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

        let sameYear = calendar.component(.year, from: dayStart) == calendar.component(.year, from: now)
        let formatter = Self.dateFormatter(for: language, sameYear: sameYear, calendar: calendar)
        return formatter.string(from: dayStart)
    }

    private static let koreanMonthDayFormatter = makeDateFormatter(
        localeIdentifier: "ko_KR",
        template: "MMMd",
        calendar: .current
    )
    private static let koreanYearMonthDayFormatter = makeDateFormatter(
        localeIdentifier: "ko_KR",
        template: "yMMMd",
        calendar: .current
    )
    private static let englishMonthDayFormatter = makeDateFormatter(
        localeIdentifier: "en_US",
        template: "MMMd",
        calendar: .current
    )
    private static let englishYearMonthDayFormatter = makeDateFormatter(
        localeIdentifier: "en_US",
        template: "yMMMd",
        calendar: .current
    )

    private static func dateFormatter(
        for language: ResolvedAppLanguage,
        sameYear: Bool,
        calendar: Calendar
    ) -> DateFormatter {
        if calendar == .current {
            switch (language, sameYear) {
            case (.korean, true): return koreanMonthDayFormatter
            case (.korean, false): return koreanYearMonthDayFormatter
            case (.english, true): return englishMonthDayFormatter
            case (.english, false): return englishYearMonthDayFormatter
            }
        }
        return makeDateFormatter(
            localeIdentifier: language == .korean ? "ko_KR" : "en_US",
            template: sameYear ? "MMMd" : "yMMMd",
            calendar: calendar
        )
    }

    private static func makeDateFormatter(
        localeIdentifier: String,
        template: String,
        calendar: Calendar
    ) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: localeIdentifier)
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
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
