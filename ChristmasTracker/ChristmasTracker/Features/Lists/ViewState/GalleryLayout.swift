//
//  GalleryLayout.swift
//  ChristmasTracker
//
//  LST1-5c / spec 02 section 5.2: the Gallery view is two columns, and one column at the accessibility
//  Dynamic Type sizes. A pure rule, so it is tested without a view.
//

import SwiftUI

/// One row of Gallery cards. Its id is its first card's id.
struct GalleryRow<Element: Identifiable>: Identifiable {
    let id: Element.ID
    let items: [Element]
    /// Slots left empty in the last row.
    let emptySlots: Int
}

enum GalleryLayout {
    private static let regularColumnCount = 2
    private static let accessibilityColumnCount = 1

    static func columnCount(dynamicTypeSize: DynamicTypeSize) -> Int {
        dynamicTypeSize.isAccessibilitySize ? accessibilityColumnCount : regularColumnCount
    }

    /// The cards chunked into rows of `columnCount`. Each row is drawn as one HStack whose cards fill the row's
    /// height, so the cards of a row share the height of the tallest (POLISH1-4, B6). The last row is padded
    /// with `emptySlots` so its cards keep the column width.
    static func rows<Element: Identifiable>(of elements: [Element], columnCount: Int) -> [GalleryRow<Element>] {
        let size = max(columnCount, 1)
        return stride(from: 0, to: elements.count, by: size).compactMap { start in
            let items = Array(elements[start..<min(start + size, elements.count)])
            return items.first.map { GalleryRow(id: $0.id, items: items, emptySlots: size - items.count) }
        }
    }

    /// The grid columns for a `LazyVGrid`.
    static func columns(dynamicTypeSize: DynamicTypeSize) -> [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: AppSpacing.md, alignment: .top),
            count: columnCount(dynamicTypeSize: dynamicTypeSize)
        )
    }
}
