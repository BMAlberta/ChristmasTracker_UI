//
//  DashboardScreenModelViewModeTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S5 / spec 5 and DSH-12 (red until S5): the screen model owns the current list view mode.
//
//  Contract assumed (Gate 1 did not name it; see the S5 report, ambiguities):
//      DashboardScreenModel.init(..., locale:, viewModeStore: any DashboardViewModeStoring)
//          a new trailing parameter; production passes UserDefaultsDashboardViewModeStore().
//      var viewMode: DashboardViewMode { get }        the mode the screen draws
//      func setViewMode(_ mode: DashboardViewMode)    sets it and writes it through the store
//  A restored mode (read from the store when the model is built) is the mode of the first draw, and stays
//  after start(). Changing the mode never fetches and never changes the loaded content.
//  Sign-out is NOT tested here: DashboardSessionHygieneTests already pins that the view mode survives it.
//

import Foundation
import Synchronization
import Testing
@testable import ChristmasTracker

/// A DashboardViewModeStoring that records every write.
nonisolated final class RecordingViewModeStore: DashboardViewModeStoring, Sendable {
    private struct State: Sendable {
        var mode: DashboardViewMode
        var writes: [DashboardViewMode] = []
    }

    private let state: Mutex<State>

    init(mode: DashboardViewMode = .detailed) {
        state = Mutex(State(mode: mode))
    }

    var mode: DashboardViewMode { state.withLock { $0.mode } }
    var writes: [DashboardViewMode] { state.withLock { $0.writes } }

    func set(_ mode: DashboardViewMode) {
        state.withLock { state in
            state.mode = mode
            state.writes.append(mode)
        }
    }
}

@Suite("Dashboard screen model view mode Tests")
@MainActor
struct DashboardScreenModelViewModeTests {

    private struct SUT {
        let model: DashboardScreenModel
        let store: RecordingViewModeStore
        let listRepo: GatedListRepository
        let statsLoader: AnsweringStatsLoader
    }

    private func makeSUT(stored: DashboardViewMode = .detailed) async -> SUT {
        let listRepo = GatedListRepository()
        let statsLoader = AnsweringStatsLoader()
        let store = RecordingViewModeStore(mode: stored)
        let authentication = AuthenticationService(
            repository: MockAuthenticationRepository(),
            sessionManager: SessionManager(initialClearables: []),
            biometricAuthenticator: FakeBiometricAuthenticator(),
            legacyCleanup: FakeLegacyTokenCleanup(),
            credentialStore: InMemoryBiometricCredentialStore()
        )
        await authentication.login(email: "tess@example.com", password: "password-FAKE", rememberEmail: false)
        let model = DashboardScreenModel(
            listService: ListService(repository: listRepo, dataStore: ListDataStore()),
            statsService: StatsService(repository: statsLoader),
            authentication: authentication,
            dateProvider: FixedDateProvider(now: DashModelTest.nov15, calendar: DashModelTest.calendar),
            hueAssigner: RecordingHueAssigner(),
            currencyCode: DashModelTest.usd,
            locale: DashModelTest.locale,
            viewModeStore: store
        )
        return SUT(model: model, store: store, listRepo: listRepo, statsLoader: statsLoader)
    }

    private func scriptLoad(_ sut: SUT) {
        sut.listRepo.enqueueFetchLists(.success(DashModelTest.typicalLists()))
        sut.statsLoader.answer(with: DashModelTest.typicalStats())
    }

    @Test("with nothing stored the mode is detailed and nothing is written")
    func defaultsToDetailed() async {
        let sut = await makeSUT()
        #expect(sut.model.viewMode == .detailed)
        #expect(sut.store.writes.isEmpty)
    }

    @Test("a restored mode is the mode of the first draw", arguments: DashboardViewMode.allCases)
    func restoredModeIsUsedAtOnce(mode: DashboardViewMode) async {
        let sut = await makeSUT(stored: mode)
        #expect(sut.model.viewMode == mode)
    }

    @Test("a restored mode is kept through start", arguments: DashboardViewMode.allCases)
    func restoredModeSurvivesStart(mode: DashboardViewMode) async {
        let sut = await makeSUT(stored: mode)
        scriptLoad(sut)
        await sut.model.start()
        #expect(sut.model.viewMode == mode)
        #expect(sut.store.writes.isEmpty, "reading the saved mode must not write it back")
    }

    @Test("setting a mode changes it and writes it through the store", arguments: DashboardViewMode.allCases)
    func setWritesThrough(mode: DashboardViewMode) async {
        let sut = await makeSUT(stored: mode == .rows ? .compact : .rows)
        sut.model.setViewMode(mode)
        #expect(sut.model.viewMode == mode)
        #expect(sut.store.mode == mode)
        #expect(sut.store.writes == [mode])
    }

    @Test("the last mode set wins in the model and in the store")
    func lastWins() async {
        let sut = await makeSUT()
        sut.model.setViewMode(.compact)
        sut.model.setViewMode(.rows)
        sut.model.setViewMode(.detailed)
        #expect(sut.model.viewMode == .detailed)
        #expect(sut.store.mode == .detailed)
        #expect(sut.store.writes.last == .detailed)
    }

    @Test("a model built over the store afterwards restores what was set (the relaunch case)")
    func survivesARebuild() async {
        let first = await makeSUT()
        first.model.setViewMode(.rows)
        let second = await makeSUT(stored: first.store.mode)
        #expect(second.model.viewMode == .rows)
    }

    @Test("changing the mode does not fetch and does not change the loaded content")
    func changingTheModeDoesNotReload() async {
        let sut = await makeSUT()
        scriptLoad(sut)
        await sut.model.start()
        let fetches = sut.listRepo.fetchListsCount
        let statsFetches = sut.statsLoader.callCount
        let before = sut.model.state

        sut.model.setViewMode(.compact)
        sut.model.setViewMode(.rows)

        #expect(sut.listRepo.fetchListsCount == fetches)
        #expect(sut.statsLoader.callCount == statsFetches)
        #expect(sut.model.state == before)
    }

    @Test("a refresh keeps the chosen mode")
    func refreshKeepsTheMode() async {
        let sut = await makeSUT()
        scriptLoad(sut)
        await sut.model.start()
        sut.model.setViewMode(.compact)
        scriptLoad(sut)
        await sut.model.refresh()
        #expect(sut.model.viewMode == .compact)
    }
}
