//
//  EditItemFormState.swift
//  ChristmasTracker
//
//  FRM1-5 (spec 04 sections 5.2, 5.3, 5.4, 7.2): the pure state behind the Edit item form. It starts on the stored
//  item. The same checks as Add in the same order, then "No changes yet", then "Save changes". Only changed fields
//  are sent; the priority only when the band changes (the stored number is kept while the band is the stored one);
//  clearing a link that had a value sends an empty string; a stored link that no longer passes the rules is not
//  validated while it is unchanged.
//

import Foundation

nonisolated struct EditItemFormState: Equatable, Sendable {

    var name: String
    var description: String
    var url: String
    var imageUrl: String
    var priceText: String
    var quantity: Int
    private(set) var priority: Int

    private let item: ListItem
    private let initialPriceText: String

    init(item: ListItem) {
        self.item = item
        name = item.name
        description = item.description
        url = item.url ?? ""
        imageUrl = item.imageUrl ?? ""
        initialPriceText = item.expectedUnitPrice.map { "\($0)" } ?? ""
        priceText = initialPriceText
        quantity = item.quantityRequested
        priority = item.priority
    }

    var header: ItemFormHeader { ItemFormHeader.edit }

    /// Edit never asks for a purchase price.
    var priceLabel: String { "PRICE, EACH" }

    // MARK: Priority

    var priorityBand: PriorityBand { PriorityBand.band(for: priority) }

    /// Choosing the selected band changes nothing. Going back to the stored band restores the stored number.
    mutating func selectPriority(_ band: PriorityBand) {
        guard band != priorityBand else { return }
        priority = band == PriorityBand.band(for: item.priority) ? item.priority : band.representativeNumber
    }

    // MARK: Checks

    private var draft: ItemFormDraft {
        ItemFormDraft(
            name: name, description: description, url: url, imageUrl: imageUrl, priceText: priceText,
            originalUrl: item.url, originalImageUrl: item.imageUrl
        )
    }

    var actionBar: FormActionBarState {
        FormActionBarState(
            checks: draft.checks(purchasePriceLabel: nil) + [.init("No changes yet", applies: !isDirty)],
            readyLabel: "Save changes",
            busyLabel: "Saving…"
        )
    }

    func error(for field: ItemFormField) -> String? { draft.error(for: field) }

    func shownError(for field: ItemFormField, timing: FormErrorTiming<ItemFormField>) -> String? {
        timing.shows(field) ? error(for: field) : nil
    }

    var firstFieldWithError: ItemFormField? { draft.firstFieldWithError }

    // MARK: Dirty

    /// True when something differs from the stored item. Padding is not a change. An emptied price is not a change
    /// either: the server cannot clear a price, so nothing would be sent.
    var isDirty: Bool {
        trimmed(name) != trimmed(item.name)
            || trimmed(description) != trimmed(item.description)
            || trimmed(url) != trimmed(item.url ?? "")
            || trimmed(imageUrl) != trimmed(item.imageUrl ?? "")
            || priceChanged
            || quantity != item.quantityRequested
            || priority != item.priority
    }

    private var priceChanged: Bool {
        let text = trimmed(priceText)
        if text.isEmpty { return false }
        if let parsed = ItemFormValidation.parsePrice(text) { return parsed != item.expectedUnitPrice }
        return text != trimmed(initialPriceText)
    }

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    // MARK: Request

    /// Only the changed fields, nil while the action bar is dimmed.
    func makeInput() -> UpdateItemInput? {
        guard !actionBar.isDimmed(isBusy: false) else { return nil }
        return ItemFormValidation.makeUpdateInput(
            original: item, name: name, description: description, url: url, imageUrl: imageUrl,
            priceText: priceText, quantity: quantity, priority: priority
        )
    }
}
