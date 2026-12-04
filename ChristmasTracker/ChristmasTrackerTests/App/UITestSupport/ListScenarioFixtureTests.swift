//
//  ListScenarioFixtureTests.swift
//  ChristmasTrackerTests
//
//  LST1-9: contract of the three list fixtures `listScenarios`, `listOlderYear` and `listActionErrors` and of the
//  mock hooks behind them (the extra lists and items, the prior-year budget, the scripted co-owner removal and
//  Archive failures, the lost-response and 404 purchase paths, the roomy recipient limit). The UI tests read
//  these ids and words; this suite keeps the data honest without a simulator.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List scenario fixture Tests")
struct ListScenarioFixtureTests {

    private static let year = 2031

    private func lists(_ fixture: MockFixture) async throws -> [GiftList] {
        try await fixture.makeListRepository(currentYear: Self.year).fetchLists()
    }

    private func items(_ fixture: MockFixture, list: String) async throws -> [ListItem] {
        let repository = fixture.makeItemRepository(
            capabilities: { MockListRepository.capabilities(forListId: $0) ?? MockItemRepository.ownerCapabilities }
        )
        return try await repository.fetchItems(listId: list)
    }

    private func recorder() -> MockPurchaseRecorder {
        MockPurchaseRecorder(access: { MockPurchaseAccess.fromMockSeed(itemId: $0) })
    }

    private func draft(_ cost: String) -> PurchaseDraft {
        PurchaseFixtures.draft(quantity: 1, totalCost: cost)
    }

    // MARK: listScenarios

    @Test("listScenarios: the standard lists plus ten extra current-year lists")
    func scenarioLists() async throws {
        let all = try await lists(.listScenarios)
        let ids = all.map(\.id)
        #expect(ids.prefix(3) == ["mock-list-child", "mock-list-self", "mock-list-member"])
        for id in [
            "mock-list-empty", "mock-list-empty-self", "mock-list-allbought", "mock-list-priority", "mock-list-states",
            "mock-list-long", "mock-list-roomy", "mock-list-paths", "mock-list-roster", "mock-list-roster-co"
        ] {
            #expect(ids.contains(id), "\(id)")
        }
        #expect(all.count == 13)
        #expect(all.allSatisfy { $0.year == Self.year && $0.status == .active })
        #expect(Set(ids).count == ids.count, "list ids repeat")
    }

    @Test("listScenarios: the empty lists have no items; the empty recipient list is blind")
    func emptyLists() async throws {
        #expect(try await items(.listScenarios, list: "mock-list-empty").isEmpty)
        #expect(try await items(.listScenarios, list: "mock-list-empty-self").isEmpty)
        let flags = try #require(MockListRepository.capabilities(forListId: "mock-list-empty-self"))
        #expect(flags.isRecipient && !flags.canSeeGiftActivity && flags.canCreateItem)
        let owner = try #require(MockListRepository.capabilities(forListId: "mock-list-empty"))
        #expect(!owner.isRecipient && owner.canCreateItem)
    }

    @Test("listScenarios: the priority list has priorities 1, 4, 4 and 8 with a name tie")
    func priorityItems() async throws {
        let rows = try await items(.listScenarios, list: "mock-list-priority")
        #expect(rows.map(\.priority).sorted() == [1, 4, 4, 8])
        let tied = rows.filter { $0.priority == 4 }.map(\.name).sorted()
        #expect(tied == ["Amber Mug", "Blue Mug"])
        #expect(rows.allSatisfy { $0.status == .available })
    }

    @Test("listScenarios: the states list has one of every state; the all-bought list has nothing open")
    func stateItems() async throws {
        let states = try await items(.listScenarios, list: "mock-list-states")
        #expect(Set(states.map(\.status)) == [.available, .partial, .purchased, .wrapped, .gifted])
        #expect(states.allSatisfy { !$0.offList })
        let byMe = states.filter { ($0.quantityPurchasedByMe ?? 0) > 0 }.map(\.name)
        #expect(byMe == ["Mine Bought Item"])
        let done = try await items(.listScenarios, list: "mock-list-allbought")
        #expect(done.count == 2 && done.allSatisfy { $0.status == .purchased })
    }

    @Test("listScenarios: the long list has fourteen open items")
    func longItems() async throws {
        let rows = try await items(.listScenarios, list: "mock-list-long")
        #expect(rows.count == 14)
        #expect(rows.allSatisfy { $0.status == .available })
        #expect(Set(rows.map(\.priority)).count == 1)
    }

    @Test("listScenarios: the rosters contain the signed-in user; the co-owner roster has them as co-owner")
    func rosters() async throws {
        let roster = MockListData.rosterList
        #expect(roster.members?.contains { $0.userId == MockListData.signedInUserID } == true)
        #expect(roster.coOwner?.id == MockListData.otherOwner.id)
        let contrived = MockListData.rosterCoOwnerList
        #expect(contrived.coOwner?.id == MockListData.signedInUserID)
        #expect(contrived.capabilities.canSetCoOwner, "the isMe rule is only tested when the flags would show Remove")
        let sheet = ListMembersSheetContent(detail: contrived, currentUserID: MockListData.signedInUserID)
        #expect(!sheet.hasCoOwnerRemove)
        let own = ListMembersSheetContent(detail: roster, currentUserID: MockListData.signedInUserID)
        #expect(own.removableMemberIDs == ["mock-user-casey"])
        #expect(own.hasCoOwnerRemove)
    }

    // MARK: Purchase paths

    @Test("the extra items are known to the purchase access; the ghost item is not (404)")
    func purchaseAccess() async throws {
        for item in MockItemSeed.listScenarioItems where item.listId != "mock-list-child-older" {
            if case .allowed = MockPurchaseAccess.fromMockSeed(itemId: item.id) { continue }
            Issue.record("\(item.id) cannot be bought")
        }
        #expect(MockPurchaseAccess.fromMockSeed(itemId: "mock-item-ghost-1") == .unknown)
        let ghost = try await items(.listScenarios, list: "mock-list-paths").map(\.id)
        #expect(ghost.contains("mock-item-ghost-1") && ghost.contains("mock-item-lost-1"))
        let sut = recorder()
        let error = await capturePurchaseError { _ = try await sut.createPurchase(
            itemId: "mock-item-ghost-1", draft: draft("20"), confirmationToken: nil
        ) }
        #expect(error == .notFound)
    }

    @Test("the lost-response item records, throws unconfirmed once, and answers normally afterwards")
    func lostResponse() async throws {
        let sut = recorder()
        let first = await capturePurchaseError { _ = try await sut.createPurchase(
            itemId: "mock-item-lost-1", draft: draft("20"), confirmationToken: nil
        ) }
        #expect(first == .unconfirmed)
        let second = try await sut.createPurchase(itemId: "mock-item-lost-1", draft: draft("20"), confirmationToken: nil)
        guard case .created(let purchase) = second else {
            Issue.record("expected .created, got \(second)")
            return
        }
        // The first call recorded as well: the second purchase is number 2.
        #expect(purchase.id == "mock-purchase-2")
        // Every other item keeps answering at once.
        // (40 is spent by now; the mock total limit is 50.)
        let other = try await sut.createPurchase(itemId: "mock-item-long-1", draft: draft("5"), confirmationToken: nil)
        #expect({ if case .created = other { return true } else { return false } }())
    }

    @Test("the roomy recipient passes only the total limit: one total-level warning, no recipient warning")
    func totalLevelWarning() async throws {
        let sut = recorder()
        let outcome = try await sut.createPurchase(itemId: "mock-item-roomy-1", draft: draft("75"), confirmationToken: nil)
        guard case .confirmationRequired(let warnings, _) = outcome else {
            Issue.record("expected .confirmationRequired, got \(outcome)")
            return
        }
        #expect(warnings.map(\.level) == [.total])
        #expect(warnings.first?.budgetLimit == MockPurchaseRules.totalBudgetLimit)
        // Any other list still gets both levels at once (the documented mock rule).
        let both = try await sut.createPurchase(itemId: "mock-item-long-1", draft: draft("75"), confirmationToken: nil)
        guard case .confirmationRequired(let bothWarnings, _) = both else {
            Issue.record("expected .confirmationRequired, got \(both)")
            return
        }
        #expect(bothWarnings.map(\.level) == [.recipient, .total])
    }

    // MARK: listOlderYear

    @Test("listOlderYear: Tommy's list of the year before, with items, and a budget for that year both people exceed")
    func olderYear() async throws {
        let all = try await lists(.listOlderYear)
        let older = try #require(all.first { $0.id == "mock-list-child-older" })
        #expect(older.year == Self.year - 1 && older.status == .active)
        #expect(all.first { $0.id == "mock-list-child" }?.year == Self.year)
        let rows = try await items(.listOlderYear, list: "mock-list-child-older")
        #expect(rows.contains { $0.status == .available } && rows.contains { $0.status == .purchased })

        let store = MockFixture.listOlderYear.makeBudgetStore(currentYear: Self.year)
        let prior = try #require(await store.yearStats(year: Self.year - 1).budget)
        let tommy = try #require(prior.recipients.first { $0.recipientId == MockListData.child.id })
        #expect(tommy.budget == 200 && tommy.spent == 300, "Tommy has a limit and has passed it in the older year")
        let current = try #require(await store.yearStats(year: Self.year).budget)
        #expect(current.recipients.first { $0.recipientId == MockListData.child.id }?.budget == 600)
    }

    @Test("the other fixtures have no budget for the year before")
    func noPriorBudgetElsewhere() async throws {
        for fixture in [MockFixture.standard, .listScenarios, .budgetNearLimit] {
            let store = fixture.makeBudgetStore(currentYear: Self.year)
            #expect(await store.yearStats(year: Self.year - 1).budget == nil, "\(fixture)")
        }
    }

    // MARK: listActionErrors

    @Test("listActionErrors: the first co-owner removal throws, the next answers")
    func coOwnerScript() async throws {
        let repository = MockFixture.listActionErrors.makeListRepository(currentYear: Self.year)
        let first = await capturedListError { _ = try await repository.removeCoOwner(listId: "mock-list-shared") }
        #expect(first == .server)
        let updated = try await repository.removeCoOwner(listId: "mock-list-shared")
        #expect(updated.coOwner == nil)
    }

    @Test("listActionErrors: the first Archive throws, the next archives")
    func archiveScript() async throws {
        let repository = MockFixture.listActionErrors.makeListRepository(currentYear: Self.year)
        let first = await capturedListError { try await repository.deleteList(id: "mock-list-child") }
        #expect(first == .server)
        try await repository.deleteList(id: "mock-list-child")
        let archived = try await repository.fetchListDetail(id: "mock-list-child")
        #expect(archived.status == .archived)
    }

    @Test("listActionErrors: the first member removal (also a Leave) throws, as in listMembers")
    func memberScript() async throws {
        let repository = MockFixture.listActionErrors.makeListRepository(currentYear: Self.year)
        let first = await capturedListError {
            try await repository.removeMemberFromList(id: "mock-list-member", userId: MockListData.signedInUserID)
        }
        #expect(first == .server)
        try await repository.removeMemberFromList(id: "mock-list-member", userId: MockListData.signedInUserID)
    }

    @Test("the other fixtures do not script a co-owner or Archive failure")
    func otherFixturesAnswer() async throws {
        for fixture in [MockFixture.listMembers, .standard, .listScenarios] {
            let repository = fixture.makeListRepository(currentYear: Self.year)
            let target = fixture == .listMembers ? "mock-list-shared" : "mock-list-child"
            if fixture == .listMembers { _ = try await repository.removeCoOwner(listId: target) }
            try await repository.deleteList(id: "mock-list-child")
        }
    }

    // MARK: Helpers

    private func capturedListError(_ body: () async throws -> Void) async -> ListError? {
        do {
            try await body()
            return nil
        } catch {
            return error as? ListError
        }
    }
}
