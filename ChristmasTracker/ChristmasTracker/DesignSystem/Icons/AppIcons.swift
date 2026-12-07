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

    /// LST1-5a: list detail header and rows.
    static let back = "chevron.left"
    static let menu = "ellipsis"
    static let surprise = "sparkles"
    static let check = "checkmark"
    static let cart = "cart"
    static let edit = "pencil"
    static let archive = "archivebox"
    static let leave = "rectangle.portrait.and.arrow.right"
    static let gallery = "square.grid.2x2"
    /// Same symbol as `coOwner`; its own name for the members row.
    static let members = "person.2"
    /// Same symbol as `viewer`; its own name for "by you".
    static let byYou = "person"
    /// LST1-7: the Remove button of a members row. Not in `all` (the icon count is pinned by AppIconsTests).
    static let removePerson = "person.badge.minus"
    /// LST1-7: the "Add a member" button. Not in `all`, like `removePerson`.
    static let addPerson = "person.badge.plus"

    /// FRM1-1: the close circle of a form. Not in `all`, like `removePerson`.
    static let close = "xmark"
    /// FRM1-3: the previous year button of the Create list YEAR card. Not in `all`.
    static let minus = "minus"
    /// FRM1-4: the lock on a read-only row of the Edit list FIXED AFTER CREATION card. Not in `all`.
    static let lock = "lock"
    /// FRM1-1: the image status row placeholder. Not in `all`.
    static let image = "photo"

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
        Entry(name: "viewRows", symbol: viewRows),
        Entry(name: "back", symbol: back),
        Entry(name: "menu", symbol: menu),
        Entry(name: "surprise", symbol: surprise),
        Entry(name: "check", symbol: check),
        Entry(name: "cart", symbol: cart),
        Entry(name: "edit", symbol: edit),
        Entry(name: "archive", symbol: archive),
        Entry(name: "leave", symbol: leave),
        Entry(name: "gallery", symbol: gallery),
        Entry(name: "members", symbol: members),
        Entry(name: "byYou", symbol: byYou)
    ]
}
