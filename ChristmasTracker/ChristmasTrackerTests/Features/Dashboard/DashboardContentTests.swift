//
//  DashboardContentTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / spec 4 v2 and 5.4: sections, entries, tags, edges and the year rule. Classification uses
//  capability flags only. Own and following entries can only carry quiet details (privacy by type).
//  Contract: DashboardContent.make(lists:stats:statsYear:currencyCode:locale:).
//  Scenario IDs: DSH-6 all bought, DSH-7 mixed, DSH-8 solo, DSH-16 viewer only, DSH-17 archived only,
//  DSH-19 co-owner, DSH-20 older year, DSH-13 privacy (by type).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard content Tests")
struct DashboardContentTests {

    typealias F = DashboardFixtures

    private func make(_ lists: [GiftList], _ stats: StatsYear? = nil, year: Int = F.year) -> DashboardContent {
        DashboardContent.make(lists: lists, stats: stats, statsYear: year, currencyCode: F.usd, locale: F.enUS)
    }

    private func entries(_ content: DashboardContent, _ kind: DashboardSectionKind) -> [DashboardEntry] {
        content.sections.first { $0.kind == kind }?.entries ?? []
    }

    private func counts(_ entry: DashboardEntry) -> DashboardCounts? {
        if case .counts(let value) = entry.detail { return value }
        return nil
    }

    private func spentOfLimit(_ entry: DashboardEntry) -> SpentOfLimit? {
        counts(entry).flatMap(\.spentOfLimit)
    }

    private func quiet(_ entry: DashboardEntry) -> DashboardQuietText? {
        if case .quiet(let value) = entry.detail { return value }
        return nil
    }

    // MARK: - Section kinds and order

    @Test("section kinds are shopping, done, own, following in that order")
    func kindOrder() {
        #expect(DashboardSectionKind.allCases == [.shopping, .done, .own, .following])
    }

    @Test("DSH-7 mixed: four sections in order, entries in API order, archived counted not shown")
    func mixed() {
        let lists = [
            F.following("f1"),
            F.own("o1", members: 2),
            F.buyable("done1", person: "p-bo", name: "Bo", items: 4, bought: 4),
            F.buyable("s1", person: "p-ana", name: "Ana", items: 10, bought: 3),
            F.archived("arch1"),
            F.buyable("s2", person: "p-cy", name: "Cy", items: 6, bought: 0),
            F.following("f2", person: "p-wes", name: "Wes", coOwner: true)
        ]
        let content = make(lists, F.stats())
        #expect(content.sections.map(\.kind) == [.shopping, .done, .own, .following])
        #expect(entries(content, .shopping).map(\.id) == ["s1", "s2"])
        #expect(entries(content, .done).map(\.id) == ["done1"])
        #expect(entries(content, .own).map(\.id) == ["o1"])
        #expect(entries(content, .following).map(\.id) == ["f1", "f2"])
        #expect(content.archivedCount == 1)
        let shown = content.sections.flatMap(\.entries).map(\.id)
        #expect(!shown.contains("arch1"))
    }

    @Test("only sections with entries appear")
    func emptySectionsOmitted() {
        let content = make([F.own("o1"), F.following("f1")])
        #expect(content.sections.map(\.kind) == [.own, .following])
        #expect(make([]).sections.isEmpty)
        #expect(make([]).archivedCount == 0)
    }

    // MARK: - DSH-17 archived only

    @Test("DSH-17 archived only: no sections, archived count of every archived list in every year")
    func archivedOnly() {
        let lists = [
            F.archived("a1", year: F.year - 1),
            F.archived("a2", year: F.year),
            F.own("a3", status: .archived),
            F.following("a4", status: .archived)
        ]
        let content = make(lists, F.stats())
        #expect(content.sections.isEmpty)
        #expect(content.archivedCount == 4)
    }

    @Test("draft lists are treated as active and appear in sections")
    func draftIsActive() {
        let content = make([F.own("d1", status: .draft), F.following("d2", status: .draft)])
        #expect(entries(content, .own).map(\.id) == ["d1"])
        #expect(entries(content, .following).map(\.id) == ["d2"])
        #expect(content.archivedCount == 0)
    }

    // MARK: - Shopping

    @Test("shopping: counts, open count, identity and initial from the person, not the title")
    func shoppingCounts() throws {
        let list = F.buyable("s1", person: "p-ana", name: "ana", title: "Zebra Gifts", items: 10, bought: 4)
        let entry = try #require(entries(make([list], F.stats()), .shopping).first)
        #expect(entry.id == "s1")
        #expect(entry.personID == "p-ana")
        #expect(entry.displayName == "ana")
        #expect(entry.listTitle == "Zebra Gifts")
        #expect(entry.initial == "A")
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
        #expect(entry.detail == .counts(DashboardCounts(itemCount: 10, purchasedCount: 4, openCount: 6, spentOfLimit: nil)))
    }

    @Test("shopping: a buyable list with no items is a quiet No items yet entry")
    func shoppingNoItems() throws {
        let entry = try #require(entries(make([F.buyable("s1", items: 0, bought: 0)]), .shopping).first)
        #expect(quiet(entry) == .noItemsYet)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
    }

    @Test("shopping: the defensive case canPurchase with nil counts is a quiet No items yet entry")
    func shoppingNilCounts() throws {
        let list = F.buyable("s1", items: nil, bought: nil)
        let content = make([list])
        let entry = try #require(entries(content, .shopping).first)
        #expect(quiet(entry) == .noItemsYet)
        #expect(entries(content, .done).isEmpty)
    }

    @Test("shopping: the spent and limit come from the recipient's budget row")
    func shoppingSpentOfLimit() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "200.00", spent: "50.00")])
        let entry = try #require(entries(make([F.buyable("s1")], stats), .shopping).first)
        let value = try #require(counts(entry))
        #expect(value.spentOfLimit == SpentOfLimit(spent: F.dec("50.00"), limit: F.dec("200.00")))
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
    }

    @Test("shopping: a person without a budget row has no spent of limit")
    func shoppingNoLimit() throws {
        let stats = F.stats(people: [F.person("p-other", "Other", limit: "200.00", spent: "190.00")])
        let entry = try #require(entries(make([F.buyable("s1")], stats), .shopping).first)
        #expect(spentOfLimit(entry) == nil)
        #expect(entry.tag == nil)
    }

    // MARK: - Tags and edges (spec 5.4)

    @Test("over: Over by the overage, edge alert")
    func overTag() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "130.50")])
        let entry = try #require(entries(make([F.buyable("s1")], stats), .shopping).first)
        #expect(entry.tag == TagState.overBy(F.dec("30.50"), currencyCode: F.usd, locale: F.enUS))
        #expect(entry.tag?.text == "Over by $30.50")
        #expect(entry.tag?.tone == .alert)
        #expect(entry.edge == .alert)
        #expect(counts(entry)?.spentOfLimit == SpentOfLimit(spent: F.dec("130.50"), limit: F.dec("100.00")))
    }

    @Test("over by one cent is over")
    func overByACent() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "100.01")])
        let entry = try #require(entries(make([F.buyable("s1")], stats), .shopping).first)
        #expect(entry.tag?.text == "Over by $0.01")
        #expect(entry.edge == .alert)
    }

    @Test("near: exactly 90 percent and exactly 100 percent show Near limit with a warn edge")
    func nearTag() throws {
        for spent in ["90.00", "95.00", "100.00"] {
            let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: spent)])
            let entry = try #require(entries(make([F.buyable("s1")], stats), .shopping).first)
            #expect(entry.tag == TagState.nearLimit, "spent \(spent)")
            #expect(entry.edge == .warn, "spent \(spent)")
        }
    }

    @Test("below 90 percent: no tag and edge none")
    func belowNear() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "89.99")])
        let entry = try #require(entries(make([F.buyable("s1")], stats), .shopping).first)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
    }

    @Test("a zero limit never produces a tag or an edge")
    func zeroLimit() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "0.00", spent: "20.00")])
        let entry = try #require(entries(make([F.buyable("s1")], stats), .shopping).first)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
    }

    @Test("with no stats there is no spend, tag or edge")
    func nilStats() throws {
        let entry = try #require(entries(make([F.buyable("s1")], nil), .shopping).first)
        #expect(spentOfLimit(entry) == nil)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
    }

    // MARK: - DSH-20 older year

    @Test("DSH-20 older year: a list from an earlier year has no spend, tag or edge, and stays in its section")
    func olderYear() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "130.50")])
        let old = F.buyable("old", person: "p-ana", name: "Ana", items: 8, bought: 2, year: F.year - 1)
        let entry = try #require(entries(make([old], stats), .shopping).first)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
        #expect(entry.detail == .counts(DashboardCounts(itemCount: 8, purchasedCount: 2, openCount: 6, spentOfLimit: nil)))
    }

    @Test("DSH-20 older year: two years for one person, only the current-year list carries the tag")
    func twoYearsOnePerson() throws {
        let stats = F.stats(people: [F.person("p-gina", "Gina", limit: "100.00", spent: "140.00")])
        let lists = [
            F.buyable("g-now", person: "p-gina", name: "Gina", items: 5, bought: 1),
            F.buyable("g-old", person: "p-gina", name: "Gina", items: 5, bought: 1, year: F.year - 1)
        ]
        let shown = entries(make(lists, stats), .shopping)
        let now = try #require(shown.first { $0.id == "g-now" })
        let old = try #require(shown.first { $0.id == "g-old" })
        #expect(now.tag?.text == "Over by $40.00")
        #expect(now.edge == .alert)
        #expect(old.tag == nil)
        #expect(old.edge == .none)
        #expect(spentOfLimit(old) == nil)
    }

    @Test("a later-year list (not the stats year) is also without spend, tag and edge")
    func futureYear() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "100.00")])
        let future = F.buyable("fut", year: F.year + 1)
        let entry = try #require(entries(make([future], stats), .shopping).first)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
    }

    @Test("the statsYear argument, not the list default, decides which year counts")
    func statsYearArgument() throws {
        let stats = F.stats(year: 2040, people: [F.person("p-ana", "Ana", limit: "100.00", spent: "150.00")])
        let list = F.buyable("s1", year: 2040)
        let entry = try #require(entries(make([list], stats, year: 2040), .shopping).first)
        #expect(entry.tag?.text == "Over by $50.00")
    }

    // MARK: - DSH-6 all bought

    @Test("DSH-6 all bought: items exist and all bought go under done as All bought")
    func allBought() throws {
        let lists = [F.buyable("d1", person: "p-ana", name: "Ana", items: 12, bought: 12), F.buyable("d2", person: "p-bo", name: "Bo", items: 5, bought: 5)]
        let content = make(lists, F.stats())
        #expect(content.sections.map(\.kind) == [.done])
        let done = entries(content, .done)
        #expect(done.map(\.id) == ["d1", "d2"])
        #expect(done.allSatisfy { quiet($0) == .allBought })
    }

    @Test("a list with one item left stays in shopping with an open count of 1")
    func oneLeft() throws {
        let entry = try #require(entries(make([F.buyable("s1", items: 5, bought: 4)]), .shopping).first)
        #expect(counts(entry)?.openCount == 1)
    }

    // MARK: - DSH-8 solo shapes

    @Test("DSH-8 solo: not shared yet and shared with N tags, quiet Your list")
    func soloShapes() throws {
        let unshared = try #require(entries(make([F.own("o1", members: 0)]), .own).first)
        #expect(unshared.tag == TagState.notSharedYet)
        #expect(unshared.tag?.text == "Not shared yet")
        #expect(quiet(unshared) == .yourList)
        #expect(unshared.id == "o1")
        #expect(unshared.listTitle == "My Wish List")
        #expect(unshared.edge == .none)

        let shared = try #require(entries(make([F.own("o2", members: 3)]), .own).first)
        #expect(shared.tag == TagState.sharedWith(count: 3))
        #expect(shared.tag?.text == "Shared with 3")
        #expect(quiet(shared) == .yourList)
    }

    @Test("DSH-8 solo: only an own list gives exactly one section with no money")
    func soloOnly() {
        let content = make([F.own("o1", members: 0)], F.stats())
        #expect(content.sections.map(\.kind) == [.own])
        #expect(content.archivedCount == 0)
    }

    // MARK: - DSH-16 viewer only and DSH-19 co-owner

    @Test("DSH-16 viewer only: following lists only, quiet For NAME, Viewer tag, nothing else")
    func viewerOnly() throws {
        let content = make([F.following("f1", person: "p-vic", name: "Vic")], F.stats())
        #expect(content.sections.map(\.kind) == [.following])
        let entry = try #require(entries(content, .following).first)
        #expect(quiet(entry) == .forName("Vic"))
        #expect(entry.tag == TagState.viewer)
        #expect(entry.edge == .none)
        #expect(entry.displayName == "Vic")
        #expect(entry.personID == "p-vic")
        #expect(entry.initial == "V")
    }

    @Test("DSH-19 co-owner: canEditList true is Co-owner, false is Viewer, never from the role")
    func coOwnerFlag() throws {
        let content = make([F.following("co", coOwner: true), F.following("vw", person: "p-w", name: "Wes", coOwner: false)])
        let shown = entries(content, .following)
        #expect(try #require(shown.first { $0.id == "co" }).tag == TagState.coOwner)
        #expect(try #require(shown.first { $0.id == "vw" }).tag == TagState.viewer)

        // The role says co-owner but the flag is false: Viewer. The role says viewer, flag true: Co-owner.
        let roleCoOwnerFlagFalse = ListFixtures.giftList(
            id: "r1", myRole: .coOwner, flags: ListFixtures.Flags(canEditList: false),
            recipient: ListPerson(id: "p-x", displayName: "Xan")
        )
        let roleViewerFlagTrue = ListFixtures.giftList(
            id: "r2", myRole: .viewer, flags: ListFixtures.Flags(canEditList: true),
            recipient: ListPerson(id: "p-y", displayName: "Yul")
        )
        let byFlag = entries(make([roleCoOwnerFlagFalse, roleViewerFlagTrue]), .following)
        #expect(try #require(byFlag.first { $0.id == "r1" }).tag == TagState.viewer)
        #expect(try #require(byFlag.first { $0.id == "r2" }).tag == TagState.coOwner)
    }

    @Test("a blind co-owner of someone's list (canEditList, no purchase, not recipient) is following as Co-owner")
    func blindCoOwner() throws {
        let list = ListFixtures.giftList(
            id: "blind", myRole: .coOwner,
            flags: ListFixtures.Flags(canCreateItem: true, canEditList: true),
            itemCount: nil, purchasedCount: nil,
            recipient: ListPerson(id: "p-fi", displayName: "Fiona")
        )
        let entry = try #require(entries(make([list]), .following).first)
        #expect(entry.tag == TagState.coOwner)
        #expect(quiet(entry) == .forName("Fiona"))
    }

    // MARK: - Classification by flags only

    @Test("classification ignores the role: a member-role own list is own, a viewer-role buyable list is shopping")
    func flagsNotRoles() {
        let ownWithMemberRole = ListFixtures.giftList(
            id: "o", myRole: .member, flags: ListFixtures.Flags(isRecipient: true),
            recipient: ListPerson(id: "p-me", displayName: "Me")
        )
        let buyableWithViewerRole = ListFixtures.giftList(
            id: "b", myRole: .viewer, flags: ListFixtures.Flags(canPurchase: true), itemCount: 3, purchasedCount: 1,
            recipient: ListPerson(id: "p-z", displayName: "Zed")
        )
        let content = make([ownWithMemberRole, buyableWithViewerRole])
        #expect(entries(content, .own).map(\.id) == ["o"])
        #expect(entries(content, .shopping).map(\.id) == ["b"])
    }

    // MARK: - Same-person duplicates

    @Test("duplicates: two entries in shopping and done for one person show the list titles")
    func duplicatesUseTitle() throws {
        let lists = [
            F.buyable("g1", person: "p-gina", name: "Gina", title: "Gina 2031", items: 5, bought: 1),
            F.buyable("g2", person: "p-gina", name: "Gina", title: "Gina Birthday", items: 4, bought: 4),
            F.buyable("a1", person: "p-ana", name: "Ana", title: "Ana's Wishes", items: 5, bought: 1)
        ]
        let content = make(lists)
        let g1 = try #require(entries(content, .shopping).first { $0.id == "g1" })
        let g2 = try #require(entries(content, .done).first { $0.id == "g2" })
        let ana = try #require(entries(content, .shopping).first { $0.id == "a1" })
        #expect(g1.displayName == "Gina 2031")
        #expect(g2.displayName == "Gina Birthday")
        #expect(ana.displayName == "Ana")
        #expect(g1.initial == "G")
        #expect(g2.initial == "G")
        #expect(g1.personID == "p-gina")
    }

    @Test("duplicates: three lists for one person in shopping all use their titles")
    func tripleDuplicates() {
        let lists = (1...3).map { F.buyable("g\($0)", person: "p-gina", name: "Gina", title: "Title \($0)", items: 5, bought: 1) }
        let shown = entries(make(lists), .shopping)
        #expect(shown.map(\.displayName) == ["Title 1", "Title 2", "Title 3"])
    }

    @Test("duplicates: a following or own list for the same person does not trigger the title rule")
    func duplicatesOnlyShoppingAndDone() throws {
        let lists = [
            F.buyable("g1", person: "p-gina", name: "Gina", title: "Gina 2031"),
            F.following("f1", person: "p-gina", name: "Gina")
        ]
        let content = make(lists)
        #expect(try #require(entries(content, .shopping).first).displayName == "Gina")
        #expect(try #require(entries(content, .following).first).displayName == "Gina")
    }

    @Test("duplicates: an archived list for the same person does not count")
    func duplicatesIgnoreArchived() throws {
        let lists = [
            F.buyable("g1", person: "p-gina", name: "Gina", title: "Gina 2031"),
            F.buyable("g0", person: "p-gina", name: "Gina", title: "Gina 2030", status: .archived)
        ]
        #expect(try #require(entries(make(lists), .shopping).first).displayName == "Gina")
    }

    // MARK: - DSH-13 privacy by type

    @Test("DSH-13 privacy: own and following entries are quiet, edge none, never an over or near tag")
    func privacyByType() {
        // Stats put the people behind own and following lists over their limits and near them. None of
        // that may reach those entries.
        let stats = F.stats(total: "100.00", spent: "500.00", people: [
            F.person("p-me", "Me Myself", limit: "10.00", spent: "50.00"),
            F.person("p-vic", "Vic", limit: "100.00", spent: "95.00"),
            F.person("p-wes", "Wes", limit: "100.00", spent: "300.00")
        ])
        let lists = [
            F.own("o1", members: 0), F.own("o2", members: 4),
            F.following("f1", person: "p-vic", name: "Vic"),
            F.following("f2", person: "p-wes", name: "Wes", coOwner: true),
            F.buyable("s1", person: "p-ana", name: "Ana")
        ]
        let content = make(lists, stats)
        let sensitive = entries(content, .own) + entries(content, .following)
        #expect(sensitive.count == 4)
        for entry in sensitive {
            #expect(quiet(entry) != nil, "\(entry.id) detail")
            #expect(counts(entry) == nil, "\(entry.id) counts")
            #expect(entry.edge == .none, "\(entry.id) edge")
            #expect(entry.tag?.tone == .quiet, "\(entry.id) tag tone")
            #expect(entry.tag?.text.hasPrefix("Over by") != true, "\(entry.id) tag")
            #expect(entry.tag != TagState.nearLimit, "\(entry.id) tag")
        }
    }

    @Test("privacy: only shopping entries carry counts; own and following lists with counts on the wire show none")
    func countsNotLeaked() {
        let own = ListFixtures.giftList(
            id: "o", flags: ListFixtures.Flags(isRecipient: true, canSeeGiftActivity: true),
            itemCount: 9, purchasedCount: 9, recipient: ListPerson(id: "p-me", displayName: "Me")
        )
        let follow = ListFixtures.giftList(
            id: "f", flags: ListFixtures.Flags(canSeeGiftActivity: true),
            itemCount: 9, purchasedCount: 3, recipient: ListPerson(id: "p-v", displayName: "Vic")
        )
        let content = make([own, follow])
        for entry in content.sections.flatMap(\.entries) {
            #expect(counts(entry) == nil, "\(entry.id)")
        }
    }

    // MARK: - Initial

    @Test("the initial is the first letter of the person's name, uppercased, never of the title")
    func initials() throws {
        let lists = [
            F.buyable("s1", person: "p-1", name: "ève", title: "Zebra"),
            F.buyable("s2", person: "p-2", name: "Max", title: "Alpha")
        ]
        let shown = entries(make(lists), .shopping)
        #expect(shown.map(\.initial) == ["È", "M"])
    }
}
