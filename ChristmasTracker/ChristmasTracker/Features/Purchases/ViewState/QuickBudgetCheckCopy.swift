//
//  QuickBudgetCheckCopy.swift
//  ChristmasTracker
//
//  LST1-8: the words of the quick sheet's "Check your budget" step. One block per warning the server
//  returned, in the order given (recipient level first, then total). The numbers are the warning's own:
//  nothing is computed here beyond formatting. Money pairs carry a non-breaking space in the display
//  strings; `NonBreakingText.spoken` gives the plain form. No token, no email.
//

import Foundation

nonisolated struct QuickBudgetCheckCopy: Equatable, Sendable {

    struct Block: Equatable, Sendable {
        let headline: String
        let detail: String
    }

    let title = "Check your budget"
    let blocks: [Block]
    let confirmTitle = "Record anyway"
    let changeTitle = "Change the amount"

    /// The accessibility hint of "Record anyway" for a recipient-level warning (POLISH1-5, B2).
    static func confirmHint(
        overBy overage: Decimal, recipientName: String, currencyCode: String = "USD",
        locale: Locale = Locale(identifier: "en_US")
    ) -> String {
        let over = MoneyText.currency(overage, code: currencyCode, locale: locale)
        return "This puts you \(over)\(NonBreakingText.space)over budget for \(recipientName)."
    }

    /// The hint for a total-level warning.
    static func confirmHint(
        overTotalBy overage: Decimal, currencyCode: String = "USD", locale: Locale = Locale(identifier: "en_US")
    ) -> String {
        let over = MoneyText.currency(overage, code: currencyCode, locale: locale)
        return "This puts you \(over)\(NonBreakingText.space)over your total budget."
    }

    init(warnings: [BudgetWarning], recipientName: String, currencyCode: String, locale: Locale) {
        func money(_ amount: Decimal) -> String {
            MoneyText.currency(amount, code: currencyCode, locale: locale)
        }
        let joiner = NonBreakingText.space
        blocks = warnings.map { warning in
            let over = money(warning.overage)
            let headline: String
            switch warning.level {
            case .recipient:
                let ownName = warning.recipientName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let name = ownName.isEmpty ? recipientName : ownName
                headline = "This puts you \(over)\(joiner)over budget for \(name)"
            case .total:
                headline = "This puts you \(over)\(joiner)over your total budget"
            }
            let detail = "The limit is\(joiner)\(money(warning.budgetLimit)). "
                + "You've spent\(joiner)\(money(warning.currentSpent)) so far and "
                + "this purchase is\(joiner)\(money(warning.purchaseAmount))."
            return Block(headline: headline, detail: detail)
        }
    }
}
