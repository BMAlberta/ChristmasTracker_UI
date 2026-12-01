//
//  CountdownPillStateTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / spec 3.1 v2 and scenario DSH-5 and DSH-18: the countdown pill is a pure function of the
//  local calendar day. Shown 1 October through 25 December, nil on every other day.
//  Contract: CountdownPillState.make(now: Date, calendar: Calendar) -> CountdownPillState?
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Countdown pill Tests")
struct CountdownPillStateTests {

    static let years = [2026, 2027, 2031]

    private static func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone) ?? .gmt
        return calendar
    }

    private static let utc = calendar("UTC")
    private static let newYork = calendar("America/New_York")
    private static let sydney = calendar("Australia/Sydney")

    private func date(
        _ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0
    ) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)))
    }

    /// Independent day count: both calendar days are placed on UTC midnight, so no zone or DST is involved.
    private func daysToChristmas(_ year: Int, _ month: Int, _ day: Int) throws -> Int {
        let from = try date(Self.utc, year, month, day, hour: 0)
        let to = try date(Self.utc, year, 12, 25, hour: 0)
        return Self.utc.dateComponents([.day], from: from, to: to).day ?? -999
    }

    private func pill(_ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) throws
        -> CountdownPillState? {
        CountdownPillState.make(now: try date(calendar, year, month, day, hour: hour, minute: minute), calendar: calendar)
    }

    // MARK: - DSH-18 pill dates

    @Test("DSH-18 pill dates: 30 Sep has no pill", arguments: years)
    func sep30(year: Int) throws {
        #expect(try pill(Self.utc, year, 9, 30) == nil)
    }

    @Test("DSH-18 pill dates: 1 Oct reads 85 days, snowflake, not emphasized", arguments: years)
    func oct1(year: Int) throws {
        let state = try #require(try pill(Self.utc, year, 10, 1))
        #expect(state.text == "85 days to Christmas")
        #expect(state.isEmphasized == false)
        #expect(state.iconName == AppIcons.snowflake)
        #expect(state.accessibilityLabel == "85 days to Christmas")
    }

    @Test("DSH-18 pill dates: 24 Dec reads 1 day, emphasized, clock", arguments: years)
    func dec24(year: Int) throws {
        let state = try #require(try pill(Self.utc, year, 12, 24))
        #expect(state.text == "1 day to Christmas")
        #expect(state.isEmphasized)
        #expect(state.iconName == AppIcons.clock)
        #expect(state.accessibilityLabel == "1 day to Christmas")
    }

    @Test("DSH-18 pill dates: 25 Dec reads Merry Christmas with the gift icon", arguments: years)
    func dec25(year: Int) throws {
        let state = try #require(try pill(Self.utc, year, 12, 25))
        #expect(state.text == "Merry Christmas")
        #expect(state.isEmphasized)
        #expect(state.iconName == AppIcons.gift)
        #expect(state.accessibilityLabel == "Merry Christmas")
    }

    @Test("DSH-18 pill dates: 26 Dec and 1 Jan have no pill", arguments: years)
    func afterChristmas(year: Int) throws {
        #expect(try pill(Self.utc, year, 12, 26) == nil)
        #expect(try pill(Self.utc, year, 12, 31) == nil)
        #expect(try pill(Self.utc, year, 1, 1) == nil)
    }

    // MARK: - DSH-5 week

    @Test("DSH-5 week: 18 Dec is 7 days, emphasized with the clock; 17 Dec is 8 days, not emphasized")
    func weekBoundary() throws {
        let seven = try #require(try pill(Self.utc, 2031, 12, 18))
        #expect(seven.text == "7 days to Christmas")
        #expect(seven.isEmphasized)
        #expect(seven.iconName == AppIcons.clock)
        let eight = try #require(try pill(Self.utc, 2031, 12, 17))
        #expect(eight.text == "8 days to Christmas")
        #expect(eight.isEmphasized == false)
        #expect(eight.iconName == AppIcons.snowflake)
    }

    @Test("DSH-5 week: every day from 18 to 23 Dec is emphasized with the clock and a plural count")
    func lastWeek() throws {
        for day in 18...23 {
            let state = try #require(try pill(Self.utc, 2031, 12, day))
            #expect(state.text == "\(25 - day) days to Christmas")
            #expect(state.isEmphasized, "dec \(day)")
            #expect(state.iconName == AppIcons.clock, "dec \(day)")
        }
    }

    // MARK: - Spot checks and sweeps

    @Test("spot checks 31 Oct and 1 Nov match an independent day count")
    func spotChecks() throws {
        let oct31 = try #require(try pill(Self.utc, 2026, 10, 31))
        let oct31Days = try daysToChristmas(2026, 10, 31)
        #expect(oct31.text == "\(oct31Days) days to Christmas")
        #expect(oct31.text == "55 days to Christmas")
        let nov1 = try #require(try pill(Self.utc, 2026, 11, 1))
        let nov1Days = try daysToChristmas(2026, 11, 1)
        #expect(nov1.text == "\(nov1Days) days to Christmas")
        #expect(nov1.text == "54 days to Christmas")
    }

    @Test("every day of the year is nil outside 1 Oct to 25 Dec and matches the count inside")
    func fullYearSweep() throws {
        let calendar = Self.utc
        var day = try date(calendar, 2031, 1, 1)
        for _ in 0..<365 {
            let parts = calendar.dateComponents([.month, .day], from: day)
            let month = parts.month ?? 0
            let dom = parts.day ?? 0
            let inSeason = (month >= 10 && month <= 11) || (month == 12 && dom <= 25)
            let state = CountdownPillState.make(now: day, calendar: calendar)
            if inSeason {
                let expected = try daysToChristmas(2031, month, dom)
                let unwrapped = try #require(state, "\(month)/\(dom)")
                switch expected {
                case 0: #expect(unwrapped.text == "Merry Christmas")
                case 1: #expect(unwrapped.text == "1 day to Christmas")
                default: #expect(unwrapped.text == "\(expected) days to Christmas", "\(month)/\(dom)")
                }
                #expect(unwrapped.isEmphasized == (expected <= 7), "\(month)/\(dom)")
                #expect(unwrapped.accessibilityLabel == unwrapped.text, "\(month)/\(dom)")
            } else {
                #expect(state == nil, "\(month)/\(dom)")
            }
            day = try #require(calendar.date(byAdding: .day, value: 1, to: day))
        }
    }

    // MARK: - Time of day, time zones and DST

    @Test("late evening on 24 Dec is still 1 day; 23:30 on 25 Dec is Merry Christmas")
    func lateEvening() throws {
        let eve = try #require(try pill(Self.utc, 2031, 12, 24, hour: 23, minute: 30))
        #expect(eve.text == "1 day to Christmas")
        let night = try #require(try pill(Self.utc, 2031, 12, 25, hour: 23, minute: 30))
        #expect(night.text == "Merry Christmas")
        #expect(try pill(Self.utc, 2031, 12, 26, hour: 0, minute: 5) == nil)
    }

    @Test("early morning and late night on 1 Oct and 30 Sep use the local day")
    func seasonEdgesByLocalDay() throws {
        #expect(try pill(Self.newYork, 2031, 9, 30, hour: 23, minute: 59) == nil)
        let start = try #require(try pill(Self.newYork, 2031, 10, 1, hour: 0, minute: 1))
        #expect(start.text == "85 days to Christmas")
    }

    @Test("across the US fall-back change (1 Nov) the count is by calendar day, at any hour")
    func dstFallBackNewYork() throws {
        let before = try #require(try pill(Self.newYork, 2026, 11, 1, hour: 0, minute: 30))
        let after = try #require(try pill(Self.newYork, 2026, 11, 1, hour: 23, minute: 30))
        #expect(before.text == "54 days to Christmas")
        #expect(after.text == "54 days to Christmas")
        let dayBefore = try #require(try pill(Self.newYork, 2026, 10, 31, hour: 23, minute: 30))
        #expect(dayBefore.text == "55 days to Christmas")
        let next = try #require(try pill(Self.newYork, 2026, 11, 2, hour: 0, minute: 30))
        #expect(next.text == "53 days to Christmas")
    }

    @Test("across the Sydney spring-forward change (4 Oct 2026) the count is by calendar day")
    func dstSpringForwardSydney() throws {
        let eve = try #require(try pill(Self.sydney, 2026, 10, 3, hour: 23, minute: 30))
        let eveDays = try daysToChristmas(2026, 10, 3)
        #expect(eve.text == "\(eveDays) days to Christmas")
        let after = try #require(try pill(Self.sydney, 2026, 10, 4, hour: 3, minute: 30))
        let afterDays = try daysToChristmas(2026, 10, 4)
        #expect(after.text == "\(afterDays) days to Christmas")
        let late = try #require(try pill(Self.sydney, 2026, 10, 4, hour: 23, minute: 59))
        #expect(late.text == after.text)
    }

    @Test("an instant that is 24 Dec in New York but 25 Dec in UTC follows the calendar given")
    func calendarZoneDecides() throws {
        // 2031-12-25 03:00 UTC is 2031-12-24 22:00 in New York.
        let instant = try date(Self.utc, 2031, 12, 25, hour: 3)
        let utcState = CountdownPillState.make(now: instant, calendar: Self.utc)
        let nyState = CountdownPillState.make(now: instant, calendar: Self.newYork)
        #expect(utcState?.text == "Merry Christmas")
        #expect(nyState?.text == "1 day to Christmas")
    }

    @Test("a live-looking date near Christmas is never decided by the real clock")
    func independentOfRealClock() throws {
        let first = CountdownPillState.make(now: try date(Self.utc, 2027, 11, 10), calendar: Self.utc)
        let second = CountdownPillState.make(now: try date(Self.utc, 2027, 11, 10), calendar: Self.utc)
        #expect(first == second)
        #expect(first?.text == "45 days to Christmas")
    }
}
