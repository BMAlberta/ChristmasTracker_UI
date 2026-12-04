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
