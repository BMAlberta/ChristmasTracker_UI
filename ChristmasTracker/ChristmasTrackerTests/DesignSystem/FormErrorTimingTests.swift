//
//  FormErrorTimingTests.swift
//  ChristmasTrackerTests
//
//  FRM1-1 (spec 04 D3, section 8): an error shows only after the field loses focus or after a tap on the dimmed
//  button, and never while the person is still typing in it.
//

import Testing
@testable import ChristmasTracker

@Suite("Form error timing")
struct FormErrorTimingTests {

    private nonisolated enum Field: Hashable, Sendable { case name, theme }

    @Test("Nothing shows before blur or a tap")
    func initiallyHidden() {
        let timing = FormErrorTiming<Field>()
        #expect(!timing.shows(.name))
        #expect(!timing.shows(.theme))
    }

    @Test("Typing never shows the error, even in a field that was blurred before")
    func neverWhileTyping() {
        var timing = FormErrorTiming<Field>()
        timing.focus(.name)
        timing.edited(.name)
        #expect(!timing.shows(.name))
        timing.blur(.name)
        #expect(timing.shows(.name))
        timing.focus(.name)
        timing.edited(.name)
        #expect(!timing.shows(.name), "typing again hides the error until the next blur")
        timing.blur(.name)
        #expect(timing.shows(.name))
    }

    @Test("Blur reveals only that field")
    func blurIsPerField() {
        var timing = FormErrorTiming<Field>()
        timing.focus(.name)
        timing.blur(.name)
        #expect(timing.shows(.name))
        #expect(!timing.shows(.theme))
    }

    @Test("A tap on the dimmed button reveals every field at once")
    func revealAll() {
        var timing = FormErrorTiming<Field>()
        timing.revealAll()
        #expect(timing.shows(.name))
        #expect(timing.shows(.theme))
    }

    @Test("After a reveal, focus moving to the field keeps the error until the person types")
    func revealThenFocus() {
        var timing = FormErrorTiming<Field>()
        timing.revealAll()
        timing.focus(.name)
        #expect(timing.shows(.name))
        timing.edited(.name)
        #expect(!timing.shows(.name))
        timing.blur(.name)
        #expect(timing.shows(.name))
    }

    @Test("Focusing a field without typing does not hide a shown error")
    func focusAloneKeepsError() {
        var timing = FormErrorTiming<Field>()
        timing.focus(.name)
        timing.blur(.name)
        timing.focus(.name)
        #expect(timing.shows(.name))
    }

    @Test("The first error to focus after a reveal is the first field in form order that has an error")
    func firstErrorField() {
        let timing = FormErrorTiming<Field>()
        #expect(timing.firstFieldToFocus(inOrder: [.name, .theme], hasError: { $0 == .theme }) == .theme)
        #expect(timing.firstFieldToFocus(inOrder: [.name, .theme], hasError: { _ in true }) == .name)
        #expect(timing.firstFieldToFocus(inOrder: [.name, .theme], hasError: { _ in false }) == nil)
    }

    @Test("Reset clears everything, for a form that is reused")
    func reset() {
        var timing = FormErrorTiming<Field>()
        timing.revealAll()
        timing.focus(.name)
        timing.reset()
        #expect(!timing.shows(.name))
        #expect(!timing.shows(.theme))
    }
}
