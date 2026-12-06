//
//  MembersRowLayoutTests.swift
//  ChristmasTrackerTests
//
//  POLISH5-1 (F1): the stack-or-inline decision of a Members sheet row. At normal sizes the row is one line (avatar,
//  name and role, an icon-only Remove). At accessibility sizes it stacks: the person on top at full width and Remove
//  as a full-width text button below, so a name never breaks mid-word.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("Members row layout Tests")
struct MembersRowLayoutTests {

    @Test("Normal Dynamic Type sizes keep the row inline with an icon-only Remove")
    func normalSizesStayInline() {
        let layout = MembersRowLayout(isAccessibilitySize: false)
        #expect(layout == .inline)
        #expect(!layout.isStacked)
        #expect(!layout.removeShowsTitle)
    }

    @Test("Accessibility sizes stack the row and give Remove its words")
    func accessibilitySizesStack() {
        let layout = MembersRowLayout(isAccessibilitySize: true)
        #expect(layout == .stacked)
        #expect(layout.isStacked)
        #expect(layout.removeShowsTitle)
    }

    @Test("Every Dynamic Type size picks stacked exactly when it is an accessibility size")
    func followsTheSystemSizeClassification() {
        let sizes: [DynamicTypeSize] = [
            .xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge,
            .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5
        ]
        for size in sizes {
            let layout = MembersRowLayout(isAccessibilitySize: size.isAccessibilitySize)
            #expect(layout.isStacked == size.isAccessibilitySize, "\(size)")
        }
    }
}
