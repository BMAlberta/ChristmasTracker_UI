//
//  StatsService+ListDetailBudget.swift
//  ChristmasTracker
//
//  LST1-6c: the per-list budget for the list detail screen. Only a sighted caller ever requests it;
//  blind kinds make no repository call. The pure ListDetailBudgetSource decides the value.
//

import Foundation

extension StatsService {

    // Actor-isolated (@MainActor): @Instrumented cannot be applied to this @MainActor method, so the
    // manual InstrumentedOperation span (a Sentry transaction) is used, as StatsService.load does.
    // No statistics data goes into the span.
    /// The budget for `detail`'s recipient and year. Nil for a blind caller (no request is made), when
    /// the load failed with nothing cached for the year, when the session changed or the caller was
    /// cancelled during the await, or when no budget row exists. A stale cached year survives a failed
    /// refetch and is still read.
    func listDetailBudget(for detail: ListDetail, reason: RefreshReason = .unspecified) async -> ListDetailBudget? {
        guard ListDetailViewKind(detail.capabilities) == .sighted else { return nil }
        let result: ListDetailBudget?? = try? await InstrumentedOperation.run("service.stats.listDetailBudget") {
            let generation = sessionGeneration
            let previousFailure = loadFailure
            // A pull forces a refetch; every other reason is cache-first.
            if reason == .pull {
                await refresh(year: detail.year, reason: reason)
            } else {
                await load(year: detail.year, reason: reason)
            }
            // A failed budget fetch is the list detail's own business: it must not show up as the Dashboard's
            // or the Statistics screen's error banner for the same year. Cached data stays.
            restoreLoadFailure(previousFailure, forYear: detail.year, generation: generation)
            guard generation == sessionGeneration, !Task.isCancelled else { return nil as ListDetailBudget? }
            return ListDetailBudgetSource.budget(detail: detail, stats: stats(for: detail.year))
        }
        return result ?? nil
    }
}
