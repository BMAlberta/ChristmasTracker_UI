//
//  StatsServiceListDetailBudgetTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-6c part 1: StatsService.listDetailBudget(for:reason:).
//
//  Interface under test (Features/Statistics/Services/StatsService+ListDetailBudget.swift):
//
//      extension StatsService {
//          func listDetailBudget(for detail: ListDetail, reason: RefreshReason = .unspecified) async -> ListDetailBudget?
//      }
//
//  Rules: a non-sighted caller gets nil and the repository is never called; otherwise load(year:)
//  runs cache-first and the pure ListDetailBudgetSource decides; a failed load gives nil and leaves
//  the service's failure state as load set it; another year's data is never returned; a session
//  change during the await gives nil.
//
//  Determinism: GatedStatsLoader handshake, no sleeps.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("StatsService listDetailBudget Tests", .timeLimit(.minutes(1)))
@MainActor
struct StatsServiceListDetailBudgetTests {

    private typealias F = ListDetailScreenContentFixtures

    private func row(_ id: String, budget: Decimal, spent: Decimal) -> StatsRecipientBudget {
        StatsRecipientBudget(
            recipientId: id, displayName: "Person \(id)", budget: budget, spent: spent, remaining: budget - spent
        )
    }

    private func stats(year: Int = 2026, rows: [StatsRecipientBudget]) -> StatsYear {
        StatsYear(
            year: year, totalSpent: 200, itemsPurchased: 4, purchaseCount: 4,
            spendByRecipient: [],
            budget: StatsBudget(totalBudget: 500, totalSpent: 200, remaining: 300, recipients: rows),
            availableYears: [2025, 2026]
        )
    }

    private func detail(caps: ListCapabilities = F.sighted, year: Int = 2026) -> ListDetail {
        F.detail(caps: caps, year: year, recipientID: "r-1")
    }

    private func makeSUT() async -> StatsServiceSUT {
        await makeStatsServiceSUT()
    }

    // MARK: Sighted

    @Test("Sighted caller with a matching row gets limit and spent")
    func sightedMatchingRow() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-2", budget: 50, spent: 5), row("r-1", budget: 150, spent: 80)]))

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(result == ListDetailBudget(limit: 150, spent: 80))
        #expect(sut.loader.calls == [.yearStats(year: 2026)])
    }

    @Test("Sighted caller with a row limit of zero gets a nil limit and the spend")
    func sightedZeroLimit() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 0, spent: 42)]))

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(result == ListDetailBudget(limit: nil, spent: 42))
    }

    @Test("Sighted caller with no row for the recipient gets nil")
    func sightedNoRow() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-2", budget: 50, spent: 5)]))

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(result == nil)
        #expect(sut.loader.callCount == 1)
    }

    // MARK: Blind kinds never call the repository

    @Test("Blind callers get nil and the repository is never called", arguments: [0, 1, 2])
    func blindCallerMakesNoCall(index: Int) async {
        let caps = [F.recipient, F.blindContributor, F.viewer][index]
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]))

        let result = await sut.service.listDetailBudget(for: detail(caps: caps))

        #expect(result == nil)
        #expect(sut.loader.callCount == 0, "a blind caller's screen must not even request spend")
        #expect(sut.service.stats(for: 2026) == nil)
        #expect(sut.service.isLoading == false)
    }

    @Test("The recipient with canSeeGiftActivity true still makes no call")
    func recipientAllTrueMakesNoCall() async {
        let caps = ListDetailActionsFixtures.recipientOwnerAllTrue
        #expect(caps.canSeeGiftActivity && caps.isRecipient, "precondition")
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]))

        let result = await sut.service.listDetailBudget(for: detail(caps: caps))

        #expect(result == nil)
        #expect(sut.loader.callCount == 0)
    }

    // MARK: Failure

    @Test("A failed load gives nil and leaves the service's failure state as load set it",
          arguments: [BudgetError.network, BudgetError.forbidden, BudgetError.server])
    func failedLoad(error: BudgetError) async {
        let sut = await makeSUT()
        sut.loader.enqueueFailure(error)

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(result == nil)
        // LST1-6c fix round (F5): the list detail does not publish its failure into the shared state that the
        // Dashboard and the Statistics screen show as their own banner (was: loadFailure set as load set it).
        #expect(sut.service.loadFailure == nil)
        #expect(sut.service.failure(forYear: 2026) == nil)
        #expect(sut.service.isLoading == false)
    }

    @Test("A failed refetch of a stale year keeps the cached data visible but returns nil only if the source says so")
    func failedLoadAfterStaleKeepsCache() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]))
        _ = await sut.service.listDetailBudget(for: detail())
        sut.service.markSpendingStale()
        sut.loader.enqueueFailure(BudgetError.network)

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(sut.loader.callCount == 2)
        // LST1-6c fix round (F5): no failure is published by the list detail path (was: set as load set it).
        #expect(sut.service.loadFailure == nil)
        // The cached year is still there, and the pure source reads it.
        #expect(result == ListDetailBudget(limit: 150, spent: 80))
    }

    // MARK: Cache-first

    @Test("A second call for the same year does not refetch")
    func secondCallDoesNotRefetch() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]))

        let first = await sut.service.listDetailBudget(for: detail())
        let second = await sut.service.listDetailBudget(for: detail())

        #expect(first == ListDetailBudget(limit: 150, spent: 80))
        #expect(second == first)
        #expect(sut.loader.callCount == 1)
    }

    @Test("A year already loaded fresh is served without a fetch")
    func preloadedYearIsNotFetched() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]))
        await sut.service.load(year: 2026)

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(result == ListDetailBudget(limit: 150, spent: 80))
        #expect(sut.loader.callCount == 1)
    }

    @Test("A stale year is refetched")
    func staleYearIsRefetched() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]))
        _ = await sut.service.listDetailBudget(for: detail())
        sut.service.markSpendingStale()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 95)]))

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(sut.loader.callCount == 2)
        #expect(result == ListDetailBudget(limit: 150, spent: 95))
    }

    // MARK: Years

    @Test("Two years are independent")
    func twoYearsIndependent() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(year: 2025, rows: [row("r-1", budget: 100, spent: 25)]))
        sut.loader.enqueue(stats(year: 2026, rows: [row("r-1", budget: 200, spent: 26)]))

        let old = await sut.service.listDetailBudget(for: detail(year: 2025))
        let current = await sut.service.listDetailBudget(for: detail(year: 2026))

        #expect(old == ListDetailBudget(limit: 100, spent: 25))
        #expect(current == ListDetailBudget(limit: 200, spent: 26))
        #expect(sut.loader.calls == [.yearStats(year: 2025), .yearStats(year: 2026)])
    }

    @Test("Another year's data is never returned, even when the repository answers with it")
    func wrongYearAnswerIsNotReturned() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(year: 2025, rows: [row("r-1", budget: 100, spent: 25)]))

        let result = await sut.service.listDetailBudget(for: detail(year: 2026))

        #expect(result == nil)
    }

    @Test("A cached other year is not returned for this year")
    func cachedOtherYearIsNotReturned() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(year: 2025, rows: [row("r-1", budget: 100, spent: 25)]))
        await sut.service.load(year: 2025)
        sut.loader.enqueueFailure(BudgetError.network)

        let result = await sut.service.listDetailBudget(for: detail(year: 2026))

        #expect(result == nil)
        #expect(sut.loader.calls == [.yearStats(year: 2025), .yearStats(year: 2026)])
    }

    // MARK: Session and cancellation

    @Test("A session change during the await gives nil and stores nothing")
    func sessionClearedDuringAwait() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]), held: true)
        let service = sut.service
        let subject = detail()
        let task = Task { @MainActor in await service.listDetailBudget(for: subject) }
        await sut.loader.gate.nextHeldCall()

        await sut.manager.teardown(reason: .userLogout)
        sut.loader.gate.releaseAll()
        let result = await task.value

        #expect(result == nil)
        #expect(sut.service.statsByYear.isEmpty)
        #expect(sut.service.loadFailure == nil)
        #expect(sut.service.isLoading == false)
    }

    @Test("A session change during a failing await gives nil and sets no failure")
    func sessionClearedDuringFailingAwait() async {
        let sut = await makeSUT()
        sut.loader.enqueueFailure(BudgetError.network, held: true)
        let service = sut.service
        let subject = detail()
        let task = Task { @MainActor in await service.listDetailBudget(for: subject) }
        await sut.loader.gate.nextHeldCall()

        await sut.manager.teardown(reason: .userLogout)
        sut.loader.gate.releaseAll()
        let result = await task.value

        #expect(result == nil)
        #expect(sut.service.loadFailure == nil)
    }

    @Test("A cancelled caller gets nil and nothing is stored")
    func cancelledCaller() async {
        let sut = await makeSUT()
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]), held: true)
        let service = sut.service
        let subject = detail()
        let task = Task { @MainActor in await service.listDetailBudget(for: subject) }
        await sut.loader.gate.nextHeldCall()

        task.cancel()
        sut.loader.gate.releaseAll()
        let result = await task.value

        #expect(result == nil)
        #expect(sut.service.statsByYear.isEmpty)
        #expect(sut.service.loadFailure == nil)
    }

    @Test("A call after a session change works in the new session")
    func callAfterTeardownWorks() async {
        let sut = await makeSUT()
        await sut.manager.teardown(reason: .userLogout)
        sut.loader.enqueue(stats(rows: [row("r-1", budget: 150, spent: 80)]))

        let result = await sut.service.listDetailBudget(for: detail())

        #expect(result == ListDetailBudget(limit: 150, spent: 80))
    }
}
