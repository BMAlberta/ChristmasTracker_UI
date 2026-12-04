//
//  GalleryLayout.swift
//  ChristmasTracker
//
//  LST1-5c / spec 02 section 5.2: the Gallery view is two columns, and one column at the accessibility
//  Dynamic Type sizes. A pure rule, so it is tested without a view.
//

import SwiftUI

enum GalleryLayout {
    private static let regularColumnCount = 2
    private static let accessibilityColumnCount = 1

    static func columnCount(dynamicTypeSize: DynamicTypeSize) -> Int {
        dynamicTypeSize.isAccessibilitySize ? accessibilityColumnCount : regularColumnCount
    }

    /// The grid columns for a `LazyVGrid`.
    static func columns(dynamicTypeSize: DynamicTypeSize) -> [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: AppSpacing.md, alignment: .top),
            count: columnCount(dynamicTypeSize: dynamicTypeSize)
        )
    }
}
