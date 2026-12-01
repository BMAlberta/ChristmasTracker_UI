//
//  FullErrorStateState.swift
//  ChristmasTracker
//
//  The pure state behind FullErrorStateView: the title ("Couldn't load <what>"), the policy
//  sentence, the fixed reassurance and action, and the accessibility texts.
//

import Foundation

nonisolated struct FullErrorState: Equatable, Sendable {
    /// What failed to load, as a noun phrase: "your lists", "this list", "this item".
    let title: String
    let message: String
    let reassurance = "Nothing was lost"
    let actionTitle = "Retry"

    init(what: String, message: String) {
        self.title = "Couldn't load \(what)"
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        self.message = trimmed.isEmpty ? InlineErrorBannerState.fallbackMessage : message
    }

    init(what: String, banner: LoadBanner) {
        self.init(what: what, message: banner.message)
    }

    /// The tile text as one VoiceOver element: title, message, reassurance. No icon words.
    var accessibilityLabel: String { [title, message, reassurance].joined(separator: ". ") }

    /// Posted to VoiceOver when the state appears.
    var announcement: String { accessibilityLabel }
}
