//
//  ListDetailLoadBannerPresentation.swift
//  ChristmasTracker
//
//  POLISH5-2 (F5, F3): the state of a load banner of the list detail. Every banner here says "Retry" (the
//  shared LoadBannerPresentation keeps "Try Again" for the other screens). The stale banner reads the items
//  text when there are no cached items.
//  POLISH6-1 (F9): with no cached items the banner offers Retry only, no Dismiss, so the "Items unavailable"
//  card never shows without a visible Retry. Cached items keep Retry and Dismiss.
//

import Foundation

nonisolated enum ListDetailLoadBannerPresentation {

    static func isStale(_ banner: LoadBanner) -> Bool {
        banner.message == LoadFailurePolicy.staleDataText
    }

    static func state(for banner: LoadBanner, availability: ListDetailItemsAvailability) -> InlineErrorBannerState {
        let base: InlineErrorBannerState
        if isStale(banner) {
            let message = ListDetailItemsAvailability.bannerMessage(banner.message, availability: availability)
            base = InlineErrorBannerState(message: message, actions: [.retry, .dismiss])
        } else {
            base = LoadBannerPresentation.state(for: banner).usingRetryWording()
        }
        guard availability == .unavailable else { return base }
        return InlineErrorBannerState(message: base.message, actions: [.retry])
    }
}
