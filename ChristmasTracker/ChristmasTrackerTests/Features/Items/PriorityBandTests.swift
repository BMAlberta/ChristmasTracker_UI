//
//  PriorityBandTests.swift
//  ChristmasTrackerTests
//
//  FRM1-5 (spec 04 section 5.4; FRM-26): the three priority bands of the item form. 1 to 3 High, 4 to 6 Medium,
//  7 to 10 Low; choosing a word sets the representative number (High 2, Medium 5, Low 8). The line shows the word
//  with its number ("Low (8)"), VoiceOver speaks "Medium priority, 4", a note explains the bands.
//
//  Assumed interface (Gate 1 leaves the names open):
//    PriorityBand: CaseIterable, Equatable, Sendable   { high, medium, low }, allCases in the order High, Medium, Low
//      static func band(for priority: Int) -> PriorityBand
//      .title: String                       "High", "Medium", "Low" (the segment labels)
//      .representativeNumber: Int           2, 5, 8
//      .range: ClosedRange<Int>             1...3, 4...6, 7...10
//      static func lineText(for priority: Int) -> String           "Low (8)"
//      static func accessibilityValue(for priority: Int) -> String "Medium priority, 4"
//      static let note: String              "High is 1 to 3, Medium 4 to 6, Low 7 to 10."
//

import Testing
@testable import ChristmasTracker

@Suite("PriorityBand")
struct PriorityBandTests {

    @Test("The segments are High, Medium, Low in that order")
    func segments() {
        #expect(PriorityBand.allCases == [.high, .medium, .low])
        #expect(PriorityBand.allCases.map(\.title) == ["High", "Medium", "Low"])
    }

    @Test("Every number from 1 to 10 maps to its band", arguments: [
        (1, PriorityBand.high), (2, .high), (3, .high),
        (4, .medium), (5, .medium), (6, .medium),
        (7, .low), (8, .low), (9, .low), (10, .low)
    ])
    func bandForNumber(priority: Int, band: PriorityBand) {
        #expect(PriorityBand.band(for: priority) == band)
    }

    @Test("The bands cover 1 to 10 exactly once and agree with the shipped word map")
    func rangesCoverTheScale() {
        #expect(PriorityBand.high.range == 1...3)
        #expect(PriorityBand.medium.range == 4...6)
        #expect(PriorityBand.low.range == 7...10)
        for number in 1...10 {
            let bands = PriorityBand.allCases.filter { $0.range.contains(number) }
            #expect(bands.count == 1, "\(number) is in \(bands.count) bands")
            #expect(bands.first?.title == ListItemPriority(apiValue: number).word)
        }
    }

    @Test("Choosing a word sets the representative number: High 2, Medium 5, Low 8")
    func representativeNumbers() {
        #expect(PriorityBand.high.representativeNumber == 2)
        #expect(PriorityBand.medium.representativeNumber == 5)
        #expect(PriorityBand.low.representativeNumber == 8)
    }

    @Test("The representative number lies in its own band", arguments: PriorityBand.allCases)
    func representativeIsInsideTheBand(band: PriorityBand) {
        #expect(band.range.contains(band.representativeNumber))
        #expect(PriorityBand.band(for: band.representativeNumber) == band)
    }

    @Test("The line shows the word with its number", arguments: [
        (2, "High (2)"), (4, "Medium (4)"), (5, "Medium (5)"), (8, "Low (8)"), (10, "Low (10)")
    ])
    func lineText(priority: Int, expected: String) {
        #expect(PriorityBand.lineText(for: priority) == expected)
    }

    @Test("VoiceOver speaks the word first, then the number", arguments: [
        (4, "Medium priority, 4"), (2, "High priority, 2"), (9, "Low priority, 9")
    ])
    func accessibilityValue(priority: Int, expected: String) {
        #expect(PriorityBand.accessibilityValue(for: priority) == expected)
    }

    @Test("The note under the line names the three bands")
    func note() {
        #expect(PriorityBand.note == "High is 1 to 3, Medium 4 to 6, Low 7 to 10.")
    }
}
