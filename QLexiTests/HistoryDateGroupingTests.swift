import Foundation
@testable import QLexi
import XCTest

final class HistoryDateGroupingTests: XCTestCase {
    private var seoulCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .gmt
        return calendar
    }

    private func makeDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int = 0,
        calendar: Calendar
    ) throws -> Date {
        let components = DateComponents(
            calendar: calendar,
            timeZone: calendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute
        )
        return try XCTUnwrap(calendar.date(from: components))
    }

    private func makeSession(title: String, createdAt: Date) -> TranslationSession {
        TranslationSession(
            createdAt: createdAt,
            messages: [Message(role: .user, content: title)],
            sourceLanguage: "en",
            targetLanguage: "ko"
        )
    }

    func testEmptySessionsReturnsNoGroups() {
        let groups = HistoryDateGrouping.group([], order: .newest, calendar: seoulCalendar)
        XCTAssertTrue(groups.isEmpty)
    }

    func testGroupsTodayYesterdayAndOlderRespectingSortOrder() throws {
        let calendar = seoulCalendar
        let now = try makeDate(year: 2026, month: 12, day: 14, hour: 15, calendar: calendar)
        let todayMorning = try makeDate(year: 2026, month: 12, day: 14, hour: 9, calendar: calendar)
        let todayNoon = try makeDate(year: 2026, month: 12, day: 14, hour: 12, calendar: calendar)
        let yesterdayEvening = try makeDate(year: 2026, month: 12, day: 13, hour: 21, calendar: calendar)
        let olderDate = try makeDate(year: 2026, month: 12, day: 10, hour: 14, calendar: calendar)

        let sessions = [
            makeSession(title: "older", createdAt: olderDate),
            makeSession(title: "today-morning", createdAt: todayMorning),
            makeSession(title: "yesterday", createdAt: yesterdayEvening),
            makeSession(title: "today-noon", createdAt: todayNoon)
        ]

        let newest = HistoryDateGrouping.group(sessions, order: .newest, calendar: calendar)
        XCTAssertEqual(newest.count, 3)
        XCTAssertEqual(newest[0].title(in: .korean, calendar: calendar, now: now), "오늘")
        XCTAssertEqual(newest[0].title(in: .english, calendar: calendar, now: now), "Today")
        XCTAssertEqual(newest[0].sessions.map(\.title), ["today-noon", "today-morning"])
        XCTAssertEqual(newest[1].title(in: .korean, calendar: calendar, now: now), "어제")
        XCTAssertEqual(newest[1].title(in: .english, calendar: calendar, now: now), "Yesterday")
        XCTAssertEqual(newest[2].title(in: .korean, calendar: calendar, now: now), "12월 10일")
        XCTAssertEqual(newest[2].title(in: .english, calendar: calendar, now: now), "Dec 10")

        let oldest = HistoryDateGrouping.group(sessions, order: .oldest, calendar: calendar)
        XCTAssertEqual(oldest.count, 3)
        XCTAssertEqual(oldest[0].sessions.map(\.title), ["older"])
        XCTAssertEqual(oldest[1].sessions.map(\.title), ["yesterday"])
        XCTAssertEqual(oldest[2].sessions.map(\.title), ["today-morning", "today-noon"])
    }

    func testMidnightBoundarySplitsIntoSeparateDayGroups() throws {
        let calendar = seoulCalendar
        let beforeMidnight = try makeDate(year: 2026, month: 12, day: 13, hour: 23, minute: 59, calendar: calendar)
        let afterMidnight = try makeDate(year: 2026, month: 12, day: 14, hour: 0, minute: 1, calendar: calendar)

        let groups = HistoryDateGrouping.group(
            [
                makeSession(title: "before", createdAt: beforeMidnight),
                makeSession(title: "after", createdAt: afterMidnight)
            ],
            order: .newest,
            calendar: calendar
        )

        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups[0].sessions.map(\.title), ["after"])
        XCTAssertEqual(groups[1].sessions.map(\.title), ["before"])
    }

    func testDifferentTimeZonesProduceDifferentDayBoundaries() throws {
        var utcCalendar = Calendar(identifier: .gregorian)
        utcCalendar.timeZone = .gmt
        let seoul = seoulCalendar

        // 2026-12-13 16:00 UTC is 2026-12-14 01:00 Asia/Seoul
        let instant = try makeDate(year: 2026, month: 12, day: 13, hour: 16, calendar: utcCalendar)
        let nowSeoul = try makeDate(year: 2026, month: 12, day: 14, hour: 10, calendar: seoul)

        let seoulGroups = HistoryDateGrouping.group(
            [makeSession(title: "s", createdAt: instant)],
            order: .newest,
            calendar: seoul
        )
        let utcGroups = HistoryDateGrouping.group(
            [makeSession(title: "s", createdAt: instant)],
            order: .newest,
            calendar: utcCalendar
        )

        XCTAssertEqual(seoulGroups[0].title(in: .korean, calendar: seoul, now: nowSeoul), "오늘")
        XCTAssertEqual(utcGroups[0].title(in: .korean, calendar: utcCalendar, now: nowSeoul), "어제")
    }

    func testHistorySessionRowTimeFormatFollowsAppLanguageLocale() throws {
        let calendar = seoulCalendar
        let afternoon = try makeDate(year: 2026, month: 12, day: 14, hour: 15, minute: 20, calendar: calendar)

        let korean = HistorySessionRow.formatTime(afternoon, in: .korean, timeZone: calendar.timeZone)
        let english = HistorySessionRow.formatTime(afternoon, in: .english, timeZone: calendar.timeZone)

        XCTAssertTrue(korean.contains("3:20"), "Expected Korean formatted time, got \(korean)")
        XCTAssertTrue(english.contains("3:20"), "Expected English formatted time, got \(english)")
        XCTAssertTrue(english.contains("PM"), "Expected English AM/PM suffix, got \(english)")
        XCTAssertFalse(english.contains("오후"), "English time must not use Korean AM/PM suffix")
    }
}
