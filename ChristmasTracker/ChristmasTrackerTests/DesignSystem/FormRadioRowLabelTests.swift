//
//  FormRadioRowLabelTests.swift
//  ChristmasTrackerTests
//
//  FRM1-4: the spoken label of a radio row has no double period ("Tommy D.. Your child" was FRM1-3's known issue).
//

import Testing
@testable import ChristmasTracker

@Suite("FormRadioRowLabel")
struct FormRadioRowLabelTests {

    @Test("A title and a subtitle are joined with a period and a space")
    func joins() {
        #expect(FormRadioRowLabel.make(title: "Private", subtitle: "Only people you add") == "Private. Only people you add")
    }

    @Test("A title that already ends in a period gets no second one")
    func noDoublePeriod() {
        #expect(FormRadioRowLabel.make(title: "Tommy D.", subtitle: "Your child") == "Tommy D. Your child")
    }

    @Test("Without a subtitle the label is the title")
    func titleOnly() {
        #expect(FormRadioRowLabel.make(title: "Tommy D.", subtitle: nil) == "Tommy D.")
    }
}
