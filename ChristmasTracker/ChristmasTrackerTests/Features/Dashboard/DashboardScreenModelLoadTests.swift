//
//  DashboardScreenModelLoadTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S4: the first appearance of the dashboard screen model: the initial loading state, start(),
//  its one-fetch guarantees, the empty and archived-only cases, the first-load error and the money
//  formatting inputs. Refresh and the stale banner are in DashboardScreenModelRefreshTests.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("DashboardScreenModel start")
@MainActor
struct DashboardScreenModelLoadTests {

    // MARK: Initial state

    @Test("starts loading with the greeting, the pill of the injected day, and no sentence or cells")
    func initialStateIsLoadingWithGreetingAndPill() async {
        let sut = await makeDashboardModelSUT()
        #expect(sut.model.state == .loading(DashboardHeaderState(
            greeting: "Hi, Tess",
            pill: CountdownPillState.make(now: DashModelTest.nov15, calendar: DashModelTest.calendar),
            sentence: nil,
            cells: nil
        )))
        guard case .loading(let header) = sut.model.state else {
            Issue.record("expected .loading, got \(sut.model.state)")
            return
        }
        #expect(header.pill?.text == "40 days to Christmas")
        #expect(header.greeting == DashboardSentence.greeting(firstName: "Tess"))
    }

    @Test("the pill is nil on a day outside the season")
    func initialPillIsNilOutsideTheSeason() async {
        let sut = await makeDashboardModelSUT(now: DashModelTest.sep30)
        guard case .loading(let header) = sut.model.state else {
            Issue.record("expected .loading, got \(sut.model.state)")
            return
        }
        #expect(header.pill == nil)
        #expect(header.sentence == nil)
        #expect(header.cells == nil)
    }

    @Test("without a signed-in user the greeting is plain Hi")
    func greetingWithoutAUser() async {
        let sut = await makeDashboardModelSUT(signedInAs: nil)
        guard case .loading(let header) = sut.model.state else {
            Issue.record("expected .loading, got \(sut.model.state)")
            return
        }
        #expect(header.greeting == DashboardSentence.greeting(firstName: nil))
        #expect(header.greeting == "Hi")
    }

    @Test("constructing the model fetches nothing")
    func initDoesNotFetch() async {
        let sut = await makeDashboardModelSUT()
        #expect(sut.listFetches == 0)
        #expect(sut.statsFetches == 0)
    }

    // MARK: start() success

    @Test("start() loads once and shows the content the pure logic builds, with no banner and no note")
    func startShowsContent() async {
        let sut = await makeDashboardModelSUT()
        let lists = DashModelTest.typicalLists()
        let stats = DashModelTest.typicalStats()
        sut.script(lists, stats: stats)

        await sut.model.start()

        #expect(sut.model.state == DashModelTest.content(lists: lists, stats: stats))
        guard case .content(let screen) = sut.model.state else {
            Issue.record("expected .content, got \(sut.model.state)")
            return
        }
        #expect(screen.banner == nil)
        #expect(screen.updatedNote == nil)
        #expect(screen.header.greeting == "Hi, Tess")
        #expect(screen.header.sentence != nil)
        #expect(screen.header.cells != nil)
        #expect(screen.content.sections.map(\.kind) == [.shopping, .done, .own, .following])
    }

    @Test("start() makes exactly one lists fetch and one stats fetch, for the year of the injected clock")
    func startFetchesOncePerServiceForTheClockYear() async {
        let sut = await makeDashboardModelSUT()
        sut.script(DashModelTest.typicalLists(), stats: DashModelTest.typicalStats())

        await sut.model.start()

        #expect(sut.listFetches == 1)
        #expect(sut.statsFetches == 1)
        #expect(sut.statsLoader.calls == [.yearStats(year: DashModelTest.year)])
    }

    @Test("the stats year and the current-year rule follow the injected clock, not the real one", arguments: [2030, 2032])
    func statsYearComesFromTheClock(year: Int) async {
        let now = DashModelTest.date(year, 3, 1)
        let sut = await makeDashboardModelSUT(now: now)
        let lists = DashModelTest.typicalLists()
        let stats = DashboardFixtures.stats(year: year, items: 3, total: "1000.00", spent: "100.00")
        sut.script(lists, stats: stats)

        await sut.model.start()

        #expect(sut.statsLoader.calls == [.yearStats(year: year)])
        #expect(sut.model.state == DashModelTest.content(lists: lists, stats: stats, now: now, statsYear: year))
    }

    @Test("a second start() after content with a fresh cache fetches nothing and changes nothing")
    func secondStartAfterContentDoesNotFetch() async {
        let sut = await makeStartedDashboardModelSUT()
        let before = sut.model.state

        await sut.model.start()

        #expect(sut.listFetches == 1)
        #expect(sut.statsFetches == 1)
        #expect(sut.model.state == before)
    }

    @Test("two start() calls in a row make exactly one fetch pair")
    func twoStartsInARowFetchOnce() async {
        let sut = await makeDashboardModelSUT()
        sut.script(DashModelTest.typicalLists(), stats: DashModelTest.typicalStats())

        await sut.model.start()
        await sut.model.start()

        #expect(sut.listFetches == 1)
        #expect(sut.statsFetches == 1)
    }

    @Test("two concurrent start() calls make exactly one fetch pair, while the first fetch is still in flight")
    func twoConcurrentStartsFetchOnce() async {
        let sut = await makeDashboardModelSUT()
        let lists = DashModelTest.typicalLists()
        let stats = DashModelTest.typicalStats()
        sut.script(lists, stats: stats, heldLists: true)

        async let first: Void = sut.model.start()
        async let second: Void = sut.model.start()
        // The list fetch is in the repository and held: both starts have been issued by now.
        _ = await sut.listRepo.nextHeldCall()
        sut.listRepo.releaseAll()
        _ = await (first, second)

        #expect(sut.listFetches == 1)
        #expect(sut.statsFetches == 1)
        #expect(sut.model.state == DashModelTest.content(lists: lists, stats: stats))
    }

    // MARK: Empty and archived only

    @Test("no lists at all is .empty with the rule 1 sentence and cells of zero")
    func noListsIsEmpty() async {
        let sut = await makeDashboardModelSUT()
        let stats = DashboardFixtures.stats(items: 0, total: nil, spent: "0.00")
        sut.script([], stats: stats)

        await sut.model.start()

        #expect(sut.model.state == .empty(DashModelTest.header(lists: [], stats: stats)))
        guard case .empty(let header) = sut.model.state else {
            Issue.record("expected .empty, got \(sut.model.state)")
            return
        }
        #expect(header.sentence?.headline == "Let's start your first list")
        #expect(header.greeting == "Hi, Tess")
        #expect(header.cells != nil)
        #expect(sut.listFetches == 1)
        #expect(sut.statsFetches == 1)
    }

    @Test("archived lists only is .content (rule 3c, the archived count, no sections), never .empty")
    func archivedOnlyIsContent() async {
        let sut = await makeDashboardModelSUT()
        let lists = [DashboardFixtures.archived("a-1"), DashboardFixtures.archived("a-2")]
        let stats = DashboardFixtures.stats(items: 0, total: nil, spent: "0.00")
        sut.script(lists, stats: stats)

        await sut.model.start()

        #expect(sut.model.state == DashModelTest.content(lists: lists, stats: stats))
        guard case .content(let screen) = sut.model.state else {
            Issue.record("expected .content, got \(sut.model.state)")
            return
        }
        #expect(screen.header.sentence?.headline == "Nothing active right now")
        #expect(screen.content.archivedCount == 2)
        #expect(screen.content.sections.isEmpty)
    }

    // MARK: First load fails with nothing cached

    @Test("a failed lists load with nothing cached is .error with the policy's full error message")
    func listsFailureIsError() async {
        let sut = await makeDashboardModelSUT()
        sut.scriptListsFailure(.network, stats: DashModelTest.typicalStats())

        await sut.model.start()

        guard case .error(let presentation) = sut.model.state else {
            Issue.record("expected .error, got \(sut.model.state)")
            return
        }
        #expect(presentation.message == ListError.network.userMessage)
    }

    @Test("a failed stats load with the lists loaded is ONE failed load: .error, not partial content")
    func statsFailureIsError() async {
        let sut = await makeDashboardModelSUT()
        sut.scriptStatsFailure(DashModelTest.typicalLists(), .network)

        await sut.model.start()

        guard case .error(let presentation) = sut.model.state else {
            Issue.record("expected .error, got \(sut.model.state)")
            return
        }
        #expect(presentation.message == BudgetError.network.userMessage)
    }

    @Test("refresh() after a failed first load can succeed and shows .content with no banner")
    func refreshAfterFirstLoadErrorRecovers() async {
        let sut = await makeDashboardModelSUT()
        sut.scriptListsFailure(.network, stats: DashModelTest.typicalStats())
        await sut.model.start()

        let lists = DashModelTest.typicalLists()
        let stats = DashModelTest.typicalStats()
        sut.script(lists, stats: stats)
        await sut.model.refresh()

        #expect(DashModelTest.showsFreshData(sut.model.state, lists: lists, stats: stats))
    }

    // MARK: Money and locale

    @Test("the injected currency code and locale reach the sentence, the cells and the tags")
    func currencyAndLocaleAreInjected() async {
        let lists = [DashboardFixtures.buyable("l-ana", person: "p-ana", name: "Ana", items: 10, bought: 4)]
        let people = [DashboardFixtures.person("p-ana", "Ana", limit: "100.00", spent: "130.00")]
        let stats = DashboardFixtures.stats(items: 3, total: "1000.00", spent: "130.00", people: people)
        let euro = Locale(identifier: "de_DE")

        let sut = await makeDashboardModelSUT(currencyCode: "EUR", locale: euro)
        sut.script(lists, stats: stats)
        await sut.model.start()

        #expect(sut.model.state == DashModelTest.content(
            lists: lists, stats: stats, currencyCode: "EUR", locale: euro
        ))
        // Not vacuous: the same data in USD / en_US reads differently.
        #expect(sut.model.state != DashModelTest.content(lists: lists, stats: stats))
    }
}
