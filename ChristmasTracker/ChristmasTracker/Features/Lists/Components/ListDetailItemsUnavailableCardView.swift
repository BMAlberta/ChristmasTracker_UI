//
//  ListDetailItemsUnavailableCardView.swift
//  ChristmasTracker
//
//  LST1-6c fix round (F1): the card shown instead of the groups and the empty card when the items failed to
//  load and nothing is cached. It says nothing about the list being empty. The merged banner with its Try
//  Again stays above it.
//

import SwiftUI

struct ListDetailItemsUnavailableCardView: View {
    var body: some View {
        VStack(spacing: AppSpacing.xs) {
            Text(ListDetailItemsAvailability.title)
                .appText(.headline)
                .foregroundStyle(Color.textPrimaryColor)
                .accessibilityAddTraits(.isHeader)
            Text(ListDetailItemsAvailability.message)
                .appText(.body)
                .foregroundStyle(Color.textMutedColor)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
        .appCard()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("list.itemsUnavailable")
    }
}

#Preview("Items unavailable") {
    ListDetailItemsUnavailableCardView()
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}

#Preview("Items unavailable, dark, largest text") {
    ListDetailItemsUnavailableCardView()
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility5)
}
