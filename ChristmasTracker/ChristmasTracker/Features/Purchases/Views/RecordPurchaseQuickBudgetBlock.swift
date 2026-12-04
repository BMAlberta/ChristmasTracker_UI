//
//  RecordPurchaseQuickBudgetBlock.swift
//  ChristmasTracker
//
//  LST1-8 / spec 02 section 8: one alert panel of the quick sheet's "Check your budget" step: the headline
//  ("This puts you $X over budget for NAME" or "... over your total budget") and the detail line. One
//  VoiceOver element whose words use ordinary spaces. The look is the standard error tint (cranberry at low
//  opacity), never a fill.
//

import SwiftUI

struct RecordPurchaseQuickBudgetBlock: View {
    let block: QuickBudgetCheckCopy.Block

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.sm) {
            Image(systemName: AppIcons.alert)
                .foregroundStyle(Color.destructiveColor)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(block.headline)
                    .appText(.rowTitle)
                    .foregroundStyle(Color.textPrimaryColor)
                    .fixedSize(horizontal: false, vertical: true)
                Text(block.detail)
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: .zero)
        }
        .padding(AppSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.destructiveColor.opacity(InlineErrorBannerStyle.backgroundOpacity),
            in: RoundedRectangle(cornerRadius: AppRadius.cell, style: .continuous)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(NonBreakingText.spoken(block.headline) + ". " + NonBreakingText.spoken(block.detail))
        .accessibilityIdentifier("buy.warn.block")
    }
}

#Preview("Recipient and total") {
    VStack(spacing: AppSpacing.md) {
        ForEach(
            QuickBudgetCheckCopy(
                warnings: [
                    BudgetWarning(
                        level: .recipient, recipientName: "Tommy", budgetLimit: 50, currentSpent: 40,
                        purchaseAmount: 25.5, overage: 15.5
                    ),
                    BudgetWarning(
                        level: .total, recipientName: nil, budgetLimit: 200, currentSpent: 190,
                        purchaseAmount: 25.5, overage: 15.5
                    )
                ],
                recipientName: "Tommy", currencyCode: "USD", locale: Locale(identifier: "en_US")
            ).blocks,
            id: \.headline
        ) { block in
            RecordPurchaseQuickBudgetBlock(block: block)
        }
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}
