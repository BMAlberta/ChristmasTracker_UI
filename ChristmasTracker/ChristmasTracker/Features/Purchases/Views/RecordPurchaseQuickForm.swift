//
//  RecordPurchaseQuickForm.swift
//  ChristmasTracker
//
//  LST1-8 / spec 02 section 8: the form state of the quick record-purchase sheet. The item row, one card with
//  the quantity stepper (minimum 1, announced as it changes), the total cost with a currency prefix and the
//  disclosure "Store, order number and notes" with the four optional fields, and the inline over-purchase
//  note. It edits the model's input through a binding; the model decides everything else.
//

import SwiftUI

struct RecordPurchaseQuickForm: View {
    let item: ListItem
    let summaryText: String?
    let currencySymbol: String
    let note: String?
    let isReadOnly: Bool
    /// POLISH1-5 (B3): the revealed cost issue (nil until revealed) and the report of the field losing focus.
    let costIssue: TotalCostIssue?
    let onCostFocusLost: () -> Void
    /// POLISH2-1: the sheet scrolls the cost row into view when the field takes focus.
    let onCostFocusChange: (Bool) -> Void
    @Binding var input: RecordPurchaseFormInput

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showsMore = false
    /// POLISH4-1: one focus state for every text field of the form, so Done dismisses whichever has focus.
    private enum FocusedField: Hashable { case cost, store, confirmation, tracking, notes }
    @FocusState private var focusedField: FocusedField?

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            itemRow
            VStack(spacing: AppSpacing.md) {
                quantityRow
                Divider()
                VStack(spacing: AppSpacing.md) {
                    costRow
                    if let costIssue { costError(costIssue) }
                }
                .id(RecordSheetScrollAnchor.cost)
                Divider()
                moreButton
                if showsMore { moreFields }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .appCard()
            .disabled(isReadOnly)
            if let note {
                Text(note)
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("buy.note")
            }
        }
        .toolbar {
            // POLISH4-1 (R10): the decimal pad has no return key; Done only drops focus (no submit, no new validation).
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
                    .accessibilityLabel("Done")
                    .accessibilityIdentifier("buy.keyboardDone")
            }
        }
    }

    // MARK: - Item

    private var itemRow: some View {
        HStack(spacing: AppSpacing.md) {
            ListItemThumbnail()
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(item.name)
                    .appText(.rowTitle)
                    .foregroundStyle(Color.textPrimaryColor)
                    .fixedSize(horizontal: false, vertical: true)
                if let summaryText {
                    Text(summaryText)
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: .zero)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Card rows

    private var quantityRow: some View {
        Stepper(value: $input.quantity, in: 1...Int.max) {
            Text("Quantity: \(input.quantity)")
                .appText(.body)
                .foregroundStyle(Color.textPrimaryColor)
        }
        .accessibilityLabel("Quantity")
        .accessibilityValue("\(input.quantity)")
        .accessibilityIdentifier("buy.quantity")
        .onChange(of: input.quantity) { _, quantity in
            AccessibilityNotification.Announcement("Quantity \(quantity)").post()
        }
    }

    @ViewBuilder
    private var costRow: some View {
        switch RecordSheetCostRowPlacement(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize) {
        case .inline:
            HStack(spacing: AppSpacing.sm) {
                Text("Total cost")
                    .appText(.body)
                    .foregroundStyle(Color.textPrimaryColor)
                    .accessibilityHidden(true)
                Spacer(minLength: AppSpacing.sm)
                Text(currencySymbol)
                    .appText(.body)
                    .foregroundStyle(Color.textMutedColor)
                    .accessibilityHidden(true)
                costField(alignment: .trailing)
            }
            .frame(minHeight: AppSize.minTarget)
        case .stacked:
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text("Total cost")
                    .appText(.body)
                    .foregroundStyle(Color.textPrimaryColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                HStack(spacing: AppSpacing.sm) {
                    Text(currencySymbol)
                        .appText(.body)
                        .foregroundStyle(Color.textMutedColor)
                        .accessibilityHidden(true)
                    costField(alignment: .leading)
                }
                .frame(minHeight: AppSize.minTarget)
            }
        }
    }

    private func costField(alignment: Alignment) -> some View {
        TextField("0.00", text: $input.totalCostText)
            .keyboardType(.decimalPad)
            .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
            .appText(.amount)
            .foregroundStyle(Color.textPrimaryColor)
            .frame(maxWidth: .infinity, alignment: alignment)
            .focused($focusedField, equals: .cost)
            .onChange(of: focusedField) { old, new in
                let wasFocused = old == .cost
                let isFocused = new == .cost
                if wasFocused, !isFocused { onCostFocusLost() }
                if wasFocused != isFocused { onCostFocusChange(isFocused) }
            }
            .accessibilityLabel("Total cost")
            .accessibilityIdentifier("buy.cost")
    }

    /// The inline error under the cost field: an icon and the words in the text colour (never cranberry text).
    private func costError(_ issue: TotalCostIssue) -> some View {
        let words = RecordPurchaseQuickCopy.costErrorText(for: issue)
        return HStack(alignment: .firstTextBaseline, spacing: AppSpacing.sm) {
            Image(systemName: AppIcons.alert)
                .foregroundStyle(Color.textPrimaryColor)
                .accessibilityHidden(true)
            Text(words)
                .appText(.secondary)
                .foregroundStyle(Color.textPrimaryColor)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: .zero)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(words)
        .accessibilityIdentifier("buy.cost.error")
        .onAppear { AccessibilityNotification.Announcement(words).post() }
    }

    private var moreButton: some View {
        Button {
            showsMore.toggle()
        } label: {
            HStack(spacing: AppSpacing.sm) {
                Text(RecordPurchaseQuickCopy.moreDisclosure)
                    .appText(.body)
                    .foregroundStyle(Color.textPrimaryColor)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: AppSpacing.sm)
                Image(systemName: AppIcons.chevron)
                    .foregroundStyle(Color.textMutedColor)
                    .rotationEffect(.degrees(showsMore ? 90 : 0))
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: AppSize.minTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(showsMore ? "Expanded" : "Collapsed")
        .accessibilityIdentifier("buy.more")
    }

    // MARK: - Optional fields

    private var moreFields: some View {
        VStack(spacing: AppSpacing.sm) {
            field(
                "Store name", text: $input.storeName, id: "buy.store", focus: .store,
                limit: RecordPurchaseFormState.storeNameMaximum
            )
            field(
                "Confirmation number", text: $input.confirmationNumber, id: "buy.confirmation", focus: .confirmation,
                limit: RecordPurchaseFormState.confirmationNumberMaximum
            )
            field(
                "Tracking number", text: $input.trackingNumber, id: "buy.tracking", focus: .tracking,
                limit: RecordPurchaseFormState.trackingNumberMaximum
            )
            field(
                "Notes", text: $input.notes, id: "buy.notes", focus: .notes,
                limit: RecordPurchaseFormState.notesMaximum, axis: .vertical
            )
        }
    }

    /// A field that cannot hold more than `limit` characters: typed or pasted text is cut to it.
    private func field(
        _ title: String, text: Binding<String>, id: String, focus: FocusedField, limit: Int, axis: Axis = .horizontal
    ) -> some View {
        let capped = Binding(
            get: { text.wrappedValue },
            set: { text.wrappedValue = RecordPurchaseFormState.capped($0, to: limit) }
        )
        return TextField(title, text: capped, axis: axis)
            .focused($focusedField, equals: focus)
            .appText(.body)
            .foregroundStyle(Color.textPrimaryColor)
            .padding(.horizontal, AppSpacing.md)
            .frame(maxWidth: .infinity, minHeight: AppSize.minTarget, alignment: .leading)
            .background(
                Color.backgroundSecondaryColor,
                in: RoundedRectangle(cornerRadius: AppRadius.cell, style: .continuous)
            )
            .accessibilityIdentifier(id)
    }
}
