//
//  ItemQuantityPurchasedByMeTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-1: `ListItem.quantityPurchasedByMe` (P27) and its mapping from the generated item.
//
//  Contract (contract/openapi.json, Item.quantityPurchasedByMe): integer >= 0, the sum of the
//  caller's own purchase quantities; present only when the caller can see gift activity, ABSENT
//  (not null, not 0) for blind owners and co-owners, the recipient, VIEWER-role members and PUBLIC
//  non-members. The mapper copies it straight through: present 0 stays 0, present n stays n,
//  absent stays nil. It is never invented and never defaulted to 0.
//

import Testing
import Foundation
import TrackerAPI
@testable import ChristmasTracker

@Suite("Item quantityPurchasedByMe Tests")
struct ItemQuantityPurchasedByMeTests {

    // MARK: - Factory

    private func makeList(_ item: Components.Schemas.Item) throws -> ListItem {
        try mapListItem(item)
    }

    private func makeDetail(_ item: Components.Schemas.Item) throws -> ListItem {
        try mapListItem(ItemFixtures.wireDetail(item))
    }

    // MARK: - Mapping, both overloads

    @Test("A positive quantityPurchasedByMe maps through unchanged, list and detail", arguments: [1, 2, 7])
    func presentPositiveMaps(value: Int) throws {
        let wire = ItemFixtures.wireItem(quantity: 9, status: .partial, updatedAt: ItemFixtures.updatedDate, quantityPurchasedByMe: value)
        #expect(try makeList(wire).quantityPurchasedByMe == value)
        #expect(try makeDetail(wire).quantityPurchasedByMe == value)
    }

    @Test("A present zero stays zero, distinct from absent, list and detail")
    func presentZeroStaysZero() throws {
        let wire = ItemFixtures.wireItem(quantity: 2, status: .purchased, updatedAt: ItemFixtures.updatedDate, quantityPurchasedByMe: 0)
        #expect(try makeList(wire).quantityPurchasedByMe == 0)
        #expect(try makeDetail(wire).quantityPurchasedByMe == 0)
    }

    @Test("An absent quantityPurchasedByMe stays nil, never zero, list and detail")
    func absentStaysNil() throws {
        let wire = ItemFixtures.wireItem(quantity: 2, status: .partial, updatedAt: ItemFixtures.updatedDate)
        #expect(try makeList(wire).quantityPurchasedByMe == nil)
        #expect(try makeDetail(wire).quantityPurchasedByMe == nil)
    }

    @Test("The field is independent of the other quantities (nothing is derived)")
    func independentOfOtherQuantities() throws {
        let wire = ItemFixtures.wireItem(
            quantity: 5, status: .partial, updatedAt: ItemFixtures.updatedDate,
            quantityPurchased: 3, quantityRemaining: 2, quantityPurchasedByMe: 1
        )
        let item = try makeList(wire)
        #expect(item.quantityPurchased == 3)
        #expect(item.quantityRemaining == 2)
        #expect(item.quantityPurchasedByMe == 1)
        let onlyOthers = try makeList(ItemFixtures.wireItem(
            quantity: 5, status: .partial, updatedAt: ItemFixtures.updatedDate,
            quantityPurchased: 3, quantityRemaining: 2
        ))
        #expect(onlyOthers.quantityPurchasedByMe == nil)
    }

    // MARK: - Privacy

    @Test("A blind caller's item (no field, no purchases, no updatedAt) maps to nil, never zero")
    func blindCallerItemIsNil() throws {
        let list = try makeList(ItemFixtures.wireItem(status: .available, updatedAt: nil))
        #expect(list.quantityPurchasedByMe == nil)
        #expect(list.purchases == nil)
        #expect(list.quantityPurchased == nil)
        let detail = try makeDetail(ItemFixtures.wireItem(status: .available, updatedAt: nil))
        #expect(detail.quantityPurchasedByMe == nil)
        #expect(detail.purchases == nil)
    }

    // MARK: - Domain equality

    @Test("Equality and hash differ when quantityPurchasedByMe differs")
    func equalityIncludesField() {
        let none = ItemFixtures.item()
        let zero = ItemFixtures.item(quantityPurchasedByMe: 0)
        let two = ItemFixtures.item(quantityPurchasedByMe: 2)
        let alsoTwo = ItemFixtures.item(quantityPurchasedByMe: 2)
        #expect(none != zero)
        #expect(zero != two)
        #expect(none != two)
        #expect(two == alsoTwo)
        #expect(two.hashValue == alsoTwo.hashValue)
        #expect(Set([none, zero, two, alsoTwo]).count == 3)
    }

    @Test("The initialiser defaults quantityPurchasedByMe to nil, not zero")
    func initDefaultsToNil() {
        #expect(ItemFixtures.item().quantityPurchasedByMe == nil)
    }
}
