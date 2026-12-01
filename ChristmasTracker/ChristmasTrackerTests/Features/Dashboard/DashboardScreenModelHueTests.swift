//
//  DashboardScreenModelHueTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S4: person hues through the screen model. hue(forPersonID:) delegates to the injected
//  PersonHueAssigning; the model assigns hues to the entries it shows in encounter order (shopping,
//  done, following), and your own entries get no person hue (your own list is brand green).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("DashboardScreenModel hues")
@MainActor
struct DashboardScreenModelHueTests {

    @Test("hue(forPersonID:) delegates to the injected assigner and is stable across calls")
    func hueDelegatesAndIsStable() async {
        let sut = await makeDashboardModelSUT()
        let order = PersonHue.assignmentOrder

        let first = sut.model.hue(forPersonID: "p-q1")
        let second = sut.model.hue(forPersonID: "p-q2")
        let firstAgain = sut.model.hue(forPersonID: "p-q1")

        #expect(first == order[0])
        #expect(second == order[1])
        #expect(firstAgain == first)
        #expect(sut.hues.requests == ["p-q1", "p-q2", "p-q1"])
    }

    @Test("start() assigns hues in encounter order: shopping, then done, then following, whatever the list order")
    func huesAssignedInSectionOrder() async {
        // The API order is deliberately not the section order.
        let lists = [
            DashboardFixtures.following("l-vic", person: "p-vic", name: "Vic"),
            DashboardFixtures.own("l-own", members: 1),
            DashboardFixtures.buyable("l-bob", person: "p-bob", name: "Bob", items: 6, bought: 6),
            DashboardFixtures.buyable("l-ana", person: "p-ana", name: "Ana", items: 10, bought: 4)
        ]
        let sut = await makeStartedDashboardModelSUT(lists: lists)

        #expect(sut.hues.distinctRequests == ["p-ana", "p-bob", "p-vic"])
        let order = PersonHue.assignmentOrder
        #expect(sut.model.hue(forPersonID: "p-ana") == order[0])
        #expect(sut.model.hue(forPersonID: "p-bob") == order[1])
        #expect(sut.model.hue(forPersonID: "p-vic") == order[2])
    }

    @Test("your own entries get no person hue: the own person id is never requested")
    func ownEntriesGetNoHue() async {
        let sut = await makeStartedDashboardModelSUT(lists: DashModelTest.typicalLists())

        #expect(!sut.hues.requests.contains("p-me"))
        #expect(sut.hues.distinctRequests == ["p-ana", "p-bob", "p-vic"])
    }

    @Test("two lists for one person share that person's hue and use one assignment")
    func samePersonSharesOneHue() async {
        let lists = [
            DashboardFixtures.buyable("l-ana-1", person: "p-ana", name: "Ana", title: "Ana Birthday"),
            DashboardFixtures.buyable("l-ana-2", person: "p-ana", name: "Ana", title: "Ana Christmas"),
            DashboardFixtures.buyable("l-bob", person: "p-bob", name: "Bob")
        ]
        let sut = await makeStartedDashboardModelSUT(lists: lists)

        #expect(sut.hues.distinctRequests == ["p-ana", "p-bob"])
        let order = PersonHue.assignmentOrder
        #expect(sut.model.hue(forPersonID: "p-ana") == order[0])
        #expect(sut.model.hue(forPersonID: "p-bob") == order[1])
    }

    @Test("a refresh keeps every person's hue")
    func refreshKeepsHues() async {
        let sut = await makeStartedDashboardModelSUT()
        let before = ["p-ana", "p-bob", "p-vic"].map { sut.model.hue(forPersonID: $0) }
        sut.script(DashModelTest.typicalLists(), stats: DashModelTest.typicalStats())

        await sut.model.refresh()

        let after = ["p-ana", "p-bob", "p-vic"].map { sut.model.hue(forPersonID: $0) }
        #expect(after == before)
    }
}
