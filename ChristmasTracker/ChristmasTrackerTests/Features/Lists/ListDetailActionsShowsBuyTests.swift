//
//  ListDetailActionsShowsBuyTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: the Buy button truth table.
//

import Testing
@testable import ChristmasTracker

@Suite("List detail shows Buy Tests")
struct ListDetailActionsShowsBuyTests {
    typealias F = ListDetailActionsFixtures

    private static let allStatuses: [ItemStatus] = [.available, .partial, .purchased, .wrapped, .gifted]

    private func makeSUT(_ capabilities: ListCapabilities, status: ListStatus = .active) -> ListDetailActions {
        ListDetailActions(capabilities: capabilities, status: status)
    }

    @Test("Sighted shopper sees Buy on available and partial only")
    func shopperStatuses() {
        let sut = makeSUT(F.sightedShopper)
        #expect(sut.showsBuy(itemStatus: .available))
        #expect(sut.showsBuy(itemStatus: .partial))
        #expect(sut.showsBuy(itemStatus: .purchased) == false)
        #expect(sut.showsBuy(itemStatus: .wrapped) == false)
        #expect(sut.showsBuy(itemStatus: .gifted) == false)
    }

    @Test("Archived list never shows Buy")
    func archivedNeverBuys() {
        let sut = makeSUT(F.sightedShopper, status: .archived)
        for status in Self.allStatuses {
            #expect(sut.showsBuy(itemStatus: status) == false)
        }
    }

    @Test("Without canPurchase, a sighted kind never shows Buy")
    func noCanPurchase() {
        let sut = makeSUT(F.caps(canSeeGiftActivity: true, canCreateItem: true))
        for status in Self.allStatuses {
            #expect(sut.showsBuy(itemStatus: status) == false)
        }
    }

    @Test("A recipient never shows Buy, even if canPurchase were true")
    func recipientNeverBuys() {
        for capabilities in [F.blindOwner, F.recipientOwnerAllTrue] {
            let sut = makeSUT(capabilities)
            for status in Self.allStatuses {
                #expect(sut.showsBuy(itemStatus: status) == false)
            }
        }
    }

    @Test("Blind kinds never show Buy, even if canPurchase were true")
    func blindKindsNeverBuy() {
        let blindContributor = F.caps(canPurchase: true, canCreateItem: true, canEditList: true)
        let viewer = F.caps(canPurchase: true)
        for capabilities in [blindContributor, viewer, F.blindCoOwner, F.viewer] {
            let sut = makeSUT(capabilities)
            #expect(sut.viewKind != .sighted)
            for status in Self.allStatuses {
                #expect(sut.showsBuy(itemStatus: status) == false)
            }
        }
    }

    @Test("Draft behaves like active for Buy")
    func draftLikeActive() {
        let sut = makeSUT(F.sightedMember, status: .draft)
        #expect(sut.showsBuy(itemStatus: .available))
        #expect(sut.showsBuy(itemStatus: .gifted) == false)
    }

    @Test("Every ItemStatus x list status x flag combination follows the rule")
    func exhaustiveTruthTable() {
        for bits in 0..<(1 << 12) {
            let flags = ListFixtures.flags(bits: bits)
            let capabilities = ListFixtures.capabilities(flags)
            let sighted = !flags.isRecipient && flags.canSeeGiftActivity
            for listStatus in [ListStatus.draft, .active, .archived] {
                let sut = makeSUT(capabilities, status: listStatus)
                for itemStatus in Self.allStatuses {
                    let expected = sighted
                        && flags.canPurchase
                        && listStatus != .archived
                        && (itemStatus == .available || itemStatus == .partial)
                    #expect(sut.showsBuy(itemStatus: itemStatus) == expected,
                            "bits \(bits) \(listStatus) \(itemStatus)")
                }
            }
        }
    }
}
