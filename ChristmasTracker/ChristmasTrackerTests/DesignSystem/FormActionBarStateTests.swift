//
//  FormActionBarStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-1 (spec 04 section 7.2): the action bar label resolution (first applicable check wins, then the ready
//  label, busy label while saving), the dimmed-but-tappable rule, and the placement and sizing rule.
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@Suite("Form action bar state")
struct FormActionBarStateTests {

    private func createListState(name: Bool = false, shortenName: Bool = false, shortenTheme: Bool = false) -> FormActionBarState {
        FormActionBarState(
            checks: [
                .init("Add a name", applies: name),
                .init("Shorten the name", applies: shortenName),
                .init("Shorten the theme", applies: shortenTheme)
            ],
            readyLabel: "Create list",
            busyLabel: "Creating list…"
        )
    }

    @Test("With nothing wrong the ready label shows and the button is not dimmed")
    func ready() {
        let state = createListState()
        #expect(state.label(isBusy: false) == "Create list")
        #expect(!state.isDimmed(isBusy: false))
        #expect(state.tap(isBusy: false) == .submit)
    }

    @Test("The first applicable check names what is missing, in order")
    func firstApplicableWins() {
        #expect(createListState(name: true, shortenName: true, shortenTheme: true).label(isBusy: false) == "Add a name")
        #expect(createListState(shortenName: true, shortenTheme: true).label(isBusy: false) == "Shorten the name")
        #expect(createListState(shortenTheme: true).label(isBusy: false) == "Shorten the theme")
    }

    @Test("A dimmed button is still tappable and a tap reveals every error")
    func dimmedIsTappable() {
        let state = createListState(name: true)
        #expect(state.isDimmed(isBusy: false))
        #expect(state.tap(isBusy: false) == .revealErrors)
    }

    @Test("Busy shows the busy label, is not a reveal, and ignores taps")
    func busy() {
        let state = createListState(name: true)
        #expect(state.label(isBusy: true) == "Creating list…")
        #expect(!state.isDimmed(isBusy: true))
        #expect(state.tap(isBusy: true) == .ignore)
        #expect(createListState().tap(isBusy: true) == .ignore)
    }

    @Test("A form supplies its own order: Edit list checks 'No changes yet' after the error checks")
    func editListOrder() {
        func state(invalidEmail: Bool, unchanged: Bool, shortenName: Bool = false) -> FormActionBarState {
            FormActionBarState(
                checks: [
                    .init("Shorten the name", applies: shortenName),
                    .init("Check the email", applies: invalidEmail),
                    .init("No changes yet", applies: unchanged)
                ],
                readyLabel: "Save changes",
                busyLabel: "Saving…"
            )
        }
        #expect(state(invalidEmail: true, unchanged: true).label(isBusy: false) == "Check the email")
        #expect(state(invalidEmail: false, unchanged: true).label(isBusy: false) == "No changes yet")
        #expect(state(invalidEmail: false, unchanged: false).label(isBusy: false) == "Save changes")
        #expect(state(invalidEmail: true, unchanged: true, shortenName: true).label(isBusy: false) == "Shorten the name")
    }

    // MARK: Placement and sizing

    @Test("At normal sizes the bar is pinned, 54pt tall (48 compact)")
    func pinned() {
        let regular = FormActionBarPlacement.rule(isAccessibilitySize: false, isCompact: false)
        #expect(regular.mode == .pinned)
        #expect(regular.buttonHeight == 54)
        let compact = FormActionBarPlacement.rule(isAccessibilitySize: false, isCompact: true)
        #expect(compact.mode == .pinned)
        #expect(compact.buttonHeight == 48)
    }

    @Test("At accessibility sizes the bar moves to the end of the scroll content with at least 14pt of padding")
    func endOfContent() {
        let rule = FormActionBarPlacement.rule(isAccessibilitySize: true, isCompact: false)
        #expect(rule.mode == .endOfContent)
        #expect(rule.verticalPadding >= 14)
        #expect(rule.buttonHeight == 54)
    }
}
