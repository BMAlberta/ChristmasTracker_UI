//
//  ListDetailStatCellsTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-4: the BOUGHT, BY YOU and SPENT cells.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("ListDetailStatCells")
struct ListDetailStatCellsTests {

    private typealias H = ListDetailHeaderFixtures
    private typealias Fx = ListDetailActionsFixtures

    private func items() -> [ListItem] {
        [
            ItemFixtures.item(id: "a", status: .available),
            ItemFixtures.item(id: "b", status: .purchased, quantityPurchasedByMe: 1),
            ItemFixtures.item(id: "c", status: .wrapped),
            ItemFixtures.item(id: "s", status: .purchased, offList: true)
        ]
    }

    @Test("Shown only for sighted with items")
    func shownOnly() {
        #expect(H.cells(items()).count == 3)
        #expect(H.cells([]).isEmpty)
        #expect(H.cells(items(), caps: Fx.blindOwner).isEmpty)
        #expect(H.cells(items(), caps: Fx.caps(canSeeMembers: true)).isEmpty)
        #expect(H.cells(items(), caps: Fx.caps(canCreateItem: true)).isEmpty)
    }

    @Test("BOUGHT and BY YOU cells")
    func boughtAndByYou() {
        let cells = H.cells(items(), budget: ListDetailBudget(limit: 200, spent: 120))
        #expect(cells.map(\.kind) == [.bought, .byYou, .spent])
        #expect(cells[0].label == "BOUGHT")
        #expect(cells[0].value == "3")
        #expect(cells[0].sub == "of 4")
        #expect(cells[0].tone == .none)
        #expect(cells[1].label == "BY YOU")
        #expect(cells[1].value == "1")
        #expect(cells[1].sub == "item")
        #expect(cells[0].accessibilityLabel == "Bought, 3 of 4")
    }

    @Test("BY YOU plural")
    func byYouPlural() {
        let list = [
            ItemFixtures.item(id: "b", status: .purchased, quantityPurchasedByMe: 1),
            ItemFixtures.item(id: "c", status: .gifted, quantityPurchasedByMe: 2)
        ]
        let cells = H.cells(list)
        #expect(cells[1].value == "2")
        #expect(cells[1].sub == "items")
        let none = H.cells([ItemFixtures.item(id: "a")])
        #expect(none[1].value == "0")
        #expect(none[1].sub == "items")
    }

    @Test("SPENT with a limit")
    func spentWithLimit() {
        let cell = H.cells(items(), budget: ListDetailBudget(limit: 200, spent: 120))[2]
        #expect(cell.label == "SPENT")
        #expect(cell.value == "$120.00")
        #expect(cell.sub == "of $200.00")
        #expect(cell.displaySub == "of\(H.nb)$200.00")
        #expect(!cell.sub.contains(H.nb))
        #expect(cell.tone == .none)
        #expect(cell.accessibilityLabel == "Spent, $120.00 of $200.00")
    }

    @Test("SPENT without a limit, zero limit or older year")
    func spentNoLimit() {
        let spent: Decimal = 40
        #expect(H.cells(items(), budget: ListDetailBudget(limit: nil, spent: spent))[2].sub == "on this list")
        #expect(H.cells(items(), budget: ListDetailBudget(limit: 0, spent: spent))[2].sub == "on this list")
        let older = H.cells(items(), year: 2025, budget: ListDetailBudget(limit: 50, spent: 90))[2]
        #expect(older.sub == "on this list")
        #expect(older.label == "SPENT")
        #expect(older.tone == .none)
    }

    @Test("SPENT with a nil budget")
    func spentNilBudget() {
        let cell = H.cells(items(), budget: nil)[2]
        #expect(cell.value == "\u{2014}")
        #expect(cell.sub == "on this list")
        #expect(cell.accessibilityLabel.contains("not available"))
    }

    @Test("OVER BY state")
    func overBy() {
        let cell = H.cells(items(), budget: ListDetailBudget(limit: 100, spent: 130))[2]
        #expect(cell.label == "OVER BY")
        #expect(cell.value == "$30.00")
        #expect(cell.sub == "limit $100.00")
        #expect(cell.displaySub == "limit\(H.nb)$100.00")
        #expect(cell.tone == .alert)
        #expect(cell.accessibilityLabel == "Over by, $30.00, limit $100.00")
    }

    @Test("Warn state at 90 percent, not over")
    func warn() {
        let cell = H.cells(items(), budget: ListDetailBudget(limit: 100, spent: 90))[2]
        #expect(cell.label == "SPENT")
        #expect(cell.tone == .warn)
        #expect(H.cells(items(), budget: ListDetailBudget(limit: 100, spent: 100))[2].tone == .warn)
        #expect(H.cells(items(), budget: ListDetailBudget(limit: 100, spent: Decimal(string: "89.99") ?? 0))[2].tone == .none)
    }

    @Test("Display fields and accessibility labels")
    func displayAndAccessibility() {
        let nb = H.nb
        let cells = H.cells(items(), budget: ListDetailBudget(limit: 200, spent: 120))
        #expect(cells[0].displayValue == "3")
        #expect(cells[0].displaySub == "of 4")
        #expect(cells[1].accessibilityLabel == "By you, 1 item")
        #expect(cells[2].displayValue == "$120.00")
        #expect(cells[2].displaySub == "of\(nb)$200.00")

        let over = H.cells(items(), budget: ListDetailBudget(limit: 100, spent: 130))[2]
        #expect(over.kind == .spent)
        #expect(over.displayValue == "$30.00")

        let warn = H.cells(items(), budget: ListDetailBudget(limit: 100, spent: 95))[2]
        #expect(warn.accessibilityLabel == "Spent, $95.00 of $100.00")

        let archived = H.cells(items(), status: .archived, budget: ListDetailBudget(limit: 100, spent: 130))[2]
        #expect(archived.displaySub == "on this list")
        #expect(archived.accessibilityLabel == "Spent, $130.00 on this list")

        let older = H.cells(items(), year: 2025, budget: ListDetailBudget(limit: 50, spent: 90))[2]
        #expect(older.displaySub == "on this list")
        #expect(older.accessibilityLabel == "Spent, $90.00 on this list")
    }

    @Test("Archived lists never warn or alert and show no limit")
    func archived() {
        let cell = H.cells(items(), status: .archived, budget: ListDetailBudget(limit: 100, spent: 130))[2]
        #expect(cell.label == "SPENT")
        #expect(cell.tone == .none)
        #expect(cell.sub == "on this list")
        #expect(cell.value == "$130.00")
    }
}
