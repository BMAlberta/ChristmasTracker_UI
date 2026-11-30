//
//  DashboardScreenModelSyncTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S4 (implementer's additions): servicesDidChange() rebuilds the screen from the services without
//  a fetch (a list created on another screen), keeps the stale banner, and does nothing before the first
//  result or after the session was cleared. All names, ids and amounts are fake.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("DashboardScreenModel servicesDidChange")
@MainActor
struct DashboardScreenModelSyncTests {

    private func containsEntry(_ state: DashboardScreenState, id: String) -> Bool {
        guard let screen = DashModelTest.contentScreen(state) else { return false }
        return screen.content.sections.contains { $0.entries.contains { $0.id == id } }
    }

    private func createList(on sut: DashboardModelSUT) async throws {
        let created = ListFixtures.listDetail(
            id: "l-new", name: "Brand New", flags: ListFixtures.Flags(isRecipient: true, canEditList: true), memberCount: 1
        )
        sut.listRepo.enqueueCreateList(.success(created))
        try await sut.lists.createList(CreateListInput(
            recipientId: "user-1", year: DashModelTest.year, name: "Brand New", theme: nil, visibility: .private
        ))
    }

    @Test("before the first result it does nothing")
    func beforeStartNothingChanges() async {
        let sut = await makeDashboardModelSUT()
        let before = sut.model.state

        sut.model.servicesDidChange()

        #expect(sut.model.state == before)
        #expect(sut.listFetches == 0)
    }

    @Test("after content it shows a list created elsewhere, with no fetch")
    func rebuildsWithoutFetching() async throws {
        let sut = await makeStartedDashboardModelSUT()
        #expect(!containsEntry(sut.model.state, id: "l-new"))
        try await createList(on: sut)

        sut.model.servicesDidChange()

        #expect(containsEntry(sut.model.state, id: "l-new"))
        #expect(sut.listFetches == 1)
        #expect(sut.statsFetches == 1)
    }

    @Test("it keeps the stale banner")
    func keepsTheBanner() async throws {
        let sut = await makeStartedDashboardModelSUT()
        sut.scriptListsFailure(.network, stats: DashModelTest.typicalStats())
        await sut.model.refresh()
        try await createList(on: sut)

        sut.model.servicesDidChange()

        #expect(DashModelTest.contentScreen(sut.model.state)?.banner == DashModelTest.staleBanner)
        #expect(containsEntry(sut.model.state, id: "l-new"))
    }

    @Test("a cleared session is ignored")
    func clearedSessionIsIgnored() async throws {
        let sut = await makeStartedDashboardModelSUT()
        let before = sut.model.state

        try await sut.lists.clearForSession()
        sut.model.servicesDidChange()

        #expect(sut.model.state == before)
    }
}
