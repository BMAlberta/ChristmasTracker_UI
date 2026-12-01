//
//  DashboardScreenModelSessionTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S4: session safety at the model level. ListService and StatsService already drop a result that
//  arrives after the session was cleared (ListServiceSessionSafetyTests, StatsServiceSessionSafetyTests);
//  those are NOT repeated. What is new here is the model on top: a refresh that returns after sign-out
//  must not put the late (new) data on the screen.
//
//  The brief does not say what the model shows after sign-out (the screen is going away), so the tests
//  only pin that the late data is never revealed.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("DashboardScreenModel session safety")
@MainActor
struct DashboardScreenModelSessionTests {

    private func containsEntry(_ state: DashboardScreenState, id: String) -> Bool {
        guard let screen = DashModelTest.contentScreen(state) else { return false }
        return screen.content.sections.contains { $0.entries.contains { $0.id == id } }
    }

    @Test("a refresh that returns after the session was cleared does not reveal the late data")
    func lateRefreshAfterSignOutRevealsNothing() async throws {
        let sut = await makeStartedDashboardModelSUT()
        let late = DashModelTest.typicalLists() + [
            DashboardFixtures.buyable("l-late", person: "p-late", name: "Lena", items: 3, bought: 1)
        ]
        sut.script(late, stats: DashModelTest.typicalStats(spent: "999.00"), heldLists: true)

        let running = Task { @MainActor in await sut.model.refresh() }
        _ = await sut.listRepo.nextHeldCall()

        // Sign-out: the session manager clears every service.
        try await sut.lists.clearForSession()
        try await sut.stats.clearForSession()
        sut.listRepo.releaseAll()
        await running.value

        #expect(!containsEntry(sut.model.state, id: "l-late"), "the late list is on the screen after sign-out")
        if let screen = DashModelTest.contentScreen(sut.model.state) {
            let lateHeader = DashModelTest.header(
                lists: DashModelTest.typicalLists(), stats: DashModelTest.typicalStats(spent: "999.00")
            )
            #expect(screen.header.cells != lateHeader.cells, "the late stats are on the screen after sign-out")
        }
        #expect(sut.lists.lists.isEmpty)
    }

    @Test("a start() that returns after the session was cleared does not reveal the data")
    func lateStartAfterSignOutRevealsNothing() async throws {
        let sut = await makeDashboardModelSUT()
        sut.script(DashModelTest.typicalLists(), stats: DashModelTest.typicalStats(), heldLists: true)

        let running = Task { @MainActor in await sut.model.start() }
        _ = await sut.listRepo.nextHeldCall()

        try await sut.lists.clearForSession()
        try await sut.stats.clearForSession()
        sut.listRepo.releaseAll()
        await running.value

        #expect(!containsEntry(sut.model.state, id: "l-ana"), "the list is on the screen after sign-out")
        #expect(DashModelTest.contentScreen(sut.model.state) == nil, "content is shown after sign-out")
        #expect(sut.lists.lists.isEmpty)
    }
}
