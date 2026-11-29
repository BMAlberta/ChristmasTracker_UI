//
//  AccessibilityID.swift
//  ChristmasTracker
//
//  UT1b: the only allowed way to build an accessibility identifier from a data id.
//  Convention: `<screen>.<element>` for the base (a string literal), the data id appended after a dot.
//  Never build an identifier from display text.
//

import Foundation

nonisolated enum AccessibilityID {

    /// `base` and `id` joined by a dot, both unchanged.
    static func make(_ base: String, id: String) -> String {
        base + "." + id
    }
}
