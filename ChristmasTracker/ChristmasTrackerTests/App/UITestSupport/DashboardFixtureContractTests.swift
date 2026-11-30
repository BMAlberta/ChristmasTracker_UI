//
//  DashboardFixtureContractTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S3 (test-writer, red until the implementer adds the fixtures): the data of every dashboard
//  fixture, asserted at LOGIC level. Each fixture's lists (`makeListRepository(currentYear:)`) and
//  stats (`makeBudgetStore(currentYear:).yearStats(year:)`) go through the existing pure functions
//  `DashboardSentence.make`, `DashboardContent.make` and `DashboardStatCells.make`. Currency USD,
//  locale en_US, current year 2031. Amounts are dollars.
//
//  Contract used here (the implementer adds exactly these; nothing else is assumed):
//    MockFixture cases: dashFresh, dashNear, dashOver, dashOverTotal, dashAllBought, dashSolo,
//      dashSoloShared, dashViewerOnly, dashArchivedOnly, dashOlderYear, dashDuplicates, dashStale,
//      dashSlowLoad, dashStress (raw value equals the case name).
//    MockFixture.slowLoadDelay: TimeInterval (>= 3), the list repository delay of dashSlowLoad.
//    Ids of the standard lists are kept: mock-list-child (Tommy, buyable), mock-list-self (own),
//      mock-list-member (Jordan, buyable). Recipient ids: mock-child-charlie, mock-user-jordan,
//      mock-user-pat (as MockBudgetStore).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard fixture contract Tests")
struct DashboardFixtureContractTests {

    private static let year = 2031
    private static let enUS = Locale(identifier: "en_US")
    private static let tommyId = "mock-child-charlie"
    private static let jordanId = "mock-user-jordan"
    private static let patId = "mock-user-pat"
    private static let childList = "mock-list-child"
    private static let selfList = "mock-list-self"
    private static let memberList = "mock-list-member"

    private struct Output {
        let lists: [GiftList]
        let stats: StatsYear
        let sentence: DashboardSentence
        let content: DashboardContent
        let cells: DashboardStatCells

        func entry(_ id: String) -> DashboardEntry? {
            content.sections.flatMap(\.entries).first { $0.id == id }
        }
        func section(_ kind: DashboardSectionKind) -> [DashboardEntry] {
            content.sections.first { $0.kind == kind }?.entries ?? []
        }
        var kinds: [DashboardSectionKind] { content.sections.map(\.kind) }
        func person(_ id: String) -> StatsRecipientBudget? {
            stats.budget?.recipients.first { $0.recipientId == id }
        }
        func spend(_ id: String) -> Decimal? {
            stats.spendByRecipient.first { $0.recipientId == id }?.spent
        }
    }

    private func makeSUT(_ fixture: MockFixture) async throws -> Output {
        let lists = try await fixture.makeListRepository(currentYear: Self.year).fetchLists()
        let stats = await fixture.makeBudgetStore(currentYear: Self.year).yearStats(year: Self.year)
        let sentence = DashboardSentence.make(lists: lists, stats: stats, currencyCode: "USD", locale: Self.enUS)
        let content = DashboardContent.make(
            lists: lists, stats: stats, statsYear: Self.year, currencyCode: "USD", locale: Self.enUS
        )
        let cells = DashboardStatCells.make(stats: stats, currencyCode: "USD", locale: Self.enUS)
        return Output(lists: lists, stats: stats, sentence: sentence, content: content, cells: cells)
    }

    private func dec(_ text: String) -> Decimal { DashboardFixtures.dec(text) }

    private func overBy(_ amount: String) -> TagState {
        TagState.overBy(dec(amount), currencyCode: "USD", locale: Self.enUS)
    }

    private func expectLimits(_ sut: Output, total: String, tommy: String, jordan: String) {
        #expect(sut.stats.budget?.totalBudget == dec(total))
        #expect(sut.person(Self.tommyId)?.budget == dec(tommy))
        #expect(sut.person(Self.jordanId)?.budget == dec(jordan))
    }

    // MARK: standard (regression guard for DSH-1)

    @Test("standard: rule 7, BOUGHT 4, SPENT $255.49, budget left $744.51 (DSH-1)")
    func standardTypical() async throws {
        let sut = try await makeSUT(.standard)
        #expect(sut.sentence.headline == "$744.51 left in your budget")
        #expect(sut.sentence.supporting == "You've spent $255.49 of $1,000.00.")
        #expect(sut.sentence.tone == .none)
        #expect(sut.cells.bought.value == "4")
        #expect(sut.cells.spent.value == "$255.49")
        #expect(sut.cells.budget.value == "$744.51")
        #expect(sut.kinds == [.shopping, .own])
        #expect(sut.section(.shopping).map(\.id) == [Self.childList, Self.memberList])
    }

    // MARK: dashFresh (DSH-2)

    @Test("dashFresh: standard lists, nothing bought, budget 1000 with limits 600 and 300, rule 5")
    func fresh() async throws {
        let sut = try await makeSUT(.dashFresh)
        #expect(sut.lists.map(\.id) == [Self.childList, Self.selfList, Self.memberList])
        #expect(sut.stats.itemsPurchased == 0)
        #expect(sut.stats.totalSpent == 0)
        expectLimits(sut, total: "1000", tommy: "600", jordan: "300")
        #expect(sut.sentence.headline == "You haven't bought anything yet")
        #expect(sut.sentence.supporting == "Open a list when you're ready to shop.")
        #expect(sut.sentence.tone == .none)
        #expect(sut.cells.bought.value == "0")
        #expect(sut.cells.spent.value == "$0.00")
    }

    // MARK: dashNear (DSH-3)

    @Test("dashNear: Tommy 560 of 600, Jordan 100 of 300, Pat 250, total 910 of 1000")
    func nearFigures() async throws {
        let sut = try await makeSUT(.dashNear)
        #expect(sut.lists.map(\.id) == [Self.childList, Self.selfList, Self.memberList])
        #expect(sut.person(Self.tommyId)?.spent == dec("560"))
        #expect(sut.person(Self.tommyId)?.budget == dec("600"))
        #expect(sut.person(Self.jordanId)?.spent == dec("100"))
        #expect(sut.person(Self.jordanId)?.budget == dec("300"))
        #expect(sut.spend(Self.patId) == dec("250"))
        #expect(sut.stats.budget?.totalBudget == dec("1000"))
        #expect(sut.stats.totalSpent == dec("910"))
        #expect(sut.stats.itemsPurchased > 0)
    }

    @Test("dashNear: rule 6, warn tone, chip Near limit, budget cell warn")
    func nearSentenceAndCells() async throws {
        let sut = try await makeSUT(.dashNear)
        #expect(sut.sentence.headline == "You've used 91% of your budget")
        #expect(sut.sentence.supporting == "$90.00 left.")
        #expect(sut.sentence.tone == .warn)
        #expect(sut.sentence.chipText == "Near limit")
        #expect(sut.cells.budget.tone == .warn)
        #expect(sut.cells.budget.value == "$90.00")
    }

    @Test("dashNear: Tommy's list is tagged Near limit with a warn edge; Jordan's list has no tag")
    func nearTags() async throws {
        let sut = try await makeSUT(.dashNear)
        let tommy = try #require(sut.entry(Self.childList))
        #expect(tommy.tag == .nearLimit)
        #expect(tommy.edge == .warn)
        let jordan = try #require(sut.entry(Self.memberList))
        #expect(jordan.tag == nil)
        #expect(jordan.edge == .none)
    }

    // MARK: dashOver (DSH-4)

    @Test("dashOver: Tommy 560 of 600, Jordan 330 of 300, Pat 270, total 1,160 of 1,000")
    func overFigures() async throws {
        let sut = try await makeSUT(.dashOver)
        #expect(sut.person(Self.tommyId)?.spent == dec("560"))
        #expect(sut.person(Self.tommyId)?.budget == dec("600"))
        #expect(sut.person(Self.jordanId)?.spent == dec("330"))
        #expect(sut.person(Self.jordanId)?.budget == dec("300"))
        #expect(sut.spend(Self.patId) == dec("270"))
        #expect(sut.stats.budget?.totalBudget == dec("1000"))
        #expect(sut.stats.totalSpent == dec("1160"))
    }

    @Test("dashOver: rule 4 names Jordan, alert chip Over budget")
    func overSentence() async throws {
        let sut = try await makeSUT(.dashOver)
        let name = try #require(sut.person(Self.jordanId)?.displayName)
        #expect(sut.sentence.headline == "You're $30.00 over budget for \(name)")
        #expect(sut.sentence.supporting == "\(name)'s limit is $300.00 and you've spent $330.00.")
        #expect(sut.sentence.tone == .alert)
        #expect(sut.sentence.chipText == "Over budget")
    }

    @Test("dashOver: Jordan Over by $30.00 with an alert edge, Tommy near, budget cell -$160.00 over $1,000.00")
    func overTagsAndCells() async throws {
        let sut = try await makeSUT(.dashOver)
        let jordan = try #require(sut.entry(Self.memberList))
        #expect(jordan.tag == overBy("30"))
        #expect(jordan.tag?.text == "Over by $30.00")
        #expect(jordan.edge == .alert)
        let tommy = try #require(sut.entry(Self.childList))
        #expect(tommy.tag == .nearLimit)
        #expect(tommy.edge == .warn)
        #expect(sut.cells.budget.value == "-$160.00")
        #expect(sut.cells.budget.subLine == "over $1,000.00")
        #expect(sut.cells.budget.tone == .alert)
    }

    // MARK: dashOverTotal (DSH-4b)

    @Test("dashOverTotal: Tommy 120 of 120, Jordan 79.99 of 80, Pat 25, total 224.99 of 200")
    func overTotalFigures() async throws {
        let sut = try await makeSUT(.dashOverTotal)
        #expect(sut.person(Self.tommyId)?.spent == dec("120"))
        #expect(sut.person(Self.tommyId)?.budget == dec("120"))
        #expect(sut.person(Self.jordanId)?.spent == dec("79.99"))
        #expect(sut.person(Self.jordanId)?.budget == dec("80"))
        #expect(sut.spend(Self.patId) == dec("25"))
        #expect(sut.stats.budget?.totalBudget == dec("200"))
        #expect(sut.stats.totalSpent == dec("224.99"))
        let limits = (sut.stats.budget?.recipients ?? []).reduce(Decimal(0)) { $0 + $1.budget }
        #expect(limits == dec("200"))
    }

    @Test("dashOverTotal: nobody over, rule 4b, budget cell over")
    func overTotalSentence() async throws {
        let sut = try await makeSUT(.dashOverTotal)
        #expect((sut.stats.budget?.recipients ?? []).allSatisfy { $0.spent <= $0.budget })
        let tags = sut.content.sections.flatMap(\.entries).compactMap(\.tag)
        #expect(!tags.contains { $0.tone == .alert })
        #expect(sut.sentence.headline == "You're $24.99 over your budget")
        #expect(sut.sentence.supporting == "You've spent $224.99 of $200.00.")
        #expect(sut.sentence.tone == .alert)
        #expect(sut.sentence.chipText == "Over budget")
        #expect(sut.cells.budget.value == "-$24.99")
        #expect(sut.cells.budget.subLine == "over $200.00")
        #expect(sut.cells.budget.tone == .alert)
    }

    // MARK: dashAllBought (DSH-6)

    @Test("dashAllBought: every item bought, no shopping section, both lists under done")
    func allBought() async throws {
        let sut = try await makeSUT(.dashAllBought)
        #expect(sut.lists.map(\.id) == [Self.childList, Self.selfList, Self.memberList])
        let child = try #require(sut.lists.first { $0.id == Self.childList })
        let member = try #require(sut.lists.first { $0.id == Self.memberList })
        #expect(child.itemCount == 12 && child.purchasedCount == 12)
        #expect(member.itemCount == 5 && member.purchasedCount == 5)
        #expect(sut.kinds == [.done, .own])
        #expect(sut.section(.done).map(\.id) == [Self.childList, Self.memberList])
        #expect(sut.section(.shopping).isEmpty)
        expectLimits(sut, total: "1000", tommy: "600", jordan: "300")
    }

    // MARK: dashSolo, dashSoloShared (DSH-8)

    @Test("dashSolo: only the own list, no members, rule 2")
    func solo() async throws {
        let sut = try await makeSUT(.dashSolo)
        #expect(sut.lists.count == 1)
        let list = try #require(sut.lists.first)
        #expect(list.relation == .own)
        #expect(list.memberCount == 0)
        #expect(sut.sentence.headline == "Invite family to your list")
        #expect(sut.sentence.supporting == "Share it so they can start shopping. Add more items any time.")
        #expect(sut.kinds == [.own])
        #expect(sut.section(.own).first?.tag == .notSharedYet)
    }

    @Test("dashSoloShared: only the own list, 3 members, rule 3")
    func soloShared() async throws {
        let sut = try await makeSUT(.dashSoloShared)
        #expect(sut.lists.count == 1)
        let list = try #require(sut.lists.first)
        #expect(list.relation == .own)
        #expect(list.memberCount == 3)
        #expect(sut.sentence.headline == "Your list is ready")
        #expect(sut.sentence.supporting == "Add more items any time.")
        #expect(sut.section(.own).first?.tag == .sharedWith(count: 3))
    }

    // MARK: dashViewerOnly (DSH-16, DSH-19)

    @Test("dashViewerOnly: one viewer list and one co-owner list, rule 3b, tags Viewer and Co-owner")
    func viewerOnly() async throws {
        let sut = try await makeSUT(.dashViewerOnly)
        #expect(sut.lists.count == 2)
        #expect(sut.lists.allSatisfy { $0.relation != .own && $0.relation != .buyable })
        #expect(sut.lists.map(\.relation).contains(.following(canEditList: true)))
        #expect(sut.lists.map(\.relation).contains(.following(canEditList: false)))
        #expect(sut.sentence.headline == "Nothing to shop for yet")
        #expect(sut.sentence.supporting == "Lists you follow are below.")
        #expect(sut.kinds == [.following])
        let tags = sut.section(.following).compactMap(\.tag)
        #expect(tags.count == 2)
        #expect(Set(tags.map(\.text)) == ["Viewer", "Co-owner"])
        #expect(sut.section(.following).allSatisfy {
            if case .quiet(.forName) = $0.detail { return true }
            return false
        })
    }

    // MARK: dashArchivedOnly (DSH-17)

    @Test("dashArchivedOnly: two archived lists, rule 3c, no sections, archived count 2")
    func archivedOnly() async throws {
        let sut = try await makeSUT(.dashArchivedOnly)
        #expect(sut.lists.count == 2)
        #expect(sut.lists.allSatisfy { $0.status == .archived })
        #expect(sut.sentence.headline == "Nothing active right now")
        #expect(sut.sentence.supporting == "Archived lists are linked below. Start a new list any time.")
        #expect(sut.content.sections.isEmpty)
        #expect(sut.content.archivedCount == 2)
    }

    // MARK: dashOlderYear (DSH-20), dashDuplicates

    // Choice (documented): the standard current-year lists are kept, so Jordan already has a current-year
    // list (mock-list-member, one list per recipient and year). The older list is a second Jordan list one
    // year earlier. Both are buyable, so by the duplicate rule both show the list title as the name.
    @Test("dashOlderYear: Jordan over his current limit; his older-year list shows no tag, edge or spend")
    func olderYear() async throws {
        let sut = try await makeSUT(.dashOlderYear)
        let ids = sut.lists.map(\.id)
        #expect(Set(ids).count == ids.count, "list ids must be unique")
        #expect(Set(ids).isSuperset(of: [Self.childList, Self.selfList, Self.memberList]))
        let jordan = try #require(sut.person(Self.jordanId))
        #expect(jordan.spent > jordan.budget)

        let older = sut.lists.filter {
            $0.recipient.id == Self.jordanId && $0.year == Self.year - 1 && $0.status != .archived
        }
        #expect(older.count == 1)
        let olderList = try #require(older.first)
        #expect(olderList.relation == .buyable)
        let olderEntry = try #require(sut.entry(olderList.id))
        #expect(olderEntry.tag == nil)
        #expect(olderEntry.edge == .none)
        if case .counts(let counts) = olderEntry.detail {
            #expect(counts.spentOfLimit == nil)
        }

        let current = try #require(sut.entry(Self.memberList))
        #expect(current.tag == TagState.overBy(jordan.spent - jordan.budget, currencyCode: "USD", locale: Self.enUS))
        #expect(current.edge == .alert)
    }

    @Test("dashDuplicates: two active buyable lists for one person in different years show the list title")
    func duplicates() async throws {
        let sut = try await makeSUT(.dashDuplicates)
        let buyable = sut.lists.filter { $0.relation == .buyable && $0.status != .archived }
        let byPerson = Dictionary(grouping: buyable, by: { $0.recipient.id })
        let pair = try #require(byPerson.values.first { $0.count == 2 })
        #expect(Set(pair.map(\.year)).count == 2)
        #expect(Set(pair.map(\.id)).count == 2)
        for list in pair {
            let entry = try #require(sut.entry(list.id))
            #expect(entry.displayName == list.name)
            #expect(entry.displayName == entry.listTitle)
        }
    }

    // MARK: dashStale (DSH-10)

    @Test("dashStale: the list repository answers ok, throws, ok, in order")
    func staleScript() async throws {
        let repository = MockFixture.dashStale.makeListRepository(currentYear: Self.year)
        let first = try await repository.fetchLists()
        #expect(!first.isEmpty)

        var thrown: (any Error)?
        do { _ = try await repository.fetchLists() } catch { thrown = error }
        #expect(thrown != nil, "the second call must fail")

        let third = try await repository.fetchLists()
        #expect(third.map(\.id) == first.map(\.id))
    }

    @Test("dashStale: a fresh repository from the fixture starts the script again")
    func staleScriptRestarts() async throws {
        let fixture = MockFixture.dashStale
        let used = fixture.makeListRepository(currentYear: Self.year)
        _ = try await used.fetchLists()

        let again = fixture.makeListRepository(currentYear: Self.year)
        let first = try await again.fetchLists()
        #expect(!first.isEmpty)
        var thrown: (any Error)?
        do { _ = try await again.fetchLists() } catch { thrown = error }
        #expect(thrown != nil)
    }

    @Test("dashStale: lists and stats equal the standard fixture")
    func staleData() async throws {
        let stale = try await makeSUT(.dashStale)
        let standard = try await makeSUT(.standard)
        #expect(stale.stats == standard.stats)
        #expect(stale.lists.map(\.id) == standard.lists.map(\.id))
    }

    // MARK: dashSlowLoad (DSH-11)

    @Test("dashSlowLoad: the named delay is at least 3 seconds and is the repository delay")
    func slowLoadDelay() async {
        #expect(MockFixture.slowLoadDelay >= 3)
        let repository = MockFixture.dashSlowLoad.makeListRepository(currentYear: Self.year)
        #expect(await repository.delay == MockFixture.slowLoadDelay)
    }

    @Test("every other fixture keeps the short default list delay")
    func otherFixturesAreFast() async {
        for fixture in MockFixture.allCases where fixture != .dashSlowLoad {
            let delay = await fixture.makeListRepository(currentYear: Self.year).delay
            #expect(delay <= 1, "\(fixture)")
        }
    }

    // MARK: dashStress (DSH-14)

    @Test("dashStress: every section filled; two shopping (near, over), one done, own, two following, one archived")
    func stress() async throws {
        let sut = try await makeSUT(.dashStress)
        #expect(sut.kinds == [.shopping, .done, .own, .following])
        let shopping = sut.section(.shopping)
        #expect(shopping.count == 2)
        #expect(shopping.contains { $0.tag == .nearLimit })
        #expect(shopping.contains { $0.tag == overBy("30") })
        #expect(sut.section(.done).count == 1)
        #expect(sut.section(.own).count == 1)
        let following = sut.section(.following)
        #expect(following.count == 2)
        #expect(Set(following.compactMap(\.tag).map(\.text)) == ["Viewer", "Co-owner"])
        #expect(sut.content.archivedCount == 1)
    }

    @Test("dashStress: the stats are the dashOver stats")
    func stressStats() async throws {
        let stress = try await makeSUT(.dashStress)
        let over = try await makeSUT(.dashOver)
        #expect(stress.stats == over.stats)
        #expect(stress.sentence.chipText == "Over budget")
    }

    // MARK: emptyLists (DSH-9)

    @Test("emptyLists: zero spend and no budget; rule 1; cells BOUGHT 0, SPENT $0.00, BUDGET None")
    func emptyLists() async throws {
        let sut = try await makeSUT(.emptyLists)
        #expect(sut.lists.isEmpty)
        #expect(sut.stats.itemsPurchased == 0)
        #expect(sut.stats.totalSpent == 0)
        #expect(sut.stats.budget == nil)
        #expect(sut.sentence.headline == "Let's start your first list")
        #expect(sut.cells.bought.value == "0")
        #expect(sut.cells.spent.value == "$0.00")
        #expect(sut.cells.budget.value == "None")
    }
}
