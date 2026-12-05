//
//  HeaderSharedPartsTests.swift
//  ChristmasTrackerTests
//
//  LST1-5a: the header background and sentence view moved out of DashboardHeaderView into shared types.
//  The words VoiceOver reads and the chip the Dashboard draws are the same as before the move.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Header shared parts Tests")
struct HeaderSharedPartsTests {

    private let locale = Locale(identifier: "en_US")

    /// The label the Dashboard built before the extraction.
    private func oldLabel(_ sentence: DashboardSentence) -> String {
        var parts = [sentence.headline, sentence.supporting]
        if let chipText = sentence.chipText { parts.append(chipText) }
        return parts.joined(separator: " ")
    }

    private var sentences: [DashboardSentence] {
        [
            DashboardSentence(headline: "All good", supporting: "Keep going.", tone: .none, chipText: nil),
            DashboardSentence(headline: "Close", supporting: "Careful.", tone: .warn, chipText: "Near limit"),
            DashboardSentence(headline: "Over", supporting: "By \(NonBreakingText.joined("$", "5")).", tone: .alert, chipText: "Over budget")
        ]
    }

    @Test("The shared label equals the old Dashboard label for every tone")
    func labelEquality() {
        for sentence in sentences {
            let label = HeaderSentenceLabel.make(
                headline: sentence.headline, supporting: sentence.supporting, chipText: sentence.chipTag?.text
            )
            #expect(label == oldLabel(sentence))
        }
    }

    @Test("The label is the headline, the supporting line and the chip words, joined by spaces")
    func labelShape() {
        #expect(HeaderSentenceLabel.make(headline: "A", supporting: "B", chipText: "C") == "A B C")
        #expect(HeaderSentenceLabel.make(headline: "A", supporting: "B", chipText: nil) == "A B")
    }

    @Test("The Dashboard chip is the warn tag for warn and the alert tag for alert, none without chip words")
    func dashboardChip() {
        #expect(sentences[0].chipTag == nil)
        #expect(sentences[1].chipTag == TagState(text: "Near limit", tone: .warn))
        #expect(sentences[2].chipTag == TagState(text: "Over budget", tone: .alert))
    }

    @Test("The Dashboard sentence icon: no tone is the gift, warning, alert (POLISH1 A5)")
    func dashboardIcons() {
        #expect(sentences[0].iconName == AppIcons.gift)
        #expect(sentences[1].iconName == AppIcons.warning)
        #expect(sentences[2].iconName == AppIcons.alert)
    }

    @Test("DashboardHeaderView uses the shared types and no longer declares private copies")
    func dashboardUsesShared() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source("Features/Dashboard/Components/DashboardHeaderView.swift"))
        let code = ItemSourceScan.codeOnly(source)
        #expect(code.contains("HeaderBackground()"))
        #expect(code.contains("HeaderSentenceView("))
        #expect(!code.contains("struct DashboardHeaderBackground"))
        #expect(!code.contains("struct DashboardSentenceView"))
    }

    @Test("The shared header views use tokens only")
    func sharedViewsUseTokens() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        for path in ["DesignSystem/Components/HeaderBackground.swift", "DesignSystem/Components/HeaderSentenceView.swift"] {
            let source = try #require(tree.source(path))
            let code = ItemSourceScan.codeOnly(source)
            #expect(!code.contains("Color(red"), "\(path)")
            #expect(!code.contains(".font(.system"), "\(path)")
            #expect(!code.contains("lineLimit"), "\(path)")
            #expect(!code.contains("minimumScaleFactor"), "\(path)")
            #expect(!code.contains("systemImage:"), "\(path)")
            #expect(!code.contains("Image(systemName: \""), "\(path)")
            #expect(!code.contains("Color(hex"), "\(path)")
            // Bare numbers in padding and frame arguments, outside the previews (which are sample layouts).
            let production = code.components(separatedBy: "#Preview").first ?? code
            let bareNumber = /\.(padding|frame)\([^)]*\b[0-9]/
            #expect(production.firstMatch(of: bareNumber) == nil, "\(path): bare number in padding or frame")
        }
    }

    @Test("The Dashboard header keeps the dashboard.sentence identifier on the shared sentence view")
    func dashboardSentenceIdentifier() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source("Features/Dashboard/Components/DashboardHeaderView.swift"))
        #expect(source.contains("identifier: \"dashboard.sentence\""))
    }
}
