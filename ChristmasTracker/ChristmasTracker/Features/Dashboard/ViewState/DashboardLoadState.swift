//
//  DashboardLoadState.swift
//  ChristmasTracker
//
//  UX1a Story U3: what the lists dashboard shows after a failed lists load. The archive failure is a
//  mutation error: the dashboard holds it as its own banner and it is never part of this presentation.
//

import Foundation

nonisolated enum DashboardLoadState {

    /// DSH1-S4: the full error of a first load with nothing to show. The message comes from the screen
    /// model; the banner offers Try Again and cannot be dismissed.
    static func fullErrorState(message: String) -> InlineErrorBannerState {
        let banner = LoadBanner(message: message, retryTargets: [.lists])
        return LoadBannerPresentation.state(for: banner, dismissible: false)
    }

    /// DSH1-S4: the stale banner above saved data. Its one action is Retry.
    static func staleState(_ stale: StaleBannerState) -> InlineErrorBannerState {
        InlineErrorBannerState(message: stale.text, actions: [.retry])
    }

    static func make(
        hasCachedLists: Bool,
        listsFailure: ListError?,
        archiveFailure: ListError?,
        dismissed: DismissedLoads
    ) -> ScreenLoadPresentation {
        // The archive failure is accepted so the call site names it, and deliberately ignored.
        _ = archiveFailure
        let failures = listsFailure.map { [LoadFailure($0, source: .lists)] } ?? []
        return ScreenLoadPresentation.make(
            hasCachedData: hasCachedLists,
            failures: dismissed.visible(failures)
        )
    }
}
