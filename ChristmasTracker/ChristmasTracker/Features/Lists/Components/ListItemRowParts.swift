//
//  ListItemRowParts.swift
//  ChristmasTracker
//
//  LST1-6b: the two parts a Detailed or Compact row and a gallery card share: the meta line (priority bars and
//  word, price, "Qty n") and the pills. Both come from `ListDetailRowLayout`, so a row and a card say the same.
//

import SwiftUI

/// Priority bars and word, then price and "Qty n". Hidden from VoiceOver: the row's label reads the same words.
struct ListItemMetaLine: View {
    let row: ListDetailItemRow
    let layout: ListDetailRowLayout
    let barStyle: AvatarTileStyle

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: AppSpacing.sm) {
                priority
                detail
            }
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                priority
                detail
            }
        }
        .accessibilityHidden(true)
    }

    private var priority: some View {
        PriorityLabel(state: PriorityBarsState(priority: row.priority, style: barStyle))
    }

    @ViewBuilder
    private var detail: some View {
        if let text = layout.displayDetailText {
            Text(text)
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The pills of a row or card, drawn but hidden from VoiceOver (the row label reads the state words). Nothing is
/// drawn for a blind view or an available item.
struct ListItemPills: View {
    let row: ListDetailItemRow
    let layout: ListDetailRowLayout

    var body: some View {
        if !layout.pills.isEmpty {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AppSpacing.sm) { pillViews }
                VStack(alignment: .leading, spacing: AppSpacing.xs) { pillViews }
            }
            // Drawn only: the row's own label already carries the state words (spec 10).
            .accessibilityHidden(true)
        }
    }

    private var pillViews: some View {
        ForEach(Array(layout.pills.enumerated()), id: \.offset) { _, pill in
            ItemStatePill(pill)
        }
    }
}

#Preview("Row parts") {
    RowPartsPreview(scenario: .shopper)
}

#Preview("Row parts, dark") {
    RowPartsPreview(scenario: .shopper)
        .preferredColorScheme(.dark)
}

#Preview("Row parts, largest text") {
    ScrollView { RowPartsPreview(scenario: .shopper) }
        .dynamicTypeSize(.accessibility5)
}

private struct RowPartsPreview: View {
    let scenario: ListDetailBodyScenario

    var body: some View {
        let content = scenario.content()
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            ForEach(content.groups.flatMap(\.rows)) { row in
                if let description = content.rowDescriptions[row.id] {
                    let layout = ListDetailRowLayout(row: row, description: description, mode: .detailed)
                    ListItemMetaLine(row: row, layout: layout, barStyle: .person(.c4))
                    ListItemPills(row: row, layout: layout)
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
    }
}
