//
//  PrimaryButtonSizingTests.swift
//  ChristmasTrackerTests
//
//  POLISH5-3 (R11): at accessibility Dynamic Type sizes the primary button grows with its label: at least 14pt
//  above and below the text, the normal minimum height, the label centred line by line. Normal sizes are
//  unchanged (no extra padding).
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@Suite("Primary button sizing")
struct PrimaryButtonSizingTests {

    @Test("At accessibility sizes the padding above and below the text is at least 14pt")
    func largeTextPadding() {
        let rule = PrimaryButtonSizing.rule(isAccessibilitySize: true)
        #expect(rule.verticalPadding >= 14)
        #expect(rule.verticalPadding == PrimaryButtonLabelTable.largeTextVerticalPadding)
    }

    @Test("At normal sizes there is no extra vertical padding")
    func normalPadding() {
        #expect(PrimaryButtonSizing.rule(isAccessibilitySize: false).verticalPadding == 0)
    }

    @Test("The minimum height is the normal one at every size")
    func minimumHeight() {
        for large in [false, true] {
            #expect(PrimaryButtonSizing.rule(isAccessibilitySize: large).minimumHeight == PrimaryButtonLabelTable.minimumHeight)
        }
    }

    @Test("The label is centred line by line at every size")
    func centred() {
        for large in [false, true] {
            #expect(PrimaryButtonSizing.rule(isAccessibilitySize: large).centersLines)
        }
    }
}
