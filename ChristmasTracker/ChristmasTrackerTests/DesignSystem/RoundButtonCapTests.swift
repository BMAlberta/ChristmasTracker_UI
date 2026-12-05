//
//  RoundButtonCapTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-4 (B4, spec 02 section 15 item 5): the round buttons (nav circle, Buy) scale with Dynamic Type but
//  stop at 56pt. The clamp is a pure function so it is tested without a view.
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@Suite("Round button cap Tests")
struct RoundButtonCapTests {

    @Test("The cap token is 56 and sits above the 44pt minimum target")
    func capToken() {
        #expect(AppSize.roundButtonMax == 56)
        #expect(AppSize.roundButtonMax > AppSize.minTarget)
    }

    @Test("A scaled size below the cap is kept", arguments: [44.0, 48.0, 55.5, 56.0])
    func belowCapKept(scaled: Double) {
        #expect(AppSize.roundButtonSize(scaled: CGFloat(scaled)) == CGFloat(scaled))
    }

    @Test("A scaled size above the cap is held at 56", arguments: [56.5, 60.0, 88.0, 132.0])
    func aboveCapClamped(scaled: Double) {
        #expect(AppSize.roundButtonSize(scaled: CGFloat(scaled)) == 56)
    }

    @Test("Both round buttons clamp their scaled size with the shared helper")
    func buttonsUseTheHelper() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        for path in ["DesignSystem/Components/CircleIconButton.swift", "Features/Lists/Components/ListItemBuyButton.swift"] {
            let source = try #require(tree.source(path), "\(path) is missing")
            let code = ItemSourceScan.codeOnly(source)
            #expect(code.contains("AppSize.roundButtonSize(scaled:"), "\(path)")
            #expect(code.contains("@ScaledMetric"), "\(path) still scales with Dynamic Type")
        }
    }
}
