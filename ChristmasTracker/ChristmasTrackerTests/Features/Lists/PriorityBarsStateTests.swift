//
//  PriorityBarsStateTests.swift
//  ChristmasTrackerTests
//
//  LST1-5b: the pure state of the priority glyph (three capsules in the person's hue) and its word.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Priority bars state Tests")
struct PriorityBarsStateTests {

    @Test("Three segments; high fills three, medium two, low one")
    func segments() {
        #expect(PriorityBarsState(priority: .high, hue: .c1).segments == [true, true, true])
        #expect(PriorityBarsState(priority: .medium, hue: .c1).segments == [true, true, false])
        #expect(PriorityBarsState(priority: .low, hue: .c1).segments == [true, false, false])
    }

    @Test("The word and accessibility label come from the priority, so colour is never the only signal")
    func words() {
        for priority in [ListItemPriority.high, .medium, .low] {
            let state = PriorityBarsState(priority: priority, hue: .c3)
            #expect(state.word == priority.word)
            #expect(state.accessibilityLabel == "\(priority.word) priority")
            #expect(state.segments.filter { $0 }.count == priority.barCount)
        }
    }

    @Test("Filled bars are the full person hue; empty bars are the hue tint")
    func colours() {
        for hue in PersonHue.allCases {
            let state = PriorityBarsState(priority: .medium, hue: hue)
            #expect(state.filledPair == hue.pair)
            #expect(state.emptyPair == hue.tintPair)
        }
    }

    @Test("Bar heights rise from the shortest to the tallest")
    func heights() {
        let heights = PriorityBarsState.barHeights
        #expect(heights.count == 3)
        #expect(heights == heights.sorted())
        #expect(Set(heights).count == 3)
        #expect(PriorityBarsState.barWidth > 0)
    }
}
