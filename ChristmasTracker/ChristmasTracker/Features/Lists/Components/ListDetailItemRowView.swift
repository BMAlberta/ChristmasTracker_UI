//
//  ListDetailItemRowView.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 5.1 and 10: one item in the Detailed or Compact view. A thumbnail tile, the name,
//  the meta line (priority bars and word, price, "Qty n") and the pill; in Compact the pill sits on the meta
//  line. The whole row is ONE button to Item detail whose label is the content model's; the drawn name and meta
//  line are hidden from VoiceOver. When the shopper can buy, a circular Buy button replaces the chevron and is
//  its own element, a sibling of the row's button, never inside its label. The pill is hidden from
//  VoiceOver (the label already carries the state words; spec 10). Already bought dims the name; nothing is struck through.
//  The taps are parameters: the screen wires them in LST1-6c.
//

import SwiftUI

struct ListDetailItemRowView: View {
    let row: ListDetailItemRow
    let layout: ListDetailRowLayout
    let barStyle: AvatarTileStyle
    let onOpen: () -> Void
    let onBuy: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if ListDetailGroupsLayout.groupsRowsInOneCard(mode: layout.mode) {
            line
        } else {
            line.appCard(padding: AppCardStyle.groupedPadding)
        }
    }

    // MARK: Line

    private var line: some View {
        let stacked = layout.stacksBuy(dynamicTypeSize: dynamicTypeSize)
        let arrangement = stacked
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: .zero))
            : AnyLayout(HStackLayout(alignment: .center, spacing: .zero))
        return arrangement {
            drawn
                .padding(.top, AppCardStyle.padding)
                .padding(.bottom, stacked ? AppSpacing.sm : AppCardStyle.padding)
                .padding(.leading, AppCardStyle.padding)
                .padding(.trailing, layout.trailing == .buy && !stacked ? AppSpacing.md : AppCardStyle.padding)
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
                    .padding(.trailing, AppCardStyle.padding)
                    .padding(.bottom, stacked ? AppCardStyle.padding : .zero)
                    .accessibilityIdentifier(AccessibilityID.make("list.item", id: row.id, suffix: "buy"))
            }
        }
        .frame(maxWidth: .infinity, minHeight: AppSize.minRowHeight, alignment: .leading)
    }

    /// The drawn row: thumbnail, words and the chevron. The name and meta line are hidden from VoiceOver (the
    /// button over them reads the label); the pill is too.
    private var drawn: some View {
        HStack(alignment: .center, spacing: AppSpacing.md) {
            if layout.showsThumbnail(dynamicTypeSize: dynamicTypeSize) {
                ListItemThumbnail(size: layout.mode == .compact ? AppSize.avatarSmall : AppSize.itemThumbnail)
            }
            words
                .frame(maxWidth: .infinity, alignment: .leading)
            if layout.trailing == .chevron {
                Image(systemName: AppIcons.chevron)
                    .appText(.pillTag)
                    .foregroundStyle(Color.textMutedColor)
                    .accessibilityHidden(true)
            }
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(row.item.name)
                .appText(.rowTitle)
                .foregroundStyle(layout.dimsName ? Color.textMutedColor : Color.textPrimaryColor)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            switch layout.pillPlacement(dynamicTypeSize: dynamicTypeSize) {
            case .onMetaLine:
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: AppSpacing.sm) {
                        meta
                        pills
                    }
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        meta
                        pills
                    }
                }
            case .belowMeta:
                meta
                pills
            case .none:
                meta
            }
        }
    }

    private var meta: some View {
        ListItemMetaLine(row: row, layout: layout, barStyle: barStyle)
    }

    private var pills: some View {
        ListItemPills(row: row, layout: layout)
    }
}

// MARK: - Previews

private struct RowPreviewList: View {
    let scenario: ListDetailBodyScenario
    let mode: ListItemViewMode

    var body: some View {
        let content = scenario.content()
        VStack(spacing: AppSpacing.sm) {
            ForEach(content.groups.flatMap(\.rows)) { row in
                if let description = content.rowDescriptions[row.id] {
                    ListDetailItemRowView(
                        row: row,
                        layout: ListDetailRowLayout(row: row, description: description, mode: mode),
                        barStyle: .person(.c4), onOpen: {}, onBuy: {}
                    )
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
    }
}

#Preview("Rows, detailed") {
    ScrollView { RowPreviewList(scenario: .shopper, mode: .detailed) }
}

#Preview("Rows, compact, dark") {
    ScrollView { RowPreviewList(scenario: .shopper, mode: .compact) }
        .preferredColorScheme(.dark)
}

#Preview("Rows, recipient, largest text") {
    ScrollView { RowPreviewList(scenario: .recipient, mode: .detailed) }
        .dynamicTypeSize(.accessibility5)
}

#Preview("Rows, shopper, largest text") {
    ScrollView { RowPreviewList(scenario: .shopper, mode: .compact) }
        .dynamicTypeSize(.accessibility5)
}
