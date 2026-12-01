//
//  DashboardScreenModelHarness.swift
//  ChristmasTrackerTests
//
//  DSH1-S4: shared construction and helpers for the DashboardScreenModel tests.
//
//  The model is built over a REAL ListService and a REAL StatsService and a REAL AuthenticationService,
//  backed by the existing GatedListRepository (a scripted queue, one answer per fetchLists call, with
//  held calls) and the mock auth repository, a small AnsweringStatsLoader (see below), a
//  FixedDateProvider (never the real clock) and a recording PersonHueAssigning.
//
//  Why not GatedStatsLoader: it is a queue, and the brief does not say whether the model asks for stats
//  after a failed lists fetch. A queue would then be misaligned in a way unrelated to the behaviour
//  under test, so stats are answered from the current answer instead (order independent).
//
//  The contract assumed here (Gate 1, adapted to the real types):
//      DashboardScreenModel(listService:statsService:authentication:dateProvider:hueAssigner:currencyCode:locale:)
//          listService: ListService              (concrete class; there is no protocol)
//          statsService: StatsService            (concrete class)
//          authentication: AuthenticationService (concrete class; the greeting reads currentUser?.firstName)
//          dateProvider: any DateProviding
//          hueAssigner: any PersonHueAssigning
//  The construction lives only in `makeDashboardModelSUT`, so a different final shape is a one-place fix.
//
//  Determinism: gated fakes with the nextHeldCall() handshake. No sleeps, no yield loops.
//  All names, ids and amounts are fake.
//

import Foundation
import Synchronization
import Testing
@testable import ChristmasTracker

nonisolated enum DashModelTest {
    static let locale = Locale(identifier: "en_US")
    static let usd = "USD"

    /// The "current" year of these tests (the same as DashboardFixtures.year). Never the real year.
    static let year = DashboardFixtures.year

    static let staleText = "Couldn't update. Showing saved data."
    static let retryTitle = "Retry"
    static let updatedNote = "Updated just now"

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.gmt
        return calendar
    }()

    /// 12:00 GMT on the given day.
    static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date(timeIntervalSince1970: 0)
    }

    /// 15 November of the test year: 40 days to Christmas, so the pill shows.
    static let nov15 = date(DashboardFixtures.year, 11, 15)
    /// 30 September of the test year: no pill.
    static let sep30 = date(DashboardFixtures.year, 9, 30)

    // MARK: Data

    /// Three buyable lists, one of your own, one followed: a typical dashboard.
    static func typicalLists() -> [GiftList] {
        [
            DashboardFixtures.buyable("l-ana", person: "p-ana", name: "Ana", items: 10, bought: 4),
            DashboardFixtures.buyable("l-bob", person: "p-bob", name: "Bob", items: 6, bought: 6),
            DashboardFixtures.own("l-own", members: 2),
            DashboardFixtures.following("l-vic", person: "p-vic", name: "Vic")
        ]
    }

    static func typicalStats(spent: String = "100.00") -> StatsYear {
        DashboardFixtures.stats(items: 3, total: "1000.00", spent: spent)
    }

    // MARK: Expected state, built from the pure DSH-2 logic

    static func header(
        lists: [GiftList], stats: StatsYear?, now: Date = nov15, greeting: String = "Hi, Tess",
        currencyCode: String = usd, locale: Locale = DashModelTest.locale
    ) -> DashboardHeaderState {
        DashboardHeaderState(
            greeting: greeting,
            pill: CountdownPillState.make(now: now, calendar: calendar),
            sentence: DashboardSentence.make(lists: lists, stats: stats, currencyCode: currencyCode, locale: locale),
            cells: DashboardStatCells.make(stats: stats, currencyCode: currencyCode, locale: locale)
        )
    }

    static func content(
        lists: [GiftList], stats: StatsYear?, now: Date = nov15, statsYear: Int = year,
        banner: StaleBannerState? = nil, updatedNote: String? = nil,
        currencyCode: String = usd, locale: Locale = DashModelTest.locale
    ) -> DashboardScreenState {
        .content(DashboardScreenContent(
            header: header(lists: lists, stats: stats, now: now, currencyCode: currencyCode, locale: locale),
            content: DashboardContent.make(
                lists: lists, stats: stats, statsYear: statsYear, currencyCode: currencyCode, locale: locale
            ),
            banner: banner,
            updatedNote: updatedNote
        ))
    }

    static let staleBanner = StaleBannerState(text: staleText, actionTitle: retryTitle)

    /// The payload of `.content`, or nil for any other state.
    static func contentScreen(_ state: DashboardScreenState) -> DashboardScreenContent? {
        if case .content(let screen) = state { return screen }
        return nil
    }

    /// True when `state` is `.content` with the data the pure logic builds for these inputs and
    /// no banner. The note is NOT compared: the brief pins it only after a stale recovery.
    static func showsFreshData(
        _ state: DashboardScreenState, lists: [GiftList], stats: StatsYear?, now: Date = nov15
    ) -> Bool {
        guard let actual = contentScreen(state),
              let expected = contentScreen(content(lists: lists, stats: stats, now: now))
        else { return false }
        let sameHeader = actual.header == expected.header
        let sameContent = actual.content == expected.content
        return sameHeader && sameContent && actual.banner == nil
    }
}

/// A PersonHueAssigning that records every request, in order, and hands out the eight hues in the
/// production assignment order by first sight (like the persisted assigner, without UserDefaults).
nonisolated final class RecordingHueAssigner: PersonHueAssigning, Sendable {
    private struct State: Sendable {
        var requests: [String] = []
        var known: [String: PersonHue] = [:]
    }

    private let state = Mutex(State())

    /// Every call, in order, repeats included.
    var requests: [String] { state.withLock { $0.requests } }

    /// Every distinct person id, in the order first requested.
    var distinctRequests: [String] {
        state.withLock { state in
            var seen: Set<String> = []
            return state.requests.filter { seen.insert($0).inserted }
        }
    }

    func hue(forPersonID personID: String) -> PersonHue {
        state.withLock { state in
            state.requests.append(personID)
            if let known = state.known[personID] { return known }
            let order = PersonHue.assignmentOrder
            let assigned = order[state.known.count % order.count]
            state.known[personID] = assigned
            return assigned
        }
    }

    func clear() {
        state.withLock { $0 = State() }
    }
}

/// A StatsLoading that answers every call with the CURRENT answer (set by the test before each model
/// operation) and records the calls. Unlike a queue, it does not depend on whether the model asks
/// for stats after a failed lists fetch, or in which order the two fetches run.
nonisolated final class AnsweringStatsLoader: StatsLoading, Sendable {

    enum Call: Equatable, Sendable {
        case yearStats(year: Int)
    }

    private struct State: Sendable {
        var answer: Result<StatsYear, any Error> = .failure(BudgetError.server)
        var calls: [Call] = []
    }

    private let state = Mutex(State())

    func answer(with stats: StatsYear) {
        state.withLock { $0.answer = .success(stats) }
    }

    func answerFailure(_ error: any Error) {
        state.withLock { $0.answer = .failure(error) }
    }

    var calls: [Call] { state.withLock { $0.calls } }
    var callCount: Int { state.withLock { $0.calls.count } }

    func yearStats(year: Int) async throws -> StatsYear {
        let answer = state.withLock { state in
            state.calls.append(.yearStats(year: year))
            return state.answer
        }
        return try answer.get()
    }
}

@MainActor
struct DashboardModelSUT {
    let model: DashboardScreenModel
    let lists: ListService
    let listRepo: GatedListRepository
    let stats: StatsService
    let statsLoader: AnsweringStatsLoader
    let hues: RecordingHueAssigner
    let authentication: AuthenticationService

    /// Scripts one successful load or refresh: the next fetchLists answer and the current stats answer.
    func script(_ lists: [GiftList], stats: StatsYear, heldLists: Bool = false) {
        listRepo.enqueueFetchLists(.success(lists), held: heldLists)
        statsLoader.answer(with: stats)
    }

    /// Scripts a lists failure with a good stats answer.
    func scriptListsFailure(_ error: ListError = .network, stats: StatsYear) {
        listRepo.enqueueFetchLists(.failure(error))
        statsLoader.answer(with: stats)
    }

    /// Scripts a stats failure with a good lists answer.
    func scriptStatsFailure(_ lists: [GiftList], _ error: BudgetError = .network) {
        listRepo.enqueueFetchLists(.success(lists))
        statsLoader.answerFailure(error)
    }

    var listFetches: Int { listRepo.fetchListsCount }
    var statsFetches: Int { statsLoader.callCount }
}

/// Builds the model. `signedInAs` nil leaves the authentication service signed out (greeting "Hi").
/// The mock authentication repository derives the first name from the email: "tess@..." gives "Tess".
@MainActor
func makeDashboardModelSUT(
    now: Date = DashModelTest.nov15,
    signedInAs email: String? = "tess@example.com",
    currencyCode: String = DashModelTest.usd,
    locale: Locale = DashModelTest.locale
) async -> DashboardModelSUT {
    let listRepo = GatedListRepository()
    let statsLoader = AnsweringStatsLoader()
    let lists = ListService(repository: listRepo, dataStore: ListDataStore())
    let stats = StatsService(repository: statsLoader)
    let hues = RecordingHueAssigner()
    let authentication = AuthenticationService(
        repository: MockAuthenticationRepository(),
        sessionManager: SessionManager(initialClearables: []),
        biometricAuthenticator: FakeBiometricAuthenticator(),
        legacyCleanup: FakeLegacyTokenCleanup(),
        credentialStore: InMemoryBiometricCredentialStore()
    )
    if let email {
        await authentication.login(email: email, password: "password-FAKE", rememberEmail: false)
    }
    let model = DashboardScreenModel(
        listService: lists,
        statsService: stats,
        authentication: authentication,
        dateProvider: FixedDateProvider(now: now, calendar: DashModelTest.calendar),
        hueAssigner: hues,
        currencyCode: currencyCode,
        locale: locale,
        // An in-memory store (RecordingViewModeStore, DashboardScreenModelViewModeTests.swift): these tests
        // never read or write the real UserDefaults.
        viewModeStore: RecordingViewModeStore()
    )
    return DashboardModelSUT(
        model: model, lists: lists, listRepo: listRepo, stats: stats, statsLoader: statsLoader,
        hues: hues, authentication: authentication
    )
}

/// A model that has started once with `lists` and `stats` (one fetch pair so far).
@MainActor
func makeStartedDashboardModelSUT(
    lists: [GiftList] = DashModelTest.typicalLists(),
    stats: StatsYear = DashModelTest.typicalStats()
) async -> DashboardModelSUT {
    let sut = await makeDashboardModelSUT()
    sut.script(lists, stats: stats)
    await sut.model.start()
    return sut
}
