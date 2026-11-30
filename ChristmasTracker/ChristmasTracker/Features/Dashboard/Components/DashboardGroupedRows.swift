//
//  DashboardGroupedRows.swift
//  ChristmasTracker
//
//  DSH1-S5 / spec 5.3: "grouped rows in one card per section". The rows of one section sit in ONE card
//  (surface, hairline border, rounded corners) and are divided by a hairline, so consecutive rows touch.
//  Used by the Rows density of the dashboard and by the archived lists screen.
//

import SwiftUI

struct DashboardGroupedRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if index > 0 {
                    Rectangle()
                        .fill(Color.borderColor)
                        .frame(height: AppCardStyle.borderWidth)
                        .accessibilityHidden(true)
                }
                row(item)
            }
        }
        .appCard(padding: AppCardStyle.groupedPadding)
    }
}
