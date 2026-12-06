//
//  ListDetailScreen.swift
//  ChristmasTrackerUITests
//
//  UT2, rewritten in LST1-6c for the wired list detail screen (spec 02 section 13). Elements are found by
//  accessibility identifier, except item names, which are copy: those are found by label text and kept apart
//  from identifier checks. The pill and the chip are not queryable (spec 10): the state words are read from
//  the label of `list.item.<id>`.
//

import XCTest

@MainActor
struct ListDetailScreen {
    let app: XCUIApplication

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    var root: XCUIElement { element(UITestIdentifiers.ListDetail.root) }
    var header: XCUIElement { element(UITestIdentifiers.ListBody.header) }
    var sentence: XCUIElement { element(UITestIdentifiers.ListBody.sentence) }
    var backButton: XCUIElement { element(UITestIdentifiers.ListBody.back) }
    var menuButton: XCUIElement { element(UITestIdentifiers.ListBody.menu) }
    var addButton: XCUIElement { element(UITestIdentifiers.ListBody.add) }
    var statBought: XCUIElement { element(UITestIdentifiers.ListBody.statBought) }
    var statSpent: XCUIElement { element(UITestIdentifiers.ListBody.statSpent) }
    var bannerStale: XCUIElement { element(UITestIdentifiers.ListBody.bannerStale) }
    var bannerRetry: XCUIElement { element(UITestIdentifiers.ListBody.bannerRetry) }
    var itemViewDetailed: XCUIElement { element(UITestIdentifiers.ListBody.itemViewDetailed) }
    var itemViewCompact: XCUIElement { element(UITestIdentifiers.ListBody.itemViewCompact) }
    var itemViewGallery: XCUIElement { element(UITestIdentifiers.ListBody.itemViewGallery) }

    // MARK: LST1-9

    var title: XCUIElement { element(UITestIdentifiers.ListBody.title) }
    var meta: XCUIElement { element(UITestIdentifiers.ListBody.meta) }
    var loading: XCUIElement { element(UITestIdentifiers.ListBody.loading) }
    var emptyCard: XCUIElement { element(UITestIdentifiers.ListBody.empty) }
    var emptyAdd: XCUIElement { element(UITestIdentifiers.ListBody.emptyAdd) }
    var statByYou: XCUIElement { element(UITestIdentifiers.ListBody.statByYou) }
    var itemsUnavailable: XCUIElement { element(UITestIdentifiers.ListBody.itemsUnavailable) }
    /// The Retry button of the screen's own action banner (a failed Archive, Leave or co-owner removal; POLISH5 F5).
    var actionRetry: XCUIElement { app.buttons["Retry"].firstMatch }
    /// The old wording; no list detail banner shows it any more.
    var oldTryAgain: XCUIElement { app.buttons["Try Again"].firstMatch }
    /// The message of the server-error banner ("Something went wrong on the server...").
    var serverErrorMessage: XCUIElement { element(labelStarting: "Something went wrong on the server") }

    func group(_ name: String) -> XCUIElement { element(UITestIdentifiers.ListBody.groupPrefix + "." + name) }

    /// The ids of the item rows on screen, top to bottom (rows that exist, ordered by their top edge).
    var rowIdentifiersTopDown: [String] {
        let all = rows.allElementsBoundByIndex.filter { $0.exists }
        return all.sorted { $0.frame.minY < $1.frame.minY }.map(\.identifier)
    }

    /// Elements of ANY type anywhere in the app whose label, identifier or title contains one of `words`
    /// (case-insensitive), or whose identifier matches a structural pattern of the sighted view (`.buy`, `.pill`,
    /// `list.stat.*`, `list.group.open|bought|surprises`). LST-21: for a blind view this must be empty.
    func privacyLeaks(words: [String]) -> [String] {
        var clauses: [NSPredicate] = words.flatMap { word in
            ["label", "identifier", "title"].map { NSPredicate(format: "%K CONTAINS[c] %@", $0, word) }
        }
        clauses.append(NSPredicate(format: "identifier ENDSWITH %@", ".buy"))
        clauses.append(NSPredicate(format: "identifier ENDSWITH %@", ".pill"))
        clauses.append(NSPredicate(format: "identifier BEGINSWITH %@", "list.stat."))
        for group in ["open", "bought", "surprises"] {
            clauses.append(NSPredicate(format: "identifier == %@", UITestIdentifiers.ListBody.groupPrefix + "." + group))
        }
        let query = app.descendants(matching: .any).matching(NSCompoundPredicate(orPredicateWithSubpredicates: clauses))
        return query.allElementsBoundByIndex.map { "\($0.elementType.rawValue):\($0.identifier):\($0.label)" }
    }

    /// Copy: the first element whose label starts with `text`.
    func element(labelStarting text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    /// Waits (event, no sleep) until `element`'s label contains `text`.
    @discardableResult
    func waitForLabel(_ element: XCUIElement, containing text: String, timeout: TimeInterval = 15) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout
        ) == .completed
    }

    /// Any element of a sheet or of the screen by identifier (LST1-7: the actions, confirmation and members sheets).
    func sheetElement(_ identifier: String) -> XCUIElement { element(identifier) }

    func row(id: String) -> XCUIElement { element(UITestIdentifiers.ListBody.item(id: id)) }
    func buy(id: String) -> XCUIElement { element(UITestIdentifiers.ListBody.buy(id: id)) }

    /// Every stat cell on the screen.
    var statCells: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "list.stat."))
    }

    /// Every group section (`list.group.*`).
    var groups: XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", UITestIdentifiers.ListBody.groupPrefix + ".")
        )
    }

    /// Every Buy button on the screen (identifier ending in `.buy`).
    var buyButtons: XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier ENDSWITH %@", UITestIdentifiers.ListBody.buySuffix)
        )
    }

    /// Every item row (not the Buy buttons).
    var rows: XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND NOT (identifier ENDSWITH %@)",
                UITestIdentifiers.ListBody.itemPrefix + ".", UITestIdentifiers.ListBody.buySuffix
            )
        )
    }

    /// The retired identifiers of the old screen: must never exist.
    var retiredElements: XCUIElementQuery {
        let retired = [
            UITestIdentifiers.ListDetail.Retired.itemStatus, UITestIdentifiers.ListDetail.Retired.purchaseCount,
            UITestIdentifiers.ListDetail.Retired.editButton, UITestIdentifiers.ListDetail.Retired.archiveButton,
            UITestIdentifiers.ListDetail.Retired.addItemButton, UITestIdentifiers.ListDetail.Retired.itemsUnavailable,
            UITestIdentifiers.ListDetail.Retired.leaveButton, UITestIdentifiers.ListDetail.Retired.addMemberButton,
            UITestIdentifiers.ListDetail.Retired.removeMemberButton
        ]
        return app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", retired))
    }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 15) -> Bool {
        root.waitForExistence(timeout: timeout)
    }

    @discardableResult
    func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: element)], timeout: timeout
        ) == .completed
    }

    /// The standard pull to refresh: a drag from the upper part of the screen downwards.
    func pullToRefresh() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        start.press(forDuration: 0.1, thenDragTo: end)
    }

    /// Copy: an element whose label contains the item name (item rows combine their texts into one label).
    func element(labelContaining text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
