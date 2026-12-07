//
//  CreateListFormUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-3 (mock lane, runs in Full; run it with `scripts/ui-test.sh Full --only CreateListFormUITests`): spec 04
//  scenarios FRM-1, FRM-2 and FRM-5 on the Create list form opened from the Dashboard plus button.
//
//  The mock lane has ONE child (`mock-child-charlie`, first name Tommy) in every fixture with data, and none in
//  `emptyLists`. FRM-1 asks for two children: there is no fixture for that yet, so the test uses the one child
//  (the behaviour is the same) and the gap is listed in the report. The year comes from the device clock, not
//  `-uiTestNow`, so the tests never assume a year number; they compare the name with the year read from itself.
//
//  FRM-3 (409 banner with an existing list id) and FRM-4 (generic failure with Retry) run on the Mock lane with the
//  `createListErrors` fixture (FRM1-3): a second child (Dana), a create for a recipient and year that already has a
//  list answers the 409 with that list's id, and the first create for anyone else throws a server error. The 409
//  without an id (message only) has no mock path and is covered by unit tests (CreateListBannerTests).
//

import XCTest

final class CreateListFormUITests: DashboardUITestCase {

    private let tommyId = "mock-child-charlie"
    private let danaId = "mock-child-dana"

    @MainActor
    private func openCreateList(fixture: String) -> CreateListScreen {
        let home = launchDashboard(fixture: fixture)
        XCTAssertTrue(home.newButton.waitForExistence(timeout: 15), "dashboard.new is missing")
        home.newButton.tap()
        let form = CreateListScreen(app: home.app)
        XCTAssertTrue(form.waitUntilVisible(), "The Create list form did not open")
        return form
    }

    /// "<prefix> YEAR Christmas List": the year digits taken out of `name`, or nil when the shape is wrong.
    private func year(in name: String, prefix: String) -> Int? {
        let suffix = " Christmas List"
        guard name.hasPrefix(prefix + " "), name.hasSuffix(suffix) else { return nil }
        let middle = name.dropFirst(prefix.count + 1).dropLast(suffix.count)
        return Int(middle)
    }

    // MARK: FRM-1

    @MainActor
    func testFRM1_recipientRowsAndNamePrefillFollowTheRecipientUntilTheNameIsEdited() throws {
        let form = openCreateList(fixture: "standard")

        let selfRow = form.recipientRows.element(boundBy: 0)
        XCTAssertTrue(selfRow.waitForExistence(timeout: 10), "no recipient row")
        XCTAssertTrue(selfRow.label.contains("You"), "the first row is You: \(selfRow.label)")
        XCTAssertTrue(selfRow.label.contains("Your own list"), "You reads Your own list: \(selfRow.label)")
        let tommy = form.recipientRow(id: tommyId)
        XCTAssertTrue(tommy.waitForExistence(timeout: 10), "the child's row is missing")
        XCTAssertTrue(tommy.label.contains("Your child"), "a child reads Your child: \(tommy.label)")
        XCTAssertGreaterThan(form.recipientRows.count, 1)

        let selfYear = try XCTUnwrap(year(in: form.nameText, prefix: "My"), "the name is not My YEAR Christmas List: \(form.nameText)")

        tommy.tap()
        XCTAssertEqual(form.nameText, "Tommy's \(selfYear) Christmas List")

        // The year buttons carry the year in their label and the prefill follows them.
        form.yearNext.tap()
        XCTAssertEqual(form.nameText, "Tommy's \(selfYear + 1) Christmas List")
        form.yearPrevious.tap()
        XCTAssertEqual(form.nameText, "Tommy's \(selfYear) Christmas List")

        // After an edit the name is never overwritten.
        form.focusNameAtEnd()
        form.nameField.typeText("!")
        let edited = form.nameText
        XCTAssertEqual(edited, "Tommy's \(selfYear) Christmas List!")
        form.selfRowTap()
        form.yearNext.tap()
        XCTAssertEqual(form.nameText, edited, "an edited name was overwritten")
    }

    // MARK: FRM-2

    @MainActor
    func testFRM2_noChildren_onlyYouTheHelperLineAndMyName() throws {
        let form = openCreateList(fixture: "emptyLists")

        XCTAssertTrue(form.recipientRows.element(boundBy: 0).waitForExistence(timeout: 10), "no recipient row")
        XCTAssertEqual(form.recipientRows.count, 1, "only You is offered")
        XCTAssertTrue(form.recipientRows.element(boundBy: 0).label.contains("You"))
        XCTAssertTrue(
            form.app.staticTexts["Children you add in your profile can be chosen here."].waitForExistence(timeout: 10),
            "the helper line is missing"
        )
        XCTAssertNotNil(year(in: form.nameText, prefix: "My"), "the name is not My YEAR Christmas List: \(form.nameText)")
    }

    // MARK: FRM-5

    @MainActor
    func testFRM5_emptyName_buttonSaysAddANameAndATapShowsTheErrorAndFocusesTheField() throws {
        let form = openCreateList(fixture: "standard")

        form.clearName()
        XCTAssertEqual(form.nameText, "", "the name was not cleared")
        // Typing never shows the error. The error line is part of the field's accessibility value (spec 04 section 8),
        // so the field's value carries it and the line itself is hidden from the accessibility tree.
        XCTAssertFalse(form.nameText.contains("Add a name for the list."), "the error shows while typing")

        XCTAssertEqual(form.createButton.label, "Add a name")
        form.themeField.tap()   // moves focus away from the name, so a tap on the button must bring it back
        form.createButton.tap()

        XCTAssertTrue(
            form.nameText.contains("Add a name for the list."),
            "the name error did not show after a tap on the dimmed button: \(form.nameText)"
        )
        XCTAssertTrue(form.nameHasFocus, "the name field did not take focus")
        XCTAssertTrue(form.createButton.exists, "the form closed: a dimmed tap must not submit")
    }

    // MARK: FRM-1 (two children)

    @MainActor
    func testFRM1_twoChildren_youAndBothChildrenAreOffered() throws {
        let form = openCreateList(fixture: "createListErrors")

        XCTAssertTrue(form.recipientRow(id: tommyId).waitForExistence(timeout: 10), "Tommy's row is missing")
        XCTAssertTrue(form.recipientRow(id: danaId).waitForExistence(timeout: 10), "Dana's row is missing")
        XCTAssertEqual(form.recipientRows.count, 3, "You and both children are offered")
        form.recipientRow(id: danaId).tap()
        let created = try XCTUnwrap(year(in: form.nameText, prefix: "Dana's"))
        XCTAssertEqual(form.nameText, "Dana's \(created) Christmas List")
    }

    // MARK: FRM-3

    @MainActor
    func testFRM3_existingList_bannerOffersOpenTheExistingListAndItOpensThatList() throws {
        let form = openCreateList(fixture: "createListErrors")

        let tommy = form.recipientRow(id: tommyId)
        XCTAssertTrue(tommy.waitForExistence(timeout: 10), "Tommy's row is missing")
        tommy.tap()
        form.createButton.tap()

        XCTAssertTrue(form.banner.waitForExistence(timeout: 10), "the 409 banner did not show")
        XCTAssertTrue(form.banner.label.contains("Tommy already has a"), "the title names the recipient: \(form.banner.label)")
        XCTAssertTrue(
            form.banner.label.contains("There can be only one list per person each year."), "the message: \(form.banner.label)"
        )
        XCTAssertFalse(form.bannerRetry.exists, "a 409 is not retried")
        XCTAssertTrue(form.openExistingButton.waitForExistence(timeout: 5), "Open the existing list is missing")

        form.openExistingButton.tap()
        XCTAssertTrue(form.waitUntilGone(), "the form did not close")
        let header = form.app.descendants(matching: .any)[UITestIdentifiers.ListBody.header]
        XCTAssertTrue(header.waitForExistence(timeout: 15), "the existing list did not open")
    }

    // MARK: FRM-4

    @MainActor
    func testFRM4_failedCreate_bannerWithRetryKeepsTheFieldsAndRetrySendsTheSameRequest() throws {
        let form = openCreateList(fixture: "createListErrors")

        let dana = form.recipientRow(id: danaId)
        XCTAssertTrue(dana.waitForExistence(timeout: 10), "Dana's row is missing")
        dana.tap()
        form.focusNameAtEnd()
        form.nameField.typeText("!")
        let name = form.nameText
        XCTAssertTrue(name.hasSuffix("!"), "the edit did not land: \(name)")
        form.createButton.tap()

        XCTAssertTrue(form.banner.waitForExistence(timeout: 10), "the failure banner did not show")
        XCTAssertTrue(form.banner.label.contains("Couldn't create the list"), form.banner.label)
        XCTAssertTrue(form.banner.label.contains("Your changes are still here."), form.banner.label)
        XCTAssertEqual(form.nameText, name, "the name was not kept")
        XCTAssertTrue(form.bannerRetry.exists, "Retry is missing")

        form.bannerRetry.tap()
        XCTAssertTrue(form.waitUntilGone(), "Retry did not create the list")
    }
}
