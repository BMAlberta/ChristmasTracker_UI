//
//  SheetFitDetentsTests.swift
//  ChristmasTrackerTests
//
//  POLISH5-1 (F4): the detent choice of the fit-content sheets (List actions, Members, Edit list). At normal sizes
//  the sheet is as tall as its measured content (plus the chrome the measurement cannot see); before the first
//  measurement and at accessibility sizes (the content scrolls) it keeps the medium and large detents.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("Sheet fit detents Tests")
struct SheetFitDetentsTests {

    @Test("A measured height at a normal size gives exactly that height")
    func measuredHeightFits() {
        let detents = SheetFitDetents.detents(measuredHeight: 320, isAccessibilitySize: false)
        #expect(detents == [.height(320)])
    }

    @Test("The chrome allowance is added to the measured height")
    func allowanceIsAdded() {
        let detents = SheetFitDetents.detents(measuredHeight: 320, isAccessibilitySize: false, chromeAllowance: 56)
        #expect(detents == [.height(376)])
    }

    @Test("Before the first measurement the sheet keeps medium and large")
    func unmeasuredKeepsMediumAndLarge() {
        #expect(SheetFitDetents.detents(measuredHeight: nil, isAccessibilitySize: false) == [.medium, .large])
        #expect(SheetFitDetents.detents(measuredHeight: 0, isAccessibilitySize: false) == [.medium, .large])
    }

    @Test("At accessibility sizes the sheet keeps medium and large, whatever was measured")
    func accessibilityKeepsMediumAndLarge() {
        #expect(SheetFitDetents.detents(measuredHeight: 320, isAccessibilitySize: true) == [.medium, .large])
        #expect(
            SheetFitDetents.detents(measuredHeight: 320, isAccessibilitySize: true, chromeAllowance: 56)
                == [.medium, .large]
        )
    }

    /// POLISH5-4 follow-up: the Edit list sheet measured about 70pt from the sheet top (grabber and inline navigation
    /// bar) to the first form row on a simulator frame; 56 left the form scrolling by about 13pt at normal size.
    @Test("The navigation bar allowance covers the measured bar (about 70pt)")
    func navigationBarAllowanceCoversTheMeasuredBar() {
        #expect(AppSize.sheetNavigationBar >= 70)
        #expect(
            SheetFitDetents.detents(measuredHeight: 500, isAccessibilitySize: false, chromeAllowance: AppSize.sheetNavigationBar)
                == [.height(500 + AppSize.sheetNavigationBar)]
        )
    }
}
