//
//  AddItemView+Sections.swift
//  ChristmasTracker
//
//  FRM1-5: the header, the action bar, the creation banner and the purchase summary line of the Add item form,
//  split from `AddItemView` so each file and each body stays short. No logic of its own.
//

import SwiftUI

extension AddItemView {

    var actionBar: FormActionBar {
        FormActionBar(
            state: form.actionBar, isBusy: isCreating, identifier: "item.add.addButton",
            onSubmit: { Task { await createItem() } }, onRevealErrors: revealErrors
        )
    }

    var header: some View {
        ItemFormHeaderView(
            header: form.header, subtitle: listTitle, idPrefix: "item.add",
            iconName: form.header.chip == nil ? AppIcons.gift : AppIcons.surprise,
            onClose: {
                FormDiscardRule.request(isDirty: form.isDirty, isSaving: isLocked, isAsking: $isAskingDiscard) {
                    creationError = nil
                    dismiss()
                }
            }
        )
    }

    @ViewBuilder
    var creationBanner: some View {
        if let banner = creationError.flatMap({ ItemErrorPresentation.banner(for: $0, hasRetryAction: true) }) {
            InlineErrorBanner(
                state: banner.usingRetryWording(),
                onDismiss: { creationError = nil },
                onRetry: { Task { await createItem() } },
                messageIdentifier: "item.add.banner",
                retryIdentifier: "item.add.bannerRetry",
                dismissIdentifier: "item.add.bannerDismiss"
            )
        }
    }

    /// "Records 2 × $24.99, $49.98 in total." while a purchase is requested.
    @ViewBuilder
    var purchaseSummaryLine: some View {
        if let summary = form.purchaseSummary {
            Text(summary)
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("item.purchaseSummary")
        }
    }
}
