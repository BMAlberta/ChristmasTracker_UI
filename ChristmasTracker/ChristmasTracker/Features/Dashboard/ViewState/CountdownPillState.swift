//
//  CountdownPillState.swift
//  ChristmasTracker
//
//  DSH-2 / spec 3.1: the countdown pill is a pure function of the local calendar day. Shown from
//  1 October through 25 December, absent on every other day.
//

import Foundation

nonisolated struct CountdownPillState: Equatable, Sendable {
    let text: String
    /// Gold fill with dark text: seven days or fewer, and the day itself.
    let isEmphasized: Bool
    let iconName: String

    /// The full phrase is the label.
    var accessibilityLabel: String { text }

    static func make(now: Date, calendar: Calendar) -> CountdownPillState? {
        let parts = calendar.dateComponents([.year, .month, .day], from: now)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        guard month >= 10, month < 12 || day <= 25 else { return nil }
        guard let christmas = calendar.date(from: DateComponents(year: year, month: 12, day: 25)),
              let days = calendar.dateComponents(
                  [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: christmas)
              ).day,
              days >= 0
        else { return nil }

        switch days {
        case 0:
            return CountdownPillState(text: "Merry Christmas", isEmphasized: true, iconName: AppIcons.gift)
        case 1:
            return CountdownPillState(text: "1 day to Christmas", isEmphasized: true, iconName: AppIcons.clock)
        default:
            let soon = days <= 7
            return CountdownPillState(
                text: "\(days) days to Christmas",
                isEmphasized: soon,
                iconName: soon ? AppIcons.clock : AppIcons.snowflake
            )
        }
    }
}
