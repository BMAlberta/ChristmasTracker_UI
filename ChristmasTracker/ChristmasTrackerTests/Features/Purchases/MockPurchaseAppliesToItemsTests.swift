//
//  MockPurchaseAppliesToItemsTests.swift
//  ChristmasTrackerTests
//
//  LST1-8 (mock lane): a purchase the mock recorder accepts moves the mock item (purchased total, status,
//  the caller's own count) through `onRecorded`, the budget confirmation still comes from the mock rules
//  (an amount above 50), and `scriptedFailures` makes the first calls throw a server error. Without
//  `onRecorded` the items stay as they were (previews and the older tests).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Mock purchase applies to items", .timeLimit(.minutes(1)))
struct MockPurchaseAppliesToItemsTests {

    private let partialItem = "mock-item-child-2"   // Picture Book, 3 wanted, 1 bought by someone else
    private let openItem = "mock-item-child-3"      // Building Blocks, 1 wanted, none bought

    private func makeSUT(scriptedFailures: Int = 0, wired: Bool = true) async -> (MockPurchaseRecorder, MockItemRepository) {
        let items = MockItemRepository(capabilities: { _ in MockItemRepository.ownerCapabilities })
        await items.setDelay(0)
        let recorder = MockPurchaseRecorder(
            access: { MockPurchaseAccess.fromMockSeed(itemId: $0) },
            onRecorded: wired ? { await items.applyPurchase($0) } : nil,
            scriptedFailures: scriptedFailures
        )
        return (recorder, items)
    }

    private func draft(quantity: Int, cost: String) -> PurchaseDraft {
        PurchaseDraft(
            quantity: quantity, totalCost: PurchaseFixtures.decimal(cost),
            storeName: nil, notes: nil, confirmationNumber: nil, trackingNumber: nil
        )
    }

    private func item(_ id: String, in items: MockItemRepository) async throws -> ListItem {
        let all = try await items.fetchItems(listId: "mock-list-child")
        return try #require(all.first { $0.id == id })
    }

    @Test("a partial purchase moves the item to PARTIAL with the new total and the caller's own count")
    func partialPurchase() async throws {
        let (recorder, items) = await makeSUT()
        let outcome = try await recorder.createPurchase(itemId: partialItem, draft: draft(quantity: 1, cost: "10"), confirmationToken: nil)
        guard case .created = outcome else {
            Issue.record("expected .created, got \(outcome)")
            return
        }

        let after = try await item(partialItem, in: items)
        #expect(after.status == .partial)
        #expect(after.quantityPurchased == 2)
        #expect(after.quantityRemaining == 1)
        #expect(after.quantityPurchasedByMe == 1)
    }

    @Test("reaching the requested quantity moves the item to PURCHASED, bought by the caller")
    func completingPurchase() async throws {
        let (recorder, items) = await makeSUT()
        _ = try await recorder.createPurchase(itemId: openItem, draft: draft(quantity: 1, cost: "12.50"), confirmationToken: nil)

        let after = try await item(openItem, in: items)
        #expect(after.status == .purchased)
        #expect(after.quantityPurchased == 1)
        #expect(after.quantityRemaining == 0)
        #expect(after.quantityPurchasedByMe == 1)
    }

    @Test("an over-purchase is accepted and the status is PURCHASED")
    func overPurchase() async throws {
        let (recorder, items) = await makeSUT()
        _ = try await recorder.createPurchase(itemId: openItem, draft: draft(quantity: 3, cost: "30"), confirmationToken: nil)

        let after = try await item(openItem, in: items)
        #expect(after.status == .purchased)
        #expect(after.quantityPurchased == 3)
        #expect(after.quantityRemaining == 0, "never below zero")
    }

    @Test("the list read carries the server's counts for a viewer who sees gift activity, from the seed")
    func seedCounts() async throws {
        let (_, items) = await makeSUT()
        let partial = try await item(partialItem, in: items)
        #expect(partial.quantityPurchased == 1)
        #expect(partial.quantityRemaining == 2)
        let open = try await item(openItem, in: items)
        #expect(open.quantityPurchased == 0)
        #expect(open.quantityRemaining == 1)
    }

    @Test("an amount above the mock limit asks for confirmation and changes nothing until the token is sent")
    func confirmationChangesNothingUntilConfirmed() async throws {
        let (recorder, items) = await makeSUT()
        let first = try await recorder.createPurchase(itemId: openItem, draft: draft(quantity: 1, cost: "75"), confirmationToken: nil)
        guard case .confirmationRequired(_, let issued) = first else {
            Issue.record("expected .confirmationRequired, got \(first)")
            return
        }
        #expect(try await item(openItem, in: items).status == .available)

        let second = try await recorder.createPurchase(itemId: openItem, draft: draft(quantity: 1, cost: "75"), confirmationToken: issued)
        guard case .created = second else {
            Issue.record("expected .created, got \(second)")
            return
        }
        #expect(try await item(openItem, in: items).status == .purchased)
    }

    @Test("without onRecorded the items do not move")
    func unwiredLeavesItemsAlone() async throws {
        let (recorder, items) = await makeSUT(wired: false)
        _ = try await recorder.createPurchase(itemId: openItem, draft: draft(quantity: 1, cost: "12.50"), confirmationToken: nil)

        #expect(try await item(openItem, in: items).status == .available)
    }

    @Test("scripted failures throw a server error for the first calls only and record nothing")
    func scriptedFailure() async throws {
        let (recorder, items) = await makeSUT(scriptedFailures: 1)

        await #expect(throws: PurchaseError.server) {
            try await recorder.createPurchase(itemId: openItem, draft: draft(quantity: 1, cost: "12.50"), confirmationToken: nil)
        }
        #expect(try await item(openItem, in: items).status == .available)

        let outcome = try await recorder.createPurchase(itemId: openItem, draft: draft(quantity: 1, cost: "12.50"), confirmationToken: nil)
        guard case .created = outcome else {
            Issue.record("expected .created, got \(outcome)")
            return
        }
        #expect(try await item(openItem, in: items).status == .purchased)
    }

    @Test("a purchase never changes a WRAPPED or GIFTED item's status (manual states)")
    func manualStatesStay() async throws {
        let wrapped = try await manualItem("mock-item-child-4", status: .wrapped)
        #expect(wrapped.status == .wrapped)
        let gifted = try await manualItem("mock-item-self-3", status: .gifted)
        #expect(gifted.status == .gifted)
    }

    private func manualItem(_ id: String, status: ItemStatus) async throws -> ListItem {
        let seed = MockItemSeed.items.map { item in
            item.id == id ? ListItem(
                id: item.id, listId: item.listId, name: item.name, description: item.description,
                expectedUnitPrice: item.expectedUnitPrice, quantityRequested: item.quantityRequested,
                priority: item.priority, status: status, offList: item.offList, createdBy: item.createdBy,
                createdAt: item.createdAt, canEdit: false, canDelete: false
            ) : item
        }
        let items = MockItemRepository(capabilities: { _ in MockItemRepository.ownerCapabilities }, seed: seed)
        await items.setDelay(0)
        let purchase = RecordedPurchase(
            id: "p-1", itemId: id, quantity: 1, totalCost: 10, storeName: nil, notes: nil,
            confirmationNumber: nil, trackingNumber: nil, shippingStatus: .notTracked, shippedAt: nil,
            deliveredAt: nil, purchaser: MockItemRepository.defaultUser, recipient: MockItemRepository.defaultUser,
            purchasedAt: Date(timeIntervalSince1970: 0), createdAt: Date(timeIntervalSince1970: 0),
            updatedAt: Date(timeIntervalSince1970: 0)
        )
        await items.applyPurchase(purchase)
        let detail = try await items.fetchItemDetail(id: id)
        return detail
    }

    @Test("the counts are on the list read only: the detail read keeps none (Item detail is unchanged)")
    func detailReadHasNoCounts() async throws {
        let (_, items) = await makeSUT()
        let detail = try await items.fetchItemDetail(id: partialItem)
        #expect(detail.quantityPurchased == nil)
        #expect(detail.quantityRemaining == nil)
        #expect(detail.totalQuantityPurchased == 1)
    }

    @Test("the purchaseError fixture scripts one failure and the others none")
    func fixtureScript() {
        #expect(MockFixture.purchaseError.scriptedPurchaseFailures == 1)
        for fixture in MockFixture.allCases where fixture != .purchaseError {
            #expect(fixture.scriptedPurchaseFailures == 0, "\(fixture)")
        }
    }
}
