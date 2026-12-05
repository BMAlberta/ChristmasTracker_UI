//
//  ListDetailGroupsView.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 5: the item groups of the list detail. A `ListGroupHeader` for each group (a
//  heading), the item view switch in the accessory of the first one, then the group's items: a card per row
//  (Detailed), one card of rows with hairlines (Compact), or a grid of cards (Gallery; two columns, one at
//  accessibility sizes). Blind kinds have one flat group with no count and no pills.
//

import SwiftUI

struct ListDetailGroupsView: View {
    let content: ListDetailScreenContent
    let recipientName: String
    let hue: PersonHue
    let viewMode: ListItemViewMode
    let onSelectViewMode: (ListItemViewMode) -> Void
    let onOpenItem: (String) -> Void
    let onBuy: (String) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            ForEach(Array(content.groups.enumerated()), id: \.offset) { index, group in
                section(group: group, index: index)
            }
        }
    }

    private func section(group: ListDetailGroup, index: Int) -> some View {
        let state = ListDetailGroupsLayout.headerState(
            kind: group.kind, count: group.rows.count, hue: hue, recipientName: recipientName,
            viewKind: content.viewKind
        )
        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            if ListDetailGroupsLayout.showsViewSwitch(groupIndex: index) {
                ListGroupHeader(state: state) {
                    ListItemViewSwitch(selection: viewMode, onSelect: onSelectViewMode)
                }
            } else {
                ListGroupHeader(state: state)
            }
            items(of: group)
        }
    }

    @ViewBuilder
    private func items(of group: ListDetailGroup) -> some View {
        if ListDetailGroupsLayout.usesGrid(mode: viewMode) {
            // Rows, not a LazyVGrid: the cards of a row fill the row height, so they share the tallest's height.
            LazyVStack(spacing: AppSpacing.md) {
                ForEach(GalleryLayout.rows(of: group.rows, columnCount: galleryColumnCount)) { galleryRow in
                    HStack(alignment: .top, spacing: AppSpacing.md) {
                        ForEach(galleryRow.items) { row in
                            galleryCard(row)
                        }
                        ForEach(0..<galleryRow.emptySlots, id: \.self) { _ in
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        } else if ListDetailGroupsLayout.groupsRowsInOneCard(mode: viewMode) {
            DashboardGroupedRows(items: group.rows) { row in
                rowView(row)
            }
        } else {
            VStack(spacing: AppSpacing.sm) {
                ForEach(group.rows) { row in
                    rowView(row)
                }
            }
        }
    }

    @ViewBuilder
    private func galleryCard(_ row: ListDetailItemRow) -> some View {
        if let layout = layout(for: row) {
            ListDetailGalleryCardView(
                row: row, layout: layout, barStyle: barStyle,
                onOpen: { onOpenItem(row.id) }, onBuy: { onBuy(row.id) }
            )
        }
    }

    @ViewBuilder
    private func rowView(_ row: ListDetailItemRow) -> some View {
        if let layout = layout(for: row) {
            ListDetailItemRowView(
                row: row, layout: layout, barStyle: barStyle,
                onOpen: { onOpenItem(row.id) }, onBuy: { onBuy(row.id) }
            )
        }
    }

    private var galleryColumnCount: Int {
        GalleryLayout.columnCount(dynamicTypeSize: dynamicTypeSize)
    }

    private var barStyle: AvatarTileStyle {
        ListDetailGroupsLayout.barStyle(isOwnList: content.avatarIsOwnList, hue: hue)
    }

    private func layout(for row: ListDetailItemRow) -> ListDetailRowLayout? {
        content.rowDescriptions[row.id].map { ListDetailRowLayout(row: row, description: $0, mode: viewMode) }
    }
}

// MARK: - Previews

private struct GroupsPreview: View {
    let scenario: ListDetailBodyScenario
    var mode: ListItemViewMode?

    var body: some View {
        ScrollView {
            ListDetailGroupsView(
                content: scenario.content(), recipientName: scenario.recipientName, hue: .c4,
                viewMode: mode ?? scenario.viewMode, onSelectViewMode: { _ in },
                onOpenItem: { _ in }, onBuy: { _ in }
            )
            .padding(AppSpacing.lg)
        }
        .background(Color.backgroundPrimaryColor)
    }
}

#Preview("Groups, shopper") {
    GroupsPreview(scenario: .shopper)
}

#Preview("Groups, compact, dark") {
    GroupsPreview(scenario: .shopper, mode: .compact)
        .preferredColorScheme(.dark)
}

#Preview("Groups, gallery, largest text") {
    GroupsPreview(scenario: .shopper, mode: .gallery)
        .dynamicTypeSize(.accessibility5)
}

#Preview("Groups, recipient, largest text") {
    GroupsPreview(scenario: .recipient)
        .dynamicTypeSize(.accessibility5)
}
