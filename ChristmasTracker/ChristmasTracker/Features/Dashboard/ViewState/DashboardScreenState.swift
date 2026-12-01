//
//  DashboardScreenState.swift
//  ChristmasTracker
//
//  DSH1-S4: what the dashboard screen shows, as plain values. The screen model builds these from the
//  DSH-2 pure logic; the view renders them and nothing else.
//

import Foundation

/// The header: greeting, countdown pill, the state sentence and the three stat cells. The sentence and
/// the cells are nil while the first load runs.
nonisolated struct DashboardHeaderState: Equatable, Sendable {
    let greeting: String
    let pill: CountdownPillState?
    let sentence: DashboardSentence?
    let cells: DashboardStatCells?
}

/// "Couldn't update. Showing saved data." with its one action.
nonisolated struct StaleBannerState: Equatable, Sendable {
    let text: String
    let actionTitle: String
}

nonisolated struct DashboardScreenContent: Equatable, Sendable {
    let header: DashboardHeaderState
    let content: DashboardContent
    /// Set while the last refresh failed and saved data is shown.
    let banner: StaleBannerState?
    /// "Updated just now": set by a refresh that recovers from the stale banner, cleared when the
    /// next refresh starts.
    let updatedNote: String?
}

/// The full error of a first load with nothing to show.
nonisolated struct DashboardErrorPresentation: Equatable, Sendable {
    let message: String
}

nonisolated enum DashboardScreenState: Equatable, Sendable {
    case loading(DashboardHeaderState)
    case content(DashboardScreenContent)
    /// No lists at all (archived lists alone are `.content`).
    case empty(DashboardHeaderState)
    case error(DashboardErrorPresentation)
}
