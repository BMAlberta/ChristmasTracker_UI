//
//  TagBorderTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-4 (B11, design language 5.5): the neutral chip (Archived) has the secondary background, a 1pt line
//  border and `text` words, so it does not wash out in light mode. The quiet tone (Viewer, Co-owner, Shared with
//  N) and the tinted tones (calm, warn, alert) have no border.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("Tag border Tests")
struct TagBorderTests {

    @Test("The neutral tone has the line token as its border, in both modes")
    func neutralBorder() throws {
        let border = try #require(TagTone.neutral.borderPair)
        for mode in ThemeMode.allCases {
            #expect(border.rgb(mode) == ThemeTokenTable.rgb(.border, mode), "\(ThemeTestSupport.modeName(mode))")
        }
    }

    @Test("Quiet and the tinted tones have no border (design language 5.5 names Neutral and Archived only)",
          arguments: [TagTone.quiet, .calm, .warn, .alert])
    func tintedHaveNone(tone: TagTone) {
        #expect(tone.borderPair == nil)
    }

    @Test("Neutral and quiet keep the secondary background and the text colour for words", arguments: [TagTone.neutral, .quiet])
    func fillAndWords(tone: TagTone) {
        for mode in ThemeMode.allCases {
            #expect(tone.fillPair.rgb(mode) == ThemeTokenTable.rgb(.backgroundSecondary, mode))
            #expect(tone.labelPair.rgb(mode) == ThemeTokenTable.rgb(.textPrimary, mode))
        }
    }

    @Test("The border is 1pt, the card border token")
    func width() {
        #expect(TagTone.borderWidth == 1)
        #expect(TagTone.borderWidth == AppCardStyle.borderWidth)
    }

    @Test("Archived is a neutral tag")
    func archivedIsNeutral() {
        #expect(TagState.archived.tone == .neutral)
        #expect(TagState.archived.tone.borderPair != nil)
    }

    @Test("Tag.swift strokes the tone's border from the tokens, not a raw colour or width")
    func tagSourceDrawsTheBorder() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let code = ItemSourceScan.codeOnly(try #require(tree.source("DesignSystem/Components/Tag.swift")))
        #expect(code.contains("tone.borderColor"))
        #expect(code.contains("TagTone.borderWidth"))
    }
}
