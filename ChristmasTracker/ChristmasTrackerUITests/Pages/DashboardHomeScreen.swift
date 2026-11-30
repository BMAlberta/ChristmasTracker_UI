//
//  DashboardHomeScreen.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3: page helper for the REDESIGNED dashboard (spec 01). Added next to `DashboardScreen`, which
//  keeps serving the old screen until S5. Elements are found only by accessibility identifier.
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
    var pill: XCUIElement { element(UITestIdentifiers.Dashboard.pill) }
    var newButton: XCUIElement { element(UITestIdentifiers.Dashboard.newButton) }
    var sentence: XCUIElement { element(UITestIdentifiers.Dashboard.sentence) }
    var statBought: XCUIElement { element(UITestIdentifiers.Dashboard.statBought) }
    var statSpent: XCUIElement { element(UITestIdentifiers.Dashboard.statSpent) }
    var statBudget: XCUIElement { element(UITestIdentifiers.Dashboard.statBudget) }
    var bannerStale: XCUIElement { element(UITestIdentifiers.Dashboard.bannerStale) }
    var bannerRetry: XCUIElement { element(UITestIdentifiers.Dashboard.bannerRetry) }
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
