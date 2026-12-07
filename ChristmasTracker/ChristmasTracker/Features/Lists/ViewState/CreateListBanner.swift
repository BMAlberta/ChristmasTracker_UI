//
//  CreateListBanner.swift
//  ChristmasTracker
//
//  FRM1-3 (spec 04 section 3.4): the banner after a failed create. A title line and the message; Retry for a
//  failure that can be tried again; "Open the existing list" only on a 409 that carries the existing list's id (the
//  server hides lists the caller cannot see, so a missing id means nothing). A 404 recipient refreshes the children.
//

import Foundation

nonisolated enum CreateListBanner {

    static let genericTitle = "Couldn't create the list"
    static let genericMessage = "Your changes are still here. Check your connection and try again."
    static let duplicateMessage = "There can be only one list per person each year."

    /// Nil for an ended session: the sign-in flow takes over.
    static func state(for error: ListError, recipientName: String, year: Int) -> InlineErrorBannerState? {
        switch error {
        case .sessionEnded:
            return nil
        case .duplicateRecipientYear(let existingListId):
            return InlineErrorBannerState(
                title: duplicateTitle(recipientName: recipientName, year: year),
                message: duplicateMessage,
                actions: existingListId == nil ? [.dismiss] : [.openExistingList, .dismiss]
            )
        case .recipientNotFound:
            return InlineErrorBannerState(title: genericTitle, message: error.userMessage, actions: [.dismiss])
        default:
            let retryable = ListErrorPresentation(error).isRetryable
            // The shipped message stays for the errors whose words carry the cause (rate limit, validation, ...).
            let message = (error == .server || error == .network) ? genericMessage : error.userMessage
            return InlineErrorBannerState(
                title: genericTitle, message: message, actions: retryable ? [.retry, .dismiss] : [.dismiss]
            )
        }
    }

    /// "Tommy already has a 2026 list"; "You already have a 2026 list" for yourself.
    private static func duplicateTitle(recipientName: String, year: Int) -> String {
        recipientName == "You" ? "You already have a \(year) list" : "\(recipientName) already has a \(year) list"
    }

    /// The children list is stale when the recipient is gone: the picker refreshes.
    static func refreshesChildren(after error: ListError) -> Bool {
        error == .recipientNotFound
    }

    /// The id the "Open the existing list" action opens; nil when the server gave none.
    static func existingListId(in error: ListError) -> String? {
        if case .duplicateRecipientYear(let id) = error { return id }
        return nil
    }
}
