//
//  DestructiveFillTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-7 fix round: the label on the cranberry fill of the destructive sheet's confirm button reaches 4.5:1 in
//  both modes (`DestructiveFillLabelTable`), and the confirm latch lets the handler run once.
//

import Testing
@testable import ChristmasTracker

@Suite("Destructive fill Tests")
struct DestructiveFillTests {

    @Test("The label on the cranberry fill reaches 4.5:1 in light and dark", arguments: ThemeMode.allCases)
    func labelContrast(mode: ThemeMode) {
        let label = DestructiveFillLabelTable.label(mode: mode)
        let ratio = ThemeContrast.ratio(
            ThemeStatusLabelTable.rgb(label, mode), ThemeTokenTable.rgb(.accent, mode)
        )
        #expect(ratio >= 4.5, "\(mode): \(ratio)")
    }

    @Test("The label is the status label table's pair for the accent fill")
    func labelIsTheTablePair() {
        for mode in ThemeMode.allCases {
            #expect(DestructiveFillLabelTable.label(mode: mode) == ThemeStatusLabelTable.label(onFill: .accent, mode: mode))
        }
    }

    @Test("The confirm latch lets only the first claim through")
    func latchRunsOnce() {
        var latch = ConfirmOnce()
        #expect(latch.isUsed == false)
        let first = latch.claim()
        #expect(first)
        #expect(latch.isUsed)
        let second = latch.claim()
        let third = latch.claim()
        #expect(second == false)
        #expect(third == false)
    }
}
