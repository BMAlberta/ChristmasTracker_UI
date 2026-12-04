//
//  HeaderSentenceView.swift
//  ChristmasTracker
//
//  The header state sentence shared by the dashboard and the list detail (moved from DashboardHeaderView in
//  LST1-5a, output unchanged). Plain values in: the headline and supporting line (plain and as drawn), the
//  icon and an optional chip tag. One accessibility element reading headline, supporting line and the chip
//  words. The tone is carried by the words, the chip and the icon, which takes the header's word color.
//

import SwiftUI

/// What VoiceOver reads for the sentence: headline, supporting line, then the chip words.
nonisolated enum HeaderSentenceLabel {
    static func make(headline: String, supporting: String, chipText: String?) -> String {
        var parts = [headline, supporting]
        if let chipText { parts.append(chipText) }
        return parts.joined(separator: " ")
    }
}

nonisolated enum HeaderSentenceLayout {
    /// At accessibility sizes the icon stacks above the words so a long word keeps the full width and is
    /// never broken mid-word (design language 5.12, spec 10). Below them the icon sits beside the words.
    static func stacksIcon(dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize.isAccessibilitySize
    }
}

struct HeaderSentenceView: View {
    /// Plain words (ordinary spaces), for VoiceOver.
    let headline: String
    let supporting: String
    /// The same words as drawn (money pairs joined with non-breaking spaces).
    let displayHeadline: String
    let displaySupporting: String
    let iconName: String
    let chip: TagState?
    let identifier: String
    /// The chip words when the caller draws the chip itself (the list detail draws it above the sentence): they
    /// are read as part of this one element. Nil when `chip` is given or there is no chip.
    var spokenChipText: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        layout
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(HeaderSentenceLabel.make(
            headline: headline, supporting: supporting, chipText: chip?.text ?? spokenChipText
        ))
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private var layout: some View {
        if HeaderSentenceLayout.stacksIcon(dynamicTypeSize: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                iconView
                words
            }
        } else {
            HStack(alignment: .top, spacing: AppSpacing.md) {
                iconView
                words
            }
        }
    }

    private var iconView: some View {
        Image(systemName: iconName)
            .appText(.headline)
            .foregroundStyle(HeaderGradientSpec.textColor)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(displayHeadline)
                .appText(.headline)
                .foregroundStyle(HeaderGradientSpec.textColor)
                .fixedSize(horizontal: false, vertical: true)
            Text(displaySupporting)
                .appText(.sentence)
                .foregroundStyle(HeaderGradientSpec.textColor)
                .fixedSize(horizontal: false, vertical: true)
            if let chip {
                Tag(state: chip)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Sentence, calm chip") {
    HeaderSentenceView(
        headline: "Everything's bought", supporting: "All 6 items on Mia's list are covered.",
        displayHeadline: "Everything's bought", displaySupporting: "All 6 items on Mia's list are covered.",
        iconName: AppIcons.calm, chip: .allBought, identifier: "preview.sentence"
    )
    .padding(AppSpacing.lg)
    .background { HeaderBackground() }
}

#Preview("Sentence, archived, dark") {
    HeaderSentenceView(
        headline: "This list is archived", supporting: "It's read-only now. You can still look through it.",
        displayHeadline: "This list is archived", displaySupporting: "It's read-only now. You can still look through it.",
        iconName: AppIcons.archive, chip: .archived, identifier: "preview.sentence"
    )
    .padding(AppSpacing.lg)
    .background { HeaderBackground() }
    .preferredColorScheme(.dark)
}

#Preview("Sentence, largest text") {
    HeaderSentenceView(
        headline: "Over budget", supporting: "The limit is $50.00 and you've spent $60.00.",
        displayHeadline: "Over budget", displaySupporting: "The limit is $50.00 and you've spent $60.00.",
        iconName: AppIcons.alert, chip: TagState(text: "Over budget", tone: .alert), identifier: "preview.sentence"
    )
    .padding(AppSpacing.lg)
    .background { HeaderBackground() }
    .dynamicTypeSize(.accessibility5)
}
