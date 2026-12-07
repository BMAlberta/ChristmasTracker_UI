//
//  ItemFormFields.swift
//  ChristmasTracker
//
//  The ITEM and DETAILS cards shared by the Add and Edit screens (FRM1-5, spec 04 sections 5.1 and 5.2). There is no
//  offList control anywhere: the server derives the item type from the caller. ITEM holds the name, the description
//  (with a character count when under 300 are left), and the link rows (`ItemLinksSection`). DETAILS holds the price
//  (the "$" sits outside the field, decimal pad), the quantity stepper and the priority control. Errors arrive
//  already timed by the form (`FormErrorTiming`); the form owns the focus.
//

import SwiftUI

/// A field's accessibility value: its text, then the error when one shows (spec 04 section 8).
nonisolated enum ItemFormFieldValue {
    static func make(_ text: String, error: String?) -> String {
        guard let error else { return text }
        return text.isEmpty ? error : text + ". " + error
    }
}

struct ItemFormFields: View {
    @Binding var name: String
    @Binding var description: String
    @Binding var url: String
    @Binding var imageUrl: String
    @Binding var priceText: String
    @Binding var quantity: Int
    @Binding var isImageLinkOpen: Bool
    let priority: Int
    let priceLabel: String
    let imageFill: ItemImageFillModel
    /// "item.add" or "item.edit".
    let idPrefix: String
    /// The error to show for a field now (after its timing), or nil.
    let shownError: (ItemFormField) -> String?
    let focus: FocusState<ItemFormField?>.Binding
    let onEdited: (ItemFormField) -> Void
    let onSelectBand: (PriorityBand) -> Void

    /// The count shows once fewer than this many characters are left.
    private static let countThreshold = 300
    private static let descriptionLimit = ItemFormDraft.descriptionLimit

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            FormGroupLabel(title: "Item", iconName: AppIcons.gift)
            itemCard
            FormGroupLabel(title: "Details", iconName: AppIcons.edit)
            detailsCard
        }
    }

    // MARK: ITEM

    private var itemCard: some View {
        FormCard {
            FormFieldRow(label: "Name", errorMessage: shownError(.name), isFocused: focus.wrappedValue == .name) {
                TextField("Item Name", text: edited($name, .name))
                    .autocorrectionDisabled()
                    .focused(focus, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focus.wrappedValue = .description }
                    .accessibilityLabel("Name")
                    .accessibilityValue(ItemFormFieldValue.make(name, error: shownError(.name)))
                    .accessibilityIdentifier(idPrefix + ".nameField")
            }
            FormRowSeparator()
            descriptionRow
            FormRowSeparator()
            ItemLinksSection(
                url: $url, imageUrl: $imageUrl, isImageLinkOpen: $isImageLinkOpen, imageFill: imageFill,
                idPrefix: idPrefix, urlError: shownError(.url), imageUrlError: shownError(.imageUrl),
                focus: focus, onEdited: onEdited
            )
        }
    }

    private var descriptionRow: some View {
        let error = shownError(.description)
        let left = Self.descriptionLimit - description.count
        return FormFieldRow(label: "Description", errorMessage: error, isFocused: focus.wrappedValue == .description) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                TextField("Description", text: edited($description, .description), axis: .vertical)
                    .lineLimit(3...6)
                    .focused(focus, equals: .description)
                    .accessibilityLabel("Description")
                    .accessibilityValue(ItemFormFieldValue.make(description, error: error))
                    .accessibilityIdentifier(idPrefix + ".descriptionField")
                if left < Self.countThreshold {
                    Text(String(left) + " characters left")
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                }
            }
        }
    }

    // MARK: DETAILS

    private var detailsCard: some View {
        let error = shownError(.price)
        return FormCard {
            FormFieldRow(label: priceLabel, errorMessage: error, isFocused: focus.wrappedValue == .price) {
                HStack(spacing: AppSpacing.xs) {
                    Text("$")
                        .foregroundStyle(Color.textMutedColor)
                        .accessibilityHidden(true)
                    TextField("Price (optional)", text: edited($priceText, .price))
                        .keyboardType(.decimalPad)
                        .focused(focus, equals: .price)
                        .accessibilityLabel(priceLabel.localizedCapitalized)
                        .accessibilityValue(ItemFormFieldValue.make(priceText, error: error))
                        .accessibilityIdentifier(idPrefix + ".priceField")
                }
            }
            FormRowSeparator()
            Stepper("Quantity: \(quantity)", value: $quantity, in: 1...999)
                .appText(.body)
                .foregroundStyle(Color.textPrimaryColor)
                .padding(.horizontal, AppSpacing.lg)
                .padding(.vertical, AppSpacing.sm)
                .frame(minHeight: FormMetrics.fieldRowMinHeight)
                .accessibilityIdentifier(idPrefix + ".quantity")
            FormRowSeparator()
            FormFieldRow(label: "Priority") {
                ItemPriorityControl(priority: priority, onSelect: onSelectBand)
            }
        }
    }

    /// A text binding that tells the form's error timing the field was edited.
    private func edited(_ text: Binding<String>, _ field: ItemFormField) -> Binding<String> {
        Binding(get: { text.wrappedValue }, set: { text.wrappedValue = $0; onEdited(field) })
    }
}
