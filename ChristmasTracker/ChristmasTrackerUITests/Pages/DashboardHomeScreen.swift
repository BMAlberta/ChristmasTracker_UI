//
//  DashboardHomeScreen.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3/S4: page helper for the dashboard (spec 01). It replaced the old `DashboardScreen` helper,
//  which was deleted with the old screen. Elements are found only by accessibility identifier.
//  Per-list elements are `dashboard.card.<id>` / `dashboard.row.<id>` (ONE accessibility element each:
//  label "NAME. TITLE.", value with the numbers; own and following entries have no value) and
//  `dashboard.tag.<id>` (the tag, label = its words).
//

import XCTest

@MainActor
struct DashboardHomeScreen {
    let app: XCUIApplication

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func elements(identifierPrefix: String) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", identifierPrefix + "."))
    }

    // MARK: Fixed elements

    var root: XCUIElement { element(UITestIdentifiers.Dashboard.root) }
    var header: XCUIElement { element(UITestIdentifiers.Dashboard.header) }
    /// The countdown pill, whichever form is shown: the normal `dashboard.pill` or the emphasized
    /// (gold) `dashboard.pillSoon`.
    var pill: XCUIElement {
        let ids = [UITestIdentifiers.Dashboard.pill, UITestIdentifiers.Dashboard.pillSoon]
        return app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", ids)).firstMatch
    }
    /// Only the normal pill (7 days or more before Christmas Eve).
    var pillNormal: XCUIElement { element(UITestIdentifiers.Dashboard.pill) }
    /// Only the emphasized (gold) pill.
    var pillSoonElement: XCUIElement { element(UITestIdentifiers.Dashboard.pillSoon) }
    /// True when the pill shown is the emphasized one.
    var isPillSoon: Bool { pillSoonElement.exists }
    var newButton: XCUIElement { element(UITestIdentifiers.Dashboard.newButton) }
    var sentence: XCUIElement { element(UITestIdentifiers.Dashboard.sentence) }
    var statBought: XCUIElement { element(UITestIdentifiers.Dashboard.statBought) }
    var statSpent: XCUIElement { element(UITestIdentifiers.Dashboard.statSpent) }
    var statBudget: XCUIElement { element(UITestIdentifiers.Dashboard.statBudget) }
    var bannerStale: XCUIElement { element(UITestIdentifiers.Dashboard.bannerStale) }
    var bannerRetry: XCUIElement { element(UITestIdentifiers.Dashboard.bannerRetry) }
    /// ERR1-E2: the full-error state; its label is "Couldn't load your lists. <message>. Nothing was lost".
    var fullError: XCUIElement { element(UITestIdentifiers.Dashboard.error) }
    /// ERR1-E2: the full-error state's primary button (title "Retry").
    var fullErrorRetry: XCUIElement { app.buttons["Retry"] }
    /// The old full-error banner's button. Must not exist on a full-error screen any more.
    var oldTryAgain: XCUIElement { app.buttons["Try Again"] }
    var viewSwitchDetailed: XCUIElement { element(UITestIdentifiers.Dashboard.viewSwitchDetailed) }
    var viewSwitchCompact: XCUIElement { element(UITestIdentifiers.Dashboard.viewSwitchCompact) }
    var viewSwitchRows: XCUIElement { element(UITestIdentifiers.Dashboard.viewSwitchRows) }
    var sectionShopping: XCUIElement { element(UITestIdentifiers.Dashboard.sectionShopping) }
    var sectionDone: XCUIElement { element(UITestIdentifiers.Dashboard.sectionDone) }
    var sectionOwn: XCUIElement { element(UITestIdentifiers.Dashboard.sectionOwn) }
    var sectionFollowing: XCUIElement { element(UITestIdentifiers.Dashboard.sectionFollowing) }
    var archived: XCUIElement { element(UITestIdentifiers.Dashboard.archived) }
    var loading: XCUIElement { element(UITestIdentifiers.Dashboard.loading) }
    var emptyCreate: XCUIElement { element(UITestIdentifiers.Dashboard.emptyCreate) }

    // MARK: Per-list elements

    func card(id: String) -> XCUIElement { element(UITestIdentifiers.Dashboard.card(id: id)) }
    func row(id: String) -> XCUIElement { element(UITestIdentifiers.Dashboard.row(id: id)) }
    func tag(id: String) -> XCUIElement { element(UITestIdentifiers.Dashboard.tag(id: id)) }

    /// The entry of a list in whichever density is shown: its card or its row.
    func entry(id: String) -> XCUIElement {
        let ids = [UITestIdentifiers.Dashboard.card(id: id), UITestIdentifiers.Dashboard.row(id: id)]
        return app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", ids)).firstMatch
    }

    /// Every card on the screen, and every row, and every tag.
    var cards: XCUIElementQuery { elements(identifierPrefix: UITestIdentifiers.Dashboard.cardPrefix) }
    var rows: XCUIElementQuery { elements(identifierPrefix: UITestIdentifiers.Dashboard.rowPrefix) }
    var tags: XCUIElementQuery { elements(identifierPrefix: UITestIdentifiers.Dashboard.tagPrefix) }

    /// Cards and rows together.
    var entries: XCUIElementQuery {
        let predicate = NSPredicate(
            format: "identifier BEGINSWITH %@ OR identifier BEGINSWITH %@",
            UITestIdentifiers.Dashboard.cardPrefix + ".", UITestIdentifiers.Dashboard.rowPrefix + "."
        )
        return app.descendants(matching: .any).matching(predicate)
    }

    // MARK: Reading

    /// The accessibility value as text; empty when there is none.
    static func value(of element: XCUIElement) -> String {
        (element.value as? String) ?? ""
    }

    static func hasDigitOrCurrency(_ text: String) -> Bool {
        text.contains { $0.isNumber || $0 == "$" }
    }

    /// Every element inside `entry` that looks like a progress bar: a progress indicator, an element
    /// whose identifier mentions "progress" or "bar", or an image or other element whose label has the
    /// WORD "bar" or "progress" (a word match, so a name like "Barbara" never counts). A card is one
    /// accessibility element with its bar hidden, so this must be empty. It cannot prove the bar exists
    /// visually (that is the screenshot's job); it proves nothing bar-like reaches the tree.
    static func barLikeDescendants(of entry: XCUIElement) -> XCUIElementQuery {
        let predicate = NSPredicate(
            format: "elementType == %d OR identifier CONTAINS[c] %@ OR identifier CONTAINS[c] %@ OR label MATCHES[c] %@",
            XCUIElement.ElementType.progressIndicator.rawValue, "progress", "bar", ".*\\b(bar|progress)\\b.*"
        )
        return entry.descendants(matching: .any).matching(predicate)
    }

    // MARK: DSH1-S5: densities (the view switch of the SHOPPING FOR header)

    /// The three list densities, in the order of the view switch.
    enum Density: String, CaseIterable {
        case detailed, compact, rows
    }

    func viewSwitch(_ density: Density) -> XCUIElement {
        switch density {
        case .detailed: viewSwitchDetailed
        case .compact: viewSwitchCompact
        case .rows: viewSwitchRows
        }
    }

    /// The density whose switch carries the selected trait, nil when none or several do.
    var selectedDensity: Density? {
        let selected = Density.allCases.filter { viewSwitch($0).isSelected }
        return selected.count == 1 ? selected.first : nil
    }

    /// The element of a list in `density`: a card in Detailed and Compact, a row in Rows.
    func entry(id: String, in density: Density) -> XCUIElement {
        density == .rows ? row(id: id) : card(id: id)
    }

    /// Taps the switch of `density` and waits (event, no sleep) until it is selected.
    @discardableResult
    func select(_ density: Density, timeout: TimeInterval = 10) -> Bool {
        let control = viewSwitch(density)
        guard control.waitForExistence(timeout: timeout) else { return false }
        control.tap()
        let selected = NSPredicate(format: "isSelected == true")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: selected, object: control)], timeout: timeout
        ) == .completed
    }

    /// The accessible frame of the app window (the visible screen).
    var screenFrame: CGRect { app.windows.firstMatch.frame }

    /// Swipes up (bounded) until `element` is hittable. Returns whether it is.
    @discardableResult
    func scrollUntilHittable(_ element: XCUIElement, maxSwipes: Int = 12) -> Bool {
        var swipes = 0
        while !element.isHittable, swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
        return element.isHittable
    }

    /// True when no two of the frames intersect (touching edges are fine).
    static func areDisjoint(_ elements: [XCUIElement]) -> Bool {
        let frames = elements.map(\.frame)
        for first in frames.indices {
            for second in frames.indices where second > first {
                if frames[first].insetBy(dx: 1, dy: 1).intersects(frames[second].insetBy(dx: 1, dy: 1)) { return false }
            }
        }
        return true
    }

    // MARK: Waiting and actions (events only, no sleeps)

    /// The header sentence is shown: the screen has loaded its content (or its empty state).
    @discardableResult
    func waitUntilLoaded(timeout: TimeInterval = 25) -> Bool {
        sentence.waitForExistence(timeout: timeout)
    }

    @discardableResult
    func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: element)], timeout: timeout
        ) == .completed
    }

    /// Swipes up (bounded) until the element exists in the tree, for content built lazily.
    @discardableResult
    func reveal(_ element: XCUIElement, maxSwipes: Int = 8) -> Bool {
        var swipes = 0
        while !element.exists, swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
        return element.exists
    }

    /// The standard pull to refresh: a drag from the upper part of the screen downwards.
    func pullToRefresh() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        start.press(forDuration: 0.1, thenDragTo: end)
    }

    /// True when the elements exist and their top edges are in strictly increasing order.
    static func areOrderedTopDown(_ elements: [XCUIElement]) -> Bool {
        guard elements.allSatisfy(\.exists) else { return false }
        let tops = elements.map { $0.frame.minY }
        return zip(tops, tops.dropFirst()).allSatisfy { $0 < $1 }
    }
}
