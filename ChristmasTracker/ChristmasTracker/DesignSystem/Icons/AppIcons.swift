//
//  AppIcons.swift
//  ChristmasTracker
//
//  DSH-1: the SF Symbol names used by the dashboard (spec section 11). Views use these constants,
//  never a raw symbol string. A unit test proves each symbol exists on the runtime.
//

nonisolated enum AppIcons {
    static let plus = "plus"
    static let gift = "gift"
    static let snowflake = "snowflake"
    /// Countdown at seven days or fewer.
    static let clock = "clock"
    /// Calm / done.
    static let calm = "checkmark.circle"
    /// Alert (over a limit).
    static let alert = "exclamationmark.circle"
    /// Warn (near a limit).
    static let warning = "exclamationmark.triangle"
    static let chevron = "chevron.right"
    static let wallet = "wallet.bifold"
    static let budget = "chart.pie"
    /// En route / shipped.
    static let enRoute = "box.truck"
    /// Viewer.
    static let viewer = "person"
    /// Co-owner.
    static let coOwner = "person.2"
    static let birthday = "birthday.cake"
    /// View switch: detailed cards.
    static let viewDetailed = "rectangle.grid.1x2"
    /// View switch: compact cards.
    static let viewCompact = "list.bullet.rectangle"
    /// View switch: rows.
    static let viewRows = "list.bullet"

    struct Entry: Sendable {
        let name: String
        let symbol: String
    }

    /// Every icon with its constant name, for tests.
    static let all: [Entry] = [
        Entry(name: "plus", symbol: plus),
        Entry(name: "gift", symbol: gift),
        Entry(name: "snowflake", symbol: snowflake),
        Entry(name: "clock", symbol: clock),
        Entry(name: "calm", symbol: calm),
        Entry(name: "alert", symbol: alert),
        Entry(name: "warning", symbol: warning),
        Entry(name: "chevron", symbol: chevron),
        Entry(name: "wallet", symbol: wallet),
        Entry(name: "budget", symbol: budget),
        Entry(name: "enRoute", symbol: enRoute),
        Entry(name: "viewer", symbol: viewer),
        Entry(name: "coOwner", symbol: coOwner),
        Entry(name: "birthday", symbol: birthday),
        Entry(name: "viewDetailed", symbol: viewDetailed),
        Entry(name: "viewCompact", symbol: viewCompact),
        Entry(name: "viewRows", symbol: viewRows)
    ]
}
