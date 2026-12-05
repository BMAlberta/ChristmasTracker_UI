//
//  RecordSheetButtonPlacement.swift
//  ChristmasTracker
//
//  POLISH2-1 (R2): where the Record purchase and Cancel buttons of the quick sheet's form step sit. At normal text
//  sizes they are pinned under the scroll content; at accessibility sizes they would cover the focused cost field,
//  so they are the last items of the scroll content instead.
//

import Foundation

enum RecordSheetButtonPlacement: Equatable, Sendable {
    case pinned
    case inScroll

    init(isAccessibilitySize: Bool) {
        self = isAccessibilitySize ? .inScroll : .pinned
    }
}

/// The proxy id of the cost row and its inline error, the target of the sheet's scroll-into-view.
enum RecordSheetScrollAnchor {
    static let cost = "buy.cost.anchor"
}
