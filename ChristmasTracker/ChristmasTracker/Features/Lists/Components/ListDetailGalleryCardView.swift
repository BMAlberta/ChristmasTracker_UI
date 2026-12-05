//
//  ListDetailGalleryCardView.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 5.2 and 10: one item in the Gallery view. An image tile (the gift icon until product
//  images exist), the name, the meta line, the pill and a Buy button when allowed. The card is ONE button to Item
//  detail with the content model's label; the Buy button is its own element, a sibling of that button. The grid
//  is two columns, one at accessibility sizes (`GalleryLayout`, used by `ListDetailGroupsView`).
//

import SwiftUI

struct ListDetailGalleryCardView: View {
    let row: ListDetailItemRow
    let layout: ListDetailRowLayout
    let barStyle: AvatarTileStyle
    let onOpen: () -> Void
    let onBuy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            info
                .overlay {
                    Button(action: onOpen) {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(layout.accessibilityLabel)
                    .accessibilityIdentifier(AccessibilityID.make("list.item", id: row.id))
                }
            if let buyLabel = layout.buyLabel {
                ListItemBuyButton(label: buyLabel, action: onBuy)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityIdentifier(AccessibilityID.make("list.item", id: row.id, suffix: "buy"))
            }
        }
        // Fills the row's height (the Gallery draws rows), so the cards of a row share the tallest's height.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .appCard()
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            ListItemImageTile()
            Text(row.item.name)
                .appText(.rowTitle)
                .foregroundStyle(layout.dimsName ? Color.textMutedColor : Color.textPrimaryColor)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            ListItemMetaLine(row: row, layout: layout, barStyle: barStyle)
            ListItemPills(row: row, layout: layout)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews

private struct CardPreviewGrid: View {
    let scenario: ListDetailBodyScenario
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let content = scenario.content()
        LazyVGrid(columns: GalleryLayout.columns(dynamicTypeSize: dynamicTypeSize), spacing: AppSpacing.md) {
            ForEach(content.groups.flatMap(\.rows)) { row in
                if let description = content.rowDescriptions[row.id] {
                    ListDetailGalleryCardView(
                        row: row,
                        layout: ListDetailRowLayout(row: row, description: description, mode: .gallery),
                        barStyle: .person(.c4), onOpen: {}, onBuy: {}
                    )
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
    }
}

#Preview("Gallery cards") {
    ScrollView { CardPreviewGrid(scenario: .shopperGallery) }
}

#Preview("Gallery cards, dark") {
    ScrollView { CardPreviewGrid(scenario: .shopperGallery) }
        .preferredColorScheme(.dark)
}

#Preview("Gallery cards, largest text") {
    ScrollView { CardPreviewGrid(scenario: .shopperGallery) }
        .dynamicTypeSize(.accessibility5)
}
