//
//  OffListPurchaseToggleSection.swift
//  ChristmasTracker
//
//  The "I already bought this" choice on the Add Item form, as the PURCHASE card of spec 04 section 6. The caller
//  decides whether it is shown (OffListPurchaseOption.isToggleShown); this view only draws the label, the switch
//  row and, while it is on, the shipped footer. The summary line under the card belongs to the form.
//

import SwiftUI

struct OffListPurchaseToggleSection: View {
    @Binding var isOn: Bool
    let isDisabled: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            FormGroupLabel(title: "Purchase", iconName: AppIcons.cart)
            FormCard {
                Toggle(isOn: $isOn) {
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text("I already bought this")
                            .appText(.rowTitle)
                            .foregroundStyle(Color.textPrimaryColor)
                        Text("Others will see it's taken, so nobody buys it twice.")
                            .appText(.secondary)
                            .foregroundStyle(Color.textMutedColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .disabled(isDisabled)
                .accessibilityHint("Opens the purchase form after you add the item")
                .accessibilityIdentifier("item.purchaseToggle")
                .padding(AppSpacing.lg)
                .frame(minHeight: FormMetrics.fieldRowMinHeight)
                if isOn {
                    FormRowSeparator()
                    Text("You'll review the purchase next. It needs a price.")
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(AppSpacing.lg)
                }
            }
        }
    }
}

#Preview("On") {
    OffListPurchaseToggleSection(isOn: .constant(true), isDisabled: false)
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}

#Preview("Off") {
    OffListPurchaseToggleSection(isOn: .constant(false), isDisabled: false)
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}
