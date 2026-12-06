//
//  ListDetailLoadBannerPresentationTests.swift
//  ChristmasTrackerTests
//
//  POLISH5-2 fix pass (F5): every load banner of the list detail says "Retry" (never "Try Again"), the stale one
//  and the server, forbidden and mixed-category ones alike. LoadBannerPresentation itself is unchanged.
//

import Testing
@testable import ChristmasTracker

@Suite("List detail load banner presentation Tests")
struct ListDetailLoadBannerPresentationTests {

    @Test("A non-stale load banner offers Retry and Dismiss, in that order, with its own message")
    func nonStale() {
        let banner = LoadBanner(message: "Something went wrong on the server.", retryTargets: [.items])
        let state = ListDetailLoadBannerPresentation.state(for: banner, availability: .available)
        #expect(state.message == banner.message)
        #expect(state.actions == [.retry, .dismiss])
        #expect(!state.actions.contains(.tryAgain))
    }

    @Test("The stale banner offers Retry and Dismiss; with no cached items it reads the items text")
    func stale() {
        let banner = LoadBanner(message: LoadFailurePolicy.staleDataText, retryTargets: [.listDetail, .items])
        let available = ListDetailLoadBannerPresentation.state(for: banner, availability: .available)
        #expect(available.message == LoadFailurePolicy.staleDataText)
        #expect(available.actions == [.retry, .dismiss])
        let unavailable = ListDetailLoadBannerPresentation.state(for: banner, availability: .unavailable)
        #expect(unavailable.message == "Couldn't load the items.")
        #expect(unavailable.actions == [.retry])
    }

    @Test("POLISH6 F9: no cached items -> Retry only, for the stale banner and any other load banner; cached -> Retry and Dismiss")
    func retryOnlyWithoutCachedItems() {
        let stale = LoadBanner(message: LoadFailurePolicy.staleDataText, retryTargets: [.listDetail, .items])
        let server = LoadBanner(message: "Something went wrong on the server.", retryTargets: [.items])
        for banner in [stale, server] {
            #expect(ListDetailLoadBannerPresentation.state(for: banner, availability: .unavailable).actions == [.retry])
            #expect(ListDetailLoadBannerPresentation.state(for: banner, availability: .available).actions == [.retry, .dismiss])
        }
        let message = ListDetailLoadBannerPresentation.state(for: stale, availability: .unavailable).message
        #expect(message == "Couldn't load the items.")
    }

    @Test("Only the stale text marks a banner as the stale banner")
    func isStale() {
        #expect(ListDetailLoadBannerPresentation.isStale(LoadBanner(message: LoadFailurePolicy.staleDataText, retryTargets: [])))
        #expect(!ListDetailLoadBannerPresentation.isStale(LoadBanner(message: "Other", retryTargets: [])))
    }

    @Test("LoadBannerPresentation is unchanged: other screens keep Try Again")
    func sharedUnchanged() {
        let state = LoadBannerPresentation.state(for: LoadBanner(message: "m", retryTargets: [.items]))
        #expect(state.actions == [.tryAgain, .dismiss])
    }
}
