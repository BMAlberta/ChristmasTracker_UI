//
//  PrimaryButtonDimmedTests.swift
//  ChristmasTrackerTests
//
//  POLISH3-3 (R9): the dimmed primary button dims only its fill. The label keeps at least 4.5:1 against the
//  effective (blended) dimmed fill in both modes, over both surfaces the button can sit on.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Primary button dimmed Tests")
struct PrimaryButtonDimmedTests {

    private func dimmedFill(_ mode: ThemeMode, over background: ThemeToken) -> ThemeRGB {
        ThemeBlend.blend(
            ThemeTokenTable.rgb(.primary, mode),
            over: ThemeTokenTable.rgb(background, mode),
            opacity: PrimaryButtonDimTable.fillOpacity(mode: mode)
        )
    }

    @Test("R9: the label is at least 4.5:1 on the dimmed fill, light and dark, over the page and the surface",
          arguments: ThemeMode.allCases)
    func labelContrast(mode: ThemeMode) {
        let label = ThemeStatusLabelTable.rgb(PrimaryButtonLabelTable.label(mode: mode), mode)
        for background in [ThemeToken.backgroundPrimary, .surface] {
            let ratio = ThemeContrast.ratio(label, dimmedFill(mode, over: background))
            #expect(ratio >= 4.5, "\(mode) over \(background): \(ratio)")
        }
    }

    @Test("R9: the fill is still visibly dimmed (less opaque than the normal fill)")
    func stillDimmed() {
        for mode in ThemeMode.allCases {
            #expect(PrimaryButtonDimTable.fillOpacity(mode: mode) < 1.0)
        }
    }

    @Test("R9: the style dims the fill only, not the label, and the button stays tappable")
    func styleDimsFillOnly() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(
            try #require(tree.source("DesignSystem/Components/AppButtonStyles.swift")))
        #expect(source.contains("PrimaryButtonDimTable.fillOpacity"))
        #expect(!source.contains(".opacity(isEnabled && !dimmed"), "the whole button (label too) is still dimmed")
        #expect(!source.contains("allowsHitTesting"))
    }
}
