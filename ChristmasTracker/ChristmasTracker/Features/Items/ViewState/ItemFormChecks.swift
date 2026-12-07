//
//  ItemFormChecks.swift
//  ChristmasTracker
//
//  FRM1-5 (spec 04 sections 5.2, 7.2, 8): the checks the Add item and Edit item forms share. `ItemFormField` is the
//  form order of the fields that can show an error. `ItemFormDraft` holds the text of those fields and answers which
//  error each one has (whatever the timing), the action bar checks in the order of 7.2, and the first field to focus.
//  The limits come from `ItemFormValidation`; on Edit an unchanged stored link or image link is not validated
//  (decision 17). Pure: no SwiftUI, nothing is logged.
//

import Foundation

nonisolated enum ItemFormField: Hashable, Sendable, CaseIterable {
    case name
    case description
    case url
    case imageUrl
    case price
}

nonisolated enum ItemFormErrorCopy {
    static let nameEmpty = "Add a name for the item."
    static let nameTooLong = "Names can be up to 200 characters."
    static let descriptionEmpty = "Add a short description so people know what to look for."
    static let descriptionTooLong = "Descriptions can be up to 2000 characters."
    /// Shown on the price field while "I already bought this" is on and there is no usable price.
    static let priceRequired = "Enter what you paid so the purchase can be recorded."
}

nonisolated struct ItemFormDraft: Equatable, Sendable {
    static let nameLimit = 200
    static let descriptionLimit = 2000

    var name: String
    var description: String
    var url: String
    var imageUrl: String
    var priceText: String
    /// The stored values on Edit (nil on Add), so an unchanged legacy value shows no error.
    var originalUrl: String?
    var originalImageUrl: String?
    /// True while a purchase is requested and the price must give a total.
    var priceIsRequired = false
    /// True when a purchase is requested and its price has a usable total.
    var hasUsablePurchasePrice = true

    // MARK: Problems

    enum TextProblem: Equatable, Sendable {
        case empty
        case tooLong
    }

    var nameProblem: TextProblem? { Self.problem(name, limit: Self.nameLimit) }
    var descriptionProblem: TextProblem? { Self.problem(description, limit: Self.descriptionLimit) }

    private var validity: ItemFormValidity {
        ItemFormValidation.validate(
            name: name, description: description, url: url, imageUrl: imageUrl,
            priceText: priceText, quantity: 1, priority: 1,
            originalUrl: originalUrl, originalImageUrl: originalImageUrl
        )
    }

    var linkIsInvalid: Bool { validity.urlInvalid || validity.imageUrlInvalid }
    var priceIsInvalid: Bool { validity.priceInvalid }
    private var priceIsEmpty: Bool { priceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    /// A purchase is requested and the price is missing, or is a valid amount that gives no total (zero, too big).
    var purchasePriceIsMissing: Bool { priceIsRequired && !priceIsInvalid && (priceIsEmpty || !hasUsablePurchasePrice) }
    var hasTooLongText: Bool { nameProblem == .tooLong || descriptionProblem == .tooLong }

    // MARK: Errors

    func error(for field: ItemFormField) -> String? {
        switch field {
        case .name:
            switch nameProblem {
            case .empty: ItemFormErrorCopy.nameEmpty
            case .tooLong: ItemFormErrorCopy.nameTooLong
            case nil: nil
            }
        case .description:
            switch descriptionProblem {
            case .empty: ItemFormErrorCopy.descriptionEmpty
            case .tooLong: ItemFormErrorCopy.descriptionTooLong
            case nil: nil
            }
        case .url:
            validity.urlInvalid ? ItemFormCopy.invalidUrl : nil
        case .imageUrl:
            validity.imageUrlInvalid ? ItemFormCopy.invalidImageUrl : nil
        case .price:
            priceError
        }
    }

    private var priceError: String? {
        if priceIsInvalid { return ItemError.invalidPrice.userMessage }
        return purchasePriceIsMissing ? ItemFormErrorCopy.priceRequired : nil
    }

    /// The first field in form order with an error, the one that takes focus after a tap on the dimmed button.
    var firstFieldWithError: ItemFormField? {
        ItemFormField.allCases.first { error(for: $0) != nil }
    }

    // MARK: Action bar checks (7.2)

    /// The checks both forms share, in the order of 7.2. `purchasePriceLabel` is the Add item label for a purchase
    /// whose price is missing; Edit passes nil.
    func checks(purchasePriceLabel: String?) -> [FormActionBarState.Check] {
        var checks: [FormActionBarState.Check] = [
            .init("Add a name", applies: nameProblem == .empty),
            .init("Add a description", applies: descriptionProblem == .empty),
            .init("Fix the link", applies: linkIsInvalid),
            .init("Fix the price", applies: priceIsInvalid)
        ]
        if let purchasePriceLabel {
            checks.append(.init(purchasePriceLabel, applies: purchasePriceIsMissing))
        }
        checks.append(.init("Shorten the text", applies: hasTooLongText))
        return checks
    }

    private static func problem(_ text: String, limit: Int) -> TextProblem? {
        let count = text.trimmingCharacters(in: .whitespacesAndNewlines).count
        if count < 1 { return .empty }
        return count > limit ? .tooLong : nil
    }
}
