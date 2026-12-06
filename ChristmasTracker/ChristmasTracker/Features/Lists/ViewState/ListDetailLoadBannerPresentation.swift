//
//  ListDetailLoadBannerPresentation.swift
//  ChristmasTracker
//
//  POLISH5-2 (F5, F3): the state of a load banner of the list detail. Every banner here says "Retry" (the
//  shared LoadBannerPresentation keeps "Try Again" for the other screens). The stale banner reads the items
//  text when there are no cached items.
//

import Foundation

nonisolated enum ListDetailLoadBannerPresentation {

    static func isStale(_ banner: LoadBanner) -> Bool {
        banner.message == LoadFailurePolicy.staleDataText
    }

    static func state(for banner: LoadBanner, availability: ListDetailItemsAvailability) -> InlineErrorBannerState {
        if isStale(banner) {
            let message = ListDetailItemsAvailability.bannerMessage(banner.message, availability: availability)
            return InlineErrorBannerState(message: message, actions: [.retry, .dismiss])
        }
        return LoadBannerPresentation.state(for: banner).usingRetryWording()
    }
}
