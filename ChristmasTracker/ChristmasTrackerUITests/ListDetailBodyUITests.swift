//
//  ListDetailBodyUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-6b: runtime pins (not pixels) of the list detail body's accessibility contract, on the scenario host
//  (`-uiTestListDetailBody <scenario>`; no server, no sign-in). The element labels are read from the running app:
//  the sentence label includes the chip words, a stat cell's label is the content model's, a row's label carries
//  its state words, Buy buttons exist for open items only, and the blind views (recipient, viewer) expose no
//  Buy button, no stat cell and no state word anywhere in a row label. Archived and viewer have no plus.
//  Item ids and words come from `ListDetailBodyScenario` (s1 open, s5 bought by you, s6 already bought, ...).
//

import XCTest

final class ListDetailBodyUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func open(_ scenario: String) -> ListDetailBodyScreen {
        let screen = ListDetailBodyScreen.launch(scenario: scenario)
        XCTAssertTrue(screen.waitUntilVisible(), "\(scenario): the list detail body did not appear")
        return screen
    }

    @MainActor
    func testShopper_labelsAndBuyButtons() {
        let screen = open("shopper")
        XCTAssertTrue(screen.sentence.exists)
        XCTAssertEqual(screen.statSpent.label, "Spent, $250.50 of $600.00")
        XCTAssertEqual(screen.row(id: "s1").label, "Botanical Building Set. High priority. $59.99. Available.")
        XCTAssertTrue(screen.row(id: "s5").label.hasSuffix("Bought by you."), screen.row(id: "s5").label)
        XCTAssertTrue(screen.row(id: "s6").label.hasSuffix("Already bought."), screen.row(id: "s6").label)
        XCTAssertTrue(screen.row(id: "s7").label.hasSuffix("Wrapped."), screen.row(id: "s7").label)
        XCTAssertTrue(screen.row(id: "s8").label.hasSuffix("Gifted."), screen.row(id: "s8").label)
        XCTAssertTrue(screen.row(id: "s9").label.contains("Surprise."), screen.row(id: "s9").label)
        // Buy buttons: open and partly bought items only (s1, s2, s3, s4, s9, s11).
        XCTAssertEqual(screen.buyButtons.count, 6)
        for id in ["s1", "s2", "s3", "s4", "s9", "s11"] {
            XCTAssertEqual(screen.buy(id: id).label, "Record purchase of \(itemName(id))", id)
        }
        for id in ["s5", "s6", "s7", "s8", "s10"] {
            XCTAssertFalse(screen.buy(id: id).exists, "\(id) is bought and must have no Buy button")
        }
        XCTAssertTrue(screen.addButton.exists)
    }

    @MainActor
    func testOverBudget_sentenceLabelHasTheChipWordsAndTheCellIsOverBy() {
        let screen = open("overBudget")
        XCTAssertTrue(screen.sentence.label.contains("Over budget"), screen.sentence.label)
        XCTAssertTrue(screen.sentence.label.contains("over budget for Mia"), screen.sentence.label)
        XCTAssertEqual(screen.statSpent.label, "Over by, $42.75, limit $300.00")
    }

    @MainActor
    func testRecipient_blindNoBuyNoCellsNoStateWords() {
        assertBlind("recipient")
    }

    @MainActor
    func testViewer_blindNoBuyNoCellsNoStateWordsAndNoPlus() {
        let screen = assertBlind("viewer")
        XCTAssertFalse(screen.addButton.exists, "a viewer has no plus")
    }

    @MainActor
    func testArchived_noPlusAndNoBuy() {
        let screen = open("archived")
        XCTAssertFalse(screen.addButton.exists)
        XCTAssertEqual(screen.buyButtons.count, 0)
        XCTAssertTrue(screen.sentence.label.contains("Archived"), screen.sentence.label)
    }

    // MARK: Header avatar tile (POLISH7-1, G1)

    /// The tile is 40pt at the default size and stops at 72pt at accessibility 5 (it was about 112pt).
    @MainActor
    private func assertHeaderAvatar(_ scenario: String) {
        let normal = ListDetailBodyScreen.launch(scenario: scenario)
        XCTAssertTrue(normal.waitUntilVisible(), "\(scenario): the list detail body did not appear")
        XCTAssertTrue(normal.headerAvatar.exists, "\(scenario): the header avatar tile is missing")
        XCTAssertEqual(normal.headerAvatar.frame.height, 40, accuracy: 0.5, "\(scenario) default size: \(normal.headerAvatar.frame)")
        normal.app.terminate()

        let large = ListDetailBodyScreen.launch(scenario: scenario, dynamicType: "accessibility5")
        XCTAssertTrue(large.waitUntilVisible(), "\(scenario): the list detail body did not appear at accessibility5")
        XCTAssertTrue(large.headerAvatar.exists, "\(scenario): the header avatar tile is missing at accessibility5")
        let height = large.headerAvatar.frame.height
        XCTAssertLessThanOrEqual(height, 72 + 0.5, "\(scenario): the tile is \(height)pt tall at accessibility5")
        XCTAssertGreaterThan(height, 40, "\(scenario): the tile did not scale at accessibility5 (\(height)pt)")
    }

    @MainActor
    func testPOLISH7_1_recipient_headerAvatarIsCappedAt72ptAtAccessibility5() {
        assertHeaderAvatar("recipient")
    }

    @MainActor
    func testPOLISH7_1_emptyRecipient_headerAvatarIsCappedAt72ptAtAccessibility5() {
        assertHeaderAvatar("emptyRecipient")
    }

    // MARK: Helpers

    @MainActor
    @discardableResult
    private func assertBlind(_ scenario: String) -> ListDetailBodyScreen {
        let screen = open(scenario)
        XCTAssertEqual(screen.buyButtons.count, 0, "\(scenario): a blind view has no Buy button")
        XCTAssertEqual(screen.statCells.count, 0, "\(scenario): a blind view has no stat cell")
        let banned = ["bought", "purchased", "wrapped", "gifted", "surprise", "available"]
        let rows = screen.rows
        XCTAssertGreaterThan(rows.count, 0, "\(scenario): the rows were not found, so the check would be vacuous")
        for index in 0..<rows.count {
            let label = rows.element(boundBy: index).label.lowercased()
            for word in banned {
                XCTAssertFalse(label.contains(word), "\(scenario): row label \"\(label)\" contains \(word)")
            }
        }
        let sentence = screen.sentence.label.lowercased()
        for word in banned {
            XCTAssertFalse(sentence.contains(word), "\(scenario): sentence \"\(sentence)\" contains \(word)")
        }
        // The surprise item of the fixture is not on a blind list at all.
        XCTAssertFalse(screen.app.descendants(matching: .any)["list.item.b5"].exists)
        return screen
    }

    private func itemName(_ id: String) -> String {
        let names = [
            "s1": "Botanical Building Set", "s2": "Winter Hiking Boots", "s3": "Wool Socks",
            "s4": "Family Board Game", "s9": "Concert Tickets", "s11": "Weekend Cabin Stay"
        ]
        return names[id] ?? id
    }
}
