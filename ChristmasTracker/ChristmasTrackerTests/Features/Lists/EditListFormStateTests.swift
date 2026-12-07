//
//  EditListFormStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-4 (spec 04 sections 4, 7.2, 7.4, 8; FRM-6, FRM-7, FRM-8, FRM-9): the pure state behind the Edit list form.
//  Action bar labels in the order of 7.2, field errors with their timing, the dirty rule, the update request
//  (only changed fields, recipient and year never sent, a typed co-owner email in the same update), and the
//  visibility rows (Private and Public, plus the stored row of an Invite only or Friends only list).
//
//  Assumed interface (Gate 1 leaves the names open):
//    EditListField: Hashable, Sendable, CaseIterable   { name, theme, coOwnerEmail }
//    EditListFormState(list: ListDetail)               initial state is the loaded list
//      vars name, theme, visibility, coOwnerEmail (the draft; "" at the start)
//      .isCoOwnerEmailOpen: Bool                       false at the start (the field opens through the mutators)
//      mutating openCoOwnerEmail()                     "Add a co-owner" and "Change" both call this
//      mutating cancelCoOwnerEmail()                   closes the field and clears the draft (the Cancel row)
//      .actionBar: FormActionBarState                  ready "Save changes", busy "Saving…"
//      .error(for: EditListField) -> String?
//      .shownError(for: EditListField, timing: FormErrorTiming<EditListField>) -> String?
//      .firstFieldWithError: EditListField?
//      .isDirty: Bool                                  differs from the loaded list, or a co-owner email is typed
//      .makeInput() -> UpdateListInput?                nil when nothing changed or the form is invalid
//      .visibilityRows: [ListVisibility]               rows to draw; the stored value comes first when not Private/Public
//      .recipientId, .recipientName, .year, .yearTitle the two read-only FIXED AFTER CREATION rows
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("EditListFormState")
struct EditListFormStateTests {

    private let robin = ListPerson(id: "user-1", displayName: "Robin Recipient")
    private let cody = ListPerson(id: "user-9", displayName: "Cody Coowner")

    private func text(_ count: Int) -> String { String(repeating: "a", count: count) }

    private func makeList(
        name: String = "Fake Family List",
        theme: String? = "Cosy",
        visibility: ListVisibility = .private,
        coOwner: ListPerson? = nil,
        canSetCoOwner: Bool = true
    ) -> ListDetail {
        ListDetail(
            id: "list-1", name: name, theme: theme, year: 2026, visibility: visibility, status: .active,
            recipient: robin, owner: robin, coOwner: coOwner, myRole: .owner,
            capabilities: ListCapabilities(
                isRecipient: false, canSeeGiftActivity: true, canPurchase: false, canAddOffList: false,
                canSeeOffList: false, canCreateItem: true, canSeeMembers: true, canEditList: true,
                canDeleteList: true, canManageMembers: true, canSetCoOwner: canSetCoOwner, canLeaveList: false
            ),
            memberCount: 1, itemCount: 3, purchasedCount: 1,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000), updatedAt: Date(timeIntervalSince1970: 1_767_686_400),
            members: nil
        )
    }

    private func makeSUT(
        name: String = "Fake Family List", theme: String? = "Cosy", visibility: ListVisibility = .private,
        coOwner: ListPerson? = nil, canSetCoOwner: Bool = true
    ) -> EditListFormState {
        EditListFormState(list: makeList(
            name: name, theme: theme, visibility: visibility, coOwner: coOwner, canSetCoOwner: canSetCoOwner
        ))
    }

    // MARK: Loaded values

    @Test("The form starts on the loaded name, theme and visibility, with no co-owner email")
    func startsOnLoadedValues() {
        let sut = makeSUT(name: "Fake Family List", theme: "Cosy", visibility: .public)
        #expect(sut.name == "Fake Family List")
        #expect(sut.theme == "Cosy")
        #expect(sut.visibility == .public)
        #expect(sut.coOwnerEmail == "")
        #expect(!sut.isCoOwnerEmailOpen)
    }

    @Test("A list without a theme starts with an empty theme")
    func nilThemeIsEmpty() {
        #expect(makeSUT(theme: nil).theme == "")
    }

    @Test("The fixed rows are the recipient and the year of the loaded list")
    func fixedRows() {
        let sut = makeSUT()
        #expect(sut.recipientId == "user-1")
        #expect(sut.recipientName == "Robin Recipient")
        #expect(sut.year == 2026)
        #expect(sut.yearTitle == "Christmas 2026")
    }

    // MARK: Action bar (7.2 order)

    @Test("Nothing changed reads No changes yet and is dimmed")
    func noChangesYet() {
        let sut = makeSUT()
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
        #expect(sut.actionBar.isDimmed(isBusy: false))
    }

    @Test("A change reads Save changes, and busy reads Saving…")
    func saveChangesAndBusy() {
        var sut = makeSUT()
        sut.name = "A new name"
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
        #expect(!sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .submit)
        #expect(sut.actionBar.label(isBusy: true) == "Saving…")
        #expect(sut.actionBar.tap(isBusy: true) == .ignore)
    }

    @Test("A blank name reads Add a name, even though it differs from the loaded name", arguments: ["", " ", "\n\t "])
    func blankName(name: String) {
        var sut = makeSUT()
        sut.name = name
        #expect(sut.actionBar.label(isBusy: false) == "Add a name")
        #expect(sut.actionBar.tap(isBusy: false) == .revealErrors)
    }

    @Test("A name over 200 trimmed characters reads Shorten the name; exactly 200 is a change")
    func longName() {
        var sut = makeSUT()
        sut.name = "  " + text(201) + "  "
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the name")
        sut.name = "  " + text(200) + "  "
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
    }

    @Test("A theme over 500 characters reads Shorten the theme; exactly 500 is a change")
    func longTheme() {
        var sut = makeSUT()
        sut.theme = text(501)
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the theme")
        sut.theme = text(500)
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
    }

    @Test("A typed invalid co-owner email reads Check the email")
    func checkTheEmail() {
        var sut = makeSUT()
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "not-an-email"
        #expect(sut.actionBar.label(isBusy: false) == "Check the email")
        #expect(sut.actionBar.tap(isBusy: false) == .revealErrors)
    }

    @Test("A typed valid co-owner email is a change on its own")
    func validEmailIsAChange() {
        var sut = makeSUT()
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "  cody@example.com "
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
        #expect(!sut.actionBar.isDimmed(isBusy: false))
    }

    @Test("The labels are checked in the order name, name length, theme length, email, then no changes")
    func checkOrder() {
        var sut = makeSUT()
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "nope"
        sut.theme = text(501)
        sut.name = text(201)
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the name")
        sut.name = ""
        #expect(sut.actionBar.label(isBusy: false) == "Add a name")
        sut.name = "Fine"
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the theme")
        sut.theme = "Cosy"
        #expect(sut.actionBar.label(isBusy: false) == "Check the email")
    }

    @Test("Changing a value and putting it back reads No changes yet again")
    func backToLoadedIsNoChanges() {
        var sut = makeSUT()
        sut.name = "Other"
        sut.name = "Fake Family List"
        sut.visibility = .public
        sut.visibility = .private
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
    }

    @Test("Cancelling the email field clears the draft and drops the Check the email label")
    func cancelCoOwnerEmail() {
        var sut = makeSUT()
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "nope"
        sut.cancelCoOwnerEmail()
        #expect(!sut.isCoOwnerEmailOpen)
        #expect(sut.coOwnerEmail == "")
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
        #expect(sut.makeInput() == nil)
    }

    // MARK: Field errors (same text and timing as Create)

    @Test("The name and theme error texts are the same as Create's")
    func errorTexts() {
        var sut = makeSUT()
        sut.name = ""
        #expect(sut.error(for: .name) == "Add a name for the list.")
        sut.name = text(201)
        #expect(sut.error(for: .name) == "Names can be up to 200 characters.")
        sut.name = "Fine"
        #expect(sut.error(for: .name) == nil)
        sut.theme = text(501)
        #expect(sut.error(for: .theme) == "Keep this under 500 characters.")
        sut.theme = ""
        #expect(sut.error(for: .theme) == nil)
    }

    @Test("A typed invalid email has the shipped invalid-email message; a valid or untouched one has none")
    func emailError() {
        var sut = makeSUT()
        #expect(sut.error(for: .coOwnerEmail) == nil)
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "nope"
        #expect(sut.error(for: .coOwnerEmail) == "Enter a valid email address.")
        sut.coOwnerEmail = "cody@example.com"
        #expect(sut.error(for: .coOwnerEmail) == nil)
    }

    @Test("The email rule is the shipped CoOwnerFormValidation rule, after trimming")
    func emailRuleIsTheShippedOne() {
        for email in ["cody@example.com", "  cody@example.com  ", "nope", "a@", "@b.com", "a b@c.com"] {
            var sut = makeSUT()
            sut.openCoOwnerEmail()
            sut.coOwnerEmail = email
            #expect((sut.error(for: .coOwnerEmail) == nil) == CoOwnerFormValidation.isValidEmail(email))
        }
    }

    @Test("No error shows before a blur or a tap on the dimmed button, and none while typing")
    func timing() {
        var sut = makeSUT()
        sut.name = ""
        var timing = FormErrorTiming<EditListField>()
        #expect(sut.shownError(for: .name, timing: timing) == nil)
        timing.focus(.name)
        timing.blur(.name)
        #expect(sut.shownError(for: .name, timing: timing) == "Add a name for the list.")
        timing.focus(.name)
        timing.edited(.name)
        #expect(sut.shownError(for: .name, timing: timing) == nil)
    }

    @Test("A tap on the dimmed button reveals the name, theme and email errors at once")
    func revealAll() {
        var sut = makeSUT()
        sut.name = ""
        sut.theme = text(501)
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "nope"
        var timing = FormErrorTiming<EditListField>()
        timing.revealAll()
        #expect(sut.shownError(for: .name, timing: timing) == "Add a name for the list.")
        #expect(sut.shownError(for: .theme, timing: timing) == "Keep this under 500 characters.")
        #expect(sut.shownError(for: .coOwnerEmail, timing: timing) == "Enter a valid email address.")
    }

    @Test("The first field with an error is the name, then the theme, then the email, else none")
    func firstFieldToFocus() {
        var sut = makeSUT()
        #expect(sut.firstFieldWithError == nil)
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "nope"
        #expect(sut.firstFieldWithError == .coOwnerEmail)
        sut.theme = text(501)
        #expect(sut.firstFieldWithError == .theme)
        sut.name = ""
        #expect(sut.firstFieldWithError == .name)
    }

    // MARK: Discard (7.4)

    @Test("A fresh form is not dirty and closes at once")
    func freshIsClean() {
        let sut = makeSUT()
        #expect(!sut.isDirty)
        #expect(FormDiscardRule.decision(isDirty: sut.isDirty, isSaving: false) == .closeNow)
    }

    @Test("A changed name, theme, visibility or a typed email makes the form dirty and asks to discard")
    func eachChangeDirties() {
        var name = makeSUT(); name.name = "Other"
        var theme = makeSUT(); theme.theme = "Different"
        var visibility = makeSUT(); visibility.visibility = .public
        var email = makeSUT(); email.openCoOwnerEmail(); email.coOwnerEmail = "cody@example.com"
        for changed in [name, theme, visibility, email] {
            #expect(changed.isDirty)
            #expect(FormDiscardRule.decision(isDirty: changed.isDirty, isSaving: false) == .askToDiscard)
        }
    }

    @Test("Putting every value back is clean again, and saving ignores a close request")
    func backToLoadedIsClean() {
        var sut = makeSUT()
        sut.name = "Other"
        sut.name = "Fake Family List"
        #expect(!sut.isDirty)
        sut.name = "Other"
        #expect(FormDiscardRule.decision(isDirty: sut.isDirty, isSaving: true) == .ignore)
    }

    // MARK: Request

    @Test("Nothing changed gives no request")
    func noRequestWhenNothingChanged() {
        #expect(makeSUT().makeInput() == nil)
    }

    @Test("Only the changed fields are sent", arguments: [0, 1, 2])
    func onlyChangedFieldsAreSent(which: Int) {
        var sut = makeSUT(name: "Old", theme: "Cosy", visibility: .private)
        switch which {
        case 0:
            sut.name = "  New  "
            #expect(sut.makeInput() == UpdateListInput(name: "New", theme: nil, visibility: nil))
        case 1:
            sut.theme = "Snowy"
            #expect(sut.makeInput() == UpdateListInput(name: nil, theme: "Snowy", visibility: nil))
        default:
            sut.visibility = .public
            #expect(sut.makeInput() == UpdateListInput(name: nil, theme: nil, visibility: .public))
        }
    }

    @Test("Clearing a stored theme sends the empty string")
    func clearingThemeSendsEmpty() {
        var sut = makeSUT(theme: "Cosy")
        sut.theme = ""
        #expect(sut.makeInput() == UpdateListInput(name: nil, theme: "", visibility: nil))
    }

    @Test("The request is the same as ListFormValidation.makeUpdateInput (kept behaviour)")
    func sameAsValidation() {
        let list = makeList(name: "Old", theme: "Cosy", visibility: .private)
        var sut = EditListFormState(list: list)
        sut.name = " New "
        sut.theme = "Snowy"
        sut.visibility = .public
        #expect(sut.makeInput() == ListFormValidation.makeUpdateInput(
            original: list, name: " New ", theme: "Snowy", visibility: .public
        ))
    }

    @Test("A typed co-owner email goes in the same update, trimmed, with the other changes")
    func emailInTheSameUpdate() {
        var sut = makeSUT(name: "Old")
        sut.name = "New"
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "  cody@example.com "
        #expect(sut.makeInput() == UpdateListInput(
            name: "New", theme: nil, visibility: nil, coOwner: .set(email: "cody@example.com")
        ))
    }

    @Test("A typed co-owner email alone is a request that carries only the co-owner")
    func emailAlone() {
        var sut = makeSUT()
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "cody@example.com"
        #expect(sut.makeInput() == UpdateListInput(
            name: nil, theme: nil, visibility: nil, coOwner: .set(email: "cody@example.com")
        ))
    }

    @Test("An invalid form gives no request")
    func invalidGivesNoRequest() {
        var sut = makeSUT()
        sut.name = ""
        #expect(sut.makeInput() == nil)
        sut.name = "Fine"
        sut.openCoOwnerEmail()
        sut.coOwnerEmail = "nope"
        #expect(sut.makeInput() == nil)
    }

    @Test("The request is the same on every call (Retry sends the same update)")
    func inputIsStable() {
        var sut = makeSUT()
        sut.name = "New"
        #expect(sut.makeInput() == sut.makeInput())
    }

    // MARK: Visibility rows

    @Test("A Private or Public list offers exactly Private and Public", arguments: [ListVisibility.private, .public])
    func plainRows(stored: ListVisibility) {
        let sut = makeSUT(visibility: stored)
        #expect(sut.visibilityRows == [.private, .public])
        #expect(sut.visibility == stored)
    }

    @Test("An Invite only or Friends only list shows its own row, selected, until changed", arguments: [ListVisibility.inviteOnly, .friendsOnly])
    func storedRowShows(stored: ListVisibility) {
        let sut = makeSUT(visibility: stored)
        #expect(sut.visibility == stored)
        #expect(sut.visibilityRows.contains(stored))
        #expect(sut.visibilityRows.contains(.private))
        #expect(sut.visibilityRows.contains(.public))
        #expect(sut.visibilityRows.count == 3)
        #expect(sut.visibilityRows.first == stored)
        // Named: the shipped title is what the row says.
        #expect(!stored.title.isEmpty)
    }

    @Test("Choosing Private or Public replaces the stored row, which then disappears", arguments: [ListVisibility.inviteOnly, .friendsOnly])
    func choosingReplacesStoredRow(stored: ListVisibility) {
        for choice in [ListVisibility.private, .public] {
            var sut = makeSUT(visibility: stored)
            sut.visibility = choice
            #expect(sut.visibilityRows == [.private, .public])
            #expect(sut.visibility == choice)
        }
    }

    @Test("Saving without touching visibility on a stored Invite only or Friends only list does not send it", arguments: [ListVisibility.inviteOnly, .friendsOnly])
    func untouchedStoredVisibilityNotSent(stored: ListVisibility) {
        var sut = makeSUT(name: "Old", visibility: stored)
        #expect(sut.makeInput() == nil)
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
        sut.name = "New"
        #expect(sut.makeInput() == UpdateListInput(name: "New", theme: nil, visibility: nil))
    }

    @Test("Choosing Private on a stored Invite only list sends Private")
    func choosingPrivateSends() {
        var sut = makeSUT(visibility: .inviteOnly)
        sut.visibility = .private
        #expect(sut.makeInput() == UpdateListInput(name: nil, theme: nil, visibility: .private))
    }

    @Test("Create still offers only Private and Public")
    func createStillOffersTwo() {
        #expect(ListFormValidation.selectableVisibilities == [.private, .public])
    }
}
