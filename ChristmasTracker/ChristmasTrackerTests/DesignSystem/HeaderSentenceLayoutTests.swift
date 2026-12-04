//
//  HeaderSentenceLayoutTests.swift
//  ChristmasTrackerTests
//
//  LST1-5d: at accessibility Dynamic Type sizes the sentence icon stacks above the words, so a long word is
//  not broken mid-word. Below them the layout is the old icon-beside-words one.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("Header sentence layout Tests")
struct HeaderSentenceLayoutTests {

    @Test("The icon stacks above the words at accessibility sizes only")
    func layoutRule() {
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(!HeaderSentenceLayout.stacksIcon(dynamicTypeSize: size), "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            #expect(HeaderSentenceLayout.stacksIcon(dynamicTypeSize: size), "\(size)")
        }
    }

    @Test("The view uses the rule and keeps one element with the identifier")
    func viewUsesRule() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("ChristmasTracker/DesignSystem/Components/HeaderSentenceView.swift")
        let text = try String(contentsOf: file, encoding: .utf8)
        #expect(text.contains("HeaderSentenceLayout.stacksIcon"))
        #expect(text.contains(".accessibilityElement(children: .ignore)"))
        #expect(text.contains(".accessibilityIdentifier(identifier)"))
    }
}
