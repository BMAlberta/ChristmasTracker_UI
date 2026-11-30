//
//  DateProviding.swift
//  ChristmasTracker
//
//  DSH-2: the clock seam. Anything that depends on "today" (the countdown pill, the current-year
//  rule, the mock data year) reads the date and calendar from a provider, so UI tests can fix the
//  day with `-uiTestNow` and unit tests never depend on the real clock.
//

import Foundation

nonisolated protocol DateProviding: Sendable {
    var now: Date { get }
    var calendar: Calendar { get }
}

/// The real clock and the user's current calendar.
nonisolated struct LiveDateProvider: DateProviding {
    var now: Date { Date() }
    var calendar: Calendar { .current }
}

/// A fixed instant in a given calendar.
nonisolated struct FixedDateProvider: DateProviding {
    let now: Date
    let calendar: Calendar
}
