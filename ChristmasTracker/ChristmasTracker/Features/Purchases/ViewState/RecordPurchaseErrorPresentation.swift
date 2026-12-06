//
//  RecordPurchaseErrorPresentation.swift
//  ChristmasTracker
//
//  The inline banner for an error while recording a purchase. The message is the error's plain
//  message; Retry only when retrying can help; always dismissible. The ended session has no
//  banner: the sign-in flow takes over. An unconfirmed failure has no Retry; it offers the two
//  actions Check Item and Record Again instead.
//

import Foundation

nonisolated struct UnconfirmedPurchaseActions: Equatable, Sendable {
    let checkItemTitle: String
    let recordAgainTitle: String
}

nonisolated enum RecordPurchaseErrorPresentation {
    static func banner(for error: PurchaseError) -> InlineErrorBannerState? {
        if error == .sessionEnded { return nil }
        if error == .unconfirmed {
            return InlineErrorBannerState(message: error.userMessage, actions: [.checkItem, .recordAgain, .dismiss])
        }
        let actions: [InlineErrorBannerAction] = error.isRetryable ? [.retry, .dismiss] : [.dismiss]
        return InlineErrorBannerState(message: error.userMessage, actions: actions)
    }

    /// Non-nil only for an unconfirmed failure.
    static func unconfirmedActions(for error: PurchaseError) -> UnconfirmedPurchaseActions? {
        guard error == .unconfirmed else { return nil }
        return UnconfirmedPurchaseActions(checkItemTitle: "Check Item", recordAgainTitle: "Record Again")
    }
}
