//
//  ItemFormHeaderView.swift
//  ChristmasTracker
//
//  FRM1-5 (spec 04 section 5.1): the green header of the Add item and Edit item forms: the close circle, the title,
//  the list's title as the subtitle when it is known, the state sentence and, for a surprise, the chip. The chip
//  and the sentence are one accessibility element (`HeaderSentenceView`). The identifiers carry the form's prefix:
//  `item.add.cancelButton`, `item.add.sentence` and the `item.edit.` pair.
//

import SwiftUI

struct ItemFormHeaderView: View {
    let header: ItemFormHeader
    let subtitle: String?
    /// "item.add" or "item.edit".
    let idPrefix: String
    let iconName: String
    let onClose: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            FormCloseCircle(identifier: idPrefix + ".cancelButton", action: onClose)
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(header.title)
                    .appText(.screenTitle)
                    .foregroundStyle(HeaderGradientSpec.textColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .appText(.sentence)
                        .foregroundStyle(HeaderGradientSpec.textColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Rectangle()
                .fill(HeaderGradientSpec.motifColor)
                .frame(height: AppCardStyle.borderWidth)
                .accessibilityHidden(true)
            HeaderSentenceView(
                headline: header.headline, supporting: header.supporting,
                displayHeadline: header.headline, displaySupporting: header.supporting,
                iconName: iconName, chip: chip, identifier: idPrefix + ".sentence"
            )
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { HeaderBackground() }
    }

    private var chip: TagState? {
        header.chip.map { TagState(text: $0, tone: .quiet, icon: AppIcons.surprise) }
    }
}

#Preview("Add, surprise") {
    ItemFormHeaderView(
        header: ItemFormHeader.add(capabilities: MockListData.memberCapabilities, recipientName: "Jordan"),
        subtitle: "Pat's Holiday List", idPrefix: "item.add", iconName: AppIcons.gift, onClose: {}
    )
}

#Preview("Edit") {
    ItemFormHeaderView(
        header: ItemFormHeader.edit, subtitle: nil, idPrefix: "item.edit", iconName: AppIcons.edit, onClose: {}
    )
}
