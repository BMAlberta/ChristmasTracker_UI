//
//  ListGroupHeader.swift
//  ChristmasTracker
//
//  LST1-5b: the header of an item group (spec 02 section 5): a 24pt icon tile, the uppercase label with its
//  count ("STILL TO BUY · 3") and an optional note ("Mia can't see these."). The label and note are one
//  heading element. An optional trailing slot holds the item view switch (wired in LST1-6).
//

import SwiftUI

struct ListGroupHeader<Accessory: View>: View {
    let state: ListGroupHeaderState
    private let accessory: Accessory

    @ScaledMetric(relativeTo: .caption) private var tileSize = AppSize.groupTile
    @ScaledMetric(relativeTo: .caption) private var tileGap = AppSize.groupHeaderGap
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(state: ListGroupHeaderState, @ViewBuilder accessory: () -> Accessory) {
        self.state = state
        self.accessory = accessory()
    }

    var body: some View {
        layout
            .padding(.top, AppSpacing.sectionTop)
    }

    @ViewBuilder
    private var layout: some View {
        if ListGroupHeaderLayout.stacksAccessory(dynamicTypeSize: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                heading
                accessory
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .center, spacing: AppSpacing.sm) {
                heading
                    .frame(maxWidth: .infinity, alignment: .leading)
                accessory
            }
        }
    }

    private var heading: some View {
        let stacked = ListGroupHeaderLayout.stacksTile(dynamicTypeSize: dynamicTypeSize)
        let arrangement = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: tileGap))
            : AnyLayout(HStackLayout(alignment: .top, spacing: tileGap))
        return arrangement {
            tile
            words
        }
        // The heading is a container so the tile keeps its own frame for UI tests; the words are hidden from the
        // tree and the container speaks the whole label.
        .accessibilityElement(children: .contain)
        .accessibilityLabel(state.accessibilityLabel)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(state.identifier)
    }

    private var tile: some View {
        // F10: the tile follows the text size but stops at AppSize.groupTileMax.
        let side = ListGroupHeaderLayout.tileSide(scaled: tileSize)
        return Image(systemName: state.iconName)
            .appText(.pillTag)
            .foregroundStyle(state.tint.iconPair.color)
            .accessibilityHidden(true)
            .frame(width: side, height: side)
            .background(
                state.tint.tilePair.color,
                in: RoundedRectangle(cornerRadius: AppRadius.groupTile, style: .continuous)
            )
            .overlay { Color.clear.accessibilityIdentifier(state.tileIdentifier) }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(state.displayText)
                .appText(.sectionLabel)
                .foregroundStyle(ListGroupHeaderState.wordPair.color)
            if let note = state.note {
                Text(note)
                    .appText(.secondary)
                    .foregroundStyle(ListGroupHeaderState.wordPair.color)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityHidden(true)
    }
}

extension ListGroupHeader where Accessory == EmptyView {
    init(state: ListGroupHeaderState) {
        self.init(state: state, accessory: { EmptyView() })
    }
}

#Preview("Group headers") {
    GroupHeaderGallery()
}

#Preview("Group headers, dark") {
    GroupHeaderGallery()
        .preferredColorScheme(.dark)
}

#Preview("Group headers, largest text") {
    ScrollView {
        GroupHeaderGallery()
    }
    .dynamicTypeSize(.accessibility5)
}

private struct GroupHeaderGallery: View {
    private func state(_ kind: ListDetailGroupKind, count: Int, title: String = "Items") -> ListGroupHeaderState {
        ListGroupHeaderState(kind: kind, count: count, hue: .c4, recipientName: "Mia", flatTitle: title)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            ListGroupHeader(state: state(.open, count: 3)) {
                Image(systemName: AppIcons.gallery)
                    .frame(width: AppSize.minTarget, height: AppSize.minTarget)
            }
            ListGroupHeader(state: state(.bought, count: 12))
            ListGroupHeader(state: state(.surprises, count: 1))
            ListGroupHeader(state: state(.flat, count: 5, title: "Your items"))
        }
        .padding(AppSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.backgroundPrimaryColor)
    }
}
