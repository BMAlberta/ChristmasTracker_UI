//
//  EditItemFormUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-5 (mock lane, runs in Full; run with `scripts/ui-test.sh Full --only EditItemFormUITests`): spec 04 scenarios
//  FRM-21, FRM-22, FRM-26 and the discard prompt (FRM-23) on the Edit item sheet opened from Item detail.
//
//  Harness gaps (listed in the report):
//    FRM-21 "an unchanged legacy http image link shows no error": the implementer added the `itemFormErrors` fixture with
//      a mock item that has an http image link (`mock-item-form-legacy`), so it runs below.
//      "Only name is sent": the UI cannot read the request; the test asserts what the mock stored (name changed,
//      priority and the rest unchanged).
//    FRM-26 "sends only priority": the same; the unit tests pin the request, this test pins what the screen shows after.
//    "Find a picture" on Edit: the same fixture has `mock-item-form-link` (a link and no picture); it runs below.
//

import XCTest

final class EditItemFormUITests: ItemFormUITestCase {

    private let priorityList = "mock-list-priority"
    private let blueMug = "mock-item-prio-2"        // priority 4 (Medium)
    private let memberList = "mock-list-member"
    private let ownSurprise = "mock-item-member-3"   // "My Surprise Gift", created by the caller, hidden from the recipient

    @MainActor
    private func openBlueMug() -> (detail: ListDetailScreen, form: ItemFormScreen) {
        openEditForm(list: priorityList, item: blueMug, fixture: "listScenarios")
    }

    /// Waits until some element of the app has a label containing `text` (Item detail after a save).
    @MainActor
    private func waitForText(_ text: String, in app: XCUIApplication, timeout: TimeInterval = 15) -> Bool {
        let element = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        return element.waitForExistence(timeout: timeout)
    }

    // MARK: FRM-21

    @MainActor
    func testFRM21_changeOnlyTheName_buttonSaysSaveChanges_andNothingElseMoves() throws {
        let (detail, form) = openBlueMug()

        XCTAssertEqual(form.actionButton.label, "No changes yet")
        XCTAssertTrue(form.sentence.label.contains("Update the details"), "headline: \(form.sentence.label)")
        XCTAssertTrue(form.sentence.label.contains("Only the fields you change are saved."), "supporting: \(form.sentence.label)")
        XCTAssertEqual(form.text(of: form.nameField), "Blue Mug")

        form.type("!", into: form.nameField)
        XCTAssertEqual(form.actionButton.label, "Save changes")
        form.actionButton.tap()

        XCTAssertTrue(form.waitUntilGone(), "the sheet did not close after Save")
        XCTAssertTrue(waitForText("Blue Mug!", in: detail.app), "Item detail does not show the new name")
        XCTAssertTrue(waitForText("Medium (4)", in: detail.app), "the priority moved although only the name changed")
    }

    @MainActor
    func testFRM21_unchangedLegacyHttpImageLink_showsNoError_andSavingTheNameWorks() throws {
        let (detail, form) = openEditForm(list: "mock-list-child", item: "mock-item-form-legacy", fixture: "itemFormErrors")
        let imageMessage = "The image address must start with https://."

        XCTAssertTrue(form.imageStatus.waitForExistence(timeout: 10), "the image status row is missing")
        XCTAssertTrue(form.imageStatus.label.contains("Using your image link."), "row: \(form.imageStatus.label)")
        form.openImageLink()
        XCTAssertTrue(form.imageUrlField.waitForExistence(timeout: 10), "the image link field did not open")
        XCTAssertEqual(form.text(of: form.imageUrlField), "http://legacy.example.test/old.png")
        XCTAssertEqual(form.actionButton.label, "No changes yet")

        form.type("!", into: form.nameField)
        XCTAssertEqual(form.actionButton.label, "Save changes")
        XCTAssertFalse(form.text(of: form.imageUrlField).contains(imageMessage), "the unchanged legacy link shows an error")
        form.actionButton.tap()
        XCTAssertTrue(form.waitUntilGone(), "the sheet did not close after Save")
        XCTAssertTrue(waitForText("Legacy Lamp!", in: detail.app), "Item detail does not show the new name")
    }

    @MainActor
    func testFRM21_editingTheLegacyLinkToAnotherHttpLinkShowsTheMessage() throws {
        let (_, form) = openEditForm(list: "mock-list-child", item: "mock-item-form-legacy", fixture: "itemFormErrors")
        let imageMessage = "The image address must start with https://."

        form.openImageLink()
        XCTAssertTrue(form.imageUrlField.waitForExistence(timeout: 10), "the image link field did not open")
        form.type("x", into: form.imageUrlField)
        form.focusAtEnd(form.nameField)
        XCTAssertTrue(form.text(of: form.imageUrlField).contains(imageMessage), "no message: \(form.text(of: form.imageUrlField))")
        XCTAssertEqual(form.actionButton.label, "Fix the link")
    }

    // MARK: Find a picture

    @MainActor
    func testFindAPicture_itemWithALinkAndNoPicture_offersTheActionAndFillsTheRow() throws {
        let (_, form) = openEditForm(list: "mock-list-child", item: "mock-item-form-link", fixture: "itemFormErrors")

        XCTAssertTrue(form.imageStatus.waitForExistence(timeout: 10), "the image status row is missing")
        XCTAssertTrue(form.imageStatus.label.contains("No picture"), "row: \(form.imageStatus.label)")
        form.reveal(form.findPicture)
        XCTAssertTrue(form.findPicture.waitForExistence(timeout: 10), "no Find a picture action")
        XCTAssertEqual(form.findPicture.label, "Find a picture")
        form.findPicture.tap()

        XCTAssertTrue(form.waitForLabel(form.imageStatus, containing: "Found a picture"), "row: \(form.imageStatus.label)")
        XCTAssertTrue(form.imageStatus.label.contains("From shop.example.test."), "the host only: \(form.imageStatus.label)")
        XCTAssertEqual(form.actionButton.label, "Save changes")
    }

    @MainActor
    func testFindAPicture_isNotOfferedWhenThereIsNoLinkOrAPictureAlreadyExists() throws {
        let (_, form) = openBlueMug()   // no link, no picture
        XCTAssertFalse(form.findPicture.exists, "Find a picture is offered without a link")
    }

    // MARK: FRM-22

    @MainActor
    func testFRM22_editYourOwnSurpriseAsAMember_sameFormNoExtraWording() throws {
        let (_, form) = openEditForm(list: memberList, item: ownSurprise)

        XCTAssertTrue(form.sentence.waitForExistence(timeout: 10), "the header sentence is missing")
        let words = form.plain(form.sentence.label)
        XCTAssertTrue(words.contains("Update the details"), "headline: \(words)")
        XCTAssertTrue(words.contains("Only the fields you change are saved."), "supporting: \(words)")
        for forbidden in ["Surprise", "won't see", "hidden", "Other family members"] {
            XCTAssertFalse(words.localizedCaseInsensitiveContains(forbidden), "extra wording \"\(forbidden)\": \(words)")
        }
        XCTAssertFalse(form.purchaseToggle.exists, "Edit shows the purchase switch")
        XCTAssertFalse(form.purchaseSummary.exists, "Edit shows the purchase summary")
        XCTAssertEqual(form.actionButton.label, "No changes yet")
    }

    // MARK: FRM-26

    @MainActor
    func testFRM26_storedFour_opensOnMediumAndReadsMedium4_tappingMediumSendsNothing_lowSendsEight() throws {
        let (detail, form) = openBlueMug()

        XCTAssertTrue(form.priorityValue.waitForExistence(timeout: 10), "the priority line is missing")
        XCTAssertTrue(form.prioritySpoken.contains("Medium priority, 4"), "line: \(form.prioritySpoken)")
        XCTAssertTrue(form.prioritySegment("Medium").isSelected, "the control did not open on Medium")
        XCTAssertFalse(form.prioritySegment("High").isSelected)
        XCTAssertFalse(form.prioritySegment("Low").isSelected)
        XCTAssertEqual(form.actionButton.label, "No changes yet")

        // Tapping the band that is already selected changes nothing.
        form.prioritySegment("Medium").tap()
        XCTAssertTrue(form.prioritySpoken.contains("Medium priority, 4"), "line after tapping Medium: \(form.prioritySpoken)")
        XCTAssertEqual(form.actionButton.label, "No changes yet")

        form.prioritySegment("Low").tap()
        XCTAssertTrue(form.prioritySpoken.contains("Low priority, 8"), "line after choosing Low: \(form.prioritySpoken)")
        XCTAssertEqual(form.actionButton.label, "Save changes")

        // Going back restores the stored number, so the form is clean again.
        form.prioritySegment("Medium").tap()
        XCTAssertTrue(form.prioritySpoken.contains("Medium priority, 4"), "line after going back: \(form.prioritySpoken)")
        XCTAssertEqual(form.actionButton.label, "No changes yet")

        form.prioritySegment("Low").tap()
        form.actionButton.tap()
        XCTAssertTrue(form.waitUntilGone(), "the sheet did not close after Save")
        XCTAssertTrue(waitForText("Low (8)", in: detail.app), "Item detail does not show Low (8)")
        XCTAssertTrue(waitForText("Blue Mug", in: detail.app), "the name changed although only the priority did")
    }

    // MARK: FRM-23

    @MainActor
    func testFRM23_discardGuard_dirtyAsks_keepEditingReturns_discardClosesAndKeepsTheItem() throws {
        let (detail, form) = openBlueMug()

        form.type("!", into: form.nameField)
        form.closeButton.tap()
        XCTAssertTrue(form.discardKeepEditing.waitForExistence(timeout: 10), "Discard changes? did not appear")
        form.discardKeepEditing.tap()
        XCTAssertTrue(form.nameField.waitForExistence(timeout: 10), "Keep editing did not return to the form")
        XCTAssertTrue(form.text(of: form.nameField).contains("Blue Mug!"), "the edit was lost")

        form.closeButton.tap()
        XCTAssertTrue(form.discardConfirm.waitForExistence(timeout: 10), "Discard changes? did not appear a second time")
        form.discardConfirm.tap()
        XCTAssertTrue(form.waitUntilGone(), "Discard did not close the form")
        XCTAssertFalse(waitForText("Blue Mug!", in: detail.app, timeout: 2), "a discarded change was saved")
    }

    @MainActor
    func testFRM23_discardGuard_cleanFormClosesAtOnce() throws {
        let (_, form) = openBlueMug()

        form.closeButton.tap()
        XCTAssertTrue(form.waitUntilGone(), "a clean form did not close at once")
        XCTAssertFalse(form.discardConfirm.exists, "a clean form asked to discard")
    }
}
