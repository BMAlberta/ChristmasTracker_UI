//
//  RecordPurchaseQuickCopy.swift
//  ChristmasTracker
//
//  LST1-8: the pure words of the record-purchase quick sheet (spec 02 section 8). Money goes through
//  MoneyText with the currency code and locale handed in. Display strings join a money pair with a
//  non-breaking space; `NonBreakingText.spoken` gives the plain form for VoiceOver.
//

import Foundation

nonisolated enum RecordPurchaseQuickCopy {

    static let title = "Record purchase"
    static let moreDisclosure = "Store, order number and notes"
    /// The toast after a recorded purchase (success only; an error never uses a toast).
    static let toastMessage = "Purchase recorded"

    /// The primary button: the cost words until the cost is a positive amount.
    static func primaryTitle(canRecord: Bool) -> String {
        canRecord ? "Record purchase" : "Enter the total cost"
    }

    /// The inline error under the cost field (POLISH1-5, B3). The label of the button does not change with it.
    static func costErrorText(for issue: TotalCostIssue) -> String {
        switch issue {
        case .unreadable: "Enter an amount like 24.99"
        case .tooLarge: "Enter an amount under $1,000,000"
        }
    }

    /// The symbol in front of the cost field: the symbol of `currencyCode` in `locale`, the same pair the
    /// amounts of the sheet are formatted with. Never the device's own currency.
    static func currencyPrefix(currencyCode: String, locale: Locale) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = locale
        formatter.currencyCode = currencyCode
        return formatter.currencySymbol ?? currencyCode
    }

    /// "Expected $P" with a known price, else "Wanted n · k still open".
    static func itemSummary(item: ListItem, currencyCode: String, locale: Locale) -> String {
        if let price = item.expectedUnitPrice {
            return NonBreakingText.joined("Expected", MoneyText.currency(price, code: currencyCode, locale: locale))
        }
        return "Wanted \(item.quantityRequested) · \(openCount(item: item)) still open"
    }

    /// What is still open: the server's remaining count, else requested minus purchased. Never below zero.
    static func openCount(item: ListItem) -> Int {
        if let remaining = item.quantityRemaining { return max(0, remaining) }
        let purchased = item.quantityPurchased ?? item.totalQuantityPurchased ?? 0
        return max(0, item.quantityRequested - purchased)
    }

    /// The inline note for a quantity above what is still open. It never blocks recording, and never
    /// prints a zero count: with nothing open it says so without a number.
    static func overPurchaseNote(quantity: Int, item: ListItem) -> String? {
        let open = openCount(item: item)
        guard quantity > open else { return nil }
        guard open > 0 else {
            return "That's more than what's still open. You can still record it."
        }
        return "That's more than the \(open) still open. You can still record it."
    }
}
