//
//  StatCell.swift
//  ChristmasTracker
//
//  DSH-1: a tinted stat cell: caps label, number in the metric colour, small sub line. A warn or
//  alert tone adds an icon (the words come from the sub line and are read by VoiceOver). The text
//  wraps at larger Dynamic Type; the cell is one accessibility element.
//

import SwiftUI

struct StatCell: View {
    let state: StatCellState

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(state.label)
                .appText(.statLabel)
                .foregroundStyle(Color.textPrimaryColor)
            Text(state.value)
                .appText(.amount)
                .foregroundStyle(state.numberPair.color)
                // The number is never split over two lines ("$1,160.0" / "0"): it keeps its full width, and the
                // cell is as wide as the number needs (the header picks a layout in which the cells fit).
                .fixedSize(horizontal: true, vertical: false)
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.xs) {
                if let icon = state.toneIcon {
                    Image(systemName: icon)
                        .appText(.pillTag)
                        .foregroundStyle(Color.textPrimaryColor)
                }
                Text(state.displaySubLine)
                    .appText(.secondary)
                    .foregroundStyle(Color.textPrimaryColor)
                    // A money pair in the sub line ("over $1,000.00") never breaks, so the line keeps the width it needs.
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.md)
        .background(
            state.fillPair.color,
            in: RoundedRectangle(cornerRadius: AppRadius.cell, style: .continuous)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.accessibilityLabel)
    }
}

#Preview("Stat cells, normal") {
    HStack(spacing: AppSpacing.sm) {
        StatCell(state: StatCellState(label: "Bought", value: "5", subLine: "gifts", metric: .bought, tone: .normal))
        StatCell(state: StatCellState(label: "Spent", value: "$255.49", subLine: "this year", metric: .spent, tone: .normal))
        StatCell(state: StatCellState(label: "Budget left", value: "$744.51", subLine: "of $1,000.00", metric: .budget, tone: .normal))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Stat cells, warn and alert, dark") {
    VStack(spacing: AppSpacing.sm) {
        StatCell(state: StatCellState(label: "Budget left", value: "$90.00", subLine: "of $1,000.00", metric: .budget, tone: .warn))
        StatCell(state: StatCellState(label: "Budget", value: "-$30.00", subLine: "over $300.00", metric: .budget, tone: .alert))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.dark)
}

#Preview("Stat cells, strong, light and dark") {
    VStack(spacing: AppSpacing.sm) {
        HStack(spacing: AppSpacing.sm) {
            StatCell(state: StatCellState(label: "Bought", value: "5", subLine: "of 8", metric: .bought, tone: .normal, strength: .strong))
            StatCell(state: StatCellState(label: "Spent", value: "$255.49", subLine: "this list", metric: .spent, tone: .normal, strength: .strong))
        }
        HStack(spacing: AppSpacing.sm) {
            StatCell(state: StatCellState(label: "Bought", value: "5", subLine: "of 8", metric: .bought, tone: .normal, strength: .strong))
            StatCell(state: StatCellState(label: "Spent", value: "$255.49", subLine: "this list", metric: .spent, tone: .normal, strength: .strong))
        }
        .preferredColorScheme(.dark)
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Stat cells, strong, largest text") {
    VStack(spacing: AppSpacing.sm) {
        StatCell(state: StatCellState(label: "Bought", value: "5", subLine: "of 8", metric: .bought, tone: .normal, strength: .strong))
        StatCell(state: StatCellState(label: "Spent", value: "$255.49", subLine: "this list", metric: .spent, tone: .normal, strength: .strong))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .dynamicTypeSize(.accessibility5)
}

#Preview("Stat cells, largest text") {
    HStack(spacing: AppSpacing.sm) {
        StatCell(state: StatCellState(label: "Bought", value: "5", subLine: "gifts", metric: .bought, tone: .normal))
        StatCell(state: StatCellState(label: "Spent", value: "$255.49", subLine: "this year", metric: .spent, tone: .normal))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .dynamicTypeSize(.accessibility5)
}
