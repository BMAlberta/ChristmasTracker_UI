//
//  FullErrorStateLayoutTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-1 (A3, A4): the layout tokens and the pure metrics behind the shared full-error state.
//  The card sits about 40 percent from the top of the content area (its centre, not the
//  mathematical middle), Retry is 48 points tall and as wide as its label plus 24 points on
//  each side, and the scrolling fallback leaves room for the tab bar.
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@MainActor
@Suite("FullErrorState layout Tests")
struct FullErrorStateLayoutTests {

    // MARK: Tokens

    @Test("Retry is 48 points tall and has 24 points beside the label")
    func retryTokens() {
        #expect(AppSize.fullErrorRetryHeight == 48)
        #expect(AppSize.fullErrorRetrySidePadding == 24)
    }

    @Test("The optical centre is 40 percent from the top")
    func opticalCenterToken() {
        #expect(AppSize.fullErrorOpticalCenter == 0.4)
    }

    @Test("The bottom inset is taller than a tab bar (49 points) so Retry clears it when scrolled")
    func bottomInsetClearsTheTabBar() {
        #expect(AppSize.fullErrorBottomInset >= 49)
    }

    @Test("The extra padding on the label, on top of the button style's own, makes 24 points a side")
    func retryExtraPaddingMakesTwentyFour() {
        let extra = FullErrorStateMetrics.retryExtraHorizontalPadding
        #expect(extra >= 0)
        #expect(AppSpacing.lg + extra == AppSize.fullErrorRetrySidePadding)
    }

    // MARK: Optical centring

    @Test("The card's centre sits at 40 percent of the content height")
    func centreAtForty() {
        let top = FullErrorStateMetrics.topOffset(containerHeight: 1000, contentHeight: 200)
        #expect(top == 300)
        #expect(top + 200 / 2 == 400)
    }

    @Test("The card is above the mathematical centre")
    func aboveMiddle() {
        let top = FullErrorStateMetrics.topOffset(containerHeight: 800, contentHeight: 300)
        #expect(top < (800 - 300) / 2)
    }

    @Test("A card as tall as the area, or taller, starts at the top")
    func tallCardStartsAtTop() {
        #expect(FullErrorStateMetrics.topOffset(containerHeight: 600, contentHeight: 600) == 0)
        #expect(FullErrorStateMetrics.topOffset(containerHeight: 500, contentHeight: 900) == 0)
    }

    @Test("A card that would centre too high starts at the top, never above it")
    func neverNegative() {
        // 40 percent of 300 is 120; half of a 280 card is 140, so the raw top would be -20.
        #expect(FullErrorStateMetrics.topOffset(containerHeight: 300, contentHeight: 280) == 0)
    }

    @Test("The card never runs past the bottom")
    func neverPastTheBottom() {
        let top = FullErrorStateMetrics.topOffset(containerHeight: 1000, contentHeight: 900)
        #expect(top + 900 <= 1000)
    }
}
