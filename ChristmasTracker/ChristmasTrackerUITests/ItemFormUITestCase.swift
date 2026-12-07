//
//  ItemFormUITestCase.swift
//  ChristmasTrackerUITests
//
//  FRM1-5: shared base of the Add item and Edit item UI test classes (no tests of its own). Opens a list from the
//  Dashboard with a fixture, then the Add item sheet from the list's plus button, or the Edit item sheet from the Edit
//  button of Item detail.
//
//  Lists and items used (mock lane):
//    `standard`       mock-list-child   owner of a list for a child: adds, sees everything, no surprise, no purchase option
//                     mock-list-self    the recipient's own list (blind owner): adds, no hidden-item wording
//                     mock-list-member  a member of someone else's list: surprise chip, "I already bought this" on
//                                       (recipient Jordan Sample); mock-item-member-3 is the caller's own surprise item
//    `listScenarios`  mock-list-priority   Blue Mug (mock-item-prio-2) is stored with priority 4, the owner may edit it
//

import XCTest

class ItemFormUITestCase: ListDetailUITestCase {

    @MainActor
    func openAddForm(list id: String, fixture: String = "standard") -> (detail: ListDetailScreen, form: ItemFormScreen) {
        let (_, detail) = openList(id, fixture: fixture)
        let form = openAddForm(from: detail)
        return (detail, form)
    }

    @MainActor
    func openAddForm(from detail: ListDetailScreen) -> ItemFormScreen {
        XCTAssertTrue(detail.addButton.waitForExistence(timeout: 15), "list.add is missing")
        detail.addButton.tap()
        let form = ItemFormScreen(app: detail.app, kind: .add)
        XCTAssertTrue(form.waitUntilVisible(), "The Add item form did not open")
        return form
    }

    @MainActor
    func openEditForm(
        list id: String, item itemId: String, fixture: String = "standard"
    ) -> (detail: ListDetailScreen, form: ItemFormScreen) {
        let (_, detail) = openList(id, fixture: fixture)
        let row = detail.row(id: itemId)
        XCTAssertTrue(row.waitForExistence(timeout: 15), "the row of \(itemId) is missing")
        _ = scrollUntilHittable(row, in: detail.app)
        row.tap()
        let edit = detail.app.navigationBars.buttons["Edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 15), "Item detail has no Edit button")
        edit.tap()
        let form = ItemFormScreen(app: detail.app, kind: .edit)
        XCTAssertTrue(form.waitUntilVisible(), "The Edit item form did not open")
        return (detail, form)
    }
}
