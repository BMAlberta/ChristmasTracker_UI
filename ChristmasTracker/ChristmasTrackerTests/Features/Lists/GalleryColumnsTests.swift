//
//  GalleryColumnsTests.swift
//  ChristmasTrackerTests
//
//  LST1-5c / spec 02 section 5.2: the Gallery view has two columns, and one column at the accessibility
//  Dynamic Type sizes.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("Gallery columns Tests")
struct GalleryColumnsTests {

    private let regular: [DynamicTypeSize] = [
        .xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge
    ]
    private let accessibility: [DynamicTypeSize] = [
        .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5
    ]

    @Test("two columns at every regular size")
    func twoColumns() {
        for size in regular {
            #expect(GalleryLayout.columnCount(dynamicTypeSize: size) == 2, "\(size)")
        }
    }

    @Test("one column at every accessibility size")
    func oneColumn() {
        for size in accessibility {
            #expect(GalleryLayout.columnCount(dynamicTypeSize: size) == 1, "\(size)")
        }
    }

    @Test("the rule covers every DynamicTypeSize and follows isAccessibilitySize")
    func coversAll() {
        #expect(Set(regular + accessibility).count == regular.count + accessibility.count)
        for size in DynamicTypeSize.allCases {
            let expected = size.isAccessibilitySize ? 1 : 2
            #expect(GalleryLayout.columnCount(dynamicTypeSize: size) == expected, "\(size)")
        }
    }

    @Test("the grid items match the column count")
    func gridItems() {
        #expect(GalleryLayout.columns(dynamicTypeSize: .large).count == 2)
        #expect(GalleryLayout.columns(dynamicTypeSize: .accessibility3).count == 1)
    }
}
