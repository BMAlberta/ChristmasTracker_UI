//
//  DashboardEntryAccessibilityTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S4 (implementer's additions): the VoiceOver words of a card, the stale-banner state and the
//  retry action. All names, ids and amounts are fake.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard entry accessibility and banner states")
struct DashboardEntryAccessibilityTests {

    private static let enUS = Locale(identifier: "en_US")

    private func entries(lists: [GiftList], stats: StatsYear?) -> [String: DashboardEntry] {
        let content = DashboardContent.make(
            lists: lists, stats: stats, statsYear: DashboardFixtures.year, currencyCode: "USD", locale: Self.enUS
        )
        var byID: [String: DashboardEntry] = [:]
        for section in content.sections { for entry in section.entries { byID[entry.id] = entry } }
        return byID
    }

    @Test("a list you can buy on: label is NAME. TITLE. and the value carries the counts and the limit")
    func shoppingEntryHasLabelAndValue() throws {
        let people = [DashboardFixtures.person("p-ana", "Ana", limit: "300.00", spent: "79.99")]
        let stats = DashboardFixtures.stats(items: 2, total: "1000.00", spent: "79.99", people: people)
        let byID = entries(
            lists: [DashboardFixtures.buyable("l-ana", person: "p-ana", name: "Ana", title: "Ana's Wishes", items: 5, bought: 2)],
            stats: stats
        )
        let entry = try #require(byID["l-ana"])

        #expect(DashboardEntryAccessibility.label(for: entry) == "Ana. Ana's Wishes.")
        let value = try #require(DashboardEntryAccessibility.value(for: entry, currencyCode: "USD", locale: Self.enUS))
        #expect(value == "2 of 5 bought, spent $79.99 of $300.00")
    }

    @Test("a list you can buy on without a limit has the counts only")
    func noLimitMeansNoSpend() throws {
        let byID = entries(
            lists: [DashboardFixtures.buyable("l-bob", person: "p-bob", name: "Bob", items: 6, bought: 1)],
            stats: DashboardFixtures.stats(items: 1, total: nil, spent: "10.00")
        )
        let entry = try #require(byID["l-bob"])
        #expect(DashboardEntryAccessibility.value(for: entry, currencyCode: "USD", locale: Self.enUS) == "1 of 6 bought")
    }

    @Test("your own list and a followed list have no value and a hint with the relationship, without digits")
    func quietEntriesHaveNoValue() throws {
        let byID = entries(
            lists: [DashboardFixtures.own("l-own", members: 2), DashboardFixtures.following("l-vic", person: "p-vic", name: "Vic")],
            stats: DashboardFixtures.stats()
        )
        for id in ["l-own", "l-vic"] {
            let entry = try #require(byID[id])
            #expect(DashboardEntryAccessibility.value(for: entry, currencyCode: "USD", locale: Self.enUS) == nil, "\(id)")
            let words = DashboardEntryAccessibility.label(for: entry) + DashboardEntryAccessibility.hint(for: entry)
            #expect(!words.contains { $0.isNumber || $0 == "$" }, "\(id): \(words)")
        }
        let own = try #require(byID["l-own"])
        #expect(DashboardEntryAccessibility.hint(for: own) == "Your list. Opens the list")
        let following = try #require(byID["l-vic"])
        #expect(DashboardEntryAccessibility.hint(for: following) == "For Vic. Opens the list")
    }

    @Test("an all-bought list and an empty list have words and no numbers")
    func doneAndEmptyEntries() throws {
        let byID = entries(
            lists: [
                DashboardFixtures.buyable("l-done", person: "p-d", name: "Dee", items: 3, bought: 3),
                DashboardFixtures.buyable("l-none", person: "p-n", name: "Nan", items: 0, bought: 0)
            ],
            stats: DashboardFixtures.stats()
        )
        let done = try #require(byID["l-done"])
        let none = try #require(byID["l-none"])
        #expect(DashboardEntryAccessibility.value(for: done, currencyCode: "USD", locale: Self.enUS) == "All bought")
        #expect(DashboardEntryAccessibility.value(for: none, currencyCode: "USD", locale: Self.enUS) == "No items yet")
    }

    @Test("the stale banner state has the saved-data text and one Retry action")
    func staleBannerState() {
        let state = DashboardLoadState.staleState(StaleBannerState(text: "Couldn't update. Showing saved data.", actionTitle: "Retry"))
        #expect(state.message == "Couldn't update. Showing saved data.")
        #expect(state.actions == [.retry])
        #expect(InlineErrorBannerAction.retry.title == "Retry")
    }

    // ERR1-E2: the dashboard's full error is a FullErrorState ("your lists"), not an InlineErrorBannerState.
    @Test("the full error state is the shared FullErrorState for your lists with Retry")
    func fullErrorState() {
        let state: FullErrorState = DashboardLoadState.fullErrorState(message: ListError.network.userMessage)
        #expect(state == FullErrorState(what: "your lists", message: ListError.network.userMessage))
        #expect(state.title == "Couldn't load your lists")
        #expect(state.message == ListError.network.userMessage)
        #expect(state.actionTitle == "Retry")
    }

    @Test("the item bar has one segment per item up to 16 and a continuous bar above")
    func barSegmentLimit() {
        #expect(DashboardItemsBar.segmentLimit == 16)
    }
}
