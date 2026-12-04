//
//  StatsServiceListDetailBudgetRefreshTests.swift
//  ChristmasTrackerTests
//
//  LST1-6c fix round (F5): pull to refresh forces a refetch of the year (not cache-first) for a sighted
//  caller, blind callers still make zero calls, and a failed list-detail budget fetch is NOT published into
//  the shared `loadFailure` that the Dashboard and the Statistics screen show as their own error banner.
//  Written by the implementer (no isolated test-writer in this fix round).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("StatsService listDetailBudget refresh Tests", .timeLimit(.minutes(1)))
@MainActor
struct StatsServiceListDetailBudgetRefreshTests {

    private typealias F = ListDetailScreenContentFixtures

    private func row(spent: Decimal) -> StatsRecipientBudget {
        StatsRecipientBudget(recipientId: "r-1", displayName: "P", budget: 150, spent: spent, remaining: 150 - spent)
    }

    private func stats(spent: Decimal) -> StatsYear {
        StatsYear(
            year: 2026, totalSpent: 200, itemsPurchased: 4, purchaseCount: 4, spendByRecipient: [],
            budget: StatsBudget(totalBudget: 500, totalSpent: 200, remaining: 300, recipients: [row(spent: spent)]),
            availableYears: [2026]
        )
    }

    private func detail(caps: ListCapabilities = F.sighted) -> ListDetail {
        F.detail(caps: caps, year: 2026, recipientID: "r-1")
    }

    @Test("A pull refetches a year that is already fresh")
    func pullRefetchesAFreshYear() async {
        let sut = await makeStatsServiceSUT()
        sut.loader.enqueue(stats(spent: 80))
        _ = await sut.service.listDetailBudget(for: detail(), reason: .appear)
        sut.loader.enqueue(stats(spent: 95))

        let result = await sut.service.listDetailBudget(for: detail(), reason: .pull)

        #expect(sut.loader.callCount == 2)
        #expect(result == ListDetailBudget(limit: 150, spent: 95))
    }

    @Test("A non-pull reason stays cache-first")
    func appearStaysCacheFirst() async {
        let sut = await makeStatsServiceSUT()
        sut.loader.enqueue(stats(spent: 80))
        _ = await sut.service.listDetailBudget(for: detail(), reason: .appear)
        _ = await sut.service.listDetailBudget(for: detail(), reason: .appear)
        #expect(sut.loader.callCount == 1)
    }

    @Test("A pull for a blind caller makes no call", arguments: [0, 1, 2])
    func blindPullMakesNoCall(index: Int) async {
        let caps = [F.recipient, F.blindContributor, F.viewer][index]
        let sut = await makeStatsServiceSUT()
        sut.loader.enqueue(stats(spent: 80))

        let result = await sut.service.listDetailBudget(for: detail(caps: caps), reason: .pull)

        #expect(result == nil)
        #expect(sut.loader.callCount == 0)
    }

    @Test("A failed pull keeps the cached budget and publishes no failure")
    func failedPullKeepsCacheAndPublishesNothing() async {
        let sut = await makeStatsServiceSUT()
        sut.loader.enqueue(stats(spent: 80))
        _ = await sut.service.listDetailBudget(for: detail(), reason: .appear)
        sut.loader.enqueueFailure(BudgetError.network)

        let result = await sut.service.listDetailBudget(for: detail(), reason: .pull)

        #expect(result == ListDetailBudget(limit: 150, spent: 80))
        #expect(sut.service.loadFailure == nil)
        #expect(sut.service.failure(forYear: 2026) == nil)
    }

    @Test("A failed first fetch gives nil and publishes no failure")
    func failedFirstFetchPublishesNothing() async {
        let sut = await makeStatsServiceSUT()
        sut.loader.enqueueFailure(BudgetError.server)

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(result == nil)
        #expect(sut.service.loadFailure == nil)
        #expect(sut.service.failure(forYear: 2026) == nil)
    }

    @Test("A failure that was already published by another screen is left as it was")
    func existingFailureIsKept() async {
        let sut = await makeStatsServiceSUT()
        sut.loader.enqueueFailure(BudgetError.network)
        await sut.service.load(year: 2026)
        #expect(sut.service.loadFailure == StatsLoadFailure(year: 2026, error: .network))
        sut.loader.enqueueFailure(BudgetError.server)

        _ = await sut.service.listDetailBudget(for: detail())

        #expect(sut.service.loadFailure == StatsLoadFailure(year: 2026, error: .network))
    }
}
