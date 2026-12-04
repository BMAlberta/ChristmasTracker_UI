//
//  EqualWidthRow.swift
//  ChristmasTracker
//
//  LST1-6b: a row whose children are all the same width. Its ideal width is the widest child's ideal width
//  (`ListDetailStatLayout.equalColumnWidth`) times the count plus the gaps, so a `ViewThatFits` around it rejects
//  the row when the widest cell does not fit three times. Given more width, it splits it equally. Used for the
//  stat cells of the list detail header, so OVER BY is not wider than BOUGHT and BY YOU.
//

import SwiftUI

struct EqualWidthRow: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let gaps = spacing * CGFloat(subviews.count - 1)
        let ideal = ListDetailStatLayout.equalColumnWidth(
            idealWidths: subviews.map { $0.sizeThatFits(.unspecified).width }
        )
        let idealTotal = ideal * CGFloat(subviews.count) + gaps
        let width = max(idealTotal, proposal.width ?? idealTotal)
        let column = columnWidth(total: width, count: subviews.count)
        let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? .zero
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let column = columnWidth(total: bounds.width, count: subviews.count)
        var x = bounds.minX
        for subview in subviews {
            subview.place(
                at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading,
                proposal: ProposedViewSize(width: column, height: nil)
            )
            x += column + spacing
        }
    }

    private func columnWidth(total: CGFloat, count: Int) -> CGFloat {
        (total - spacing * CGFloat(count - 1)) / CGFloat(count)
    }
}

private func previewCell(_ label: String, _ value: String, _ sub: String, tone: StatTone = .normal) -> some View {
    StatCell(state: StatCellState(
        label: label, value: value, subLine: sub, metric: tone == .normal ? .bought : .spent, tone: tone,
        strength: .strong
    ))
}

#Preview("Equal width row") {
    EqualWidthRow(spacing: AppSpacing.sm) {
        previewCell("Bought", "5", "of 11")
        previewCell("By you", "4", "items")
        previewCell("Over by", "$42.75", "limit $300.00", tone: .alert)
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Equal width row, dark") {
    EqualWidthRow(spacing: AppSpacing.sm) {
        previewCell("Bought", "5", "of 11")
        previewCell("Spent", "$42.75", "of $300.00")
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.dark)
}

#Preview("Equal width row, largest text") {
    EqualWidthRow(spacing: AppSpacing.sm) {
        previewCell("Bought", "5", "of 11")
        previewCell("By you", "4", "items")
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .dynamicTypeSize(.accessibility5)
}
