//
//  UITestNowOptionTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / DSH-1-0 report section 5: the clock seam.
//    protocol DateProviding: Sendable { now: Date; calendar: Calendar }
//    struct LiveDateProvider; struct FixedDateProvider(now:calendar:)
//    UITestLaunchOptions.nowOverride: Date?  (launch argument -uiTestNow <yyyy-MM-dd | ISO 8601 date-time>)
//    UITestLaunchOptions.dateProvider(live:) -> any DateProviding
//  A date-only value means 12:00 in the current calendar and time zone. A bad value lands in
//  rejectedArguments as "-uiTestNow=<invalid>", a missing value as "-uiTestNow=<missing>". Production
//  returns .none whatever the arguments.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("UI test now option and date provider Tests")
struct UITestNowOptionTests {

    private func parse(_ arguments: [String], production: Bool = false) -> UITestLaunchOptions {
        UITestLaunchOptions.parse(arguments: arguments, isProductionEnvironment: production)
    }

    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    // MARK: - Parsing

    @Test("none has no override and is valid")
    func noneHasNoOverride() {
        #expect(UITestLaunchOptions.none.nowOverride == nil)
        #expect(parse([]).nowOverride == nil)
        #expect(parse(["-uiTestAnimationsOff"]).nowOverride == nil)
    }

    @Test("a date-only value is 12:00 in the current calendar and time zone")
    func dateOnly() throws {
        let options = parse(["-uiTestNow", "2031-12-20"])
        let expected = try #require(
            Calendar.current.date(from: DateComponents(year: 2031, month: 12, day: 20, hour: 12, minute: 0, second: 0))
        )
        #expect(options.nowOverride == expected)
        #expect(options.isValid)
        #expect(options.rejectedArguments.isEmpty)
    }

    @Test("a date-only value keeps its local calendar day")
    func dateOnlyLocalDay() throws {
        let value = try #require(parse(["-uiTestNow", "2031-10-01"]).nowOverride)
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour], from: value)
        #expect(parts.year == 2031)
        #expect(parts.month == 10)
        #expect(parts.day == 1)
        #expect(parts.hour == 12)
    }

    @Test("a full ISO 8601 date-time in UTC is that instant")
    func isoUTC() throws {
        let options = parse(["-uiTestNow", "2031-12-24T08:30:00Z"])
        let expected = try #require(
            Self.utc.date(from: DateComponents(year: 2031, month: 12, day: 24, hour: 8, minute: 30, second: 0))
        )
        #expect(options.nowOverride == expected)
        #expect(options.isValid)
    }

    @Test("a full ISO 8601 date-time with an offset is that instant")
    func isoOffset() throws {
        let options = parse(["-uiTestNow", "2031-12-24T08:30:00+02:00"])
        let expected = try #require(
            Self.utc.date(from: DateComponents(year: 2031, month: 12, day: 24, hour: 6, minute: 30, second: 0))
        )
        #expect(options.nowOverride == expected)
    }

    @Test("the flag can sit among other flags")
    func amongOthers() throws {
        let options = parse(["-uiTestAnimationsOff", "-uiTestNow", "2031-12-20", "-uiTestResetState"])
        #expect(options.nowOverride != nil)
        #expect(options.animationsDisabled)
        #expect(options.resetState)
        #expect(options.isValid)
    }

    @Test("invalid values are rejected and leave no override", arguments: ["tomorrow", "2031-13-45", "2031/12/20", "12-20-2031", "2031-12-20T25:99:00Z"])
    func invalid(value: String) {
        let options = parse(["-uiTestNow", value])
        #expect(options.nowOverride == nil)
        #expect(options.rejectedArguments == ["-uiTestNow=\(value)"])
        #expect(options.isValid == false)
    }

    @Test("a missing value is rejected as <missing>")
    func missing() {
        let atEnd = parse(["-uiTestNow"])
        #expect(atEnd.nowOverride == nil)
        #expect(atEnd.rejectedArguments == ["-uiTestNow=<missing>"])
        #expect(atEnd.isValid == false)
        let beforeFlag = parse(["-uiTestNow", "-uiTestResetState"])
        #expect(beforeFlag.nowOverride == nil)
        #expect(beforeFlag.rejectedArguments == ["-uiTestNow=<missing>"])
        #expect(beforeFlag.resetState)
    }

    @Test("production ignores the flag whatever the arguments")
    func production() {
        let options = parse(["-uiTestNow", "2031-12-20"], production: true)
        #expect(options == .none)
        #expect(options.nowOverride == nil)
        #expect(options.isValid)
        #expect(parse(["-uiTestNow", "garbage"], production: true) == .none)
        #expect(parse(["-uiTestNow"], production: true) == .none)
    }

    // MARK: - Providers

    @Test("FixedDateProvider returns exactly the date and calendar it was given")
    func fixedProvider() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Pacific/Auckland"))
        let date = Date(timeIntervalSince1970: 1_900_000_000)
        let provider = FixedDateProvider(now: date, calendar: calendar)
        #expect(provider.now == date)
        #expect(provider.calendar == calendar)
        #expect(provider.now == date)
    }

    @Test("LiveDateProvider reads the clock and the current calendar")
    func liveProvider() {
        let provider = LiveDateProvider()
        #expect(abs(provider.now.timeIntervalSinceNow) < 120)
        #expect(provider.calendar.timeZone == TimeZone.current)
    }

    @Test("dateProvider(live:) returns a fixed provider at the override when one exists")
    func providerWithOverride() throws {
        let options = parse(["-uiTestNow", "2031-12-20"])
        let override = try #require(options.nowOverride)
        let live = FixedDateProvider(now: Date(timeIntervalSince1970: 0), calendar: Self.utc)
        let provider = options.dateProvider(live: live)
        #expect(provider.now == override)
        #expect(provider.now == override)
    }

    @Test("dateProvider(live:) returns the live provider when there is no override")
    func providerWithoutOverride() {
        let live = FixedDateProvider(now: Date(timeIntervalSince1970: 123_456), calendar: Self.utc)
        let provider = UITestLaunchOptions.none.dateProvider(live: live)
        #expect(provider.now == live.now)
        #expect(provider.calendar == live.calendar)
    }

    @Test("an invalid flag leaves the live provider in place")
    func providerAfterInvalid() {
        let live = FixedDateProvider(now: Date(timeIntervalSince1970: 123_456), calendar: Self.utc)
        let provider = parse(["-uiTestNow", "nonsense"]).dateProvider(live: live)
        #expect(provider.now == live.now)
    }

    @Test("DateProviding drives the countdown pill: the fixed 20 Dec is 5 days out")
    func providerDrivesPill() throws {
        let options = parse(["-uiTestNow", "2031-12-20"])
        let provider = options.dateProvider(live: LiveDateProvider())
        let pill = try #require(CountdownPillState.make(now: provider.now, calendar: provider.calendar))
        #expect(pill.text == "5 days to Christmas")
        #expect(pill.isEmphasized)
    }
}
