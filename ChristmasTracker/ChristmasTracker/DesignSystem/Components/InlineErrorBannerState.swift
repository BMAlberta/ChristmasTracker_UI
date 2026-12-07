//
//  InlineErrorBannerState.swift
//  ChristmasTracker
//
//  The pure state behind InlineErrorBanner: the message, the buttons and their fixed order
//  (Try Again, then Dismiss), and the accessibility texts.
//

import CoreGraphics
import Foundation

nonisolated enum InlineErrorBannerAction: Equatable, Sendable {
    case tryAgain
    /// DSH1-S4: the stale banner of the dashboard says "Retry".
    case retry
    case dismiss
    case checkItem
    case recordAgain
    /// FRM1-3 (spec 04 section 3.4): the Create list 409 banner opens the list that already exists.
    case openExistingList

    var title: String {
        switch self {
        case .tryAgain: "Try Again"
        case .retry: "Retry"
        case .dismiss: "Dismiss"
        case .checkItem: "Check Item"
        case .recordAgain: "Record Again"
        case .openExistingList: "Open the existing list"
        }
    }
}

nonisolated struct InlineErrorBannerState: Equatable, Sendable {
    static let fallbackMessage = "Something went wrong. Please try again."
    /// Every banner button is at least this high (points).
    static let minimumButtonHeight: CGFloat = 44

    /// FRM1-3: an optional bold line above the message ("Couldn't create the list"). Nil for every older banner.
    let title: String?
    let message: String
    let actions: [InlineErrorBannerAction]

    init(message: String, canRetry: Bool, isDismissible: Bool) {
        var built: [InlineErrorBannerAction] = []
        if canRetry { built.append(.tryAgain) }
        if isDismissible { built.append(.dismiss) }
        self.init(message: message, actions: built)
    }

    /// The actions are kept exactly as given, in that order.
    init(message: String, actions: [InlineErrorBannerAction]) {
        self.init(title: nil, message: message, actions: actions)
    }

    /// FRM1-3: a banner with a title line. A blank title is dropped.
    init(title: String?, message: String, actions: [InlineErrorBannerAction]) {
        let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.title = trimmedTitle.isEmpty ? nil : title
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        self.message = trimmed.isEmpty ? Self.fallbackMessage : message
        self.actions = actions
    }

    /// POLISH5 (F5): the same banner with "Retry" in place of "Try Again" (the wording of the list detail path).
    func usingRetryWording() -> InlineErrorBannerState {
        InlineErrorBannerState(title: title, message: message, actions: actions.map { $0 == .tryAgain ? .retry : $0 })
    }

    var accessibilityLabel: String {
        guard let title else { return "Error. " + message }
        return "Error. \(title). \(message)"
    }

    /// Posted to VoiceOver when the banner appears.
    var announcement: String { accessibilityLabel }
}
