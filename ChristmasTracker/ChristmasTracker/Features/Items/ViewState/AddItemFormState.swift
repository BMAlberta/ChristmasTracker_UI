//
//  AddItemFormState.swift
//  ChristmasTracker
//
//  FRM1-5 (spec 04 sections 5, 6, 7.2, 8): the pure state behind the Add item form. The action bar labels in the
//  order of section 7.2, the field errors (and when they may show, through `FormErrorTiming`), the first field to
//  focus after a tap on the dimmed button, the dirty rule for the discard prompt, the create request (it has no
//  offList field: the server derives that) and "I already bought this" (shown only when
//  `OffListPurchaseOption.isToggleShown`; the price becomes required; the Record purchase sheet is prefilled after
//  the item exists).
//

import Foundation

nonisolated struct AddItemFormState: Equatable, Sendable {

    static let defaultPriority = 5

    var name = ""
    var description = ""
    var url = ""
    var imageUrl = ""
    var priceText = ""
    var quantity = 1
    private(set) var priority = AddItemFormState.defaultPriority
    /// On from the start; it only counts while the switch is shown.
    var wantsPurchase = true

    private let capabilities: ListCapabilities
    private let recipientName: String
    private let locale: Locale

    init(capabilities: ListCapabilities, recipientName: String, locale: Locale = .current) {
        self.capabilities = capabilities
        self.recipientName = recipientName
        self.locale = locale
    }

    // MARK: Header

    var header: ItemFormHeader { ItemFormHeader.add(capabilities: capabilities, recipientName: recipientName) }

    // MARK: Priority

    var priorityBand: PriorityBand { PriorityBand.band(for: priority) }

    /// Choosing the band that is already selected changes nothing.
    mutating func selectPriority(_ band: PriorityBand) {
        guard band != priorityBand else { return }
        priority = band.representativeNumber
    }

    // MARK: Purchase

    private var option: OffListPurchaseOption {
        OffListPurchaseOption(
            capabilities: capabilities, mode: .add, wantsPurchase: wantsPurchase,
            priceText: priceText, quantity: quantity, locale: locale
        )
    }

    var isPurchaseToggleShown: Bool { option.isToggleShown }
    var isPurchaseRequested: Bool { option.isPurchaseRequested }
    var priceLabel: String { isPurchaseRequested ? "PRICE PAID, EACH" : "PRICE, EACH" }

    /// The line under the PURCHASE card; nil unless a purchase is requested.
    var purchaseSummary: String? {
        guard isPurchaseRequested else { return nil }
        guard let totalCents = option.totalCents, let totalText = option.totalText else {
            return "Enter the price to record the purchase."
        }
        let unit = Self.moneyText(cents: totalCents / quantity, separator: locale.decimalSeparator ?? ".")
        return "Records " + String(quantity) + " × $" + unit + ", $" + totalText + " in total."
    }

    /// What the Record purchase sheet is prefilled with, nil when no sheet follows.
    var purchaseStartingInput: RecordPurchaseFormInput? { option.startingInput }

    private static func moneyText(cents: Int, separator: String) -> String {
        let fraction = cents % 100
        return String(cents / 100) + separator + (fraction < 10 ? "0" : "") + String(fraction)
    }

    // MARK: Checks

    private var draft: ItemFormDraft {
        ItemFormDraft(
            name: name, description: description, url: url, imageUrl: imageUrl, priceText: priceText,
            priceIsRequired: isPurchaseRequested, hasUsablePurchasePrice: option.totalCents != nil
        )
    }

    private var readyLabel: String {
        if isPurchaseRequested { return "Add and record purchase" }
        return ItemPermissions(capabilities: capabilities).showsOffListNotice ? "Add surprise gift" : "Add item"
    }

    var actionBar: FormActionBarState {
        FormActionBarState(
            checks: draft.checks(purchasePriceLabel: "Enter the price you paid"),
            readyLabel: readyLabel,
            busyLabel: "Adding item…"
        )
    }

    // MARK: Errors

    func error(for field: ItemFormField) -> String? { draft.error(for: field) }

    func shownError(for field: ItemFormField, timing: FormErrorTiming<ItemFormField>) -> String? {
        timing.shows(field) ? error(for: field) : nil
    }

    var firstFieldWithError: ItemFormField? { draft.firstFieldWithError }

    // MARK: Dirty (7.4)

    var isDirty: Bool {
        !name.isEmpty || !description.isEmpty || !url.isEmpty || !imageUrl.isEmpty || !priceText.isEmpty
            || quantity != 1 || priority != Self.defaultPriority
    }

    // MARK: Request

    /// The create request, nil while the action bar is dimmed. No offList field.
    func makeInput() -> CreateItemInput? {
        guard !actionBar.isDimmed(isBusy: false) else { return nil }
        return ItemFormValidation.makeCreateInput(
            name: name, description: description, url: url, imageUrl: imageUrl,
            priceText: priceText, quantity: quantity, priority: priority
        )
    }
}
