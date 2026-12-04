//
//  ItemStatePill.swift
//  ChristmasTracker
//
//  LST1-5b: the state pill of an item row or card (spec 02 section 5.3): icon and words, 24pt tall at the
//  default size, 8pt radius, a tint or an outline. Surprise is a dashed outline with a sparkle and the word.
//  The pill is one accessibility element reading its words; the icon is decorative. Shown to shoppers and
//  members only (the caller decides; blind kinds have no pills).
//

import SwiftUI

struct ItemStatePill: View {
    let state: ItemStatePillState

    @ScaledMetric(relativeTo: .caption) private var minHeight = AppSize.tagHeight

    init(_ pill: ListItemPill) {
        self.state = ItemStatePillState(pill)
    }

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            if let icon = state.iconName {
                Image(systemName: icon)
                    .appText(.pillTag)
            }
            Text(state.text)
                .appText(.pillTag)
        }
        .foregroundStyle(state.labelPair.color)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, AppSpacing.sm)
        .frame(minHeight: minHeight)
        .background(state.fillPair.color, in: shape)
        .overlay { outlineView }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.accessibilityLabel)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: ItemStatePillState.cornerRadius, style: .continuous)
    }

    @ViewBuilder
    private var outlineView: some View {
        if let pair = state.outlinePair {
            shape.strokeBorder(
                pair.color,
                style: StrokeStyle(
                    lineWidth: AppSize.pillOutlineWidth,
                    dash: state.outline == .dashed ? ItemStatePillState.dashPattern : []
                )
            )
        }
    }
}

#Preview("Item pills") {
    ItemStatePillGallery()
}

#Preview("Item pills, dark") {
    ItemStatePillGallery()
        .preferredColorScheme(.dark)
}

#Preview("Item pills, largest text") {
    ScrollView {
        ItemStatePillGallery()
    }
    .dynamicTypeSize(.accessibility5)
}

private struct ItemStatePillGallery: View {
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            ItemStatePill(.partial(bought: 2, of: 3))
            ItemStatePill(.boughtByYou)
            ItemStatePill(.alreadyBought)
            ItemStatePill(.surprise)
            ItemStatePill(.wrapped)
            ItemStatePill(.gifted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
    }
}
