//
//  RecordSheetCostRowPlacement.swift
//  ChristmasTracker
//
//  POLISH3-2 (R8): how the Total cost row of the quick sheet's form is laid out. At normal text sizes the label,
//  the currency prefix and the field share one line; at accessibility sizes the label sits on its own line above a
//  full-width field so a seven-digit amount is fully visible.
//

import Foundation

enum RecordSheetCostRowPlacement: Equatable, Sendable {
    case inline
    case stacked

    init(isAccessibilitySize: Bool) {
        self = isAccessibilitySize ? .stacked : .inline
    }
}
