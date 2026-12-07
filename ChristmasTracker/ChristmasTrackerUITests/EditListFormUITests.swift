//
//  EditListFormUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-4 (mock lane, runs in Full; run with `scripts/ui-test.sh Full --only EditListFormUITests`): spec 04
//  scenarios FRM-7 (le1), FRM-8 (le2), FRM-9 (le3), FRM-10 (remove, mock part), FRM-6 (invalid email and, because
//  the mock repository answers MEMBER_EMAIL_NOT_FOUND for any unknown address, the not-found half too) and the
//  discard prompt on the Edit sheet (FRM-23 for this form).
//
//  Lists used: `mock-list-shared` (`listMembers`: owner, co-owner Pat Sample), `mock-list-child` (`standard`:
//  owner, no co-owner), `mock-list-coowner` (`allListScenarios`: you are the co-owner, canSetCoOwner false),
//  `mock-list-self` (`standard`: stored INVITE_ONLY). `listActionErrors` makes the FIRST co-owner removal throw.
//
//  FRM-11 (422 on an archived list) is NOT written: the mock lane offers no way to open the sheet on a list that
//  then answers 422 (an archived list has canEditList false, so Edit list is not offered) and the Fixture lane is
//  reserved. See the report.
//

import XCTest

final class EditListFormUITests: ListDetailUITestCase {

    private let shared = "mock-list-shared"
    private let child = "mock-list-child"
    private let coOwnerList = "mock-list-coowner"
    private let selfList = "mock-list-self"

    @MainActor
    private func openEdit(_ id: String, fixture: String) -> EditListScreen {
        let (_, detail) = openList(id, fixture: fixture)
        openActions(detail)
        let edit = detail.app.buttons[UITestIdentifiers.ListBody.menuEdit]
        XCTAssertTrue(edit.waitForExistence(timeout: 10), "Edit list is missing")
        edit.tap()
        let form = EditListScreen(app: detail.app)
        XCTAssertTrue(form.waitUntilVisible(), "The Edit list form did not open")
        return form
    }

    // MARK: FRM-7 (le1)

    @MainActor
    func testFRM7_ownerWithCoOwner_fixedRowsLocked_changeAndRemoveShown_noChangesYetUntilAChange() throws {
        let form = openEdit(shared, fixture: "listMembers")

        XCTAssertTrue(form.fixedRecipient.exists, "the recipient row is missing")
        XCTAssertTrue(form.fixedRecipient.label.contains("Riley Sample"), "recipient row: \(form.fixedRecipient.label)")
        XCTAssertTrue(form.fixedYear.exists, "the year row is missing")
        XCTAssertTrue(form.fixedYear.label.contains("2026") || form.fixedYear.label.contains("20"), "year row: \(form.fixedYear.label)")
        XCTAssertNotEqual(form.fixedRecipient.elementType, .button, "a fixed row is tappable")
        XCTAssertNotEqual(form.fixedYear.elementType, .button, "a fixed row is tappable")

        form.reveal(form.removeButton)
        XCTAssertTrue(form.coOwnerRow.label.contains("Pat Sample"), "the co-owner row does not name Pat: \(form.coOwnerRow.label)")
        XCTAssertTrue(form.changeButton.exists, "Change is missing")
        XCTAssertTrue(form.removeButton.exists, "Remove is missing")
        XCTAssertFalse(form.addRow.exists, "an Add row is shown next to a co-owner")

        XCTAssertEqual(form.saveButton.label, "No changes yet")
        form.focusAtEnd(form.nameField)
        form.nameField.typeText("!")
        XCTAssertEqual(form.saveButton.label, "Save changes")
    }

    // MARK: FRM-8 (le2)

    @MainActor
    func testFRM8_ownerWithoutCoOwner_addARowOnly_thenTheEmailField() throws {
        let form = openEdit(child, fixture: "standard")

        form.reveal(form.addRow)
        XCTAssertTrue(form.addRow.waitForExistence(timeout: 10), "the Add a co-owner row is missing")
        XCTAssertTrue(form.addRow.label.contains("Add a co-owner"), "Add row label: \(form.addRow.label)")
        XCTAssertFalse(form.changeButton.exists, "Change is shown without a co-owner")
        XCTAssertFalse(form.removeButton.exists, "Remove is shown without a co-owner")

        form.addRow.tap()
        form.reveal(form.emailField)
        XCTAssertTrue(form.emailField.waitForExistence(timeout: 10), "the email field did not open")
    }

    // MARK: FRM-9 (le3)

    @MainActor
    func testFRM9_coOwnerEditing_rowWithoutButtons_noAddRow() throws {
        let form = openEdit(coOwnerList, fixture: "allListScenarios")

        form.reveal(form.coOwnerRow)
        XCTAssertTrue(form.coOwnerRow.waitForExistence(timeout: 10), "the co-owner row is missing")
        XCTAssertFalse(form.changeButton.exists, "a co-owner sees Change")
        XCTAssertFalse(form.removeButton.exists, "a co-owner sees Remove")
        XCTAssertFalse(form.addRow.exists, "a co-owner sees the Add row")
        XCTAssertFalse(form.emailField.exists, "a co-owner sees the email field")
    }

    // MARK: FRM-10 (remove, mock part)

    @MainActor
    func testFRM10_confirmationUsesTheShippedWording_cancelKeeps_confirmRemovesAtOnceWithoutSave() throws {
        let form = openEdit(shared, fixture: "listMembers")
        form.reveal(form.removeButton)

        form.removeButton.tap()
        XCTAssertTrue(
            form.app.staticTexts["Remove Pat Sample as co-owner?"].waitForExistence(timeout: 10), "no confirmation title"
        )
        XCTAssertTrue(
            form.app.staticTexts["Pat Sample will no longer be a co-owner of this list."].exists, "no confirmation message"
        )
        XCTAssertTrue(form.app.buttons["Remove"].exists, "no Remove button")
        XCTAssertTrue(form.app.buttons["Cancel"].exists, "no Cancel button")

        form.app.buttons["Cancel"].tap()
        XCTAssertTrue(form.removeButton.waitForExistence(timeout: 5), "Cancel removed the co-owner")

        form.removeButton.tap()
        XCTAssertTrue(form.app.buttons["Remove"].waitForExistence(timeout: 10))
        form.app.buttons["Remove"].tap()

        // It ran at once: the card now offers Add, and Save was never pressed.
        form.reveal(form.addRow)
        XCTAssertTrue(form.addRow.waitForExistence(timeout: 20), "the removal did not run on confirm")
        XCTAssertFalse(form.removeButton.exists)
        XCTAssertTrue(form.nameField.exists, "the sheet closed: the removal waited for Save or closed the form")
        XCTAssertEqual(form.saveButton.label, "No changes yet", "a removal is not a pending form change")
    }

    @MainActor
    func testFRM10_failedRemovalShowsTheBannerWithRetryAndDismiss_retryRemovesNotSaves() throws {
        let form = openEdit(shared, fixture: "listActionErrors")
        form.reveal(form.removeButton)
        form.removeButton.tap()
        XCTAssertTrue(form.app.buttons["Remove"].waitForExistence(timeout: 10))
        form.app.buttons["Remove"].tap()

        XCTAssertTrue(form.banner.waitForExistence(timeout: 20), "the failed removal shows no banner")
        XCTAssertTrue(form.bannerRetry.exists, "the banner has no Retry")
        XCTAssertTrue(form.bannerDismiss.exists, "the banner has no Dismiss")
        XCTAssertTrue(form.nameField.exists, "the sheet closed on a failed removal")

        form.bannerDismiss.tap()
        XCTAssertTrue(form.waitUntilGone(form.banner), "Dismiss did not hide the banner")
        XCTAssertTrue(form.removeButton.exists, "the failed removal removed the co-owner")

        // The mock throws only the first removal, so a second attempt succeeds.
        form.removeButton.tap()
        XCTAssertTrue(form.app.buttons["Remove"].waitForExistence(timeout: 10))
        form.app.buttons["Remove"].tap()
        form.reveal(form.addRow)
        XCTAssertTrue(form.addRow.waitForExistence(timeout: 20), "the second removal did not run")
    }

    @MainActor
    func testFRM10_retryOnTheBannerRunsTheRemoval() throws {
        let form = openEdit(shared, fixture: "listActionErrors")
        form.reveal(form.removeButton)
        form.removeButton.tap()
        XCTAssertTrue(form.app.buttons["Remove"].waitForExistence(timeout: 10))
        form.app.buttons["Remove"].tap()
        XCTAssertTrue(form.bannerRetry.waitForExistence(timeout: 20), "no Retry on the failed removal")

        form.bannerRetry.tap()
        form.reveal(form.addRow)
        XCTAssertTrue(form.addRow.waitForExistence(timeout: 20), "Retry did not run the removal")
        XCTAssertTrue(form.waitUntilGone(form.banner), "the banner stayed after a successful retry")
        XCTAssertTrue(form.nameField.exists, "Retry closed the form: it ran the save, not the removal")
    }

    // MARK: FRM-6 (mock part)

    @MainActor
    func testFRM6_invalidEmail_buttonSaysCheckTheEmail_aTapShowsTheMessageOnTheField() throws {
        let form = openEdit(child, fixture: "standard")
        form.reveal(form.addRow)
        form.addRow.tap()
        form.reveal(form.emailField)
        XCTAssertTrue(form.emailField.waitForExistence(timeout: 10))
        form.emailField.tap()
        form.emailField.typeText("not-an-email")

        XCTAssertEqual(form.saveButton.label, "Check the email")
        form.saveButton.tap()
        XCTAssertTrue(
            form.text(of: form.emailField).contains("Enter a valid email address."),
            "the invalid-email message is not on the field: \(form.text(of: form.emailField))"
        )
        XCTAssertTrue(form.nameField.exists, "the sheet closed: a dimmed tap must not submit")
    }

    @MainActor
    func testFRM6_unknownEmail_notFoundMessageOnTheField_nothingSaved_sheetStaysOpen() throws {
        let form = openEdit(child, fixture: "standard")
        form.reveal(form.addRow)
        form.addRow.tap()
        form.reveal(form.emailField)
        XCTAssertTrue(form.emailField.waitForExistence(timeout: 10))
        form.emailField.tap()
        form.emailField.typeText("nobody@example.com")
        XCTAssertEqual(form.saveButton.label, "Save changes")
        form.saveButton.tap()

        let message = "No account was found for that email address."
        let shown = NSPredicate(format: "value CONTAINS %@", message)
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: shown, object: form.emailField)], timeout: 20),
            .completed,
            "the not-found message is not on the email field: \(form.text(of: form.emailField))"
        )
        XCTAssertTrue(form.nameField.exists, "the sheet closed on a not-found email")
        XCTAssertFalse(form.banner.exists, "the not-found error is on the field, not in a banner")
    }

    // MARK: Visibility (spec 04 Q9)

    @MainActor
    func testVisibility_aStoredInviteOnlyListShowsItsRowSelected_choosingPublicReplacesIt() throws {
        let form = openEdit(selfList, fixture: "standard")
        form.reveal(form.visibilityPublic)

        XCTAssertTrue(form.visibilityPrivate.exists, "Private is not offered")
        XCTAssertTrue(form.visibilityPublic.exists, "Public is not offered")
        let stored = form.visibilityRow("inviteOnly")
        XCTAssertTrue(stored.exists, "the stored Invite only row is missing")
        XCTAssertTrue(stored.label.contains("Invite"), "the stored row is not named: \(stored.label)")
        XCTAssertTrue(stored.isSelected, "the stored row is not selected")
        XCTAssertEqual(form.saveButton.label, "No changes yet", "an untouched stored visibility counts as a change")

        form.visibilityPublic.tap()
        XCTAssertTrue(form.waitUntilGone(stored), "the stored row stayed after choosing Public")
        XCTAssertTrue(form.visibilityPublic.isSelected)
        XCTAssertEqual(form.saveButton.label, "Save changes")
    }

    @MainActor
    func testVisibility_aPrivateListOffersOnlyPrivateAndPublic() throws {
        let form = openEdit(child, fixture: "standard")
        form.reveal(form.visibilityPublic)
        XCTAssertTrue(form.visibilityPrivate.exists)
        XCTAssertTrue(form.visibilityPublic.exists)
        XCTAssertFalse(form.visibilityRow("inviteOnly").exists)
        XCTAssertFalse(form.visibilityRow("friendsOnly").exists)
    }

    // MARK: Discard (FormDiscardRule on the Edit sheet)

    @MainActor
    func testDiscard_cleanFormClosesAtOnce() throws {
        let form = openEdit(child, fixture: "standard")
        form.closeButton.tap()
        XCTAssertTrue(form.waitUntilGone(), "a clean form did not close at once")
    }

    @MainActor
    func testDiscard_dirtyFormAsks_keepEditingReturns_discardCloses() throws {
        let dirty = openEdit(child, fixture: "standard")
        dirty.focusAtEnd(dirty.nameField)
        dirty.nameField.typeText("!")
        dirty.closeButton.tap()
        XCTAssertTrue(dirty.discardKeepEditing.waitForExistence(timeout: 10), "no discard prompt on a dirty form")
        dirty.discardKeepEditing.tap()
        XCTAssertTrue(dirty.nameField.waitForExistence(timeout: 5), "Keep editing closed the form")

        dirty.closeButton.tap()
        XCTAssertTrue(dirty.discardConfirm.waitForExistence(timeout: 10))
        dirty.discardConfirm.tap()
        XCTAssertTrue(dirty.waitUntilGone(), "Discard did not close the form")
    }
}
