//
//  CreateListBannerTests.swift
//  ChristmasTrackerTests
//
//  FRM1-3 (spec 04 section 3.4, FRM-3, FRM-4): the banner after a failed create.
//
//  Assumed interface:
//    CreateListBanner.state(for: ListError, recipientName: String, year: Int) -> InlineErrorBannerState?
//    CreateListBanner.refreshesChildren(after: ListError) -> Bool
//    CreateListBanner.existingListId(in: ListError) -> String?     the id the "Open the existing list" action opens
//

import Testing
@testable import ChristmasTracker

@Suite("CreateListBanner")
struct CreateListBannerTests {

    private func state(_ error: ListError, name: String = "Tommy", year: Int = 2026) -> InlineErrorBannerState? {
        CreateListBanner.state(for: error, recipientName: name, year: year)
    }

    // MARK: 409

    @Test("409 with an existing list id: title, message and the Open the existing list action")
    func duplicateWithId() throws {
        let banner = try #require(state(.duplicateRecipientYear(existingListId: "list-9")))
        #expect(banner.title == "Tommy already has a 2026 list")
        #expect(banner.message == "There can be only one list per person each year.")
        #expect(banner.actions.contains(.openExistingList))
        #expect(InlineErrorBannerAction.openExistingList.title == "Open the existing list")
        #expect(!banner.actions.contains(.retry) && !banner.actions.contains(.tryAgain))
        #expect(CreateListBanner.existingListId(in: .duplicateRecipientYear(existingListId: "list-9")) == "list-9")
    }

    @Test("409 without an id: the message only, no Open action (infer nothing)")
    func duplicateWithoutId() throws {
        let banner = try #require(state(.duplicateRecipientYear(existingListId: nil)))
        #expect(banner.title == "Tommy already has a 2026 list")
        #expect(banner.message == "There can be only one list per person each year.")
        #expect(!banner.actions.contains(.openExistingList))
        #expect(CreateListBanner.existingListId(in: .duplicateRecipientYear(existingListId: nil)) == nil)
    }

    @Test("The title names the chosen recipient and year")
    func titleFollowsInputs() throws {
        let banner = try #require(state(.duplicateRecipientYear(existingListId: nil), name: "Dana", year: 2031))
        #expect(banner.title == "Dana already has a 2031 list")
    }

    // MARK: 404

    @Test("404 RECIPIENT_NOT_FOUND: Couldn't create the list with the shipped ListError copy, and the children refresh")
    func recipientNotFound() throws {
        let banner = try #require(state(.recipientNotFound))
        #expect(banner.title == "Couldn't create the list")
        #expect(banner.message == ListError.recipientNotFound.userMessage)
        #expect(banner.message == "That recipient could not be found.")
        #expect(!banner.actions.contains(.openExistingList))
        #expect(CreateListBanner.refreshesChildren(after: .recipientNotFound))
    }

    @Test("Only the recipient-not-found error refreshes the children", arguments: [
        ListError.server, .network, .duplicateRecipientYear(existingListId: "x"), .forbidden, .notFound
    ])
    func otherErrorsDoNotRefresh(error: ListError) {
        #expect(!CreateListBanner.refreshesChildren(after: error))
    }

    // MARK: Generic failure

    @Test("A generic failure: title, the keep-your-changes message, Retry and Dismiss", arguments: [ListError.server, .network])
    func genericFailure(error: ListError) throws {
        let banner = try #require(state(error))
        #expect(banner.title == "Couldn't create the list")
        #expect(banner.message == "Your changes are still here. Check your connection and try again.")
        #expect(banner.actions.contains(.retry))
        #expect(InlineErrorBannerAction.retry.title == "Retry")
        #expect(!banner.actions.contains(.openExistingList))
    }

    @Test("An ended session shows no banner (the sign-in flow takes over)")
    func sessionEnded() {
        #expect(state(.sessionEnded) == nil)
    }
}
