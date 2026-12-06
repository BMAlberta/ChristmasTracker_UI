//
//  InlineErrorBannerRetryWordingTests.swift
//  ChristmasTrackerTests
//
//  POLISH5-2 (F5): a banner of the list detail path says "Retry", never "Try Again". The helper swaps the
//  action and changes nothing else (message, order, Dismiss, the other actions).
//

import Testing
@testable import ChristmasTracker

@Suite("Inline error banner retry wording Tests")
struct InlineErrorBannerRetryWordingTests {

    @Test("Try Again becomes Retry, in place, and Dismiss stays after it")
    func swapsInPlace() {
        let state = InlineErrorBannerState(message: "m", actions: [.tryAgain, .dismiss])
        let result = state.usingRetryWording()
        #expect(result == InlineErrorBannerState(message: "m", actions: [.retry, .dismiss]))
        #expect(result.actions.map(\.title) == ["Retry", "Dismiss"])
    }

    @Test("A banner without Try Again is unchanged")
    func unchanged() {
        let state = InlineErrorBannerState(message: "m", actions: [.checkItem, .recordAgain, .dismiss])
        #expect(state.usingRetryWording() == state)
        #expect(InlineErrorBannerState(message: "m", actions: [.dismiss]).usingRetryWording().actions == [.dismiss])
    }

    @Test("A mutation banner of the list detail path reads Retry when the error is retryable")
    func mutationBanner() throws {
        let banner = try #require(MutationBanner.state(for: ListError.network)).usingRetryWording()
        #expect(banner.actions.map(\.title) == ["Retry", "Dismiss"])
    }
}
