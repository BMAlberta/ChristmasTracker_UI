//
//  FullErrorStateViewRenderTests.swift
//  ChristmasTrackerTests
//
//  ERR1-E1: renders FullErrorStateView with ImageRenderer (FontMeasure) and proves the text
//  wraps and the view grows at accessibility5 instead of being clipped or truncated.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@MainActor
@Suite("FullErrorStateView render Tests")
struct FullErrorStateViewRenderTests {

    private static let width: CGFloat = 320
    private static let longMessage =
        "The server had a problem loading this. Please wait a moment and then try again, and contact us if it keeps happening."

    private func makeSUT(message: String = FullErrorStateViewRenderTests.longMessage) -> some View {
        FullErrorStateView(
            state: FullErrorState(what: "your purchases", message: message),
            onRetry: {},
            messageIdentifier: "error.message",
            retryIdentifier: "error.retry"
        )
        .frame(width: Self.width)
    }

    @Test("The view renders with a non-empty size at the default type size")
    func rendersAtDefault() {
        let size = FontMeasure.size(of: makeSUT(), at: .large)
        #expect(size.width > 0)
        #expect(size.height > 0)
    }

    @Test("The retry area is 48 points tall, so the whole view is taller than that")
    func tallerThanOneButton() {
        #expect(FontMeasure.size(of: makeSUT(), at: .large).height > AppSize.fullErrorRetryHeight)
    }

    @Test("At accessibility5 the view grows taller: the text wraps, nothing is clipped")
    func growsAtAccessibility5() {
        let large = FontMeasure.size(of: makeSUT(), at: .large)
        let huge = FontMeasure.size(of: makeSUT(), at: .accessibility5)
        #expect(huge.height > large.height)
        #expect(huge.width <= Self.width + 0.5, "content must not overflow the available width")
    }

    @Test("At accessibility5 a longer message makes the view taller (it wraps instead of truncating)")
    func longMessageWrapsAtAccessibility5() {
        let short = FontMeasure.size(of: makeSUT(message: "Try later."), at: .accessibility5)
        let long = FontMeasure.size(of: makeSUT(), at: .accessibility5)
        #expect(long.height > short.height)
    }
}
