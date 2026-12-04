//
//  TagState.swift
//  ChristmasTracker
//
//  DSH-1: the pure view state of a tag: the words, the tone and the icon. Warn and alert tags always
//  carry an icon. The dashboard copy ("Viewer", "Near limit", "Over by $X") lives here as factories.
//

import Foundation

nonisolated struct TagState: Equatable, Sendable {
    /// Plain words (ordinary spaces): VoiceOver and the text contract.
    let text: String
    /// The words as drawn: a money pair is joined with non-breaking spaces (DSH1b-S2).
    let displayText: String
    let tone: TagTone
    var icon: String?

    /// `text` may hold non-breaking spaces; the plain field has ordinary spaces.
    init(text: String, tone: TagTone, icon: String? = nil) {
        self.text = NonBreakingText.spoken(text)
        self.displayText = text
        self.tone = tone
        self.icon = icon
    }

    /// The explicit icon, otherwise the tone's default.
    var resolvedIcon: String? { icon ?? tone.defaultIcon }

    /// The words are the label; the icon is decorative.
    var accessibilityLabel: String { text }

    static let viewer = TagState(text: "Viewer", tone: .quiet, icon: AppIcons.viewer)
    static let coOwner = TagState(text: "Co-owner", tone: .quiet, icon: AppIcons.coOwner)
    static let notSharedYet = TagState(text: "Not shared yet", tone: .quiet)
    static let nearLimit = TagState(text: "Near limit", tone: .warn)
    static let archived = TagState(text: "Archived", tone: .neutral, icon: AppIcons.clock)
    static let allBought = TagState(text: "All bought", tone: .calm)

    static func sharedWith(count: Int) -> TagState {
        TagState(text: "Shared with \(count)", tone: .quiet)
    }

    static func overBy(_ amount: Decimal, currencyCode: String, locale: Locale) -> TagState {
        TagState(
            text: NonBreakingText.joined("Over", "by", MoneyText.currency(amount, code: currencyCode, locale: locale)),
            tone: .alert
        )
    }
}
