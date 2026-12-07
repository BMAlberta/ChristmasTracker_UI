//
//  CreateListFormStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-3 (spec 04 sections 3, 7.2, 8; FRM-5): the pure state behind the Create list form. Labels of the action
//  bar, field errors with their timing, the first field to focus, the dirty rule, the request, the year buttons.
//
//  Assumed interface (Gate 1 leaves the names open):
//    CreateListField: Hashable, Sendable   { name, theme }
//    CreateListFormState(recipientId:name:year:)  initial state; vars name, theme, visibility, year, recipientId
//      .actionBar: FormActionBarState       (readyLabel "Create list", busyLabel "Creating list…")
//      .error(for: CreateListField) -> String?                          the error regardless of timing
//      .shownError(for: CreateListField, timing: FormErrorTiming<CreateListField>) -> String?
//      .firstFieldWithError: CreateListField?
//      .isDirty: Bool                       differs from the initial state
//      .makeInput() -> CreateListInput      trimmed; same as ListFormValidation.makeCreateInput
//    CreateListYear.previous(from:), .next(from:) -> Int clamped to ListFormValidation.yearRange,
//      .title(for:) -> String ("Christmas 2026"), .canStepPrevious(from:), .canStepNext(from:)
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("CreateListFormState")
struct CreateListFormStateTests {

    private func text(_ count: Int) -> String { String(repeating: "a", count: count) }

    private func makeSUT(
        recipientId: String = "user-me", name: String = "My 2026 Christmas List", year: Int = 2026
    ) -> CreateListFormState {
        CreateListFormState(recipientId: recipientId, name: name, year: year)
    }

    // MARK: Action bar (7.2 order)

    @Test("Ready label is Create list, busy label is Creating list…")
    func readyAndBusy() {
        let sut = makeSUT()
        #expect(sut.actionBar.label(isBusy: false) == "Create list")
        #expect(sut.actionBar.label(isBusy: true) == "Creating list…")
        #expect(!sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .submit)
        #expect(sut.actionBar.tap(isBusy: true) == .ignore)
    }

    @Test("An empty or blank name reads Add a name, is dimmed but tappable (reveals errors)", arguments: ["", " ", "\n\t "])
    func blankName(name: String) {
        var sut = makeSUT()
        sut.name = name
        #expect(sut.actionBar.label(isBusy: false) == "Add a name")
        #expect(sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .revealErrors)
    }

    @Test("A name over 200 trimmed characters reads Shorten the name; exactly 200 is fine")
    func longName() {
        var sut = makeSUT()
        sut.name = "  " + text(201) + "  "
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the name")
        sut.name = "  " + text(200) + "  "
        #expect(sut.actionBar.label(isBusy: false) == "Create list")
    }

    @Test("A theme over 500 characters reads Shorten the theme; exactly 500 is fine")
    func longTheme() {
        var sut = makeSUT()
        sut.theme = text(501)
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the theme")
        sut.theme = text(500)
        #expect(sut.actionBar.label(isBusy: false) == "Create list")
    }

    @Test("The name is checked before the theme")
    func nameBeforeTheme() {
        var sut = makeSUT()
        sut.name = ""
        sut.theme = text(501)
        #expect(sut.actionBar.label(isBusy: false) == "Add a name")
        sut.name = text(201)
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the name")
    }

    @Test("Busy wins over every problem and taps are ignored")
    func busyWins() {
        var sut = makeSUT()
        sut.name = ""
        #expect(sut.actionBar.label(isBusy: true) == "Creating list…")
        #expect(sut.actionBar.tap(isBusy: true) == .ignore)
    }

    // MARK: Field errors

    @Test("The error texts are the spec's")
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

    @Test("A blank name is the Add a name error, not the too-long error")
    func whitespaceNameIsEmptyError() {
        var sut = makeSUT()
        sut.name = "   "
        #expect(sut.error(for: .name) == "Add a name for the list.")
    }

    @Test("No error shows before a blur or a tap on the dimmed button")
    func hiddenBeforeTiming() {
        var sut = makeSUT()
        sut.name = ""
        let timing = FormErrorTiming<CreateListField>()
        #expect(sut.shownError(for: .name, timing: timing) == nil)
    }

    @Test("After the name loses focus its error shows; typing hides it again")
    func shownAfterBlurHiddenWhileTyping() {
        var sut = makeSUT()
        sut.name = ""
        var timing = FormErrorTiming<CreateListField>()
        timing.focus(.name)
        timing.blur(.name)
        #expect(sut.shownError(for: .name, timing: timing) == "Add a name for the list.")
        timing.focus(.name)
        timing.edited(.name)
        #expect(sut.shownError(for: .name, timing: timing) == nil)
    }

    @Test("A tap on the dimmed button reveals every error at once")
    func revealAll() {
        var sut = makeSUT()
        sut.name = ""
        sut.theme = text(501)
        var timing = FormErrorTiming<CreateListField>()
        timing.revealAll()
        #expect(sut.shownError(for: .name, timing: timing) == "Add a name for the list.")
        #expect(sut.shownError(for: .theme, timing: timing) == "Keep this under 500 characters.")
    }

    @Test("The first error field is the name, then the theme, else none")
    func firstFieldToFocus() {
        var sut = makeSUT()
        #expect(sut.firstFieldWithError == nil)
        sut.theme = text(501)
        #expect(sut.firstFieldWithError == .theme)
        sut.name = ""
        #expect(sut.firstFieldWithError == .name)
    }

    // MARK: Discard (dirty = differs from the initial state)

    @Test("A fresh form is not dirty and closes at once")
    func freshIsClean() {
        let sut = makeSUT()
        #expect(!sut.isDirty)
        #expect(FormDiscardRule.decision(isDirty: sut.isDirty, isSaving: false) == .closeNow)
    }

    @Test("Each field that differs makes the form dirty, and asks to discard")
    func eachFieldDirties() {
        var name = makeSUT(); name.name = "Other"
        var theme = makeSUT(); theme.theme = "Cosy"
        var visibility = makeSUT(); visibility.visibility = .public
        var year = makeSUT(); year.year = 2027
        var recipient = makeSUT(); recipient.recipientId = "child-1"
        for changed in [name, theme, visibility, year, recipient] {
            #expect(changed.isDirty)
            #expect(FormDiscardRule.decision(isDirty: changed.isDirty, isSaving: false) == .askToDiscard)
        }
    }

    @Test("Putting every value back to the initial state is clean again")
    func backToInitialIsClean() {
        var sut = makeSUT()
        sut.theme = "Cosy"
        sut.theme = ""
        sut.year = 2027
        sut.year = 2026
        #expect(!sut.isDirty)
    }

    @Test("The default visibility is private")
    func defaultVisibilityPrivate() {
        #expect(makeSUT().visibility == .private)
    }

    // MARK: Request

    @Test("The request is trimmed, carries recipient, year and visibility, and is the same on every call (Retry)")
    func inputIsStable() {
        var sut = makeSUT(recipientId: "child-1", name: "  Tommy's list  ", year: 2027)
        sut.theme = "  Cosy "
        sut.visibility = .public
        let expected = CreateListInput(
            recipientId: "child-1", year: 2027, name: "Tommy's list", theme: "Cosy", visibility: .public
        )
        #expect(sut.makeInput() == expected)
        #expect(sut.makeInput() == sut.makeInput())
    }

    // MARK: Year buttons

    @Test("Previous and next move by one year")
    func yearSteps() {
        #expect(CreateListYear.previous(from: 2026) == 2025)
        #expect(CreateListYear.next(from: 2026) == 2027)
    }

    @Test("The year is clamped to the valid range at both ends")
    func yearClamped() {
        let range = ListFormValidation.yearRange
        #expect(CreateListYear.previous(from: range.lowerBound) == range.lowerBound)
        #expect(CreateListYear.next(from: range.upperBound) == range.upperBound)
        #expect(!CreateListYear.canStepPrevious(from: range.lowerBound))
        #expect(!CreateListYear.canStepNext(from: range.upperBound))
        #expect(CreateListYear.canStepPrevious(from: range.lowerBound + 1))
        #expect(CreateListYear.canStepNext(from: range.upperBound - 1))
    }

    @Test("The year title reads Christmas YEAR, without a thousands separator")
    func yearTitle() {
        #expect(CreateListYear.title(for: 2026) == "Christmas 2026")
    }
}
