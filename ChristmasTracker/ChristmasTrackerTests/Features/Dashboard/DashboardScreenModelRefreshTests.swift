//
//  DashboardScreenModelRefreshTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S4: refresh() (pull to refresh and the banner's Retry): success, the stale banner after a
//  failure with saved data, recovery with the "Updated just now" note, and the exact DSH-10 flow
//  [ok, fail, ok] over fetchLists.
//
//  A failed lists load or a failed stats load is ONE failed load (orchestrator ruling): with saved
//  data both give the same stale banner. To keep "unchanged data" unambiguous, the refresh that
//  fails answers the other service with the same data it had.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("DashboardScreenModel refresh")
@MainActor
struct DashboardScreenModelRefreshTests {

    private let firstLists = DashModelTest.typicalLists()
    private let firstStats = DashModelTest.typicalStats(spent: "100.00")

    /// Different data, so a replaced content is visible: another list and more spent.
    private var secondLists: [GiftList] {
        firstLists + [DashboardFixtures.buyable("l-cy", person: "p-cy", name: "Cy", items: 4, bought: 1)]
    }
    private let secondStats = DashModelTest.typicalStats(spent: "250.00")

    // MARK: Success

    @Test("a successful refresh makes one more fetch pair and replaces the content, with no banner")
    func refreshSuccessReplacesContent() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        sut.script(secondLists, stats: secondStats)

        await sut.model.refresh()

        #expect(sut.listFetches == 2)
        #expect(sut.statsFetches == 2)
        #expect(sut.statsLoader.calls == [
            .yearStats(year: DashModelTest.year), .yearStats(year: DashModelTest.year)
        ])
        #expect(DashModelTest.showsFreshData(sut.model.state, lists: secondLists, stats: secondStats))
        #expect(DashModelTest.contentScreen(sut.model.state)?.banner == nil)
    }

    @Test("refresh() always fetches, even when the cache is fresh")
    func refreshIgnoresAFreshCache() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        sut.script(firstLists, stats: firstStats)

        await sut.model.refresh()

        #expect(sut.listFetches == 2)
        #expect(sut.statsFetches == 2)
    }

    // MARK: Failure with saved data

    @Test("a failed lists refresh keeps the saved data and adds the stale banner with Retry")
    func listsFailureShowsStaleBanner() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        sut.scriptListsFailure(.network, stats: firstStats)

        await sut.model.refresh()

        #expect(sut.model.state == DashModelTest.content(
            lists: firstLists, stats: firstStats, banner: DashModelTest.staleBanner, updatedNote: nil
        ))
        let banner = DashModelTest.contentScreen(sut.model.state)?.banner
        #expect(banner?.text == "Couldn't update. Showing saved data.")
        #expect(banner?.actionTitle == "Retry")
    }

    @Test("a failed stats refresh keeps the saved data and adds the same stale banner (ONE failed load)")
    func statsFailureShowsStaleBanner() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        sut.scriptStatsFailure(firstLists, .network)

        await sut.model.refresh()

        #expect(sut.model.state == DashModelTest.content(
            lists: firstLists, stats: firstStats, banner: DashModelTest.staleBanner, updatedNote: nil
        ))
    }

    @Test("a server failure with saved data shows the same stale text (connectivity failures are stale)")
    func serverFailureShowsStaleBanner() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        sut.scriptListsFailure(.server, stats: firstStats)

        await sut.model.refresh()

        #expect(DashModelTest.contentScreen(sut.model.state)?.banner == DashModelTest.staleBanner)
    }

    // MARK: Recovery

    @Test("a successful refresh after a failure clears the banner and sets 'Updated just now'")
    func recoveryClearsBannerAndSetsNote() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        sut.scriptListsFailure(.network, stats: firstStats)
        await sut.model.refresh()
        sut.script(secondLists, stats: secondStats)

        await sut.model.refresh()

        #expect(sut.model.state == DashModelTest.content(
            lists: secondLists, stats: secondStats, banner: nil, updatedNote: "Updated just now"
        ))
    }

    @Test("the next refresh clears the 'Updated just now' note as soon as it starts")
    func nextRefreshClearsTheNote() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        sut.scriptListsFailure(.network, stats: firstStats)
        await sut.model.refresh()
        sut.script(firstLists, stats: firstStats)
        await sut.model.refresh()
        #expect(DashModelTest.contentScreen(sut.model.state)?.updatedNote == "Updated just now")

        // The next refresh is held inside the repository: it has started, it has not finished.
        sut.script(secondLists, stats: secondStats, heldLists: true)
        let running = Task { @MainActor in await sut.model.refresh() }
        _ = await sut.listRepo.nextHeldCall()

        #expect(DashModelTest.contentScreen(sut.model.state)?.updatedNote == nil)

        sut.listRepo.releaseAll()
        await running.value
        #expect(DashModelTest.contentScreen(sut.model.state)?.banner == nil)
    }

    @Test("DSH-10 flow [ok, fail, ok]: start, refresh fails (banner), refresh ok (banner cleared); fetch counts 1, 2, 3")
    func scriptedOkFailOk() async {
        let sut = await makeDashboardModelSUT()
        sut.script(firstLists, stats: firstStats)
        #expect(sut.listFetches == 0)

        await sut.model.start()
        #expect(sut.listFetches == 1)
        #expect(sut.model.state == DashModelTest.content(lists: firstLists, stats: firstStats))

        sut.scriptListsFailure(.network, stats: firstStats)
        await sut.model.refresh()
        #expect(sut.listFetches == 2)
        #expect(DashModelTest.contentScreen(sut.model.state)?.banner == DashModelTest.staleBanner)
        #expect(sut.model.state == DashModelTest.content(
            lists: firstLists, stats: firstStats, banner: DashModelTest.staleBanner
        ))

        sut.script(firstLists, stats: firstStats)
        await sut.model.refresh()
        #expect(sut.listFetches == 3)
        #expect(DashModelTest.contentScreen(sut.model.state)?.banner == nil)
        #expect(DashModelTest.contentScreen(sut.model.state)?.updatedNote == "Updated just now")
        #expect(sut.statsLoader.calls.allSatisfy { $0 == .yearStats(year: DashModelTest.year) })
    }

    // MARK: Empty after a refresh

    @Test("a refresh that finds no lists at all moves a content screen to .empty")
    func refreshToEmpty() async {
        let sut = await makeStartedDashboardModelSUT(lists: firstLists, stats: firstStats)
        let emptyStats = DashboardFixtures.stats(items: 0, total: nil, spent: "0.00")
        sut.script([], stats: emptyStats)

        await sut.model.refresh()

        #expect(sut.model.state == .empty(DashModelTest.header(lists: [], stats: emptyStats)))
    }
}
