//
//  MockItemRepositoryPurchasedByMeTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-1: MockItemRepository keeps `quantityPurchasedByMe` consistent with the server.
//
//   - items it creates carry nil (nothing is seeded for them);
//   - a seeded item purchased by the mock's current user carries that user's summed purchase
//     quantity when the caller can see gift activity, and nil when the caller is blind;
//   (Whether unpurchased seeded items carry 0 or nil is not fixed by Gate 1, so it is not tested.)
//
//  The seed is discovered through the public API (ItemMockSupport), never by hard-coded id.
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("MockItemRepository quantityPurchasedByMe", .timeLimit(.minutes(1)))
@MainActor
struct MockItemRepositoryPurchasedByMeTests {

    private let me = MockItemRepository.defaultUser

    private func makeSUT(_ capabilities: ListCapabilities) async -> MockItemRepository {
        await ItemMockSupport.makeMock(capabilities, currentUser: me)
    }

    private func callerSum(_ item: ListItem) -> Int {
        (item.purchases ?? []).filter { $0.purchaser.id == me.id }.reduce(0) { $0 + $1.quantity }
    }

    @Test("A created item has nil quantityPurchasedByMe")
    func createdItemIsNil() async throws {
        let repo = await makeSUT(ItemFixtures.Persona.owner.capabilities)
        let created = try await repo.createItem(
            listId: "list-test",
            CreateItemInput(name: "Fake Lamp", description: "A fake lamp", url: nil, imageUrl: nil,
                            expectedUnitPrice: nil, quantityRequested: 2, priority: 5)
        )
        #expect(created.quantityPurchasedByMe == nil)
    }

    @Test("A seeded item the current user bought carries the caller's summed quantity, in detail and list")
    func seededCallerPurchaseCarriesSum() async throws {
        let repo = await makeSUT(ItemFixtures.Persona.member.capabilities)
        var bought: [ListItem] = []
        for listId in try await ItemMockSupport.seededListIds() {
            for item in try await repo.fetchItems(listId: listId) {
                let detail = try await repo.fetchItemDetail(id: item.id)
                if callerSum(detail) > 0 { bought.append(detail) }
            }
        }
        let detail = try #require(bought.first, "the mock seed has no item purchased by the mock current user")
        #expect(detail.quantityPurchasedByMe == callerSum(detail))
        let listed = try await repo.fetchItems(listId: detail.listId)
        let row = try #require(listed.first { $0.id == detail.id })
        #expect(row.quantityPurchasedByMe == callerSum(detail))
    }

    @Test("A blind caller sees nil quantityPurchasedByMe on every seeded item, list and detail",
          arguments: [ItemFixtures.Persona.blindOwner, .blindCoOwner, .viewer, .publicNonMember])
    func blindCallerSeesNil(persona: ItemFixtures.Persona) async throws {
        let repo = await makeSUT(persona.capabilities)
        for listId in try await ItemMockSupport.seededListIds() {
            for item in try await repo.fetchItems(listId: listId) {
                #expect(item.quantityPurchasedByMe == nil, "\(item.id)")
                let detail = try await repo.fetchItemDetail(id: item.id)
                #expect(detail.quantityPurchasedByMe == nil, "\(item.id)")
            }
        }
    }
}
